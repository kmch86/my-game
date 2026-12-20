extends "extra.gd"
var tries=[]
var valid=[]
var last=-1
var step_time=-1.
var phase="run"
var speed=62.
var distance=-475.
var flight=0.
var jump_v=0.
var landed=0
var next=0.
const AIR=.86
func setup():hint="아래 좌우 번갈아 터치   ·   위쪽은 점프"
func points():return "%d px"%score
func down(p):
	if phase!="run":return
	if p.y<365:
		if distance>0:
			end_jump(-1)
		elif distance>=-87:
			phase="air"
			flight=time
			jump_v=speed*1.56
			sound(620)
		return
	var side=int(p.x>=180)
	if side!=last and time-step_time>=.125-0.000001:
		speed=minf(390,speed+27)
		step_time=time
		last=side
		sound(360+side*80)
func end_jump(value):
	landed=value
	phase="rest"
	next=time+1.2
	tries.append("무효" if value<0 else "%dpx"%value)
	if value>=0:
		valid.append(value)
		valid.sort()
		score=valid.back()
		tie=valid[-2] if valid.size()>=2 else 0
	flash(tries.back(),value>=0)
func step(dt):
	if phase=="run":
		speed=maxf(62,speed-dt*41)
		distance+=dt*speed
		if distance>0:end_jump(-1)
	elif phase=="air":
		distance+=jump_v*dt
		if time-flight>=AIR:end_jump(maxi(0,roundi(distance-(time-flight-AIR)*jump_v)))
	elif time>=next:
		if tries.size()==3:
			note="  ·  ".join(tries)
			finish("세 번 도전 완료",not valid.is_empty())
			return
		distance=-475.
		last=-1
		step_time=-1.
		speed=62.
		phase="run"
	status="%d / 3회   ·   속도 %d"%[mini(3,tries.size()+1),roundi(speed)]
	course="초록 구간에서 점프   ·   선을 넘으면 무효"
func pose():
	var v=ui.lobby.view
	var t=clampf((time-flight)/AIR,0,1) if phase=="air" else 0.
	var h=4*t*(1-t)*77
	v.camera.position.x=.16*smoothstep(.52,.78,t) if phase=="air" else (.16 if phase=="rest" else 0.)
	match phase:
		"run":action.sprint(distance/104.)
		"air":action.leap(distance/104.,time-flight,t,true)
		"rest":action.settle(distance/104.,time-(next-1.2),landed>=0)
	v.pose_ready(time,h*.004,speed*.008 if phase!="rest" else 0.)
func paint():
	txt("   ".join(tries),180,112,15,SUN)
	var ready=distance>=-87 and phase=="run"
	keycap(Rect2(15,135,330,53),"지금 점프!" if ready else "점프",ready)
	var offset=252.-maxf(0,distance*.56-59)
	box(0,333,360,20,LIT)
	box(offset-48.72,333,48.72,20,MINT)
	for j in range(1,7):
		var marker=offset+56*j
		if marker<349:
			box(marker,333,2,9,SUN)
			txt(str(j*100),marker,364,10,FAINT)
	box(offset-2,310,4,43,PAPER)
	var h=0.
	if phase=="air":
		var t=clampf((time-flight)/AIR,0,1)
		h=4*t*(1-t)*77
	var x=203.28+(distance+87)*.41 if distance< -87 else offset+distance*.56
	actor(Vector2(x,333-h),83)
	if phase=="run":txt("발구름선까지 %d px"%ceili(-distance),180,391,15,FAINT)
	else:notice(391)
	bar(15,427,330,6,speed/390.)
	keycap(Rect2(15,452,160,102),"왼발",last==1)
	keycap(Rect2(185,452,160,102),"오른발",last==0)
