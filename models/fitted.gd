extends RefCounted

# Rigged FightKit surfaces baked in the original Jin/Mina bind spaces.
const PATH="res://models/kit/"
const SHADER=preload("res://models/character.gdshader")
var shape=-1
var tag=""
var cloth=preload("res://models/kit/Cloth.res").get_meta("parts")
var art={}
var meshes={}
var pieces={}
var materials={}
var member_belt={}
var body
var hair
var hair_book
var hair_group
var hair_page=-1
var default_hair_atlas
var style_id=0
var face_skin
var eyes
var brows=[]
var active=[]
var current_atlas

func change(v,build):
	var who=["Jin","Mina"][v.index]
	if who!=tag:
		tag=who
		hair_book=load("res://models/hair/"+tag+".res").get_meta("parts")
		hair_group=null
		hair_page=-1
		art=load(PATH+tag+"Art.res").get_meta("parts")
		art.Builds=load(PATH+tag+"Builds.res")
	shape=build
	meshes=load(PATH+tag+str(shape)+".res").get_meta("parts")
	pieces.clear()
	materials.clear()
	body=v.model.find_child("Body")
	body.material_override=null
	if not is_instance_valid(hair):
		hair=v.model.find_child("Hair*",true,false)
		default_hair_atlas=hair.material_override.get_shader_parameter("atlas")
	# Retro_Faces supplies the two brows separately from the textured eyelids.
	brows.clear()
	for key in ["BrowL","BrowR"]:
		var brow=v.model.find_child(key)
		brow.mesh=art[key]
		brows.append(brow)
	# Keep the original skin palette on the skin surface only. Both surfaces
	# share the same Blink track, texture and retro lighting.
	if v.face.material_override!=null:
		face_skin=v.face.material_override
		face_skin.set_shader_parameter("atlas",art.Head)
		v.face.material_override=null
		eyes=ShaderMaterial.new()
		eyes.shader=SHADER
		eyes.set_shader_parameter("part",3)
		eyes.set_shader_parameter("atlas",art.Head)
	v.face.mesh=meshes.face
	v.face.set_surface_override_material(0,face_skin)
	v.face.set_surface_override_material(1,eyes)
	current_atlas=null
	for node in [v.tank,v.shorts,v.pack]+v.sports.get_children():
		var key=str(node.name)
		if key in meshes:node.mesh=meshes[key]

func weight(face,id,lids,jaw,brow):
	if id==0:return
	face.set_blend_shape_value(2*id-1,lids)
	face.set_blend_shape_value(2*id,jaw)
	for node in brows:node.set_blend_shape_value(id-1,brow)

func express(face,e,shut):
	var atlas=e.atlas(art)
	if current_atlas!=atlas:
		current_atlas=atlas
		face_skin.set_shader_parameter("atlas",atlas)
		eyes.set_shader_parameter("atlas",atlas)
	if active.size()!=2 or active[0]!=e.i or active[1]!=e.j:
		for id in active:
			if id!=e.i and id!=e.j:weight(face,id,0.,0.,0.)
		active=[e.i,e.j]
	# A laugh or a wince already has closed lids. Only blink the open part
	# of a transition, without pulling the jaw or brows back to rest.
	var a=0. if e.i in e.CLOSED else shut
	var b=0. if e.j in e.CLOSED else shut
	face.set_blend_shape_value(0,lerpf(a,b,e.lids))
	weight(face,e.i,(1.-a)*(1.-e.lids),1.-e.jaw,1.-e.brow)
	weight(face,e.j,(1.-b)*e.lids,e.jaw,e.brow)

func material(key,part,belt):
	var token=key+str(part)+str(belt)
	if not materials.has(token):
		var m=ShaderMaterial.new()
		m.shader=SHADER
		m.set_shader_parameter("atlas",meshes.skin if key.ends_with("Body") else cloth[key])
		m.set_shader_parameter("part",part)
		materials[token]=[m,part,belt]
	return materials[token][0]

# These belts use a few atlas pixels, not continuous UVs. Derive stable
# coordinates in bind space so the centre stripe and bars follow every pose.
func belt_mesh(source):
	var result=ArrayMesh.new()
	var bounds=source.get_aabb()
	for i in source.get_surface_count():
		var arr=source.surface_get_arrays(i)
		var coords=PackedVector2Array()
		for point in arr[Mesh.ARRAY_VERTEX]:
			coords.append(Vector2((bounds.end.y-point.y)/bounds.size.y,point.x/bounds.size.x+.5))
		arr[Mesh.ARRAY_TEX_UV2]=coords
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
		result.surface_set_name(i,source.surface_get_name(i))
	return result

func attach(v,key,dye=-1):
	if pieces.has(key):
		pieces[key].visible=true
		return
	var inst=MeshInstance3D.new()
	inst.name="Fit_"+key
	inst.skin=v.tank.skin
	inst.skeleton=NodePath("..")
	var linked=not member_belt.is_empty() and key in ["44","45"]
	inst.mesh=belt_mesh(meshes[key]) if linked else meshes[key]
	v.skeleton.add_child(inst)
	for i in inst.mesh.get_surface_count():
		var mat=inst.mesh.surface_get_name(i)
		var part=3 if mat.ends_with("Body") else (6+dye if dye>=0 else 8)
		if linked:part=10 if key=="45" else 9
		inst.set_surface_override_material(i,material(mat,part,key=="45"))
	pieces[key]=inst

func hairstyle(id,shade):
	# The per-style meshes share the original Head bind and the character shader.
	style_id=id if id>=0 and id<hair_book.names.size() else 0
	var material=hair.material_override
	if style_id==0:
		hair.mesh=meshes.hair
		material.set_shader_parameter("atlas",default_hair_atlas)
		return
	var page=floori((style_id-1)/16.)
	if hair_page!=page:
		hair_group=load("res://models/hair/"+tag+str(page)+".res")
		hair_page=page
	hair.mesh=hair_group.get_meta("parts")[(style_id-1)%16]
	var palette=hair_book.classic if tag=="Mina" and style_id<=16 else hair_book.atlases
	# The 13 palette entries match the save IDs and keep the ornaments undyed.
	material.set_shader_parameter("atlas",palette[shade])
	material.set_shader_parameter("custom_tint",false)

func dress(v,build,colors,gear,retro,rank,style,shade):
	if shape!=build or not is_instance_valid(body):
		for inst in pieces.values():
			if is_instance_valid(inst):inst.free()
		change(v,build)
	eyes.set_shader_parameter("retro",retro)
	for inst in pieces.values():inst.visible=false
	var gi=false
	var belt=false
	var gloves=false
	var shirt=0
	var bottom=0
	var kit=[]
	for name in gear:
		if not name.begins_with("K"):continue
		var n=int(name.substr(1))
		kit.append(n)
		if n in [41,42,43]:gi=true
		if n in [44,45]:belt=true
		if n>=1 and n<=5:gloves=true
		if n>=20 and n<=37:shirt=n
		if (n>=13 and n<=19) or n==38:bottom=n
	var body_key="body1" if gloves else "body0"
	if gi:body_key+="_gi"
	elif shirt>=22 and shirt<=29:body_key+="_"+str(shirt)
	var skin=meshes[body_key]
	if body.mesh!=skin:
		body.mesh=skin
		for j in skin.get_surface_count():
			var mat=skin.surface_get_name(j)
			body.set_surface_override_material(j,material(mat,3 if mat.ends_with("Body") else 6,false))
	hairstyle(style,shade)
	hair.visible=48 not in kit
	# The library meshes already close the scalp. The cap and original
	# styles still use the separate skull cap from the base character.
	if style_id==0 or not hair.visible:attach(v,"crown")
	for n in kit:
		if n>=22 and n<=29:continue
		var key=str(n)
		if n in [41,42,43] and not belt:key+="_open"
		attach(v,key,0 if n==shirt else (1 if n==bottom else -1))
	for entry in materials.values():
		var m=entry[0]
		var part=entry[1]
		var tint=colors[3] if part==3 else (colors[part-6] if part in [6,7] else null)
		m.set_shader_parameter("retro",retro)
		m.set_shader_parameter("custom_tint",tint!=null)
		if tint!=null:m.set_shader_parameter("tint",tint)
		if part in [9,10]:
			m.set_shader_parameter("tint",Color(member_belt.color))
			m.set_shader_parameter("belt_line",Color(member_belt.stripe) if member_belt.stripe else Color.TRANSPARENT)
			m.set_shader_parameter("bars",member_belt.gr if member_belt.jj else 0)
		elif entry[2]:m.set_shader_parameter("belt_offset",rank*24./512.)
	v.tank.visible=not gi and shirt==0 and "Tee" not in gear and "Jersey" not in gear
	v.shorts.visible=not gi and bottom==0 and "Hoops" not in gear
