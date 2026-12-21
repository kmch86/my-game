import json,sys,tempfile,subprocess,os
from pathlib import Path
root=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(root/'build_web'/'rank'))
import standings as s

with tempfile.TemporaryDirectory() as folder:
    env=os.environ.copy()
    env.update(APPDATA=folder,LOCALAPPDATA=folder,HOME=folder,XDG_DATA_HOME=folder)
    run=subprocess.run([sys.argv[1],'--headless','--path',str(root),'--script',str(Path(__file__).with_name('rank_rules.gd'))],
                       env=env,capture_output=True,encoding='utf8',errors='replace',timeout=90)
    if run.returncode or 'RANK_RULES ' not in run.stdout:
        raise RuntimeError(run.stderr[-1000:])
    cases=json.loads(run.stdout.split('RANK_RULES ')[1].splitlines()[0])
    assert {v[0] for v in cases}==set(s.BOARDS)
    for key,base,other,better in cases:
        assert (s.scores(key,other)<s.scores(key,base))==better,(key,base,other)
    print('PASS',len(cases),'comparisons against Godot across',len(s.BOARDS),'boards')
    file=Path(folder)/'server.db'
    db=s.sqlite3.connect(file)
    s.setup(db)
    def add(member,records,club='west'):
        with db:s.record(db,club,member,{'arcade':{'records':records,'rules':3}})
    def get(member,board='runner/2',club='west'):
        return s.standings(db,club,member,board)
    for k in s.BOARDS:
        v=[2,2,2] if k=='arc1/35/0' else [15,25]
        add('player-1',{k:v})
        assert get('player-1',k)['me']['values']==v
    add('player-1',{'runner/2':[20,50]})
    add('player-1',{'runner/2':[19,70]})
    add('player-2',{'runner/2':[20,50]})
    add('player-3',{'runner/2':[20,33]})
    add('player-1',{'runner/2':[999,90]},'east')
    assert get('player-1',club='east')['total']==1
    assert [r['place'] for r in get('player-1')['rows']]==[1,1,3]
    for i in range(22):add('extra-'+str(i),{'runner/2':[15,i]})
    add('invalid',{'runner/2':[True,1],'arc1/35/0':[2,-1,3],'a/0':[999999,1]})
    assert get('invalid')['me'] is None
    assert get('invalid','arc1/35/0')['me'] is None
    db.close()
    db=s.sqlite3.connect(file)
    view=get('extra-0')
    assert view['total']==25 and len(view['rows'])==20 and view['me']['place']==25
    assert all(set(r)=={'place','values','alias'} for r in view['rows'])
    assert 'player-' not in json.dumps(view)
    with db:s.remove(db,'west','extra-0')
    assert get('extra-0')['total']==24 and get('extra-0')['me'] is None
    db.close()
    print('PASS old data, duplicate, stale save, ties, 25th, removal, restart, club boundaries, anonymous output')
