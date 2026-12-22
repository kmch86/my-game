extends "extra.gd"
const FIELD=Rect2(28,109,304,440)
const SAND=Rect2(28,263,187,101)
const TARGETS=[Vector2(180,168),Vector2(90,162),Vector2(280,154)]
const STARTS=[Vector2(180,455),Vector2(93,460),Vector2(100,463)]
var hole=0
var pos=STARTS[0]
var vel=Vector2.ZERO
var pull=Vector2.ZERO
var aim=false
var shots=0
var history=[]
var lock=0.
var obstacles=[]
func setup():
	hint="공을 뒤로 당기세요   ·   천천히 홀에 넣기"
func points():return "%d 타"%(score+shots)
func result():return [score,clock_ms()]
func down(p):
	if time<lock or vel!=Vector2.ZERO or p.distance_to(pos)>58:return
	aim=true
	gestures.prepare(&"Golf_Putt",&"","impact")
	drag(p,Vector2.ZERO)
func drag(p,_d):
	if aim:pull=(pos-p).limit_length(116)
func cancel():
	aim=false
	drop_aim()
func up(p):
	if not aim:return
	drag(p,Vector2.ZERO)
	aim=false
	if pull.length()<5:
		drop_aim()
		return
	gestures.strike(&"Golf_Putt","impact")
	vel=pull*5.7
	shots+=1
	sound(425)
func complete(success):
	var used=shots if success else 8
	history.append(str(used))
	score+=used
	shots=0
	hole+=1
	vel=Vector2.ZERO
	if hole==3:
		note="각 홀 타수   "+"  /  ".join(history)
		finish("세 홀 완주!")
		return
	flash("%d타"%used if success else "타수 초과  ·  8타",success)
	obstacles=[Rect2(28,286,156,24)] if hole==1 else [Rect2(197,382,135,22)]
	pos=STARTS[hole]
	lock=time+.8
func step(dt):
	status="%d / 3홀   ·   %d / 6타"%[hole+1,shots]
	course=["직선 코스","벽을 이용해 돌아가세요","모래 구간에서 감속해요"][hole]
	if vel==Vector2.ZERO:return
	pos+=vel*dt
	var bounds=FIELD.grow(-8)
	for axis in 2:
		if pos[axis]<bounds.position[axis] or pos[axis]>bounds.end[axis]:
			pos[axis]=clampf(pos[axis],bounds.position[axis],bounds.end[axis])
			vel[axis]*=-.84
	for r in obstacles:
		var near=pos.clamp(r.position,r.end)
		var delta=pos-near
		if delta.length_squared()<64 and vel.dot(delta)<0:
			pos=near+delta.normalized()*8
			vel=vel.bounce(delta.normalized())*.86
	vel=vel.move_toward(Vector2.ZERO,(590 if hole==2 and SAND.has_point(pos) else 275)*dt)
	if pos.distance_to(TARGETS[hole])<=15 and vel.length()<140:
		complete(true)
	elif vel==Vector2.ZERO and shots==6:complete(false)
func paint():
	ui.draw_rect(FIELD,Color("1d5e53"))
	ui.draw_rect(FIELD,MINT,false,4)
	if hole==2:
		ui.draw_rect(SAND,Color("aa8151"))
		txt("모래",117,315)
	for r in obstacles:ui.draw_rect(r,FAINT)
	var p=TARGETS[hole]
	disk(p,15,INK)
	line(p,p+Vector2.UP*36,PAPER,2)
	ui.draw_colored_polygon([p-Vector2(0,37),p+Vector2(24,-29),p-Vector2(0,21)],CORAL)
	if aim:
		arrow(pos,pos+pull,MINT)
		bar(40,535,280,5,pull.length()/116,SUN)
	Props.at(ui,Props.GOLF,pos,Vector2(16,16))
	notice(248)
