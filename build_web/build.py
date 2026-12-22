"""Build the offline HTML and the static site from the shared Godot game."""
import argparse
import base64
import gzip
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import uuid
import zipfile
from rank.catalog import catalog

HERE = Path(__file__).resolve().parent
GAME = HERE.parent
ASSETS = ('index.js', 'index.wasm', 'index.pck',
          'index.audio.worklet.js', 'index.audio.position.worklet.js')
# Character meshes the web pck leaves out; models/parts.gd downloads them when shown.
PARTS = re.compile(r'models/(kit/(Jin|Mina)(Art|[0-9]+)|hair/(Jin|Mina)(Tiles|[0-9]*))\.res$')
CONFIG = re.compile(r'const (?:GODOT_CONFIG|config) *= *(\{.*\});')


def encode(data):
    return base64.b64encode(data).decode('ascii')


def blob(src, mime):
    return f"URL.createObjectURL(new Blob([{json.dumps(src, ensure_ascii=False)}],{{type:'{mime}'}}))"


def offline_scripts(export, notice):
    # These two hooks are specific to Godot 4.8's non-threaded web template.
    js = (export / 'index.js').read_text(encoding='utf8')
    hook = 'return fetch(file).then('
    if js.count(hook) != 1:
        raise ValueError('Unsupported engine fetch hook. Use Godot 4.8 stable, non-threaded.')
    js = js.replace(hook, 'return window.golmokFile(file).then(')
    js = js.replace('if("serviceWorker"in navigator',
                    'if(location.protocol!=="file:"&&"serviceWorker"in navigator')
    for kind in ('audio.position.worklet.js', 'audio.worklet.js'):
        key = 'return ' + chr(96) + '$' + '{loadPath}.' + kind + chr(96) + ';'
        if key not in js:
            raise ValueError('Missing worklet in export: ' + kind)
        content = encode((export / ('index.' + kind)).read_bytes())
        js = js.replace(key, 'return "data:text/javascript;base64,' + content + '";')
    if '</script' in js.lower():
        raise ValueError('Unsafe script delimiter in engine source')
    loader="""
document.getElementById('notice').href=NOTICE_URL;
window.golmokFile=async function(file){
 const parts=Array.from(document.querySelectorAll('script[data-binary="'+file+'"]'));
 if(!parts.length)throw new Error('Missing game data');
 let i=0;
 const stream=new ReadableStream({
  pull(controller){
   if(i>=parts.length){controller.close();return}
   const part=parts[i++];
   const s=part.textContent;
   const chunk=Uint8Array.fromBase64?Uint8Array.fromBase64(s):(()=>{const raw=atob(s), buf=new Uint8Array(raw.length);for(let j=0;j<raw.length;j++)buf[j]=raw.charCodeAt(j);return buf})();
   part.textContent='';part.remove();
   controller.enqueue(chunk);
  }
 });
 return new Response(stream.pipeThrough(new DecompressionStream('gzip')),{headers:{'Content-Type':file.endsWith('.wasm')?'application/wasm':'application/octet-stream'}});
};
""".replace('NOTICE_URL',blob(notice,'text/plain;charset=utf-8')).replace('</script','<\\/script')
    return '<script>' + js + '</script>\n<script>' + loader + '</script>'


def item_catalog(game):
    """Rows are JSON-compatible literals. Keep keys attached to the item, never its index."""
    items = []
    keys = set()
    published = json.loads((HERE / 'tests/item_keys.json').read_text(encoding='utf8'))
    for filename, declaration in [('profile.gd', 'const ORIGINAL='), ('fight_kit.gd', 'const ITEMS=')]:
        text = (game / filename).read_text(encoding='utf8').split(declaration, 1)[1]
        rows, _ = json.JSONDecoder().raw_decode(text.lstrip())
        for mesh, name, slot, price, description, tip, key in rows:
            if not re.fullmatch('[a-z0-9_]{1,40}', key) or key in keys:
                raise ValueError(f'Invalid or duplicate key for {mesh}: {key}')
            if published.get(mesh) != key:
                raise ValueError(f'Check permanent key registry for {mesh}: {key}')
            keys.add(key)
            # A real belt comes from the member profile. Looks are presets.
            if slot not in (9, 10):
                items.append({'k': key, 'n': name})
    return items


def assemble(export, target, version, config, game, lean, parts):
    icon = (GAME / 'golmok.svg').read_text(encoding='utf8').strip()
    boot = (HERE / 'boot.js').read_text(encoding='utf8').replace('@@CONFIG@@', json.dumps(config))
    definitions = json.loads((HERE / 'rank/boards.json').read_text(encoding='utf8'))
    if definitions != catalog(GAME):
        raise ValueError('Run python build_web/rank/catalog.py after changing game rules')
    ranks = (HERE / 'leaderboard.js').read_text(encoding='utf8').replace('@@BOARDS@@',json.dumps(definitions,ensure_ascii=False))
    boot = boot.replace('@@NOTEBOOK@@', ranks + '\n' + (HERE / 'notebook.js').read_text(encoding='utf8'))
    shell = (HERE / 'shell.html').read_text(encoding='utf8')
    shell = shell.replace('@@ICON@@', encode(icon.encode())).replace('@@LOGO@@', icon).replace('@@BOOT@@', boot)
    notice = ((GAME / 'fonts/OFL.txt').read_text(encoding='utf-8-sig') + '\n\n' +
              (HERE / 'Notices.txt').read_text(encoding='utf-8-sig'))
    site = target / 'Golmok-Web'
    site.mkdir()
    manifest = {'version': version, 'notes': (HERE / 'release_notes.txt').read_text(encoding='utf8').strip()}
    for name, contents in [('items.json', item_catalog(GAME)), ('version.json', manifest)]:
        (site / name).write_text(json.dumps(contents, ensure_ascii=False, indent=2) + '\n', encoding='utf8')
    android = GAME / 'web' / 'android.json'
    if android.is_file():
        shutil.copyfile(android, site / android.name)
    headers = GAME / 'web' / 'vercel.json'
    if headers.is_file():
        shutil.copyfile(headers, site / headers.name)
    for name in ASSETS:
        shutil.copyfile(export / name, site / name)
    (site / 'NOTICES.txt').write_text(notice, encoding='utf8')
    # The web site gets the small pck plus the separate character files.
    shutil.copyfile(lean, site / 'index.pck')
    (site / 'parts').mkdir()
    for part in parts:
        name = part.relative_to(game / 'models').as_posix().replace('/', '-')
        shutil.copyfile(part, site / 'parts' / name)
    small = dict(config, fileSizes=dict(config['fileSizes'], **{'index.pck': lean.stat().st_size}))
    web = shell.replace(json.dumps(config), json.dumps(small))
    web = web.replace('@@OFFLINE@@', 'false').replace('@@PAYLOAD@@', '')
    (site / 'index.html').write_text(web.replace('@@ENGINE@@', '<script src="index.js"></script>'), encoding='utf8')
    with zipfile.ZipFile(target / f'Golmok-Web-{version}.zip', 'w',
                         compression=zipfile.ZIP_DEFLATED, compresslevel=5) as z:
        for item in sorted(site.rglob('*')):
            if item.is_file():
                z.write(item, item.relative_to(site).as_posix())
    page = shell.replace('@@OFFLINE@@', 'true').replace('@@ENGINE@@', offline_scripts(export, notice))
    head, tail = page.split('@@PAYLOAD@@')
    if re.search(r'@@[A-Z]+@@', head + tail):
        raise ValueError('Unresolved template token')
    path = target / f'Golmok-{version}.html'
    with path.open('wb') as html:
        html.write(head.encode())
        for name in ('index.wasm', 'index.pck'):
            data = gzip.compress((export / name).read_bytes(), compresslevel=5, mtime=0)
            for j in range(0, len(data), 196608):
                chunk = encode(data[j:j+196608])
                html.write(f'<script type="application/octet-stream" data-binary="{name}">{chunk}</script>\n'.encode())
        html.write(tail.encode())


def main():
    args = argparse.ArgumentParser(description=__doc__)
    args.add_argument('--godot', default=os.getenv('GODOT', 'godot'), help='Godot 4.8 console executable')
    args.add_argument('--out', type=Path, default=GAME.parent / 'Golmok-dist', help='Destination directory')
    args.add_argument('--reuse-engine', action='store_true',
                      help='Keep the engine files in web/ and rebuild only the packs (no export templates)')
    options = args.parse_args()
    config = (GAME / 'project.godot').read_text(encoding='utf8')
    version = re.search(r'^config/version="([0-9.]+)"', config, re.M)[1]
    out = options.out.resolve()
    if out == GAME or GAME in out.parents:
        args.error('The build directory must be outside the game project.')
    out.mkdir(parents=True, exist_ok=True)
    # Isolate imports, avoid stale caches and publish only complete builds.
    with tempfile.TemporaryDirectory(prefix='.golmok-', dir=out) as temp:
        root = Path(temp)
        game, export, target = root / 'Golmok', root / 'export', root / 'dist'
        shutil.copytree(GAME, game, ignore=shutil.ignore_patterns('.godot', '.git', 'web', 'build_web', '.env*', 'export_credentials.cfg'))
        export.mkdir()
        target.mkdir()
        run = [options.godot, '--headless', '--path', str(game)]
        if options.reuse_engine:
            for name in ASSETS:
                if name != 'index.pck':
                    shutil.copyfile(GAME / 'web' / name, export / name)
            subprocess.run(run + ['--import'], check=True)
            subprocess.run(run + ['--export-pack', 'Web', str(export / 'index.pck')], check=True)
            config = json.loads(CONFIG.search((GAME / 'web/index.html').read_text(encoding='utf8'))[1])
            config['fileSizes']['index.pck'] = (export / 'index.pck').stat().st_size
        else:
            subprocess.run(run + ['--export-release', 'Web', str(export / 'index.html')], check=True)
            config = json.loads(CONFIG.search((export / 'index.html').read_text(encoding='utf8'))[1])
        parts = [p for p in sorted((game / 'models').rglob('*.res')) if PARTS.search(p.as_posix())]
        preset = game / 'export_presets.cfg'
        text = preset.read_text(encoding='utf8')
        if len(parts) < 10 or 'exclude_filter=""' not in text:
            raise ValueError('Cannot split the character files')
        names = ','.join(p.relative_to(game).as_posix() for p in parts)
        preset.write_text(text.replace('exclude_filter=""', f'exclude_filter="{names}"', 1), encoding='utf8')
        (root / 'lean').mkdir()
        lean = root / 'lean' / 'index.pck'
        subprocess.run(run + ['--export-pack', 'Web', str(lean)], check=True)
        assemble(export, target, version, config, game, lean, parts)
        for src in sorted(target.rglob('*')):
            if src.is_file():
                site = target / 'Golmok-Web'
                dest = GAME / 'web' / src.relative_to(site) if site in src.parents else out / src.name
                dest.parent.mkdir(exist_ok=True, parents=True)
                # Moving files out of TemporaryDirectory on Windows preserves
                # its private ACL. Create the new file in its final directory.
                staging = dest.with_name(f'.{dest.name}.{uuid.uuid4().hex}.part')
                with staging.open('xb') as stream:
                    with src.open('rb') as data:
                        shutil.copyfileobj(data, stream)
                os.replace(staging, dest)
        print('Offline:', out / f'Golmok-{version}.html')
        print('Web:', GAME / 'web')


if __name__ == '__main__':
    main()
