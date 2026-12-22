extends RefCounted
# Shown over the game while character files download. 360x640 design space.
const P=preload("res://ui_palette.gd")
const RETRY=Rect2(116,338,128,44)

static func draw(canvas,game,progress,failed):
	canvas.draw_rect(game.layout.bounds().grow(1),Color(P.BACKGROUND,.86))
	canvas.draw_rect(Rect2(40,250,280,150),P.PANEL)
	canvas.draw_rect(Rect2(40,250,280,150),P.BORDER,false,1.)
	var title="불러오지 못했어요" if failed else "캐릭터를 불러오는 중"
	game.txt(title,180,292,16,P.TEXT,0,false,canvas)
	if failed:
		canvas.draw_rect(RETRY,P.ACCENT)
		game.txt("다시 시도",180,RETRY.get_center().y,15,P.BACKGROUND,0,false,canvas)
	else:
		canvas.draw_rect(Rect2(72,330,216,6),P.BORDER)
		canvas.draw_rect(Rect2(72,330,216*clampf(progress,0.,1.),6),P.ACCENT)
		game.txt("처음 한 번만 받아요",180,366,12,P.MUTED,0,false,canvas)
