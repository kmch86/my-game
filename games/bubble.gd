extends "game.gd"
const BASE=Vector2(180,537)
const DY=36.373067
# Same order as the row-major hex grid. Odd rows start half a cell later.
const ADJACENT=[
	[Vector2i(-1,-1),Vector2i(0,-1),Vector2i.LEFT,Vector2i.RIGHT,Vector2i(-1,1),Vector2i(0,1)],
	[Vector2i(0,-1),Vector2i(1,-1),Vector2i.LEFT,Vector2i.RIGHT,Vector2i(0,1),Vector2i(1,1)]]
var palette=[]
var last_count=-1
var last_missed=-1
var grid={}
var stage=1
var missed=0
var drop=0
var current=0
var next=0
var aiming=false
var flying=false
var ball=BASE
var velocity=Vector2.UP
var aim=BASE
const PUZZLES=[
	["00112233","0012233","00.22.33"],
	["00112233","0112233","11003322","11...22"],
	["00112233","0441223","44.11.44","00...33","11....22"],
	["00112233","0044422","330..411","033.411","11022033","..444.."],
	["00112233","1420341","44221100","11.0.22","23.44.31","33...11"],
	["00112233","4130421","22044011","04.1.30","33.22.44","11.3.00","00....22"],
	["00112233","1243014","33041102","0421032","22034110","13.4.31","44.00.22"]]
const THEMES=["같은 색 묶음","두 갈래","다섯 번째 색","중앙 다리","양쪽 기둥","깊은 틈","혼합 배치"]

func setup():
	hint="끌어서 조준   ·   발사대로 돌아오면 취소"
	fill()
func result():return [score,stage]
func detail():return "%d 스테이지 도달"%stage
func location(q):
	return Vector2(33+q.x*42+(q.y%2)*21,108+(q.y+drop)*DY)
func neighbors(q):
	var out=[]
	for d in ADJACENT[q.y%2]:
		var p=q+d
		if p.y>=0 and p.x>=0 and p.x<8-p.y%2:out.append(p)
	return out
func refresh_palette():
	palette.clear()
	var mask=0
	for q in grid:
		var color=grid[q]
		var bit=1<<color
		if mask&bit:continue
		mask|=bit
		palette.append(color)
func pick():
	return palette[rng.randi_range(0,palette.size()-1)]
func fill():
	grid.clear()
	missed=0
	drop=0
	var index=mini(stage-1,PUZZLES.size()-1)
	var rows=PUZZLES[index]
	var colors=4 if stage<3 else 5
	var mirror=stage>7 and stage%2==0
	for y in rows.size():
		var row=rows[y]
		for x in row.length():
			if row[x]==".":continue
			var c=int(row[x])
			if stage>7 and y<5 and rng.randf()<minf(.55,.1*(stage-7)):
				c=rng.randi_range(0,4)
			grid[Vector2i(row.length()-1-x if mirror else x,y)]=c
	course="%d단계   ·   %s   ·   %d색"%[stage,THEMES[index],colors]
	refresh_palette()
	current=pick()
	next=pick()
	if stage==1:
		current=2
		next=0
func down(p):
	if not flying:
		aiming=true
		aim=p
func drag(p,_delta):aim=p
func cancel():aiming=false
func direction(p):
	return Vector2.UP.rotated(clampf(Vector2.UP.angle_to(Vector2(p.x-180,minf(-1,p.y-537))),-1.28,1.28))
func up(p):
	if aiming and p.distance_to(BASE)>27 and p.y<537:
		flying=true
		velocity=direction(p)*540
		sound(420)
	aiming=false

func flood(seeds,color=-1):
	var found={}
	var queue=seeds.duplicate()
	while queue:
		var q=queue.pop_back()
		if found.has(q) or not grid.has(q):continue
		if color>=0 and grid[q]!=color:continue
		found[q]=true
		for d in ADJACENT[q.y%2]:
			var cell=q+d
			if grid.has(cell) and not found.has(cell):queue.append(cell)
	return found

func attach(contact):
	var cells=[]
	if contact==null:
		for x in 8:cells.append(Vector2i(x,0))
	else:cells=neighbors(contact)
	var chosen=null
	var dist=INF
	for q in cells:
		var d=location(q).distance_to(ball)
		if not grid.has(q) and d<dist:
			dist=d
			chosen=q
	if chosen==null:
		finish("부착할 자리가 없어요")
		return
	grid[chosen]=current
	var group=flood([chosen],current)
	if group.size()>=3:
		missed=0
		face.react(face.DELIGHT if group.size()>=5 else face.CONTENT,.75)
		sound(880)
		for q in group:
			pop(location(q),ui.COLORS[current],4)
			grid.erase(q)
			score+=10
		var top=[]
		for x in 8:top.append(Vector2i(x,0))
		var connected=flood(top)
		for q in grid.keys():
			if not connected.has(q):
				pop(location(q),ui.COLORS[grid[q]],5)
				grid.erase(q)
				score+=20
	else:
		missed+=1
		if missed>=5:
			drop+=1
			missed=0
			face.react(face.UNEASY,1.,3)
		elif missed==3:face.react(face.WORRIED)
	ball=BASE
	flying=false
	if grid.is_empty():
		score+=100
		face.react(face.LAUGH,1.,3)
		stage+=1
		fill()
		return
	for q in grid:
		if location(q).y+21>=484:
			finish("구슬이 경계선에 닿았어요")
			return
	refresh_palette()
	current=next if next in palette else pick()
	next=pick()

func reflect(p):
	if p.x<33:p.x=66-p.x
	elif p.x>327:p.x=654-p.x
	return p
# Radius 42 spans at most three rows and three columns on each row.
# The guide excludes exact tangencies. For exact equal shot distances,
# preserve the original last-insertion tie break without a second index.
func contact_at(p:Vector2,guide=false):
	var row=roundi((p.y-108.)/DY)-drop
	var dist=42.
	var closest=null
	var tied=false
	for y in range(maxi(0,row-1),row+2):
		var col=roundi((p.x-33.-(y%2)*21.)/42.)
		for x in range(maxi(0,col-1),mini(8-y%2,col+2)):
			var q=Vector2i(x,y)
			if not grid.has(q):continue
			var d=p.distance_to(location(q))
			if guide:
				if d<42.:return q
			elif d<=dist:
				tied=closest!=null and d==dist
				closest=q
				dist=d
	if tied:
		for q in grid:
			if p.distance_to(location(q))==dist:closest=q
	return closest

func step(dt):
	if grid.size()!=last_count or missed!=last_missed:
		last_count=grid.size()
		last_missed=missed
		status="%d개 남음   ·   하강까지 %d발"%[last_count,5-missed]
	if not flying:return
	ball+=velocity*dt
	if ball.x<33 or ball.x>327:
		velocity.x=-velocity.x
		ball=reflect(ball)
	var closest=contact_at(ball)
	if closest!=null or ball.y<=108+drop*DY:attach(closest)
func bubble(p,c,r=20):
	disk(p,r,ui.COLORS[c])
	txt(["●","■","▲","◆","＋"][c],p.x,p.y,13,ui.BG)
func paint():
	Alley.toy_shop(ui,false)
	box(12,84,336,3+drop*DY,ui.SOFT)
	for x in [10,348]:box(x,84,2,400,ui.SOFT)
	box(12,484,336,2,ui.RED)
	for q in grid:bubble(location(q),grid[q])
	var heading=direction(aim) if aiming and aim.y<537 else velocity.normalized() if flying else Vector2.UP
	Alley.cannon(ui,BASE,heading)
	if aiming and aim.y<537 and aim.distance_to(BASE)>27:
		var p=BASE
		var v=direction(aim)*11
		var bounced=false
		for i in 55:
			p+=v
			if p.x<33 or p.x>327:
				if bounced:break
				p=reflect(p)
				v.x=-v.x
				bounced=true
			if p.y<=108+drop*DY or contact_at(p,true)!=null:break
			disk(p,2,Color.WHITE)
	if not flying:ui.draw_arc(BASE,21,0,TAU,40,ui.MUTED,2)
	bubble(ball,current)
	txt("다음",277,537,12,ui.MUTED)
	bubble(Vector2(319,537),next,15)
