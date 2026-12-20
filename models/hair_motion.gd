extends RefCounted

# Short, length-constrained chains in world space. Each viewport owns its
# particles, and only the hair skin sees the extra joints.
const Rig=preload("res://models/hair_rig.gd")
const GRAVITY=Vector3(0,-9.81,0)
const MAX_STEP=1./120.
var rig=Rig.new()
var skeleton:Skeleton3D
var head:int
var first_bone:int
var first_bind:int
var bind:Transform3D
var inverse_bind:Transform3D
var last:Transform3D
var active=false
var nodes=PackedVector3Array()
var speed=PackedVector3Array()
var chains=[]
# Per-joint rest data is immutable until the selected hairstyle changes.
var axes=PackedVector3Array()
var lengths=PackedFloat64Array()
var slopes=PackedFloat64Array()
var last_step=0.
var bag_depth=0.
var bag_slope=0.
var chest:int
var chest_bind:Transform3D
var bag_shift=0.

func setup(sk:Skeleton3D,hair:MeshInstance3D):
	skeleton=sk
	var skin:Skin=hair.skin.duplicate()
	first_bone=sk.get_bone_count()
	first_bind=skin.get_bind_count()
	head=sk.find_bone("Head")
	chest=sk.find_bone("Chest")
	chest_bind=skin.get_bind_pose(chest)
	bind=skin.get_bind_pose(head)
	inverse_bind=bind.affine_inverse()
	for i in Rig.BONES:
		var bone=sk.add_bone("HairSpring"+str(i))
		sk.set_bone_parent(bone,head)
		sk.set_bone_rest(bone,Transform3D.IDENTITY)
		skin.add_bind(bone,bind)
	hair.skin=skin
	nodes.resize(Rig.BONES)
	speed.resize(Rig.BONES)
	axes.resize(Rig.BONES)
	lengths.resize(Rig.BONES)
	slopes.resize(Rig.BONES)

func fit(hair:MeshInstance3D,sex:int,id:int,bag:MeshInstance3D):
	bag_depth=-bag.mesh.get_aabb().position.z if bag else 0.
	bag_slope=clampf((bag_depth-.095)/.21,.32,1.38)
	if rig.source!=hair.mesh:
		rig.build(hair.mesh,sex,id,head,first_bind)
		chains.clear()
		last_step=0.
		for g in rig.guides:
			if g==null:continue
			var length=rig.ends[g.region]
			var longness=smoothstep(.05,.315,length)
			# A longer, less constrained lock responds later and swings further.
			g.spring=lerpf(610.,185.,longness)/g.looseness
			g.damping=lerpf(17.,9.,longness)/sqrt(g.looseness)
			g.cone=lerpf(.24,.4,longness)*g.looseness
			g.first=g.region*Rig.LINKS
			for j in g.steps:
				var key:int=g.first+j
				var rest:Vector3=g.points[j+1]-g.points[j]
				lengths[key]=rest.length()
				axes[key]=rest/lengths[key]
				slopes[key]=tan(g.cone*(.42+.78*(j+1.)/g.steps))
			chains.append(g)
		active=false
	hair.mesh=rig.weighted
	if not hair.visible:active=false

func restart(frame:Transform3D):
	last=frame
	active=true
	speed.fill(Vector3.ZERO)
	for g in chains:
		for j in g.steps:
			var key:int=g.first+j
			nodes[key]=frame*g.points[j+1]
			skeleton.set_bone_pose(first_bone+key,Transform3D.IDENTITY)

func advance(dt:float,lift:float=0.,wind:float=0.):
	var frame=skeleton.global_transform*skeleton.get_bone_global_pose(head)*bind
	# Remove small animation scale changes around the skull, not the feet.
	var pivot=Vector3(0,rig.base,0)
	var anchor=frame*pivot+Vector3.UP*lift
	if bag_depth>0.:
		# The top of the pack follows the chest, including the forward lean
		# of a runner. Account for its displacement relative to the neck.
		var at=Vector3(0,rig.base-.22,-bag_depth)
		var body=skeleton.global_transform*skeleton.get_bone_global_pose(chest)*chest_bind
		bag_shift=clampf((frame.affine_inverse()*(body*at)).z-at.z,-.06,.06)
	frame.basis=frame.basis.orthonormalized()
	frame.origin=anchor-frame.basis*pivot
	if not active or dt>.18 or (last*pivot).distance_to(anchor)>.6:
		restart(frame)
		return
	if dt<=0.:return
	var count=clampi(ceili(dt/MAX_STEP),1,22)
	var step=dt/count
	if step!=last_step:
		last_step=step
		for g in chains:g.decay=exp(-g.damping*step)
	var start=last*pivot
	var force=GRAVITY-frame.basis.z*wind
	for n in count:
		var t=float(n+1)/count
		var basis=last.basis.slerp(frame.basis,t)
		var pose=Transform3D(basis,start.lerp(anchor,t)-basis*pivot)
		var inverse=basis.transposed()
		for g in chains:
			solve(g,pose,inverse,step,force,n+1==count)
	last=frame

func solve(g:Dictionary,pose:Transform3D,inverse:Basis,dt:float,force:Vector3,write_pose:bool):
	var points:PackedVector3Array=g.points
	var region:int=g.region
	var decay:float=g.decay
	var stiffness:float=g.spring
	var start=points[0]
	var rotation=Basis.IDENTITY
	for j in g.steps:
		var key:int=g.first+j
		var end=points[j+1]
		var rest=end-points[j]
		var length=lengths[key]
		var axis=axes[key]
		var goal=pose*(start+rest.lerp(rotation*rest,.62))
		var velocity=(speed[key]+((goal-nodes[key])*stiffness+force)*dt)*decay
		var predicted=inverse*(nodes[key]+velocity*dt-pose.origin)
		var aim=predicted-start
		# Project into the allowed bending cone and restore segment length.
		var lateral=aim-axis*aim.dot(axis)
		var forward=maxf(.35*length,aim.dot(axis))
		var delta=(axis+(lateral/forward).limit_length(slopes[key])).normalized()*length
		if j>0:
			# Bound curvature relative to the preceding link as well, so
			# the loose end cannot fold into a sharp V on a rapid reversal.
			var relative=rotation*axis
			var across=delta-relative*relative.dot(delta)
			delta=(relative+across.limit_length(.32*length)/length).normalized()*length
		var p=start+delta
		# Keep the inside of the curtain off the nape, ears and shoulders.
		if region==Rig.BACK or (region>=Rig.TAIL_R and end.z<-.1):
			p.z=minf(p.z,end.z+.021)
			var over_pack=region==Rig.BACK or absf(end.x)<.14
			if over_pack and bag_depth>0. and p.y<rig.base-.035:
				# A sloping shoulder and vertical back approximate the pack
				# silhouette. Project out, then re-enforce the strand length.
				var margin=.022 if region==Rig.BACK else .042
				var depth=bag_depth+margin-bag_shift
				var slope=clampf(bag_slope-bag_shift/.21,.22,1.5)
				var ramp=.095+(rig.base-.028-p.y)*slope
				if p.z> -minf(ramp,depth):
					if ramp<depth:
						p+=Vector3(0,slope,-1)*(p.z+ramp)/(1.+slope*slope)
					else:p.z=-depth
		elif region==Rig.LEFT or region==Rig.RIGHT:
			var side=signf(end.x)
			p.x=side*maxf(p.x*side,absf(end.x)-.017)
			if end.z>.09:p.z=maxf(p.z,end.z-.018)
		elif region==Rig.FRINGE:
			p.z=maxf(p.z,end.z-.006)
		delta=(p-start).normalized()*length
		rotation=Basis(Quaternion(axis,delta/length))
		if write_pose:
			# Rotate around the simulated joint in mesh space, then change
			# coordinates to the original head's bind frame.
			var deformation=Transform3D(rotation,start-rotation*points[j])
			skeleton.set_bone_pose(first_bone+key,bind*deformation*inverse_bind)
		start+=delta
		var next=pose*start
		speed[key]=((next-nodes[key])/dt).limit_length(4.8)
		nodes[key]=next
