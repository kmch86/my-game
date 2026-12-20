extends "extra.gd"
const DATA=preload("res://games/boards.gd").SUDOKU
var selected=-1
var grid=[]
var memos=[]
var pencil=false
func setup():
	board(4+2*level,312,116)
	grid=DATA[level][1].duplicate()
	memos.resize(grid.size())
	memos.fill(0)
	hint="각 행과 열, 굵은 구역 안에 한 번씩"
func points():return "%.1f초"%time
func result():return [clock_ms(),tie]
func num_rect(i):return Rect2(24+i*312./grid_n,450,312./grid_n-3,46)
func down(p):
	var i=cell(p)
	if i>=0:
		if not DATA[level][1][i]:selected=i
		return
	if Rect2(24,506,151,46).has_point(p):
		pencil=not pencil
		return
	if selected<0:return
	if Rect2(183,506,151,46).has_point(p):
		if grid[selected]:tie+=1
		grid[selected]=0
		memos[selected]=0
		return
	for j in grid_n:
		if not num_rect(j).has_point(p):continue
		if pencil:
			if not grid[selected]:memos[selected]^=1<<j
		elif grid[selected]!=j+1:
			if grid[selected]:tie+=1
			grid[selected]=j+1
			memos[selected]=0
			if grid==DATA[level][0]:
				finish("모든 숫자를 맞혔어요",time<=300)
				return
			if 0 not in grid:flash("숫자를 확인하세요",false)
			sound(480+j*60)
			if 0 in grid:face.react(face.CONTENT,.4)
func step(_dt):
	course="연습 모드" if time>300 else "남은 시간 %.0f초   ·   수정 %d회"%[300-time,tie]
	status="메모 중" if pencil else "빈칸 %d개"%grid.count(0)
	if time<until:status=feedback
func paint():
	for i in grid.size():
		tile(i,Palette.HIGHLIGHT if selected==i else TILE if DATA[level][1][i] else LIT,1)
		if grid[i]:mark(i,str(grid[i]),23,PAPER if DATA[level][1][i] else MINT)
		else:
			for j in grid_n:
				if memos[i]&(1<<j):
					var w=grid_n/2
					var p=at(i)+Vector2(((j%w+.5)/w-.5)*size,(j/w-.5)*size*.42)
					txt(str(j+1),p.x,p.y,12,SUN)
	for j in range(2,grid_n,2):box(24,115+j*size,312,3,FAINT)
	box(179,116,3,312,FAINT)
	for j in grid_n:keycap(num_rect(j),str(j+1))
	keycap(Rect2(24,506,151,46),"메모 "+("켜짐" if pencil else "꺼짐"),pencil)
	keycap(Rect2(183,506,151,46),"지우기")
