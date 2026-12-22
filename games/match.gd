extends "game.gd"
const START=Vector2(19,168)
const CELL=46
var board=[]
var chain=0
var longest=0
var phase="idle"
var remaining=60.0
var delay=0.0
var source=-1
var other=-1
var origin=Vector2.ZERO
var hits={}
const AXES=[1,7]
var offsets=[]
var idle_time=0.0
var suggestion=[]
var stage=0
var ice={}
var colors=4
const ICE_CELLS=[[16,32,12,36],[10,22,26,38,8,40]]
func setup():
	hint="인접한 두 조각을 밀거나 차례로 누르세요"
	colors=4+level
	generate()
	update_course()
func update_course():
	course="%d단계   ·   %d종   ·   "%[stage+1,colors]+("얼음 %d칸"%ice.size() if stage>=2 else "기본 연결" if stage==0 else "새 모양 추가")
	if stage>=2:
		hint="하늘색 칸은 옮길 수 없어요. 줄을 맞춰 녹이세요" if ice else "얼음 제거 완료   ·   연쇄를 이어 가세요"
func progress():
	var goal=mini(3,int((60.0-remaining)/15))
	if goal<=stage:return
	stage=goal
	source=-1
	idle_time=0
	colors=5+level
	if stage>=2:
		for i in 2*stage-2+2*level:ice[ICE_CELLS[stage-2][i]]=true
		suggestion=possible()
		if not suggestion:
			phase="shuffle"
			delay=.65
	update_course()
	sound(820)
func result():return [score,longest]
func detail():return "최대 %d연쇄"%longest
func generate():
	while true:
		board.clear()
		for i in 49:
			var c=rng.randi_range(0,colors-1)
			while (i%7>=2 and board[i-1]==c and board[i-2]==c) or (i>=14 and board[i-7]==c and board[i-14]==c):
				c=rng.randi_range(0,colors-1)
			board.append(c)
		suggestion=possible()
		if suggestion:break
func swap(a,b):
	var item=board[a]
	board[a]=board[b]
	board[b]=item
func lines():
	var found={}
	for i in 49:
		for d in AXES:
			if (d==1 and i%7>4) or i+2*d>=49:continue
			if board[i]==board[i+d] and board[i]==board[i+2*d]:
				found[i]=true
				found[i+d]=true
				found[i+2*d]=true
	return found

# The board has settled before a hint is requested. A new run must
# contain one of the two swapped cells, even next to an ice tile.
func forms_run(i:int)->bool:
	var c=board[i]
	var x=i%7
	return (x>=2 and board[i-2]==c and board[i-1]==c) \
		or (x>=1 and x<6 and board[i-1]==c and board[i+1]==c) \
		or (x<=4 and board[i+1]==c and board[i+2]==c) \
		or (i>=14 and board[i-14]==c and board[i-7]==c) \
		or (i>=7 and i<42 and board[i-7]==c and board[i+7]==c) \
		or (i<35 and board[i+7]==c and board[i+14]==c)

func possible():
	for i in 49:
		if ice.has(i):continue
		for d in AXES:
			if ice.has(i+d):continue
			if (d==1 and i%7==6) or i+d>=49 or board[i]==board[i+d]:continue
			swap(i,i+d)
			var ok=forms_run(i) or forms_run(i+d)
			swap(i,i+d)
			if ok:return [i,i+d]
	return []
func cell(p):
	if not Rect2(START,Vector2.ONE*CELL*7).has_point(p):return -1
	return floori((p.x-START.x)/CELL)+7*floori((p.y-START.y)/CELL)
func center(i):
	return START+Vector2(i%7+.5,floor(i/7.0)+.5)*CELL
func attempt(i):
	if ice.has(i) or ice.has(source):return
	if i<0 or source<0 or center(i).distance_to(center(source))>CELL or i==source:return
	other=i
	phase="swap"
	delay=.115
	chain=0
	idle_time=0
func down(p):
	if phase!="idle":return
	origin=p
	var i=cell(p)
	attempt(i)
	if phase=="idle":source=-1 if ice.has(i) else i
func drag(p,_d):
	if phase!="idle" or source<0:return
	var delta=p-origin
	if delta.length()>=14 and minf(absf(delta.x),absf(delta.y))<maxf(absf(delta.x),absf(delta.y))*.75:
		var d=dir(delta)
		attempt(cell(center(source)+Vector2(d)*CELL))
func up(p):drag(p,Vector2.ZERO)
func cancel():
	if phase=="idle":source=-1
func clear_lines():
	chain+=1
	if chain>=4:face.react(face.LAUGH,1.,4)
	elif chain>=2:face.react(face.DELIGHT,.82,2)
	else:face.react(face.CONTENT,.48)
	longest=maxi(longest,chain)
	score+=10*hits.size()*mini(chain,5)
	phase="clear"
	delay=.19
	sound(450+chain*95)
	for i in hits:
		ice.erase(i)
		pop(center(i),ui.COLORS[board[i]],4)
	update_course()
func refill():
	offsets.resize(49)
	offsets.fill(0)
	# Compact in place, bottom up. Skip frozen destinations, then fill
	# the remaining holes in the same order as the original random draws.
	for x in 7:
		var dst=x+42
		var missing=0
		for i in range(dst,x-1,-7):
			if ice.has(i):continue
			if hits.has(i):
				missing+=1
				continue
			while ice.has(dst):dst-=7
			board[dst]=board[i]
			offsets[dst]=(dst-i)/7
			dst-=7
		while dst>=x:
			if not ice.has(dst):
				board[dst]=rng.randi_range(0,colors-1)
				offsets[dst]=missing
			dst-=7
	hits.clear()
	phase="fall"
	delay=.19
func step(dt):
	if phase!="shuffle":remaining=maxf(0,remaining-dt)
	if remaining<=6.:face.rest=face.WORRIED
	status="%.1f초   ·   최대 %d연쇄"%[remaining,longest]
	if phase=="idle":
		idle_time+=dt
		if remaining<=0:finish("시간 종료")
		else:progress()
		return
	delay-=dt
	if delay>0:return
	match phase:
		"swap":
			swap(source,other)
			hits=lines()
			if hits:clear_lines()
			else:
				phase="back"
				face.react(face.ANNOYED,.52,2)
				delay=.115
				sound(190)
		"back":
			swap(source,other)
			source=-1
			phase="idle"
		"clear":refill()
		"fall":
			hits=lines()
			if hits:clear_lines()
			else:
				source=-1
				phase="idle"
				suggestion=possible()
				if not suggestion and remaining>0:
					phase="shuffle"
					delay=.65
		"shuffle":
			generate()
			phase="idle"
func paint():
	Alley.toy_shop(ui,true)
	box(19,126,322,5,ui.SOFT)
	box(19,126,322*remaining/60,5,ui.ACCENT)
	for i in 49:
		var p=center(i)
		box(p.x-22,p.y-22,44,44,ui.SOFT if (i==source and phase=="idle") or (idle_time>6 and i in suggestion) else ui.PANEL)
		if ice.has(i):
			box(p.x-22,p.y-22,44,44,Color("9ce7ff"))
			box(p.x-19,p.y-19,38,38,Color("295476"))
			line(p+Vector2(-20,-10),p+Vector2(-10,-20),Color.WHITE,2)
			line(p+Vector2(20,10),p+Vector2(10,20),Color.WHITE,2)
	for i in 49:
		var p=center(i)
		var r=15
		if phase in ["swap","back"] and (i==source or i==other):
			p=p.lerp(center(source if i==other else other),1-delay/.115)
		if phase=="clear" and i in hits:r*=delay/.19
		if phase=="fall":p.y-=offsets[i]*CELL*pow(delay/.19,2)
		if p.y>=START.y:ui.symbol(p,board[i],r)
	if phase!="shuffle" and chain<=0:
		var tex=Alley.SHELF
		ui.draw_texture_rect_region(tex,Rect2(92,514,176,58),Rect2(Vector2(0,tex.get_height()*.67),Vector2(tex.get_width(),tex.get_height()*.33)))
	if phase=="shuffle":txt("다시 섞는 중",180,532,16,ui.GOLD)
	elif chain>0:txt("%d연쇄    ×%d"%[chain,mini(chain,5)],180,532,16,ui.GOLD)
