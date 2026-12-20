extends "game.gd"
const BOARD=Rect2i(0,0,16,20)
const CAPACITY=16*20
const STEPS=[Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
var segments:Array[Vector2i]=[]
var occupied=PackedByteArray()
var first:=0
var length:=0

# The game reads the circular buffer directly. Materialize a head-first
# array only for callers that request or edit a complete board position.
var ordered=[Vector2i(8,10),Vector2i(7,10),Vector2i(6,10)]
var body:
	get:
		if ordered==null:
			ordered=[]
			for i in length:ordered.append(segment(i))
		return ordered
	set(value):ordered=value

func segment(i:int)->Vector2i:return segments[(first+i)%CAPACITY]
func index(p:Vector2i)->int:return p.y*BOARD.size.x+p.x

func sync_body():
	if ordered==null:return
	first=0
	length=ordered.size()
	segments.resize(CAPACITY)
	occupied.resize(CAPACITY)
	occupied.fill(0)
	for i in length:
		segments[i]=ordered[i]
		occupied[index(ordered[i])]=1
	ordered=null

var direction:=Vector2i.RIGHT
var queue=[]
var elapsed=0.0
var period=.25
var food
var origin=Vector2.ZERO
var reach=0
var zone=0
const ROUTES=["중앙 익히기","넓은 왕복","벽 가까이","모서리 돌기","혼합 경로"]
func setup():
	hint="밀기 또는 방향키   ·   두 방향까지 예약"
	place()
func result():return [length,reach]
func detail():return "%d점   ·   먹이 %d개"%[score,length-3]
func reachable(allow_tail=false):
	sync_body()
	var seen=occupied.duplicate()
	if allow_tail:seen[index(segment(length-1))]=0
	var cells=[]
	var pending=[segments[first]]
	while pending:
		var p=pending.pop_back()
		for d in STEPS:
			var q=p+d
			if not BOARD.has_point(q):continue
			var cell=index(q)
			if seen[cell]:continue
			seen[cell]=1
			pending.append(q)
			cells.append(q)
	return cells
func place():
	sync_body()
	var eaten=length-3
	status="길이 %d   ·   "%length+("최고 속도" if period<=.1 else "가속까지 %d개"%(5-eaten%5))
	zone=mini(4,int(eaten/5))
	course="%d단계   ·   %s"%[zone+1,ROUTES[zone]]
	hint="위나 아래로 밀어 벽을 피하세요" if eaten==0 else "밀기 또는 방향키   ·   두 방향까지 예약"
	if length==CAPACITY:
		score+=500
		finish("보드 완성!")
		return
	if eaten==0:
		food=Vector2i(11,10)
		return
	var free=reachable()
	# When the only way out is the moving tail, prefer the region it opens.
	if free.is_empty():
		free=reachable(true)
		free.erase(segment(length-1))
	if free.is_empty():
		for y in 20:
			for x in 16:
				if not occupied[index(Vector2i(x,y))]:free.append(Vector2i(x,y))
	var choices=[]
	var open=[]
	var route=zone if zone<4 else [1,2,3,2,3][eaten%5]
	for p in free:
		# Leave an exit after eating, even if the tail does not move.
		var exits=0
		for d in STEPS:
			var q=p+d
			if BOARD.has_point(q) and not occupied[index(q)]:
				exits+=1
				if exits==2:break
		if exits<2:continue
		open.append(p)
		var dx=mini(p.x,15-p.x)
		var dy=mini(p.y,19-p.y)
		var dist=abs(p.x-segments[first].x)+abs(p.y-segments[first].y)
		if dist<4:continue
		match route:
			0:
				if min(dx,dy)>=4 and dist<=7:choices.append(p)
			1:
				if min(dx,dy)>=2 and dist>=9:choices.append(p)
			2:
				if min(dx,dy)==1 and max(dx,dy)>=3:choices.append(p)
			3:
				if max(dx,dy)<=2 and (zone==4 or min(dx,dy)>0):choices.append(p)
	if choices.is_empty():choices=open if open else free
	food=choices[rng.randi_range(0,choices.size()-1)]
func enqueue(d):
	var prev=queue.back() if queue else direction
	if d!=prev and d!= -prev and queue.size()<2:queue.append(d)
func key(k):
	match k:
		KEY_LEFT,KEY_A:enqueue(Vector2i.LEFT)
		KEY_RIGHT,KEY_D:enqueue(Vector2i.RIGHT)
		KEY_UP,KEY_W:enqueue(Vector2i.UP)
		KEY_DOWN,KEY_S:enqueue(Vector2i.DOWN)
func down(p):origin=p
func drag(p,_d):
	if p.distance_to(origin)>=15:
		enqueue(dir(p-origin))
		origin=p
func up(p):drag(p,Vector2.ZERO)
func advance():
	if ordered!=null:sync_body()
	if queue:direction=queue.pop_front()
	var head:=segments[first]+direction
	if not BOARD.has_point(head):
		finish("벽에 닿았어요")
		return
	var eat=head==food
	var tail:=segment(length-1)
	var cell:=index(head)
	if occupied[cell] and (eat or head!=tail):
		finish("몸에 닿았어요")
		return
	if eat:length+=1
	else:occupied[index(tail)]=0
	first=(first+CAPACITY-1)%CAPACITY
	segments[first]=head
	occupied[cell]=1
	if not eat and not queue and not BOARD.has_point(head+direction*2):
		face.react(face.WORRIED,.36,2)
	if eat:
		reach=clock_ms()
		face.react(face.DELIGHT if (length-3)%5==0 else face.HAPPY,.64)
		score+=10
		period=maxf(.10,.25-.015*floor((length-3)/5.0))
		sound(900)
		pop(Vector2(head)*20+Vector2(30,140),ui.GOLD)
		place()
func step(dt):
	elapsed+=dt
	if elapsed>=period:
		elapsed-=period
		advance()
func paint():
	box(18,128,324,404,ui.MUTED)
	box(20,130,320,400,ui.PANEL)
	for i in 15:box(39.5+20*i,130,1,400,ui.SOFT)
	for i in 19:box(20,149.5+20*i,320,1,ui.SOFT)
	for i in length:
		var p=Vector2(segment(i))*20+Vector2(30,140)
		box(p.x-9,p.y-9,18,18,ui.GREEN if i>0 else Color.WHITE)
		if i==0:disk(p+Vector2(direction)*4,3,ui.BG)
	disk(Vector2(food)*20+Vector2(30,140),8,ui.GOLD)
	txt("%.3f초 / 칸"%period,180,554,13,ui.MUTED)
