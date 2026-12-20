extends RefCounted

# Generate a skin from the active haircut in the same metre-based bind space
# as the head. Never edit the mesh or Skin shared by the lobby and portrait.
enum { BACK, RIGHT, LEFT, FRINGE, CROWN, TAIL_R, TAIL_L, REGIONS }
const LINKS=3
const BONES=REGIONS*LINKS
var guides=[]
var source:Mesh
var weighted:ArrayMesh
var base:float
var style:int
var female:bool
var pony:bool
var twins:bool
var updo:bool
var crop:bool
var ends:PackedFloat32Array
var roots:PackedVector3Array

func setup_regions(sex:int,id:int):
	female=sex==1
	style=id
	pony=female and id in [9,29,40,43]
	twins=female and id in [10,41,42,44]
	updo=id in [11,12,15,16,30,32,37,47,48] if female else id in [9,56,64,158]
	crop=not female and id in [1,54,57,71,73,127,129,130]
	base=1.467 if female else 1.559
	roots=PackedVector3Array([
		Vector3(0,base-.01,-.092),
		Vector3(.09,base,.038),Vector3(-.09,base,.038),
		Vector3(0,base+.075,.088),Vector3(0,base+.078,0),
		Vector3(.139,base+.046,-.06),Vector3(-.139,base+.046,-.06)])
	if pony:
		roots[TAIL_R]=Vector3(0,1.55,-.168)
		if id==40:roots[TAIL_R]=Vector3(0,1.445,-.138)
		if id==43:roots[TAIL_R]=Vector3(.06,1.493,-.16)
	if twins and id==42:
		roots[TAIL_R]=Vector3(.129,1.451,-.02)
		roots[TAIL_L]=Vector3(-.129,1.451,-.02)
	if twins and id==41:roots[TAIL_R]=Vector3(.147,1.542,-.042)
	ends.resize(REGIONS)
	ends.fill(0.)

# A vertex can interpolate two neighbouring zones. Its distance along
# each guide selects up to two joints, so the total fits four skin weights.
func classify(p:Vector3)->Vector3:
	var x=absf(p.x)
	var side=RIGHT if p.x>0. else LEFT
	var h=p.y-base
	var rear=-p.z
	# A curving tail can cross the cheek or centre line far below the tie.
	# Expand the catchment below the ears to keep its entire cross-section
	# (including the inward-curled tips and ties) on the same guide.
	if pony:
		var fall=smoothstep(.074,.147,-h)
		var tied=smoothstep(.112-.083*fall,.154-.094*fall,rear)
		if tied>0.:return Vector3(TAIL_R,-1,tied)
	if twins and (style!=41 or p.x>0.):
		var fall=smoothstep(-.01,.11,-h)*smoothstep(-.045,.07,rear)
		var tied=smoothstep(.11-.045*fall,.144-.057*fall,x)
		if h<-.095 and rear>.095:tied=1.
		if tied>0.:return Vector3(TAIL_R if p.x>0. else TAIL_L,-1,tied)
	if h<0.:
		var back=smoothstep(.008,.087,rear+.04*(1.-smoothstep(.04,.088,x)))
		if updo and rear>.07:return Vector3(-1,0,0)
		return Vector3(side,BACK,back)
	if h<.075 and p.z>.082:
		return Vector3(FRINGE,-1,smoothstep(.082,.115,p.z))
	if not updo and h>.092:
		return Vector3(CROWN,-1,smoothstep(.092,.139,h))
	return Vector3(-1,0,0)

func depth(region:int,y:float)->float:
	return y-roots[region].y if region==CROWN else roots[region].y-y

# Each guide follows the cut. Braids in front of the shoulders, trailing
# ponytails and the back curtain have different rest directions.
func guide(region:int):
	var root=roots[region]
	var length=ends[region]
	var side=signf(root.x)
	var extra=smoothstep(.075,.26,length)
	var tip=root+Vector3.DOWN*length
	var bend=Vector3.ZERO
	var looseness=1.
	match region:
		BACK:
			tip.z-=.025+.046*extra
			bend.z=-.021*extra
		RIGHT,LEFT:
			tip.x+=side*.018
			tip.z+=.015+.11*extra
			bend.x=side*.014*extra
			if female and style in [13,14,31,38]:looseness=.9
		FRINGE:
			tip.z+=.038
			looseness=.46
		CROWN:
			tip.y=root.y+length
			tip.z=.021
			looseness=.34
		TAIL_R,TAIL_L:
			looseness=1.22
			if pony:
				tip.z=-.235 if style in [9,29] else -.186
				bend.z=-.021
				if style==43:
					tip.x=.093
					bend.x=.05
			else:
				tip.z=-.155
				tip.x=side*.17
				bend.x=side*.016
				if style==42:tip.z=-.016
				if style==41:tip.x=.2
	if crop:looseness*=.26
	var steps=clampi(ceili(length/.092),1,LINKS)
	var points=PackedVector3Array()
	for j in steps+1:
		var t=float(j)/steps
		points.append(root.lerp(tip,t)+bend*4.*t*(1.-t))
	return {"points":points,"looseness":looseness,"steps":steps,"region":region}

func influence(bones:PackedInt32Array,weights:PackedFloat32Array,k:int,head:int,start:int,
		region:int,p:Vector3,amount:float):
	if amount<=0.:return
	if region<0 or guides[region]==null:
		bones[k]=head
		weights[k]=amount
		return
	var steps:int=guides[region].steps
	var d=depth(region,p.y)
	var fade=.075
	match region:
		TAIL_R,TAIL_L:fade=.07
		FRINGE:fade=.058
		CROWN:fade=.078
		BACK:fade=.107
	# The inner cap and pinned roots keep their original head weights.
	var free=smoothstep(.005,fade,d)
	if crop:free*=.28
	var bone=start+region*LINKS
	if free<1.:
		bones[k]=head
		weights[k]=amount*(1.-free)
		bones[k+1]=bone
		weights[k+1]=amount*free
	else:
		var u=clampf((d-fade)/maxf(.01,ends[region]-fade)*steps,0.,steps-1.)
		var j=floori(u)
		bones[k]=bone+j
		weights[k]=amount*(1.-(u-j))
		bones[k+1]=bone+mini(j+1,steps-1)
		weights[k+1]=amount*(u-j)

func build(mesh:Mesh,sex:int,id:int,head:int,start:int):
	source=mesh
	setup_regions(sex,id)
	var arrays=mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var zones=PackedVector3Array()
	zones.resize(vertices.size())
	for i in vertices.size():
		var p=vertices[i]
		var zone=classify(p)
		zones[i]=zone
		var a=int(zone.x)
		var b=int(zone.y)
		if a>=0 and (b<0 or zone.z<.95):ends[a]=maxf(ends[a],depth(a,p.y))
		if b>=0 and a>=0 and zone.z>.05:ends[b]=maxf(ends[b],depth(b,p.y))
	guides.resize(REGIONS)
	for r in REGIONS:
		guides[r]=guide(r) if ends[r]>.014 else null
	var bones=PackedInt32Array()
	var weights=PackedFloat32Array()
	bones.resize(vertices.size()*4)
	weights.resize(vertices.size()*4)
	for i in vertices.size():
		var z=zones[i]
		var blend=z.z if z.y>=0 else 1.-z.z
		influence(bones,weights,i*4,head,start,int(z.x),vertices[i],1.-blend)
		influence(bones,weights,i*4+2,head,start,int(z.y),vertices[i],blend)
	arrays[Mesh.ARRAY_BONES]=bones
	arrays[Mesh.ARRAY_WEIGHTS]=weights
	weighted=ArrayMesh.new()
	weighted.resource_name=mesh.resource_name
	weighted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
