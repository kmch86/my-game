extends "extra.gd"
var attack=true
var cpu=0
var saves=0
var chosen=0
var rounds=0
var kick=null
var selected=-1
var reset=0.
var blocked=false
var plant_at=0.
var contact=Vector2.ZERO
var gloves=Vector2.ZERO
const BALL=Vector2(180,478)
func setup():
	hint="공에서 골대까지 밀어 슛하세요"
	choose()
func choose():
	chosen=rng.randi_range(0,5)
	selected=-1
	contact=Vector2.ZERO
	kick=null
	hint="공에서 골대까지 밀어 슛하세요" if attack else "상대가 기우는 쪽을 보고 방어할 칸을 터치"
func points():return "%d : %d"%[score,cpu]
func result():return [1+int(sign(score-cpu)),score-cpu,saves]
func zone(i):return Rect2(18+i%3*109,175+i/3*91,106,88)
func pick(p):
	for i in 6:
		if zone(i).has_point(p):return i
	return -1
func down(p):
	if selected>=0:return
	if attack:
		if p.distance_to(BALL)<84:
			kick=p
			plant_at=time
	elif pick(p)>=0:shoot(pick(p))
func cancel():kick=null
func up(p):
	if kick==null or not attack:return
	var diff=p-kick
	kick=null
	if diff.y>=-20:return
	var col=1+int(sign(diff.x)) if absf(diff.x)>25 else 1
	shoot(pick(p) if pick(p)>=0 else col+(0 if diff.y< -142 else 3))
func shoot(i):
	selected=i
	blocked=selected==chosen
	if attack:
		if not blocked:score+=1
	elif blocked:saves+=1
	else:cpu+=1
	flash(("막혔어요" if blocked else "골!") if attack else ("선방!" if blocked else "실점"),attack!=blocked)
	reset=time+.95
func step(_dt):
	if selected>=0 and time>=reset:
		if not attack:
			rounds+=1
			if rounds>=5 and (score!=cpu or rounds==8):
				note="내 골 %d   ·   상대 골 %d"%[score,cpu]
				finish("승부 종료")
				return
		attack=not attack
		choose()
	course=("공격" if attack else "수비")+"   ·   선방 %d회"%saves
	status="연장 %d / 3"%(rounds-4) if rounds>=5 else "%d / 5회"%(rounds+1)
func shot_age():return maxf(0.,time-reset+.95)

func pose():
	var v=ui.lobby.view
	var age=shot_age()
	if attack:
		v.model.rotation.y=.76
		v.camera.size=2.08
		v.camera.position.x=.13
		if selected<0:
			action.perform(&"Kick_Plant",0. if kick==null else (time-plant_at)*95.)
		else:
			var marker=action.marker(&"Kick_Shoot","contact_R")
			action.perform(&"Kick_Shoot",marker+age*60.,face)
	else:
		v.model.rotation.y=0.
		v.camera.size=2.57
		v.camera.position.x=0.
		action.perform(&"Keeper_Ready",time*60.)
		if selected>=0:
			var key=[&"Keeper_L",&"Keeper_Center",&"Keeper_R"][selected%3]
			var frame=age*action.marker(key,"save")/.29
			action.perform(key,frame,face,1.-smoothstep(.79,.95,age))
	v.pose_ready(time)
	if attack and selected>=0 and contact==Vector2.ZERO:
		var anchor=v.screen_rect(Vector2.ZERO,125.)
		contact=BALL-Vector2(14.,-5.)-v.joint("Toes.R",anchor)

func keeper_position(t):
	var target=zone(selected).get_center()
	var center=Vector2(180,325)
	var blend=smoothstep(0.,.29,t)*(1.-smoothstep(.77,.95,t))
	var v=ui.lobby.view
	var rect=v.screen_rect(Vector2.ZERO,126.)
	var hands=(v.grip(".L",rect)+v.grip(".R",rect))*.5
	var where=center.lerp(target-hands,blend)
	if selected%3!=1 and t>.29:
		where.y=lerpf(where.y,346.,smoothstep(.29,.63,t)*(1.-smoothstep(.77,.95,t)))
	gloves=where+hands
	return where

func paint():
	label("공격" if attack else "수비",180,126,20,ACCENT)
	for i in 6:
		var r=zone(i)
		ui.draw_rect(r,TILE if i!=selected else LIT)
		ui.draw_rect(r,FAINT,false,2)
		for j in 4:box(r.position.x+21*(j+1),r.position.y+3,1,82,LIT)
	var p=BALL
	if attack:
		actor(BALL+Vector2(-26,15) if contact==Vector2.ZERO else contact,125)
	elif selected<0:actor(Vector2(180,325),126)
	if selected>=0:
		var t=shot_age()
		var f=clampf(t/.29,0,1)
		p=BALL.lerp(zone(selected if attack else chosen).get_center(),f)
		if attack:
			var defense=Vector2(180,265).lerp(zone(chosen).get_center(),smoothstep(0.,.29,t))
			line(defense-Vector2(24,0),defense+Vector2(24,0),BLUE,8)
			disk(defense-Vector2(0,14),10,BLUE)
			box(defense.x-8,defense.y-4,16,26,BLUE)
		else:
			actor(keeper_position(t),126)
			if blocked and t>=.29:p=gloves
	elif not attack:
		var v=Vector2((chosen%3-1)*25,-27 if chosen<3 else 10)
		var q=Vector2(180,429)
		line(q,q+v+Vector2.UP*31,MINT,9)
		head(q+v+Vector2.UP*31,18)
		arrow(q+Vector2(0,17),q+Vector2(v.x*1.5,17+(-20 if chosen<3 else 20)),SUN)
	var radius=17. if selected<0 else lerpf(17.,10.,smoothstep(0.,.29,shot_age()))
	ui.ball_view.paint(ui,p,radius,(BALL.y-p.y)/22.,Vector3(1.,.4,0.).normalized())
	notice(538)
