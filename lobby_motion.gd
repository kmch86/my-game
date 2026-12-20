extends Node2D

# The page retains its draw commands during the exit. The 3D character and
# navigation are drawn independently by the parent, so neither is duplicated.
const SECONDS=.28
const SWAP=.38
const ZOOM_Y=[443.,366.,338.]
var progress=1.
var direction=1.
var from_position=Vector2.ZERO
var from_alpha=1.
var from_tab=0.
var indicator=0.
var active_colors=[1.,0.,0.,0.,0.]
var from_colors=[]
var bar_y=ZOOM_Y[0]
var from_bar_y=ZOOM_Y[0]
var bar_alpha=1.
var from_bar_alpha=1.
var has_bar=true
var hide_character=false
var from_frame=Rect2()
var from_zoom=1.
var from_center=Vector2.ZERO
var from_opacity=1.
var opacity=1.
var from_halo=1.
var halo_top=1.
var font
var ready_to_draw=false
var host
var clip=Control.new()
var anchor=Node2D.new()
var home_offset=0.

func setup(root,content_height):
	host=root
	font=root.font
	# Scrolling tiles must not paint over the fixed bottom navigation.
	clip.mouse_filter=Control.MOUSE_FILTER_IGNORE
	clip.size=Vector2(360,content_height)
	clip.clip_contents=true
	root.add_child(clip)
	clip.add_child(anchor)
	anchor.add_child(self)

func resize(tab,extra):
	home_offset=extra
	var inset=extra if tab==0 else 0.
	clip.position=Vector2(0,-inset)
	clip.size=Vector2(360,592+2*inset)
	anchor.position=-clip.position
	if progress>=1. and has_bar and tab==0:bar_y=bar_goal(tab)
	queue_redraw()

func bar_goal(tab):
	return ZOOM_Y[tab]+(home_offset if tab==0 else 0.)

func box(x,y,w,h,c):draw_rect(Rect2(x,y,w,h),c)
func txt(s,x,y,size,c,align,strong):
	host.txt(s,x,y,size,c,align,strong,self)

func leave():
	visible=false
	ready_to_draw=false
	progress=1.
	position=Vector2.ZERO
	self_modulate=Color.WHITE

func begin(next_tab,lens,forward,inventory=false,overview=false):
	hide_character=overview
	direction=1. if forward else -1.
	from_position=position
	from_alpha=self_modulate.a
	from_tab=indicator
	from_colors=active_colors.duplicate()
	from_bar_y=bar_y
	from_bar_alpha=bar_alpha
	has_bar=next_tab<ZOOM_Y.size() and not inventory
	from_frame=frame(lens.frame)
	from_zoom=lens.zoom
	from_center=lens.center
	from_opacity=opacity
	from_halo=halo_top
	progress=0. if ready_to_draw else 1.
	if progress==1.:settle(next_tab)

func settle(tab):
	progress=1.
	position=Vector2.ZERO
	self_modulate=Color.WHITE
	indicator=tab
	for i in active_colors.size():active_colors[i]=1. if i==tab else 0.
	bar_alpha=1. if has_bar else 0.
	if has_bar:bar_y=bar_goal(tab)
	opacity=1. if tab<=2 and not hide_character else 0.
	halo_top=1. if tab==0 else -52.

func stage_phase(goal):
	# Make room for the incoming controls before they become opaque.
	if not from_frame.has_area() or not goal.has_area():return smoothstep(0.,1.,progress)
	var shift=clampf((from_frame.end.y-goal.end.y)/90.,-1.,1.)
	return smoothstep(maxf(0.,-.16*shift),1.-maxf(0.,.2*shift),progress)

func frame(goal):
	if progress>=1.:return goal
	if not goal.has_area():return from_frame
	if not from_frame.has_area():return goal
	var t=stage_phase(goal)
	return Rect2(from_frame.position.lerp(goal.position,t),from_frame.size.lerp(goal.size,t))

func advance(dt,tab,lens,view):
	if progress>=1.:return
	progress=minf(1.,progress+dt/SECONDS)
	var t=smoothstep(0.,1.,progress)
	indicator=lerpf(from_tab,float(tab),t)
	for i in active_colors.size():
		active_colors[i]=lerpf(from_colors[i],1. if i==tab else 0.,t)
	if has_bar:bar_y=lerpf(from_bar_y,bar_goal(tab),stage_phase(lens.frame))
	bar_alpha=lerpf(from_bar_alpha,1. if has_bar else 0.,t)
	halo_top=lerpf(from_halo,1. if tab==0 else -52.,t)
	opacity=lerpf(from_opacity,1. if tab<=2 and not hide_character else 0.,t)
	if progress<SWAP:
		var fade=smoothstep(0.,SWAP,progress)
		position=from_position+Vector2(-direction*9.*fade,4.*fade)
		self_modulate.a=from_alpha*(1.-fade)
	else:
		var reveal=smoothstep(SWAP,.96,progress)
		var lift=clampf(frame(lens.frame).end.y-lens.frame.end.y,0.,12.) if tab<=2 else 0.
		position=Vector2(direction*10.*(1.-reveal),lift)
		self_modulate.a=reveal
	if lens.zoom!=lens.target or lens.center!=lens.focus:
		# Interpolate the visible span and the pan together, including at 4x.
		lens.zoom=1./lerpf(1./from_zoom,1./lens.target,t)
		lens.center=from_center.lerp(lens.focus,t)
		if progress>=1.:
			lens.zoom=lens.target
			lens.center=lens.focus
		view.frame_character(lens.zoom,lens.center)
	if progress>=1.:settle(tab)

func present():
	visible=true
	if progress>=SWAP:queue_redraw()

func accepts_input():
	return progress>=.82
