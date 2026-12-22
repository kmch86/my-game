extends "game.gd"
var period=1.0
var rope_curve=PackedVector3Array()
var rope_points=PackedVector2Array()
var ready=3.0
var phase=0.0
var tapped=false
var offset=1.0
var jump=0.0
var landing=-1.
var success=0
var streak=0
var peak=0
var perfect=0
var verdict=""
var color=Color.WHITE
const RHYTHMS=["기본 박자","고른 가속","네 박자 변주","두 박자 교대","혼합 박자"]
func tempo(n):
	var base=maxf(.55,1.0-.05*floor(n/10.0))
	if n<20:return base
	if n<30:return base+(.075 if n%4==3 else 0.0)
	if n<40:return base+(.09 if n%4>=2 else 0.0)
	return base+[0.0,.10,0.0,0.0,.10,.10,0.0,.05][n%8]
func update_beat():
	period=tempo(success)
	var stage=mini(4,int(success/10))
	course="%d단계   ·   %s   ·   총 %d회"%[stage+1,RHYTHMS[stage],success]
func setup():
	# Sample the fixed arc once. Each frame only the hand positions and
	# sag change. Store interpolation, horizontal offset and vertical scale.
	rope_points.resize(49)
	for i in 49:
		var angle=PI*i/48.
		rope_curve.append(Vector3((1.-cos(angle))*.5,-sin(2.*angle)*15,sin(angle)))
	lives=3
	update_beat()
	hint="초록 구간 중앙에서 누르세요   ·   스페이스"
func result():return [peak,perfect]
func detail():return "%d점   ·   총 %d회 성공"%[score,success]
func resume():
	ready=period*3
	phase=0
	tapped=false
	jump=0
	landing=-1.
	verdict=""
	sound(400)
func down(_p):
	if ready>0 or tapped:return
	tapped=true
	offset=phase-(period-.18)
	jump=.36
	sound(550)
func judge():
	var diff=absf(offset)
	if tapped and diff<=.120001:
		streak+=1
		success+=1
		peak=maxi(streak,peak)
		var exact=diff<=.050001
		if exact:perfect+=1
		verdict="완벽" if exact else "성공"
		score+=20 if exact else 10
		if streak%10==0:
			score+=50
			verdict+="  +50"
			face.react(face.LAUGH,.85,3)
		elif exact:
			face.react(face.DELIGHT if streak%3==0 else face.HAPPY,.5,2)
		elif streak==1 or streak%4==0:face.react(face.CONTENT,.46)
		color=ui.GOLD if exact else ui.GREEN
		sound(960 if exact else 720)
		update_beat()
	else:
		streak=0
		lives-=1
		action.hit(time,offset)
		face.react(face.GRIMACE if tapped else face.SURPRISE,.56,3)
		if lives==1:face.rest=face.WORRIED
		verdict="놓침" if not tapped else ("너무 빨라요" if offset<0 else "너무 늦어요")
		color=ui.RED
		sound(170)
		if not lives:finish("줄넘기 종료")
	tapped=false
func step(dt):
	if ready>0:
		status="연속 %d회   ·   완벽 %d회"%[streak,perfect]
		var before=ceili(ready/period)
		ready=maxf(0,ready-dt)
		if ceili(ready/period)<before:sound(750 if ready==0 else 400)
		return
	phase+=dt
	if jump>0. and jump<=dt:landing=time
	jump=maxf(0,jump-dt)
	if phase>=period:
		phase-=period
		judge()
	status="연속 %d회   ·   완벽 %d회"%[streak,perfect]
func lift():
	return sin(jump/.36*PI)

func pose():
	var view=ui.lobby.view
	var now=pose_time()
	var prep=1.-smoothstep(.0,.15,absf(phase-(period-.20)))
	var height=lift()
	var age=now-landing
	var compress=smoothstep(0.,.046,age)*(1.-smoothstep(.046,.17,age))
	action.clip(&"Jump_Takeoff",0.)
	view.motion.skip(phase/period,height,prep*(1.-height)+1.42*compress)
	view.motion.aim("Chest",.04+.14*compress)
	action.recoil(now,.67)
	var since=now-action.hit_at
	var trip=.305 if ui.show_impact else minf(.78,period*.62)
	if ready<=0 and period-phase<.10 and (not tapped or absf(offset)>.120001):
		var f=1.-(period-phase)/.1
		action.perform(&"Rope_Trip",action.marker(&"Rope_Trip","snag")*f,face,smoothstep(0.,1.,f))
	elif since>=0 and since<trip:
		var f=since/trip
		var snag=action.marker(&"Rope_Trip","snag")
		action.perform(&"Rope_Trip",lerpf(snag,action.data_for(&"Rope_Trip").last,f),face,1.-smoothstep(.70,1.,f))
	# Feed the vertical movement of the sprite into the world-space chains.
	view.pose_ready(now,.245*height)

func paint():
	Alley.court(ui)
	var t=phase/period
	var view=ui.lobby.view
	var height=lift()
	var upcoming=tempo(success+1)
	var y=428-44*height
	var frame=view.screen_rect(Vector2(180,y),212)
	if ready>0:txt("준비   %d"%ceili(ready/period),180,132,28,ui.GOLD)
	else:
		txt(verdict,180,122,22,color)
		if not is_equal_approx(upcoming,period):
			txt("다음은 빠르게" if upcoming<period else "다음은 느리게",180,155,15,ui.GOLD)
	var shadow=32-12*height
	ui.draw_set_transform(Vector2(180,430),0,Vector2(1,.16))
	disk(Vector2.ZERO,shadow,ui.SOFT)
	ui.draw_set_transform(Vector2.ZERO)
	var left=view.grip(".R",frame)
	var right=view.grip(".L",frame)
	var orbit=cos(TAU*t)
	var a=left+Vector2(-9,4*orbit)
	var b=right+Vector2(9,4*orbit)
	var dy=(434-a.y if orbit>0 else a.y-193)*orbit
	for i in rope_curve.size():
		var sample=rope_curve[i]
		rope_points[i]=a.lerp(b,sample.x)+Vector2(sample.y,sample.z*dy)
	if t<.5:ui.draw_polyline(rope_points,ui.GOLD,2.8,true)
	ui.draw_texture_rect(view.get_texture(),frame,false)
	if t>=.5:ui.draw_polyline(rope_points,ui.GOLD,2.8,true)
	for end in [[left,a],[right,b]]:
		Props.at(ui,Props.GRIP,(end[0]+end[1])*.5,Vector2(16,5),end[0].angle_to_point(end[1]))
	box(30,487,300,16,ui.SOFT)
	var center=330-300*.18/period
	for r in [.12,.05]:
		var width=300*r/period
		box(center-width,487,2*width,16,ui.GREEN if r<.1 else Color("26735e"))
	box(center-1,483,2,24,Color.WHITE)
	box(28+t*300,479,4,32,ui.GOLD)
	txt("이번 %.2f초    →    다음 %.2f초"%[period,upcoming],180,540,14,ui.MUTED)
