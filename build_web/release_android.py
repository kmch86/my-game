"""Validate locally by default. --publish creates a GitHub release, then updates Vercel via main."""
import argparse, base64, hashlib, json, os, re, subprocess, sys, urllib.request, urllib.error
from pathlib import Path

REPO = 'kmch86/my-game'
API = f'https://api.github.com/repos/{REPO}'
CERT = '8a631f3f055f7498dfb4ffd75f8c3e8f0cb99bd858099eaa2accc37072883717'
ROOT = Path(__file__).resolve().parents[1]


def require(ok, msg):
    if not ok:
        raise SystemExit(msg)


def api(path, method='GET', payload=None):
    url = path if path.startswith('https://uploads.github.com/') else API + path
    headers = {'Authorization': 'Bearer ' + os.environ['GH_TOKEN'], 'Accept': 'application/vnd.github+json'}
    if isinstance(payload, dict):
        headers['Content-Type'] = 'application/json'
        payload = json.dumps(payload).encode()
    elif payload is not None:
        headers['Content-Type'] = 'application/vnd.android.package-archive'
        headers['Content-Length'] = str(os.fstat(payload.fileno()).st_size)
    request = urllib.request.Request(url, data=payload, method=method, headers=headers)
    try:
        with urllib.request.urlopen(request, timeout=240) as reply:
            return json.load(reply)
    except urllib.error.HTTPError as err:
        if err.code == 404 and method == 'GET':
            return None
        raise


def inspect(args):
    apk = args.apk.resolve(strict=True)
    def run(name, *flags):
        return subprocess.check_output([args.tools / name, *flags, apk]).decode('utf8', 'replace')
    certs = run('apksigner.bat' if os.name == 'nt' else 'apksigner','verify','--print-certs')
    require(re.findall(r'certificate SHA-256 digest: (\w+)', certs) == [CERT], 'Unexpected APK signer')
    info = run('aapt.exe' if os.name == 'nt' else 'aapt','dump','badging')
    match = re.search(r"package: name='com\.nomad\.golmokarcade' versionCode='([0-9]+)' versionName='([0-9]+\.[0-9]+\.[0-9]+)'", info)
    require(match and 'android.permission.INTERNET' in info and 'application-debuggable' not in info, 'Invalid package')
    code, version = match.groups()
    config = (ROOT / 'project.godot').read_text('utf8').splitlines()
    require(f'config/version="{version}"' in config and f'config/android_code={code}' in config, 'Project version mismatch')
    require(apk.name == f'Golmok-{version}.apk' and len(version) <= 14, 'Invalid filename')
    require(1 <= len(args.note) <= 3 and all(0 < len(n) <= 22 and n.isprintable() for n in args.note), 'Use 1-3 short notes (22 characters each)')
    return dict(version=version, versionCode=int(code), forceUpdate=args.force, notes=args.note,
                downloadUrl=f'https://github.com/{REPO}/releases/download/v{version}/{apk.name}',
                sha256=hashlib.sha256(apk.read_bytes()).hexdigest())


def publish(apk, manifest):
    tag = 'v' + manifest['version']
    endpoint = '/contents/web/android.json'
    repo = api('')
    require(repo and not repo['private'] and repo['default_branch']=='main' and repo['permissions']['push'], 'Check repository access')
    current = api(endpoint + '?ref=main')
    payload = {'branch':'main','message':'Publish Android update '+tag}
    if current:
        previous = json.loads(base64.b64decode(current['content']))
        require(previous['versionCode'] < manifest['versionCode'], 'Refusing duplicate or older version')
        payload['sha'] = current['sha']
    release = api('/releases/tags/'+tag)
    if not release:
        release = api('/releases', 'POST', dict(tag_name=tag, target_commitish='main', name='Golmok '+tag,
                      body='\n'.join(manifest['notes']), draft=True))
        with apk.open('rb') as source:
            api(f"https://uploads.github.com/repos/{REPO}/releases/{release['id']}/assets?name={apk.name}", 'POST', source)
        api('/releases/'+str(release['id']), 'PATCH', {'draft':False})
    # Verify the anonymous download, including the bytes, before announcing it.
    digest = hashlib.sha256()
    with urllib.request.urlopen(manifest['downloadUrl'], timeout=120) as response:
        for chunk in iter(lambda: response.read(1024*1024), b''):
            digest.update(chunk)
    require(digest.hexdigest() == manifest['sha256'], 'Release content mismatch')
    raw = (json.dumps(manifest, ensure_ascii=False, indent=2)+'\n').encode()
    payload['content'] = base64.b64encode(raw).decode()
    result = api(endpoint,'PUT',payload)
    print(result['commit']['html_url'])
    print('Pull main before rebuilding web. Verify https://my-game-ruby-two.vercel.app/android.json')


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('apk',type=Path)
    parser.add_argument('--tools',required=True,type=Path)
    parser.add_argument('--note',action='append',required=True)
    parser.add_argument('--force',action='store_true')
    parser.add_argument('--publish',action='store_true')
    args = parser.parse_args()
    manifest = inspect(args)
    print(json.dumps(manifest,ensure_ascii=False,indent=2))
    if args.publish:
        require(os.environ.get('GH_TOKEN'), 'GH_TOKEN required for publishing')
        publish(args.apk,manifest)
