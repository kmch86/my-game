extends SubViewport

# Converted from the original Jin V23 / Mina V27 wardrobe, set 01.
const BASES=[preload("res://models/Jin.scn"),preload("res://models/Mina.scn")]
const EQUIPMENT=preload("res://models/gear.scn")
const PACKS=[preload("res://models/JinPack.res"),preload("res://models/MinaPack.res")]
const SPORTS=[preload("res://models/JinSports.scn"),preload("res://models/MinaSports.scn")]
const Motion=preload("res://models/motion.gd")
const CHARACTER=preload("res://models/character.gdshader")
const PREVIEW_SIZE=Vector2i(640,720)
const CAMERA_HEIGHT=2.01
const CAMERA_CENTER=Vector3(0,.89,6)
var turn=0.0
var age=0.0
var index=-1
var model
var skeleton
var player
var items
var layers={}
var accessories={}
var pack_material
var anchor={}
var head_rest_inverse:Transform3D
var visible_parts:Array[Node3D]=[]
var part_offsets:Array[Transform3D]=[]
var blink
var face
var camera
var pack
var motion
var performance
var hair_motion
var game_seconds=-1.
var sports
var tank
var shorts
var fitted=preload("res://models/fitted.gd").new()
var expression=preload("res://models/expressions.gd").new()

func setup():
	size=PREVIEW_SIZE
	transparent_bg=true
	own_world_3d=true
	msaa_3d=Viewport.MSAA_2X
	render_target_update_mode=SubViewport.UPDATE_DISABLED
	camera=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	frame_character()
	add_child(camera)
	camera.current=true
	for pos in [Vector3(4,5,6),Vector3(-3,1,1)]:
		var light=DirectionalLight3D.new()
		add_child(light)
		light.position=pos
		light.look_at(Vector3.ZERO,Vector3.UP)
		light.light_energy=1.4 if pos.x>0 else .62
	items=EQUIPMENT.instantiate()
	add_child(items)
	# Cache overrides so switching the style never modifies the shared scenes.
	for mesh in items.find_children("*","MeshInstance3D",true,false):
		accessories[mesh]=[]
		for i in mesh.mesh.get_surface_count():
			var source=mesh.mesh.surface_get_material(i)
			var material=ShaderMaterial.new()
			material.shader=CHARACTER
			material.set_shader_parameter("part",4)
			material.set_shader_parameter("tint",source.albedo_color)
			material.set_shader_parameter("sheen",source.metallic*.7)
			accessories[mesh].append(material)
	pack_material=ShaderMaterial.new()
	pack_material.shader=CHARACTER
	pack_material.set_shader_parameter("part",5)

func load_base(sex):
	if model:model.free()
	index=sex
	model=BASES[index].instantiate()
	add_child(model)
	skeleton=model.find_child("Skeleton3D")
	motion=Motion.new(skeleton,model.find_child("Body"))
	performance=preload("res://models/performance.gd").new(motion,sex)
	head_rest_inverse=skeleton.get_bone_global_rest(motion.bones["Head"]).affine_inverse()
	hair_motion=preload("res://models/hair_motion.gd").new()
	hair_motion.setup(skeleton,model.find_child("Hair*",true,false))
	player=model.find_child("AnimationPlayer")
	player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for key in player.get_animation_list():
		if key.begins_with("Face"):blink=player.get_animation(key)
		else:player.play(key)
	layers.clear()
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		var m=mesh.mesh.surface_get_material(0)
		if not m.albedo_texture:
			var brow=StandardMaterial3D.new()
			brow.albedo_color=Color("10142a")
			brow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			brow.cull_mode=BaseMaterial3D.CULL_DISABLED
			mesh.material_override=brow
			continue
		if str(mesh.name).begins_with("Face"):face=mesh
		var part=3
		if mesh.name=="Ribtank":part=0
		elif mesh.name=="Trackshorts":part=1
		elif str(mesh.name).begins_with("Hair"):part=2
		var material=ShaderMaterial.new()
		material.shader=CHARACTER
		material.set_shader_parameter("atlas",m.albedo_texture)
		material.set_shader_parameter("part",part)
		mesh.material_override=material
		layers[material]=part
	# Each strap uses the skin weights of the surface underneath it.
	pack=MeshInstance3D.new()
	pack.name="Pack"
	pack.mesh=PACKS[index]
	pack.skin=model.find_child("Ribtank").skin
	pack.skeleton=NodePath("..")
	skeleton.add_child(pack)
	tank=model.find_child("Ribtank")
	shorts=model.find_child("Trackshorts")
	sports=SPORTS[index].instantiate()
	skeleton.add_child(sports)
	for piece in sports.get_children():
		piece.skin=tank.skin
		piece.skeleton=NodePath("../..")
		var material=ShaderMaterial.new()
		material.shader=CHARACTER
		material.set_shader_parameter("part",5)
		material.set_shader_parameter("cut",["Tee","Jersey","Tights","Hoops"].find(str(piece.name))+1)
		piece.material_override=material
	var female=sex==1
	var eye=1.449 if female else 1.536
	var skull=1.59 if female else 1.715
	anchor={
		"Crown":[Vector3(0,skull-.016,0),Vector3(.19,.18,.19)],
		"Phones":[Vector3(0,eye-.004,0),Vector3(.158 if female else .137,.17 if female else .19,.163)],
		"Star":[Vector3(0,eye+.075,.017),Vector3(.164,.164,.164)],
		"Specs":[Vector3(0,eye,.009),Vector3(.145,.135,.18)],
		"Shades":[Vector3(0,eye,.009),Vector3(.145,.135,.18)]}

func dress_profile(account,gear,resolution):
	fitted.member_belt=account.belt
	var look=account.appearance()
	dress(account.data.sex,account.colors(),gear,account.data.retro,resolution,account.shape(),
		look.belt_rank,look.get("hair",0),look.colors[2])

func dress(sex,colors,gear,retro=true,resolution=PREVIEW_SIZE,build=2,rank=0,style=0,shade=0):
	# Keep the current look until the new files arrive (web only).
	var tag=["Jin","Mina"][sex]
	for path in ["res://models/hair/"+tag+".res","res://models/kit/"+tag+"Art.res","res://models/kit/"+tag+str(build)+".res"]:
		if not (ResourceLoader.has_cached(path) or ResourceLoader.exists(path)):return
	if style>0:
		var page="res://models/hair/"+tag+str((style-1)/16)+".res"
		if not (ResourceLoader.has_cached(page) or ResourceLoader.exists(page)):return
	if size!=resolution:size=resolution
	if sex!=index:load_base(sex)
	for m in layers:
		var color=colors[layers[m]]
		m.set_shader_parameter("retro",retro)
		m.set_shader_parameter("custom_tint",color!=null)
		if color!=null:m.set_shader_parameter("tint",color)
	visible_parts.clear()
	part_offsets.clear()
	for part in items.get_children():
		part.visible=part.name in gear
		if part.visible:
			var placement=anchor[part.name]
			visible_parts.append(part)
			part_offsets.append(Transform3D(Basis.from_scale(placement[1]),placement[0]))
	for mesh in accessories:
		for i in accessories[mesh].size():
			mesh.set_surface_override_material(i,accessories[mesh][i] if retro else null)
	pack.material_override=pack_material if retro else null
	pack.visible="Pack" in gear
	fitted.dress(self,build,colors,gear,retro,rank,style,shade)
	var bag=pack if pack.visible else null
	for key in ["46","47"]:
		if fitted.pieces.has(key) and fitted.pieces[key].visible:bag=fitted.pieces[key]
	hair_motion.fit(fitted.hair,sex,fitted.style_id,bag)
	for piece in sports.get_children():
		piece.visible=str(piece.name) in gear
		if not piece.visible:continue
		var m=piece.material_override
		var cut=m.get_shader_parameter("cut")
		var dye=colors[0 if cut<=2 else 1]
		m.set_shader_parameter("retro",retro)
		m.set_shader_parameter("custom_tint",cut!=0 and dye!=null)
		if dye!=null:m.set_shader_parameter("tint",dye)
	animate(0)

func frame_character(magnification=1.0,offset=Vector2.ZERO):
	camera.size=CAMERA_HEIGHT/magnification
	camera.position=CAMERA_CENTER+Vector3(offset.x,-offset.y,0)*CAMERA_HEIGHT
	render_target_update_mode=SubViewport.UPDATE_ONCE

func center_portrait(weight=1.,offset_x=0.):
	# Track the head's side-to-side sway without removing the breathing motion.
	var head=skeleton.get_bone_global_pose(motion.bones["Head"])
	camera.position.x=lerpf(CAMERA_HEIGHT*offset_x,(skeleton.global_transform*head.origin).x,weight)

func begin_play(account,skipping):
	frame_character()
	# Starting via a keyboard shortcut may bypass closing the inventory preview.
	dress_profile(account,account.worn(),Vector2i(448,504) if skipping else Vector2i(256,288))
	skeleton.reset_bone_poses()
	model.rotation.y=0.0 if skipping else 1.32

	game_seconds=-1.
	hair_motion.active=false

func pose_ready(seconds,lift=0.,wind=0.):
	age=fmod(seconds,8.0)
	model.position=Vector3.ZERO
	model.position.y=-motion.floor_height()
	var elapsed=seconds-game_seconds if game_seconds>=0. else 0.
	game_seconds=seconds
	sync_items(elapsed,lift,wind)

func screen_rect(foot:Vector2,h:float):
	var w=h*float(size.x)/size.y
	return Rect2(foot-Vector2(w*.5,h*(.5+camera.position.y/camera.size)),Vector2(w,h))

func joint(key,rect):
	var point=skeleton.global_transform*skeleton.get_bone_global_pose(motion.bones[key]).origin
	return rect.position+rect.size*camera.unproject_position(point)/Vector2(size)

func grip(suffix,rect):
	var pixel=camera.unproject_position(motion.palm(suffix))
	return rect.position+rect.size*pixel/Vector2(size)

func animate(dt,physics_dt=-1.,lobby_idle=null):
	if game_seconds>=0.:
		hair_motion.active=false
		game_seconds=-1.
	age=fmod(age+dt,8.0)
	if not model:return
	model.rotation.y=turn
	model.position=Vector3.ZERO
	# Both tracks start on Blender frame 1 at 20 fps, with frame 161 closing the loop.
	if lobby_idle==null:player.seek(age+.05,true)
	else:performance.lobby(self,dt,lobby_idle)
	sync_items(dt if physics_dt<0. else physics_dt)

func sync_items(dt,lift=0.,wind=0.):
	if fitted.hair.visible:hair_motion.advance(dt,lift,wind)
	var shut=blink.blend_shape_track_interpolate(0,age+.05) if blink else 0.
	fitted.express(face,expression,clampf(shut,0.,1.))
	if not visible_parts.is_empty():
		var offset=skeleton.get_bone_global_pose(motion.bones["Head"])*head_rest_inverse
		var base=skeleton.global_transform
		var pose=base*offset*base.affine_inverse()*model.global_transform
		for i in visible_parts.size():
			visible_parts[i].global_transform=pose*part_offsets[i]
	render_target_update_mode=SubViewport.UPDATE_ONCE

