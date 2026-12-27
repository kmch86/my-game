extends Node2D

# The card inherits the lobby's safe-area transform. Only a complete tap exits.
const Art=preload("res://ticket_art.gd")
const STAY=Rect2(44,340,148,52)
const EXIT=Rect2(202,340,114,52)
var pointer=-1
var pressed=Rect2()

func _ready():
	z_index=4001
	hide()

func cancel():
	pointer=-1
	pressed=Rect2()
	hide()

func handle(event):
	if event is InputEventScreenTouch:
		tap(event.index,to_local(event.position),event.pressed,event.canceled)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		tap(-2,to_local(event.position),event.pressed,event.canceled)

func tap(id,p,down,canceled):
	if down:
		if pointer!=-1 or canceled:return
		pointer=id
		pressed=EXIT if EXIT.has_point(p) else STAY if STAY.has_point(p) else Rect2()
	elif id==pointer:
		var action=pressed
		pointer=-1
		pressed=Rect2()
		if not canceled and action.has_point(p):
			cancel()
			if action==EXIT:get_tree().quit()
	queue_redraw()

func box(x,y,w,h,color):
	draw_rect(Rect2(x,y,w,h),color)

func _draw():
	var game=get_parent()
	draw_rect(game.layout.bounds().grow(2),Color("130e13d9"))
	draw_rect(Rect2(29,231,308,188),Art.K)
	draw_rect(Rect2(26,226,308,188),Art.PAPER)
	draw_rect(Rect2(26,226,308,37),Art.Y)
	game.txt("골목 오락실",45,244,14,Art.K,-1,true,self)
	Art.check(self,272,240,9,5,Art.K)
	game.txt("게임을 종료할까요?",180,295,21,Art.K,0,true,self)
	draw_dashed_line(Vector2(36,324),Vector2(324,324),Art.BRICK,1,5)
	for x in [26,334]:draw_circle(Vector2(x,324),6,Art.K)
	draw_rect(STAY,Art.TEAL if pressed==STAY else Art.Y)
	draw_rect(EXIT,Art.BRICK if pressed==EXIT else Art.K)
	game.txt("계속하기",118,366,16,Art.K,0,true,self)
	game.txt("종료",259,366,15,Art.PAPER,0,true,self)
