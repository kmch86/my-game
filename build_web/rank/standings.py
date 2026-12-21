"""Notebook-side ranking index. Only call with authenticated server-side identities."""
from pathlib import Path
import json
import secrets
import sqlite3

GAMES=json.loads(Path(__file__).with_name('boards.json').read_text(encoding='utf8'))
BOARDS={mode['key']:game['units'] for game in GAMES for mode in game['modes']}

def setup(db):
    db.executescript("""
    CREATE TABLE IF NOT EXISTS golmok_alias(
      club TEXT NOT NULL, member TEXT NOT NULL, alias INTEGER NOT NULL,
      PRIMARY KEY(club,member), UNIQUE(club,alias));
    CREATE TABLE IF NOT EXISTS golmok_best(
      club TEXT NOT NULL, board TEXT NOT NULL, alias INTEGER NOT NULL,
      x INTEGER NOT NULL, y INTEGER NOT NULL, z INTEGER NOT NULL,
      PRIMARY KEY(club,board,alias));
    CREATE INDEX IF NOT EXISTS golmok_order ON golmok_best(club,board,x,y,z,alias);
    """)

def scores(board,raw):
    units=BOARDS[board]
    if type(raw)!=list or len(raw)!=len(units):return None
    if any(type(n)!=int or n>2147483647 or n<(-8 if u=='득실' else 0)
           for n,u in zip(raw,units)):return None
    if units[0]=='결과' and (raw[0]!=1+(raw[1]>0)-(raw[1]<0) or raw[1]>8 or raw[2]>8):return None
    if units[0] in ('-초','-ms','-타','-회') and not raw[0]:return None
    return [n if u.startswith('-') else -n for u,n in zip(units,raw)]+[0]*(3-len(raw))

def identity(db,club,member):
    if not club or not member:raise ValueError('missing session identity')
    row=db.execute('SELECT alias FROM golmok_alias WHERE club=? AND member=?',(club,member)).fetchone()
    return row[0] if row else None

def record(db,club,member,save):
    """Run inside the caller's transaction after accepting a notebook save."""
    if type(save)!=dict or save.get('jm_format',1)!=1:return
    arcade=save.get('arcade')
    if type(arcade)!=dict or arcade.get('rules',3)!=3:return
    records=arcade.get('records')
    if type(records)!=dict or len(records)>200:return
    rows=[]
    for key,raw in records.items():
        if key not in BOARDS:continue
        values=scores(key,raw)
        if values:rows.append((key,*values))
    if not rows:return
    alias=identity(db,club,member)
    while alias is None:
        db.execute('INSERT OR IGNORE INTO golmok_alias VALUES(?,?,?)',
                   (club,member,1000+secrets.randbelow(99000)))
        alias=identity(db,club,member)
    db.executemany("""
      INSERT INTO golmok_best(club,alias,board,x,y,z) VALUES(?,?,?,?,?,?)
      ON CONFLICT(club,board,alias) DO UPDATE SET x=excluded.x,y=excluded.y,z=excluded.z
      WHERE (excluded.x,excluded.y,excluded.z)<(golmok_best.x,golmok_best.y,golmok_best.z)
    """,[(club,alias,*row) for row in rows])

def standings(db,club,member,board):
    if type(board)!=str or board not in BOARDS:raise ValueError('unknown board')
    alias=identity(db,club,member)
    result={'total':0,'rows':[],'me':None}
    query="""WITH ranking AS (
        SELECT alias,x,y,z,RANK() OVER (ORDER BY x,y,z) AS place,
               row_number() OVER (ORDER BY x,y,z,alias) AS position,
               count(*) OVER () AS total
        FROM golmok_best WHERE club=? AND board=?
      ) SELECT alias,x,y,z,place,position,total FROM ranking
        WHERE position<=20 OR alias=? ORDER BY position"""
    for who,x,y,z,place,pos,total in db.execute(query,(club,board,alias)):
        values=[n if u.startswith('-') else -n for u,n in zip(BOARDS[board],(x,y,z))]
        row=dict(alias=who,values=values,place=place)
        result['total']=total
        if pos<=20:result['rows'].append(row)
        if who==alias:result['me']=row
    return result

def remove(db,club,member):
    alias=identity(db,club,member)
    db.execute('DELETE FROM golmok_best WHERE club=? AND alias=?',(club,alias))
    db.execute('DELETE FROM golmok_alias WHERE club=? AND member=?',(club,member))
