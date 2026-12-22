extends "extra.gd"
var angle=0.
var speed=0.
var wind=0.
var next_wind=1
var event=1.55
var lean=0
var warning=0.
var stable=0.
var rescue=&""
var recovery=-2.
var armed=true
func setup():hint="기우는 쪽의 반대편을 길게 누르세요"
func down(p):lean=1 if p.x>=180 else -1
func drag(p,_d):down(p)
func up(_p):lean=0
func cancel():lean=0
func step(dt):
	if time>=event:
		wind=next_wind*(19+int(time/10)*5)
		next_wind=-1 if rng.randf()<.5 else 1
		event+=2.6
	speed+=(lean*86+wind+angle*.73-speed*2.3)*dt
	angle+=speed*dt
	if absf(angle)<11.:armed=true
	if armed and absf(angle)>21.:
		rescue=&"Balance_Save_L" if angle<0. else &"Balance_Save_R"
		recovery=time
		armed=false
	if absf(angle)<=5:stable+=dt
	warning=warning+dt if absf(angle)>35 else 0.
	score=10*int(time)+5*int(stable)
	tie=roundi(stable*1000)
	course="안정 %.1f초   ·   중앙 ±5도"%stable
	status="%.1f초   ·   %+.1f°"%[time,angle]
	if warning>=.5:
		note="생존 %.1f초"%time
		finish("균형을 잃었어요")
func pose():
	var v=ui.lobby.view
	action.perform(&"Balance",time*60.)
	var f=(time-recovery)*60.
	if rescue and f<action.data_for(rescue).last:
		action.perform(rescue,f,face,smoothstep(0.,6.,f)*(1.-smoothstep(65.,74.,f)))
	action.lean("Spine.01",.03,-deg_to_rad(angle)*.42,.33)
	v.pose_ready(time)
func paint():
	var p=Vector2(180,371)
	var a=deg_to_rad(angle)
	var v=Vector2.RIGHT.rotated(a)
	var color=CORAL if warning>0 else MINT if absf(angle)<=5 else SUN
	disk(p+Vector2(0,23),22,LIT)
	Props.at(ui,Alley.PLANK,p+Vector2.DOWN.rotated(a)*6,Vector2(296,20),a)
	line(p-v*148,p+v*148,color,4)
	ui.draw_set_transform(p,a*.48)
	actor(Vector2.ZERO,198)
	ui.draw_set_transform(Vector2.ZERO)
	var soon=event-time<=.8
	var force=next_wind if soon else sign(wind)
	label("곧 바람" if soon else "바람",180,122,17,SUN if soon else FAINT)
	if force:arrow(Vector2(180-58*force,158),Vector2(180+58*force,158),SUN if soon else BLUE,5)
	bar(26,440,308,6,warning/.5,CORAL)
	keycap(Rect2(16,479,158,74),"왼쪽",lean<0)
	keycap(Rect2(186,479,158,74),"오른쪽",lean>0)
