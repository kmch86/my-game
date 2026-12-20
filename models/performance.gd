extends "actions.gd"

# One timeline for a dressed preview. It never advances the game clock.
var key=&""
var frame=0.
var rate=1.
var stop=-1.
var pending=[]
var start_pose=[]
var start_pos=Vector3.ZERO
var transition=0.
var blend_time=.09
var yaw=0.
var was_stretching=false
var last_signal=0
var warned=false
var last_reward=-10.
var sport=false
var elapsed=0.
var idle_index=0
var idle_left=0.
var last_game_time=0.
var finishing=false
var mode=""

func reset_track():
	key=&""
	pending.clear()
	start_pose.clear()
	transition=0.
	frame=0.
	yaw=0.
	last_game_time=0.
	last_reward=-10.
	warned=false
	was_stretching=false
	sport=false
	finishing=false
	mode=""
	elapsed=0.
	idle_left=0.
	idle_index=0

func begin(k,speed=1.,first=0.,until=-1.,fade=.09):
	key=k
	frame=float(first)
	rate=speed
	stop=until
	transition=0.
	blend_time=fade
	start_pose.clear()
	if fade<=0.:return
	start_pos=rig.get_bone_pose_position(pelvis)
	for i in joints:start_pose.append(rig.get_bone_pose_rotation(i))

func play(k,speed=1.,first=0.,until=-1.,fade=.09):
	pending.clear()
	begin(k,speed,first,until,fade)

func then(k,speed=1.,until=-1.):
	pending.append([k,speed,until])

func prepare(k,next=&"",event=""):
	if next:
		play(k,1.5)
		then(next,1.2,maxf(0.,marker(next,event)-2.) if event else -1.)
	else:play(k,1.35,0.,maxf(0.,marker(k,event)-2.) if event else data_for(k).last)

func strike(k,event,speed=1.):
	# Release is authoritative. Long gestures hold just before contact.
	# Short gestures seek directly to contact instead of delaying the ball.
	play(k,speed,marker(k,event),-1.,0.)

func advance(dt):
	elapsed+=dt
	transition+=dt
	if not key:return
	var data=data_for(key)
	frame+=60.*dt*rate
	if stop>=0.:
		frame=minf(frame,stop)
	elif data.loop:
		frame=fposmod(frame,data.last)
	elif frame>=data.last:
		var over=(frame-data.last)/rate
		if pending.is_empty():
			begin(&"",1.,0.,-1.,.15)
		else:
			var item=pending.pop_front()
			begin(item[0],item[1],over*item[1],item[2],.055)

func draw_pose(view,dt,home=false):
	advance(dt)
	if not key:
		active_clip=&""
		clip(&"Idle_Shift",fposmod(elapsed*60./data_for(&"Idle_Shift").last,1.))
	else:perform(key,frame,view.expression)
	if transition<blend_time and not start_pose.is_empty():
		var w=smoothstep(0.,blend_time,transition)
		rig.set_bone_pose_position(pelvis,start_pos.lerp(rig.get_bone_pose_position(pelvis),w))
		for j in joints.size():
			var i=joints[j]
			rig.set_bone_pose_rotation(i,start_pose[j].slerp(rig.get_bone_pose_rotation(i),w))
	if home:
		view.model.rotation.y=view.turn
	else:
		var target=deg_to_rad(data_for(key).angle) if key else 0.
		if sport and not finishing:target=deg_to_rad(SPORT_ANGLE.get(mode,0.))
		yaw=lerp_angle(yaw,target,1.-exp(-18.*dt)) if blend_time>0. else target
		view.model.rotation.y=yaw
	view.model.position=Vector3.ZERO
	view.model.position.y=-m.floor_height()

const IDLES=[&"Idle_Shift",&"Look_Around",&"Idle_Shift",&"Stretch",&"Shoulder_Roll",&"Look_Around",&"Loosen"]
func lobby(view,dt,free):
	if not free and key in IDLES:play(&"")
	idle_left-=dt
	if free and (not key or (key in IDLES and idle_left<=0.)):
		var next=IDLES[idle_index%IDLES.size()]
		idle_index+=1
		play(next)
		idle_left=data_for(next).last/60.*(2 if next==&"Idle_Shift" else 1)
	draw_pose(view,dt,true)
	if free and key==&"Stretch":
		# Leave space above both hands and keep the feet on the same platform.
		var pad=.14*smoothstep(18.,53.,frame)*(1.-smoothstep(100.,136.,frame))
		view.camera.size=view.CAMERA_HEIGHT+pad
		view.camera.position.y=view.CAMERA_CENTER.y+pad*.44
		was_stretching=true
	elif was_stretching:
		if view.camera.size>=view.CAMERA_HEIGHT:view.frame_character()
		was_stretching=false

# Game numbers use the same zero-based indices as arcade.gd.
const SPORT_ANGLE={"fishing":47.,"hoops":45.,"archery":66.,"darts":45.,"bowling":42.,"golf":-12.,"punch":55.,"pool":60.}
const SPORTS={16:"fishing",30:"hoops",31:"archery",32:"darts",33:"bowling",34:"golf",36:"punch",39:"pool"}
func start(id,face,retry):
	reset_track()
	mode=SPORTS.get(id,"")
	sport=mode!=""
	last_signal=face.signal_id
	if retry:play(&"Retry",1.6)
	elif sport:yaw=deg_to_rad(SPORT_ANGLE[mode])

func warning_time(id,g):
	match id:
		5:return g.remaining
		10,36:return 30.-g.time
		15:return 40.-g.time
		16,27:return 60.-g.time
		18:return 45.-g.time
		20:return 62.-g.time
		22:return 180.-g.time+g.start if g.start>=0. else INF
		23:return 180.-g.time
		24:return 300.-g.time
		26,29:return 90.-g.time
		28:return g.remaining()
	return INF

func respond(id,g,face):
	var fresh=last_signal!=face.signal_id
	last_signal=face.signal_id
	if sport and (stop>=0. or key in [&"Fish_Hook",&"Fish_Reel",&"Bow_Aim",&"Bow_Draw"]):return
	var left=warning_time(id,g)
	if not warned and left<=5. and left>0.:
		warned=true
		if not sport or not key:
			play(&"Time_Low")
			return
	if not fresh or (sport and key and data_for(key).phase==3):return
	var f=face.signal_face
	if f in [face.TENSE,face.CURIOUS,face.SURPRISE,face.ALERT]:return
	if f in [face.UNEASY,face.AFRAID]:
		play(&"Time_Low")
	elif f in [face.IRRITATED,face.ANGRY,face.FURIOUS,face.DISGUST,face.GRIMACE,face.WORRIED,face.DOWN,face.ANNOYED]:
		play(&"Miss_Startle" if g.action or sport else &"Small_Miss")
	elif f in [face.CONTENT,face.HAPPY,face.DELIGHT,face.LAUGH,face.SMIRK]:
		if g.time-last_reward<.38:return
		last_reward=g.time
		if f in [face.LAUGH,face.DELIGHT]:play(&"Combo_Pump",1.25)
		elif left<=5 or g.lives==1:play(&"Relief",1.15)
		else:play(&"Score_Nod" if g.action or sport else &"Small_Win")

func results(id,g,record,valid):
	finishing=true
	var duel=id in [9,35]
	var draw=duel and g.score==g.cpu
	var solved=id in [22,24,25,27] or (valid and id in [4,23,26,29]) or (id==28 and g.score>=500)
	var loss=(duel and g.score<g.cpu) or (not valid and not solved) or (id in [0,1,3,6,7,8,11,12,14,17,18] and g.lives<=0)
	var win=(duel and g.score>g.cpu) or solved or (id==8 and g.length==g.CAPACITY) or (id==12 and g.stage==3) or (id==39 and g.target==4)
	if loss and (duel or g.score<=0):record=false
	var opening=&"Draw" if draw else (&"Win" if win else (&"Loss" if loss else &"Complete"))
	if record and not duel:opening=&"New_Record"
	# Preserve the final release of immediately-scored shots.
	if sport and key in [&"Dart_Throw",&"Bow_Release"]:
		pending.clear()
		then(opening)
	else:play(opening)
	if record and duel:then(&"New_Record")
	elif record and win:then(&"Win")
	elif record and not loss:then(&"Complete")
	if record or win:
		then(&"Applause")
		then(&"Podium")
	then(&"Respect")

func update(view,id,g,dt,over):
	if not over:
		respond(id,g,view.expression)
		dt=maxf(0.,g.time-last_game_time)
		last_game_time=g.time
	draw_pose(view,dt)
	view.age=fmod(elapsed,8.)
	if over:
		view.camera.size=2.37
		view.camera.position=Vector3(0,1.03,6)
	elif sport:
		view.camera.size=2.16
		view.camera.position=Vector3(.13,.98,6)
	else:
		view.camera.size=.96
		view.camera.position=Vector3(0,1.37 if view.index==0 else 1.28,6)
		view.center_portrait(.6)
	view.sync_items(dt)
