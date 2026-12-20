extends "extra.gd"
const PICS=preload("res://games/boards.gd").IMAGES
var values=[]
var rows=[]
var cols=[]
var crossed=false
var practice=false
var seen={}
var ink=-1
var prev
var filled=0
var required=0
var wrong=0
func setup():
	board(5+5*level,278,187,67)
	values.resize(grid_n*grid_n)
	values.fill(0)
	required=PICS[level].count("1")
	for i in grid_n:
		rows.append(clue(grid_n*i,1))
		cols.append(clue(i,grid_n))
	hint="숫자 사이를 한 칸 이상 띄워 칠하세요"
	course="힌트를 쓰면 연습 모드로 전환돼요"
func clue(i,d):
	var groups=[]
	var run=0
	for j in grid_n:
		if PICS[level][i+j*d]=="1":run+=1
		elif run:
			groups.append(run)
			run=0
	if run:groups.append(run)
	return groups if groups else [0]
func points():return "%.1f초"%time
func result():return [clock_ms(),tie]
func put(i,v):
	if i<0 or seen.has(i) or v<0:return
	seen[i]=true
	var old=values[i]
	if old==v:return
	if old:tie+=1
	values[i]=v
	var change=int(v==1)-int(old==1)
	filled+=change
	if change>0 and filled%5==0:face.react(face.CONTENT,.4)
	if PICS[level][i]=="0":wrong+=change
	if filled==required and wrong==0:
		ui.account.data.gallery|=2<<level
		ink=-1
		finish("그림 완성!",not practice)
func down(p):
	seen.clear()
	ink=-1
	if p.y>=493 and p.y<=548:
		if p.x<235:crossed=p.x>=123
		else:
			practice=true
			course="연습 모드   ·   기록 제외"
			for j in values.size():
				if (values[j]==1)!=(PICS[level][j]=="1"):
					pop(at(j),SUN)
					put(j,1 if PICS[level][j]=="1" else 2)
					break
		return
	var i=cell(p)
	if i<0:return
	prev=p
	ink=2 if crossed else 1
	if values[i]==ink:ink=0
	put(i,ink)
func drag(p,_d):
	if ink<0:return
	var count=maxi(1,ceili(p.distance_to(prev)/size*3))
	for j in count:
		put(cell(prev.lerp(p,(j+1.)/count)),ink)
		if ink<0:return
	prev=p
func cancel():ink=-1
func up(_p):cancel()
func step(_dt):status="지우기 %d회"%tie
func paint():
	label(["하트","로켓","고양이"][level],180,111,17,SUN)
	for i in grid_n:
		for j in rows[i].size():txt(str(rows[i][-1-j]),55-j*17,at(i*grid_n).y,12)
		for j in cols[i].size():txt(str(cols[i][-1-j]),at(i).x,175-j*16,12)
	for i in values.size():
		tile(i,MINT if values[i]==1 else TILE,1)
		if values[i]==2:mark(i,"×",14,FAINT)
	for j in range(5,grid_n,5):
		box(67+j*size-1,187,2,278,FAINT)
		box(67,186+j*size,278,2,FAINT)
	for j in 3:keycap(Rect2(14+112*j,493,108,55),["채우기","제외 ×","힌트"][j],j==int(crossed))
