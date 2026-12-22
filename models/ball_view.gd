extends SubViewport
# One orthographic ball per active round. Its projection never feeds back into physics.
const SCENES={
	30:preload("res://models/props/basketball.glb"),
	33:preload("res://models/props/bowling_ball.glb"),
	35:preload("res://models/props/soccer.glb")
}
var model:Node3D
var last_angle=INF

func setup(id):
	size=Vector2i(96,96)
	own_world_3d=true
	transparent_bg=true
	render_target_update_mode=SubViewport.UPDATE_ONCE
	var lens=Camera3D.new()
	lens.projection=Camera3D.PROJECTION_ORTHOGONAL
	lens.size=2.05
	lens.position.z=4.
	add_child(lens)
	for pos in [Vector3(-3,5,4),Vector3(3,1,3),Vector3(0,-3,1)]:
		var lamp=DirectionalLight3D.new()
		add_child(lamp)
		lamp.position=pos
		lamp.look_at(Vector3.ZERO)
		lamp.light_energy=1.38 if pos.x<0 else .48
	model=SCENES[id].instantiate()
	add_child(model)

func paint(a,center,radius,angle,axis):
	if angle!=last_angle:
		last_angle=angle
		model.basis=Basis(axis,angle)
		render_target_update_mode=SubViewport.UPDATE_ONCE
	var r=Vector2.ONE*radius*1.025
	a.draw_texture_rect(get_texture(),Rect2(center-r,r*2.),false)
