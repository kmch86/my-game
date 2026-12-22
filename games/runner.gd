extends "game.gd"

const FLOOR_Y=456.0
const X=65.0
const START_SPEED=240.0
const MAX_SPEED=400.0
const WARMUP=5.0
const RAMP=120.0
const STRIDE_PX=141.0
enum { BOX, FENCE, TUNNEL, PIT }
const STAGES=[0.0,20.0,40.0,60.0,85.0,125.0]
const NAMES=["가벼운 출발","구덩이 건너기","높은 울타리","낮은 통로","교차 점프","최고 속도"]
const SPACING=[2.20,1.95,1.75,1.55,1.37,1.27]
const ACTIONS=["상자  ·  짧게 누르기","울타리  ·  길게 누르기","통로  ·  짧게 누르기","구덩이  ·  길게 누르기"]
# Each stage introduces one pattern before mixing it with familiar ones.
const PATTERNS=[
	[[BOX,BOX,BOX]],
	[[PIT,PIT,BOX],[BOX,PIT,BOX],[PIT,BOX,PIT]],
	[[FENCE,FENCE,BOX],[PIT,BOX,FENCE],[BOX,FENCE,PIT]],
	[[TUNNEL,TUNNEL,BOX],[BOX,PIT,TUNNEL],[TUNNEL,BOX,FENCE]],
	[[TUNNEL,FENCE,BOX,PIT],[PIT,TUNNEL,FENCE,BOX],[FENCE,BOX,PIT,TUNNEL],[BOX,FENCE,TUNNEL,PIT]],
	[[FENCE,TUNNEL,PIT,BOX],[BOX,PIT,TUNNEL,FENCE],[PIT,BOX,FENCE,TUNNEL],[TUNNEL,PIT,FENCE,BOX],[FENCE,BOX,TUNNEL,PIT]]
]

var foot=FLOOR_Y
var vy=0.0
var grounded=true
var distance=0.0
var stars=0
var objects=[]
var coins=[]
var speed=START_SPEED
var stage=0
var next_time=6.30
var scheduled_stage=-1
var pattern=[]
var beat=0
var last_pattern=-1
var jump_start=-1.
var landed_at=-1000.
var stride_origin=0.0

func setup():
	hint="초록 선이 발밑에 오면 점프하세요"
	for i in 6:coins.append(Vector2(260+i*150,401 if i%2 else 438))
	spawn()

func down(_p):
	if grounded:
		jump_start=time
		vy=-600
		grounded=false
		face.react(face.TENSE,.26)
		sound(550)

func up(_p):vy=maxf(vy,-320)
func cancel():up(null)
func result():return [score,int(distance)]
func detail():return "%d구간   ·   별 %d개   ·   %d px/s"%[stage+1,stars,speed]

# Exact integral of the speed ramp. All obstacles use arrival times, so
# their jumping windows stay consistent across frame rates and speed changes.
func traveled(t):
	var u=clampf(t-WARMUP,0,RAMP)
	return START_SPEED*t+(MAX_SPEED-START_SPEED)*(.5*u*u/RAMP+maxf(0,t-WARMUP-RAMP))

func stage_at(t):
	var i=0
	while i+1<STAGES.size() and t>=STAGES[i+1]:i+=1
	return i

func spawn():
	# Change the pattern only after the new stage is visible.
	var s=stage_at(next_time-1.25)
	var first=s!=scheduled_stage
	if first:
		scheduled_stage=s
		pattern.clear()
		last_pattern=-1
		beat=0
	if not pattern:
		var cycles=PATTERNS[s]
		var idx=0
		if not first and cycles.size()>1:
			idx=rng.randi_range(0,cycles.size()-2)
			if idx>=last_pattern:idx+=1
		last_pattern=idx
		pattern=cycles[idx].duplicate()
	var k=pattern.pop_front()
	var w=[29,16,27,58+8*s][k]
	var h=[16+mini(s*2,6),mini(95,80+5*(s-2)),19,0][k]
	var center=traveled(next_time)+X
	var long_jump=k in [PIT,FENCE]
	var takeoff=next_time-(.375 if long_jump else .20)
	var mark=traveled(takeoff)+X
	objects.append({"x":center-w*.5,"kind":k,"width":w,"height":h,"mark":mark,"takeoff":takeoff,"arrival":next_time})
	coins.append(Vector2(center,FLOOR_Y-(123 if long_jump else 59)))
	# A breathing beat ends each phrase. Minimum spacing leaves at least
	# 0.25s on the ground even when the next jump needs an earlier launch.
	next_time+=SPACING[s]+(.20 if not pattern else [-.05,.05,0.0][beat%3])
	beat+=1

func step(dt):
	speed=lerpf(START_SPEED,MAX_SPEED,clampf((time-WARMUP)/RAMP,0,1))
	distance=traveled(time)
	score=int(distance/10)+stars*5
	var next_stage=stage_at(time)
	if next_stage>stage:face.react(face.SURPRISE,.52,2)
	stage=next_stage
	if next_time-time<1.6:spawn()
	var old=foot
	foot+=vy*dt+800*dt*dt
	vy+=1600*dt
	var gap=false
	var body=Rect2(X-9,foot-28,18,28)
	hint="초록 선이 발밑에 오면 점프하세요"
	# Obstacles are spawned in increasing distance order.
	var expired=0
	for obj in objects:
		if obj.x+obj.width-distance>= -40:break
		expired+=1
	if expired:close_gap(objects,0,expired)
	for obj in objects:
		var x=obj.x-distance
		if x<=360 and x+obj.width>=0:hint=ACTIONS[obj.kind]
		if obj.kind==PIT:
			if x<X and X<x+obj.width:gap=true
		elif body.intersects(Rect2(x,FLOOR_Y-obj.height,obj.width,obj.height)):
			action.hit(time,-1)
			finish("울타리는 길게 눌러 보세요" if obj.kind==FENCE else "장애물에 닿았어요")
			return
		elif obj.kind==TUNNEL and body.intersects(Rect2(x-14,FLOOR_Y-190,72,61)):
			action.hit(time,1)
			finish("통로에서는 짧게 눌러 보세요")
			return
	if not gap and old<=FLOOR_Y and foot>=FLOOR_Y and vy>=0:
		if not grounded:
			landed_at=distance
			jump_start=-1.
			stride_origin=distance-STRIDE_PX*.5
		foot=FLOOR_Y
		vy=0
		grounded=true
	else:grounded=false
	if foot>554:
		finish("구덩이에 빠졌어요")
		return
	var pickup=body.grow(8)
	var scroll=Vector2(distance,0)
	var kept=0
	for i in coins.size():
		var c=coins[i]
		var p=c-scroll
		if pickup.has_point(p):
			stars+=1
			score+=5
			face.react(face.DELIGHT if stars%5==0 else face.CONTENT,.48,2)
			sound(900)
			pop(p,ui.GOLD)
		elif p.x>= -10:
			if kept!=i:coins[kept]=c
			kept+=1
	if kept!=coins.size():coins.resize(kept)
	status="%d px   ·   별 %d개"%[distance,stars]

func cycle():
	return fposmod((distance-stride_origin)/STRIDE_PX,1.)

func pose():
	var view=ui.lobby.view
	var now=pose_time()
	if grounded:
		action.sprint(cycle(),(distance-landed_at)*2./STRIDE_PX)
	elif jump_start<0.:
		action.clip(&"Run_Fall",clampf(.1+(foot-FLOOR_Y)/90.,0.,1.))
	else:
		# Releasing early caps upward velocity. Estimate time to contact
		# from the same acceleration used by the game, including short hops.
		var t=time-jump_start
		var left=(sqrt(maxf(0.,vy*vy+3200.*(FLOOR_Y-foot)))-vy)/1600.
		action.leap(cycle(),t,clampf(t/maxf(t+left,.001),0.,1.))
	action.recoil(now)
	action.stumble(now,face,ui.show_impact)
	# The jump is drawn by moving the whole viewport. Scale its exaggerated
	# arcade height down for the hair simulation and include running airflow.
	view.pose_ready(now,(FLOOR_Y-foot)*.0046,4.8*pow(speed/START_SPEED,2.))

func paint():
	Alley.playground(ui,FLOOR_Y,distance)
	box(0,FLOOR_Y,360,120,ui.PANEL)
	box(0,FLOOR_Y,360,3,ui.MUTED)
	for i in 9:box(i*48-fmod(distance,48),482,21,2,ui.SOFT)
	for obj in objects:
		var x=obj.x-distance
		if x>360:continue
		var k=obj.kind
		if k==PIT:box(x,FLOOR_Y,obj.width,120,ui.BG)
		else:
			var texture=Props.POST if k==FENCE else Props.GATE if k==TUNNEL else Props.CRATE
			ui.draw_texture_rect(texture,Rect2(x,FLOOR_Y-obj.height,obj.width,obj.height),false)
			# Show the ceiling above the taller sprite at the original jump limit.
			if k==TUNNEL:Props.at(ui,Props.GATE,Vector2(x+22,FLOOR_Y-196.5),Vector2(72,61),PI)
		var marker=obj.mark-distance
		var size=speed*(.065 if k==FENCE else .075)
		box(marker-size,FLOOR_Y,2*size,6,ui.GREEN)
		box(marker-1,FLOOR_Y+6,2,5,ui.GREEN)
	for c in coins:
		var x=c.x-distance
		if x< -10 or x>370:continue
		Props.at(ui,Props.STAR,Vector2(x,c.y),Vector2(20,19))
	var view=ui.lobby.view
	if foot<=FLOOR_Y:
		var spread=lerpf(19,9,clampf((FLOOR_Y-foot)/112.5,0.,1.))
		ui.draw_line(Vector2(X-spread,FLOOR_Y-1),Vector2(X+spread,FLOOR_Y-1),ui.SOFT,2)
	ui.draw_texture_rect(view.get_texture(),view.screen_rect(Vector2(X,foot),92),false)
	ui.txt("%d구간   %s"%[stage+1,NAMES[stage]],18,121,16,Color.WHITE,-1,true)
	ui.txt("%d px/s"%speed,342,121,15,ui.ACCENT,1)
	var ratio=1.0
	if stage+1<STAGES.size():
		ratio=inverse_lerp(STAGES[stage],STAGES[stage+1],time)
	box(18,146,324,4,ui.SOFT)
	box(18,146,324*ratio,4,ui.ACCENT)
	if time>=WARMUP and time<6.3:txt("짧게 눌러 첫 상자를 넘으세요",180,207,15,ui.GOLD)
