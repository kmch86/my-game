extends "extra.gd"
var pins=[]
var pos=Vector2(180,502)
var vel=Vector2.ZERO
var spin=0.
var state="ready"
var frame=1
var shot=0
var start
var mid
var deadline=0.
var knocked=0
var credited=0
func setup():
	hint="아래에서 위로 밀고 끝을 휘어 회전하세요"
	rack()
func rack():
	shot=0
	credited=0
	knocked=0
	pins.clear()
	for row in 4:
		for j in row+1:pins.append([Vector2(180+(j-.5*row)*39,243-row*34),Vector2.ZERO,false])
func down(p):
	if state!="ready" or p.y<326:return
	pos.x=clampf(p.x,73,287)
	start=p
	mid=null
	state="aim"
	gestures.prepare(&"Bowl_Back",&"Bowl_Roll","release")
func drag(p,_d):
	if state!="aim":return
	if start.y-p.y<30:
		pos.x=clampf(p.x,73,287)
		start.x=p.x
	elif mid==null:mid=p
func cancel():
	if state=="aim":
		state="ready"
		drop_aim()
func up(p):
	if state!="aim":return
	state="ready"
	if start.y-p.y<35:
		drop_aim()
		return
	gestures.strike(&"Bowl_Roll","release")
	var aim=mid if mid!=null else p
	var slope=clampf((aim.x-start.x)/(start.y-aim.y),-.55,.55)
	spin=clampf(p.x-start.x-slope*(start.y-p.y),-90,90)*3.
	vel=Vector2(slope,-1).normalized()*clampf((start.y-p.y)*4.,410.,735.)
	state="roll"
	shot+=1
	deadline=time+4.
	sound(335)
func knock(pin,from,v):
	pin[2]=true
	var d=from.direction_to(pin[0])
	pin[1]=(d*.7+v.normalized()*.3).normalized()*maxf(235,v.length()*.77)
	knocked+=1
	sound(600)
func settle():
	score+=knocked-credited
	credited=knocked
	if knocked==10:
		if shot==1:tie+=1
		score+=5 if shot==1 else 2
		flash("스트라이크!  +5" if shot==1 else "스페어!  +2")
	else:flash("%d핀"%knocked,knocked>0)
	state="wait"
	deadline=time+.78
func step(dt):
	status="%d / 5세트   ·   %d구"%[frame,mini(2,shot+int(state in ["ready","aim"]))]
	course="넘어진 핀 %d / 10   ·   스트라이크 %d회"%[knocked,tie]
	if state=="wait" and time>=deadline:
		if knocked==10 or shot==2:
			if frame==5:
				finish("5세트 완료!")
				return
			frame+=1
			rack()
		state="ready"
		pos=Vector2(180,502)
	if state!="roll":return
	vel.x+=spin*dt
	pos+=vel*dt
	var moving=pos.y>=100
	for a in pins:
		if not a[2] and pos.x>=56 and pos.x<=304 and pos.distance_to(a[0])<28:knock(a,pos,vel)
		if not a[2] or a[1].length_squared()<1:continue
		moving=true
		a[0]+=a[1]*dt
		a[1]=a[1].move_toward(Vector2.ZERO,490*dt)
		for b in pins:
			if b[2] or b[0].distance_to(a[0])>23:continue
			knock(b,a[0],a[1])
			a[1]*=.54
	if not moving or time>=deadline:settle()
func paint():
	box(46,94,268,468,TILE)
	for i in 9:box(55+i*28,94,26,468,Color("725549") if i%2 else Color("805e50"))
	for i in 5:disk(Vector2(100+i*40,364),3,SUN)
	for pin in pins:
		var p=pin[0]
		if pin[2] and state!="roll":continue
		var fallen=pin[2]
		disk(p+Vector2(1,2),10,Color(INK,.35))
		Props.at(ui,Props.PIN,p+Vector2.UP*9,Vector2(16,39),1.35 if fallen else 0.,.65 if fallen else 1.)
	if state=="aim":dashed(pos,mid if mid!=null else Vector2(pos.x,260),MINT)
	ui.ball_view.paint(ui,pos,18,(502-pos.y)/18.,Vector3(1.,spin/400.,0.).normalized())
	notice(310)
