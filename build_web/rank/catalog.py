"""Make the read-only leaderboard contract from the shipped game definitions."""
import json, re
from pathlib import Path

def catalog(game):
    source=(game/'arcade.gd').read_text(encoding='utf8')
    names=json.loads(source.split('const NAMES = ')[1].split('const GUIDE')[0].strip())
    modes=json.loads(re.sub(r'(\d+):',r'"\1":',source.split('const MODES = ')[1].splitlines()[0]))
    order=(game/'games/ranking.gd').read_text(encoding='utf8').split('const ORDER=')[1].split('static func')[0]
    units=[["점","px"],["점","초"],["점","단계"],["점","수박"],["-초","-회"],["점","연쇄"],
           ["점","한 획"],["회","완벽"],["칸","-초"],["-실점","-초"]]+json.loads(order)
    def key(i,m):
        if i==0:return 'runner/2'
        if i==4 and m in (2,5,8):return '4/'+str([2,5,8].index(m))
        return ('v3' if i<10 else 'arc1')+f'/{i}/{m}'
    result=[dict(name=name,units=units[i],modes=[dict(label=label,key=key(i,m))
            for m,label in enumerate(modes.get(str(i),['기본']))]) for i,name in enumerate(names)]
    assert len(result)==len(units)==40
    assert len({m['key'] for g in result for m in g['modes']})==54
    return result

if __name__=='__main__':
    here=Path(__file__).resolve().parent
    (here/'boards.json').write_text(json.dumps(catalog(here.parents[1]),ensure_ascii=False,indent=2)+'\n',encoding='utf8')
