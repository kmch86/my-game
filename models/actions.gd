extends RefCounted

# One controller per round. Blender supplies in-place poses, the game owns
# movement, input, jump height and collision timing.
const LIBRARIES=[preload("res://models/JinMoves.res"),preload("res://models/MinaMoves.res")]
var m
var rig:Skeleton3D
var library:Resource
var joints:PackedInt32Array
var pelvis:int
var stride_length:float
var hit_at=-10.
var hit_sign=1.
var last_x=180.
var last_time=-1.
var last_step=-10.
var travel=0.
var side=0.
var brake_at=-10.
var turn_at=-10.
var started=-10.
var moving=false
var upper=PackedByteArray()
var active_clip=&""
var active_frame=0.

func data_for(key):
	return library.get_meta(key)

func marker(key,event):
	return data_for(key).events[event]

func perform(key,frame,face=null,weight=1.,upper_only=false):
	var data=data_for(key)
	active_clip=key
	active_frame=fposmod(frame,data.last) if data.loop else clampf(frame,0.,data.last)
	clip(key,active_frame/data.last,weight,upper_only)
	if face and not face.authored:face.track(data.face,active_frame)

func _init(motion,sex):
	m=motion
	rig=m.rig
	library=LIBRARIES[sex]
	joints=library.get_meta("joints")
	pelvis=m.bones["Pelvis"]
	for joint in joints:
		var ancestor=joint
		while ancestor>=0 and ancestor!=m.bones["Spine.01"]:
			ancestor=rig.get_bone_parent(ancestor)
		upper.append(int(ancestor>=0))
	stride_length=.38 if sex==0 else .35

# Sample only the 30 deform joints. Keep the IK controls, face, hair springs
# and root independent. Weights blend from the base sampled this same frame.
func clip(key:StringName,phase:float,weight:=1.,upper_only:=false):
	if weight<=0.:return
	var data:Dictionary=library.get_meta(key)
	var frames:PackedVector4Array=data.rots
	var hips:PackedVector3Array=data.hips
	var t=clampf(phase,0.,1.)*data.last
	var i=floori(t)
	var j=mini(i+1,data.last)
	var a=i*joints.size()
	var b=j*joints.size()
	var pos=hips[i].lerp(hips[j],t-i)
	if weight<1.:pos=rig.get_bone_pose_position(pelvis).lerp(pos,weight)
	if not upper_only:rig.set_bone_pose_position(pelvis,pos)
	for k in joints.size():
		if upper_only and not upper[k]:continue
		var v=frames[a+k]
		var w=frames[b+k]
		var q=Quaternion(v.x,v.y,v.z,v.w).slerp(Quaternion(w.x,w.y,w.z,w.w),t-i)
		if weight<1.:q=rig.get_bone_pose_rotation(joints[k]).slerp(q,weight)
		rig.set_bone_pose_rotation(joints[k],q)

func sprint(cycle,contact=1.):
	# Right foot contact through recovery spans half a 36-frame stride.
	var frame=contact*18.
	if frame<4.:clip(&"Run_Land",frame/4.)
	elif frame<18.:clip(&"Run_Recover",(frame-4.)/14.)
	else:clip(&"Sprint_Loop",fposmod(cycle,1.))

func leap(cycle,elapsed,phase,long_jump=false):
	# The takeoff plays immediately without delaying the gameplay impulse.
	var push=.095
	if elapsed<push:
		sprint(cycle)
		clip(&"Run_Takeoff",.45+.55*elapsed/push,smoothstep(0.,.072,elapsed))
		return
	var air=phase
	if phase<.5:
		var duration=elapsed/maxf(phase,.001)
		air=.5*(elapsed-push)/maxf(duration*.5-push,.01)
	var frame=air*32.
	if frame<13.:clip(&"Run_Rise",frame/13.)
	elif frame<19.:clip(&"Run_Apex",(frame-13.)/6.)
	else:clip(&"Run_Fall",(frame-19.)/13.)
	if long_jump and phase>.60:
		perform(&"Long_Reach",marker(&"Long_Reach","heels")*(phase-.60)/.4,null,smoothstep(.60,.73,phase))

func lean(key,pitch,roll,weight):
	var bone=m.bones[key]
	var original=rig.get_bone_pose_rotation(bone)
	m.aim(key,pitch,roll)
	rig.set_bone_pose_rotation(bone,original.slerp(rig.get_bone_pose_rotation(bone),weight))

func settle(cycle,elapsed,valid):
	if valid:
		perform(&"Long_Land",elapsed*60.)
		return
	if elapsed<.14:
		sprint(cycle)
		clip(&"Jump_Land",elapsed/.14,smoothstep(0.,.105,elapsed))
	else:clip(&"Jump_Recover",(elapsed-.14)/.43)

func hit(now,direction=1.):
	hit_at=now
	hit_sign=-1. if direction<0 else 1.

func recoil(now,strength=1.):
	var age=now-hit_at
	if age<0. or age>=.44:return
	var amount=strength*smoothstep(0.,.055,age)*(1.-smoothstep(.15,.44,age))
	if age<.135:clip(&"Hit",age/.135,amount)
	else:clip(&"Hit_Recover",(age-.135)/.305,amount)
	lean("Head",.24,.32*hit_sign,.5*amount)

func stumble(now,face,fatal):
	var age=now-hit_at
	var duration=.30 if fatal else .54
	if age<0. or age>=duration:return
	var f=age/duration
	perform(&"Stumble",data_for(&"Stumble").last*f,face,smoothstep(.04,.22,f)*(1.-smoothstep(.70,1.,f)))

func lateral(now,x,height):
	# Direct drags can cross the whole board in one frame. Clamp only the
	# cadence, never the position or input. Decelerate at the last planted step.
	var dx=x-last_x
	var dt=clampf(now-last_time,0.,.08)
	last_time=now
	last_x=x
	if absf(dx)>.015:
		var dir=signf(dx)
		if dir!=side or not moving:
			if moving or (now-brake_at<.11 and side!=dir):
				turn_at=now
			else:
				started=now-.024
				turn_at=-10.
			travel=0.
		side=dir
		moving=true
		last_step=now
		var meters=absf(dx)*2.01/height
		travel=fposmod(travel+minf(meters/stride_length,3.8*maxf(dt,.008)),1.)
	elif moving and now-last_step>.033:
		moving=false
		brake_at=last_step+.033

	var age=now-brake_at
	var step_key=&"Step_L" if side<0. else &"Step_R"
	if moving:
		var weight=smoothstep(0.,.08,now-started)
		if weight<1.:clip(&"Jump_Takeoff",0.)
		clip(step_key,travel,weight)
		var turn=(now-turn_at)/.19
		if turn<1.:
			clip(&"Turn_RL" if side<0. else &"Turn_LR",turn,1.-smoothstep(.65,1.,turn))
	elif age<.34:
		if age<.056:clip(step_key,travel)
		clip(&"Brake_L" if side<0. else &"Brake_R",age/.34,smoothstep(0.,.056,age))
	else:clip(&"Jump_Takeoff",0.)
	recoil(now)

func vertical(now,velocity,sway,since_contact):
	# Rebound is instantaneous in the simulation. Show compression during
	# the first part of ascent. Fall ends near the next platform's elevation.
	if since_contact<.16 and since_contact==now:clip(&"Jump_Takeoff",since_contact/.16)
	elif since_contact<.07:clip(&"Jump_Land",since_contact/.07)
	elif since_contact<.16:clip(&"Jump_Takeoff",(9.+8.*(since_contact-.07)/.09)/17.)
	elif velocity>100.:clip(&"Jump_Rise",(365.-velocity)/265.)
	elif velocity> -100.:clip(&"Jump_Apex",(100.-velocity)/200.)
	else:clip(&"Jump_Fall",(-velocity-100.)/218.)
	if absf(sway)>.01:
		lean("Chest",.14,-.31*sway,.52*absf(sway))
		lean("Head",-.11,-.23*sway,.63*absf(sway))
