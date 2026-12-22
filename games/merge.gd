extends "game.gd"
const RAD=[13,17,22,28,35,43,53,65]
const FRUIT=["체리","딸기","귤","사과","배","복숭아","멜론","수박"]
const PALETTE=[Color("ed5880"),Color("ff8697"),Color("ffa64d"),Color("ff5848"),Color("f5d671"),Color("ffbbad"),Color("bbdd64"),Color("4fc08f")]
const LINE=196
const BOTTOM=556
var fruits=[]
var preview=0
var next=0
var x=180.0
var pending=null
var cooldown=0.0
var warning=0.0
var melons=0
var choosing=false
var acc=0.0
var drops=0
var sequence=[]
var phase=0
const INTRO=[
	[0,0,1,1,2,2,0,0,2,2,1,1],
	[1,0,1,0,2,2,1,2,1,0,2,0],
	[0,2,1,0,1,2,1,0,2,1,2,0]]
class Ball:
	var p:Vector2
	var previous:Vector2
	var v:=Vector2.ZERO
	var kind:int
	var radius:int
	var touched=false
	var rest=0.0
	func _init(at,k):
		p=at
		previous=at
		kind=k
		radius=RAD[k]

func setup():
	for group in INTRO:sequence.append_array(group)
	load_preview()
func load_preview():
	phase=mini(3,int(drops/12))
	while sequence.size()<4:sequence.append(rng.randi_range(0,2))
	preview=sequence[0]
	next=sequence[1]
	course="%d단계   ·   "%(phase+1)+["짝 맞추기","사이 채우기","자리 나누기","무작위 낙하"][phase]
	hint=["같은 숫자를 포개세요   ·   8번은 수박","한 칸 건너 올 과일의 자리를 남겨 두세요","세 종류의 과일을 나누어 쌓아 보세요","다음 과일을 보고 작은 틈을 활용하세요"][phase]
func result():return [score,melons]
func detail():return "수박 %d개 생성"%melons
func down(p):
	if pending==null and cooldown<=0:
		choosing=true
		drag(p,Vector2.ZERO)
func drag(p,_d):
	if choosing:x=clampf(p.x,20+RAD[preview],340-RAD[preview])
func cancel():choosing=false
func up(p):
	if not choosing:return
	drag(p,Vector2.ZERO)
	choosing=false
	pending=Ball.new(Vector2(x,139),preview)
	fruits.append(pending)
	drops+=1
	sequence.pop_front()
	load_preview()
	x=clampf(x,20+RAD[preview],340-RAD[preview])
	sound(330)

func contact(a):
	a.touched=true
	if pending==a:
		pending=null
		cooldown=.4

func combine(a,b):
	contact(a)
	contact(b)
	var center=(a.p+b.p)*.5
	var k=a.kind+1
	fruits.erase(a)
	fruits.erase(b)
	if k<8:
		var fresh=Ball.new(center,k)
		fresh.v=(a.v+b.v)*.25
		fruits.append(fresh)
		if k==7:melons+=1
	score+=1<<k
	if k>=7:face.react(face.LAUGH,1.2,3)
	elif k>=5:face.react(face.DELIGHT,.85,2)
	else:face.react(face.CONTENT,.6)
	pop(center,PALETTE[k-1])
	sound(420+70*k)

func solve():
	# Insertion order breaks simultaneous contact ties.
	for i in fruits.size():
		var a:Ball=fruits[i]
		var r:=a.radius
		var mass:=r*r
		if a.p.y>BOTTOM-r:
			a.p.y=BOTTOM-r
			a.v.y=-maxf(0,a.v.y)*.12
			a.v.x*=.94
			contact(a)
		if a.p.x<20+r or a.p.x>340-r:
			a.p.x=clampf(a.p.x,20+r,340-r)
			a.v.x*=-.22
			contact(a)
		for j in range(i+1,fruits.size()):
			var b:Ball=fruits[j]
			var reach:=r+b.radius
			if absf(a.p.y-b.p.y)>reach:continue
			var gap:=a.p-b.p
			var dist_sq:=gap.length_squared()
			if dist_sq>reach*reach:continue
			if a.kind==b.kind:
				combine(a,b)
				return true
			contact(a)
			contact(b)
			var length:=sqrt(dist_sq)
			var n=gap/length if length>.001 else Vector2.UP
			var other_mass:=b.radius*b.radius
			var weight:=float(other_mass)/(mass+other_mass)
			var fix=n*(reach-length)
			a.p+=fix*weight
			b.p-=fix*(1-weight)
			var relative=a.v-b.v
			var impulse=-1.1*minf(0,relative.dot(n))*n-.065*relative.slide(n)
			a.v+=impulse*weight
			b.v-=impulse*(1-weight)
	return false

func step(dt):
	acc+=dt
	if acc<1.0/90:return
	dt=acc
	acc=0
	cooldown-=dt
	for a in fruits:
		a.previous=a.p
		a.v.y+=870*dt
		a.v*=.998
		a.p+=a.v*dt
	for iteration in 5:
		while solve():pass
	var over=false
	for a in fruits:
		# A heavy stack may have residual impulses even when stationary.
		a.p.y=minf(a.p.y,BOTTOM-a.radius)
		a.p.x=clampf(a.p.x,20+a.radius,340-a.radius)
		var motion=(a.p-a.previous)/dt
		var speed_sq=motion.length_squared()
		if a.touched and speed_sq<625:a.v*=.6
		a.rest=a.rest+dt if a.touched and speed_sq<1600 else 0.0
		if a.rest>.12 and a.p.y-a.radius<LINE:over=true
	warning=warning+dt if over else 0.0
	if warning>=.30 and warning-dt<.30:face.react(face.UNEASY,.55,3)
	if warning>=1.25 and warning-dt<1.25:face.react(face.AFRAID,.68,4)
	if warning>=2:finish("경계선을 2초 넘었어요")
	status="%d개 낙하   ·   다음 %s"%[drops,FRUIT[next]]
func fruit(p,k,radius=0):
	var r=radius if radius else RAD[k]
	disk(p,r,Color(PALETTE[k],.3))
	Props.fruit(ui,k,p,r)
	var n=mini(22,r)
	var label=p+Vector2.DOWN*r*.14
	disk(label,n*.60,Color("221418de"))
	txt(k+1,label.x,label.y,n,Color.WHITE)
func paint():
	var count=[3,2,1,1][phase]
	txt("다음",324-count*34,103,12,ui.MUTED)
	for i in count:
		var p=Vector2(333-(count-1-i)*34,103)
		fruit(p,sequence[i+1],13)
	box(16,171,4,389,ui.MUTED)
	box(340,171,4,389,ui.MUTED)
	box(16,BOTTOM,328,4,ui.MUTED)
	for i in 20:box(20+16*i,LINE,10,2,ui.RED)
	if pending==null and cooldown<=0:
		box(x,155,1,398,ui.SOFT)
		fruit(Vector2(x,139),preview)
	for a in fruits:fruit(a.p,a.kind)
	if warning>0:txt("%.1f초"%(2-warning),56,103,15,ui.RED)
