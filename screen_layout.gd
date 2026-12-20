extends RefCounted

# Godot converts device pixels to viewport units first. This second, uniform
# transform fits the safe content and keeps game physics in the original units.
const DESIGN=Vector2(360,640)
const FIELD=Rect2(0,84,360,492)
const WIDE_AT=800.
const Palette=preload("res://ui_palette.gd")
const BACK=Palette.BACKDROP
const GUTTER=Palette.GUTTER
var area=Rect2(Vector2.ZERO,DESIGN)
var canvas=area
var safe=area
var wide=false
var spread=0.
var pad=0.
var menu=Rect2(16,0,328,640)
var sidebar=0.
var split=Vector2.ZERO
var board_scale=1.
var offset=Vector2.ZERO
var scale=1.

func configure(view:Rect2,usable:Rect2,playing:bool):
	canvas=view
	area=usable.intersection(view)
	if not area.has_area():area=canvas
	var fit=minf(area.size.x/DESIGN.x,area.size.y/DESIGN.y)
	var width=area.size.x/fit
	wide=width>=WIDE_AT
	# In landscape the HUD moves out of the playfield. Grow the field only
	# as much as the side controls and the original collision space allow.
	board_scale=minf(1.20,width/WIDE_AT) if wide and playing else 1.
	scale=fit*board_scale
	var pivot=FIELD.get_center() if wide and playing else DESIGN*.5
	offset=area.get_center()-pivot*scale
	safe=Rect2((area.position-offset)/scale,area.size/scale)
	pad=clampf(-safe.position.y,0.,112.)
	spread=clampf(-safe.position.x,0.,340.)
	sidebar=clampf(spread-44.,0.,245.)
	var w=minf(safe.size.x-(64 if wide else 32),1040 if wide else 600)
	menu=Rect2(180-w*.5,-pad,w,640+pad*2.)
	split=Vector2(minf(220.,width*.24),-64) if wide else Vector2.ZERO

func bounds():
	return Rect2((canvas.position-offset)/scale,canvas.size/scale)

func tab(i):
	var gap=8. if wide else 4.
	var step=(menu.size.x+gap)/4.
	return Rect2(menu.position.x+i*step,menu.position.y+(87 if wide else 57),step-gap,48 if wide else 39)

func tile(i):
	var cols=5 if wide else 2
	var rows=10/cols
	var gap=12. if wide else 8.
	var top=menu.position.y+(164 if wide else 106)
	var step=Vector2((menu.size.x+gap)/cols,(menu.end.y-(102 if wide else 72)-top+gap)/rows)
	var idx=i%10
	return Rect2(Vector2(menu.position.x+idx%cols*step.x,top+int(idx/cols)*step.y),step-Vector2.ONE*gap)

func collection_button():
	return Rect2(menu.end.x-158,menu.position.y+(24 if wide else 11),82,39)
func mute_button():
	return Rect2(menu.end.x-73,menu.position.y+(24 if wide else 11),73,39)
func home_button():
	var width=minf(328.,menu.size.x)
	return Rect2(180-width*.5,menu.end.y-(76 if wide else 59),width,47 if wide else 43)
func nav():
	var width=minf(safe.size.x,540.)
	return Rect2(180-width*.5,592+pad,width,48)
func rail_button(left,i):
	var x=-sidebar-23 if left else 383.
	return Rect2(x,164+65*i,sidebar,56)
func play_panel(left):
	var gap=clampf(spread*.13,20,38)
	var width=minf(spread-gap*2,235)
	return Rect2(-gap-width if left else 360+gap,84,width,492)
func play_button(pause_button):
	var panel=play_panel(false)
	return Rect2(panel.position.x,456 if pause_button else 522,panel.size.x,54)
func hud_offset():
	return -pad*.8 if pad>=42. else -pad*.5
func pause_area():
	if wide:return play_button(true)
	return Rect2(301,hud_offset(),59,56)
func mask(ui,rect:Rect2,c:Color):
	# Cover moving sprites once they leave the original field. These margins
	# also keep text and controls out of cutouts and navigation insets.
	var b=bounds().grow(2.)
	if rect.position.y>b.position.y:ui.box(b.position.x,b.position.y,b.size.x,rect.position.y-b.position.y,c)
	if rect.end.y<b.end.y:ui.box(b.position.x,rect.end.y,b.size.x,b.end.y-rect.end.y,c)
	if rect.position.x>b.position.x:ui.box(b.position.x,rect.position.y,rect.position.x-b.position.x,rect.size.y,c)
	if rect.end.x<b.end.x:ui.box(rect.end.x,rect.position.y,b.end.x-rect.end.x,rect.size.y,c)
