extends RefCounted

# Centre and height in the 360 x 640 lobby canvas. The preview is always 8:9.
const STAGES=[Vector2(251,344),Vector2(195,292),Vector2(183,270)]
const INVENTORY_STAGE=Vector2(181,260)
const MAX_ZOOM=4.0
const STEP=1.22
var frame=Rect2()
var target=1.0
var zoom=1.0
var focus=Vector2.ZERO
var center=Vector2.ZERO
var fingers={}
var moved=0.0
var multi=false

func enter(tab,view,transition=false):
	release_all()
	target=1.0
	focus=Vector2.ZERO
	frame=Rect2()
	if tab<STAGES.size():layout(STAGES[tab])
	if not transition:
		zoom=1.
		center=Vector2.ZERO
		view.frame_character()

func layout(spec,x=180.):
	var extent=Vector2(spec.y*8./9.,spec.y)
	frame=Rect2(Vector2(x,spec.x)-extent*.5,extent)

func release_all():
	fingers.clear()
	multi=false
	moved=0.0

func constrain():
	# Keep the head and soles reachable without scrolling past the model.
	var extra=1.0-1.0/target
	var limit=minf(.075,extra*.18)
	focus.x=clampf(focus.x,-limit,limit)
	focus.y=clampf(focus.y,-.5*extra,.443*extra)

func adjust(factor,from_point,to_point):
	if factor<=0.0 or frame.size.y<=0:return
	var size_before=1.0/target
	target=clampf(target*factor,1.0,MAX_ZOOM)
	if target<1.001:target=1.0
	# Keep the point under the mouse or pinch midpoint fixed in model space.
	var origin=frame.get_center()
	focus+=((from_point-origin)*size_before-(to_point-origin)/target)/frame.size.y
	constrain()

func step(direction,at):
	if direction==0:
		target=1.0
		focus=Vector2.ZERO
	else:
		adjust(pow(STEP,direction),at,at)

func show_slot(slot,sex):
	if target<=1.0:return
	# Only reframe an already magnified view when inspecting a different item.
	var height=[1.64,1.54,1.17,1.23,.77,.13,.83,.32,1.08,.96,.91] if sex==0 else [1.54,1.44,1.11,1.16,.76,.12,.76,.30,1.02,.9,.86]
	focus=Vector2(0,(.89-height[slot])/2.01)
	constrain()

func tick(view,dt):
	# Interpolating the camera span keeps the pointer anchored throughout easing.
	if zoom==target and center==focus:return
	var weight=1.-exp(-22.*dt)
	zoom=1./lerpf(1./zoom,1./target,weight)
	center=center.lerp(focus,weight)
	if absf(zoom-target)<.001 and center.distance_to(focus)<.0003:
		zoom=target
		center=focus
	view.frame_character(zoom,center)

func begin(id,p):
	if fingers.has(id) or fingers.size()>=2:return
	if fingers.is_empty():
		multi=false
		moved=0.
	else:
		multi=true
	fingers[id]=p

func end(id):
	if not fingers.has(id):return false
	fingers.erase(id)
	return fingers.is_empty() and not multi and moved<5.0

func drag(id,p,view):
	if not fingers.has(id):return
	var old=fingers[id]
	var delta=p-old
	moved+=delta.length()
	fingers[id]=p
	if fingers.size()==2:
		var ids=fingers.keys()
		var other=fingers[ids[1] if ids[0]==id else ids[0]]
		var factor=maxf(12.,p.distance_to(other))/maxf(12.,old.distance_to(other))
		adjust(factor,(old+other)*.5,(p+other)*.5)
	else:
		view.turn+=delta.x*.016
		if target>1.0:
			focus.y-=delta.y/(frame.size.y*target)
			constrain()
	zoom=target
	center=focus
	view.frame_character(zoom,center)
	view.animate(0)
