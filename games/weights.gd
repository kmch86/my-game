extends "extra.gd"
var weight=20
var lifting=false
var tilt=0.
var lean=0
var start=0.
var stable=0.
var zone=.3
var lock=0.
var lowering=false
func setup():
	lives=3
	hint="초록 구간에 맞춰 누른 뒤 좌우로 보정하세요"
func points():return "%d kg"%score
func power():return .5-.5*cos((time-lock)*(3.7+(weight-20)*.024))
func down(p):
	if time<lock:return
	if lifting:
		lean=-1 if p.x<180 else 1
		return
	if absf(power()-.63)>zone*.5:
		conclude(false)
		return
	start=time
	tilt=23 if rng.randf()>.5 else -23
	lifting=true
	stable=0.
	sound(555)
func drag(p,_d):
	if lifting:lean=-1 if p.x<180 else 1
func up(_p):lean=0
func cancel():lean=0
func conclude(success):
	lowering=lifting
	lifting=false
	lock=time+.78
	lean=0
	tilt=0.
	if success:
		score=weight
		weight+=5
		zone=maxf(.1,zone-.025)
		flash("성공!  %d kg"%score)
	else:
		lives-=1
		tie+=1
		flash("실패",false)
		if not lives:
			note="마지막 도전 %d kg"%weight
			finish("도전 종료")
func step(dt):
	if lifting:
		tilt=clampf(tilt+dt*(75*lean+(.42*weight+8)*sin(3*(time-start))+.27*tilt),-50,50)
		stable=stable+dt if absf(tilt)<=9 else 0.
		if stable>=2:conclude(true)
		elif time-start>=5:conclude(false)
	status="도전 %d kg"%weight
	course="중앙 연속 %.1f / 2초"%stable if lifting else "목표 폭 %d%%"%roundi(zone*100)
func pose():
	var v=ui.lobby.view
	v.model.rotation.y=.22
	v.camera.size=2.27
	v.camera.position.y=1.02
	if lifting:
		var f=(time-start)*96.
		var clean=action.data_for(&"Lift_Clean").last
		var push=action.data_for(&"Lift_Press").last
		if f<clean:action.perform(&"Lift_Clean",f,face)
		elif f<clean+push:action.perform(&"Lift_Press",f-clean,face)
		else:action.perform(&"Lift_Hold",(f-clean-push)/1.6)
		var torso=v.motion.bones["Spine.01"]
		var lean_q=Quaternion(Vector3.FORWARD,deg_to_rad(tilt)*.23)
		v.skeleton.set_bone_pose_rotation(torso,lean_q*v.skeleton.get_bone_pose_rotation(torso))
	elif lowering and time<lock:
		action.perform(&"Lift_Lower",action.marker(&"Lift_Lower","floor")*(1.-(lock-time)/.78),face)
	else:action.perform(&"Lift_Load",maxf(0.,time-lock)*60.,face)
	v.pose_ready(time)
func paint():
	label("%d kg"%weight,180,125,23,SUN)
	var frame=actor(Vector2(180,402),228)
	var l=ui.lobby.view.grip(".L",frame)
	var r=ui.lobby.view.grip(".R",frame)
	var p=(l+r)*.5
	var d=r.direction_to(l)
	line(p-d*122,p+d*122,PAPER,6)
	for j in [-1,1]:
		for k in 2:
			var a=p+d*(98+k*14)*j
			Props.at(ui,Props.PLATE,a,Vector2(15 if k else 19,58 if k else 62),d.angle())
	box(26,420,308,21,LIT)
	if lifting:
		box(152,420,56,21,MINT)
		box(177+tilt*3,414,6,33,SUN)
		bar(26,455,308,5,stable/2)
		keycap(Rect2(20,486,155,65),"왼쪽",lean<0)
		keycap(Rect2(185,486,155,65),"오른쪽",lean>0)
		txt("%.1f초"%(5-time+start),291,131)
	else:
		box(26+308*(.63-zone*.5),420,308*zone,21,MINT)
		if time>=lock:
			box(23+308*power(),414,6,33,SUN)
			keycap(Rect2(20,485,320,63),"들어 올리기")
		notice(513)
