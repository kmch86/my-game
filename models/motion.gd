extends RefCounted

var rig:Skeleton3D
var bones={}
var rest=[]
var feet=[]
var binds={}
var poses:Array[Transform3D]=[]
var stance=0.0

func _init(skeleton:Skeleton3D,body:MeshInstance3D):
	rig=skeleton
	poses.resize(rig.get_bone_count())
	for i in rig.get_bone_count():
		bones[rig.get_bone_name(i)]=i
		rest.append(rig.get_bone_global_rest(i).basis.orthonormalized())
	# Bring the ankles to the same comfortable spacing on both rigs.
	var hip=rig.get_bone_global_rest(bones["Thigh.L"]).origin
	var ankle=rig.get_bone_global_rest(bones["Foot.L"]).origin
	stance=atan2(.077-ankle.x,hip.y-ankle.y)
	# Cache the vertices of the soles, removing duplicates at UV seams.
	var arrays=body.mesh.surface_get_arrays(0)
	var seen={}
	for i in arrays[Mesh.ARRAY_VERTEX].size():
		var p=arrays[Mesh.ARRAY_VERTEX][i]
		if p.y>.069 or seen.has(p):continue
		seen[p]=true
		var weights=[]
		for j in 4:
			var w=arrays[Mesh.ARRAY_WEIGHTS][4*i+j]
			if w<.0001:continue
			var slot=arrays[Mesh.ARRAY_BONES][4*i+j]
			var bone=body.skin.get_bind_bone(slot)
			binds[bone]=body.skin.get_bind_pose(slot)
			weights.append([bone,w])
		feet.append([p,weights])

func floor_height():
	var base=rig.global_transform
	for b in binds:poses[b]=base*rig.get_bone_global_pose(b)*binds[b]
	var low=INF
	for pt in feet:
		var y=0.0
		for influence in pt[1]:
			y+=(poses[influence[0]]*pt[0]).y*influence[1]
		low=minf(y,low)
	return low

func aim(key,pitch,roll=0.0,yaw=0.0):
	var i=bones[key]
	var parent=rig.get_bone_global_pose(rig.get_bone_parent(i)).basis.orthonormalized()
	var delta=Basis.from_euler(Vector3(pitch,yaw,roll))
	rig.set_bone_pose_rotation(i,(parent.transposed()*delta*rest[i]).get_rotation_quaternion())

func legs(side,angles,roll):
	var suffix=".L" if side>0 else ".R"
	aim("Thigh"+suffix,angles.x,side*roll)
	aim("Shin"+suffix,angles.y,side*roll)
	aim("Foot"+suffix,angles.z,0,-side*.17)

func arms(side,upper,lower,spread,wrist):
	var suffix=".L" if side>0 else ".R"
	aim("UpperArm"+suffix,upper,-side*.06)
	aim("Forearm"+suffix,lower,side*spread)
	aim("Hand"+suffix,lower,side*wrist)
	aim("Fingers.01"+suffix,lower,side*(wrist-.85))
	aim("Fingers.02"+suffix,lower,side*(wrist-1.75))

func skip(t,lift,windup):
	var orbit=cos(TAU*t)
	var bend=.075+.255*lift+.21*windup
	aim("Spine.01",.025+.065*lift+.10*windup)
	aim("Head",.02-.03*lift)
	for side in [1,-1]:
		legs(side,Vector3(-bend,bend,.32*lift),stance)
		arms(side,.25,-.88+.23*orbit,.63-.16*orbit,1.10-.17*orbit)

func palm(suffix):
	var hand=rig.get_bone_global_pose(bones["Hand"+suffix]).origin
	var fingers=rig.get_bone_global_pose(bones["Fingers.01"+suffix]).origin
	return rig.global_transform*hand.lerp(fingers,.81)
