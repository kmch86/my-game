extends RefCounted
# Local display. Selecting a locked exhibit opens the corresponding game.
const IMAGES=preload("res://games/boards.gd").IMAGES
const TITLES=["산과 호수","하트","로켓","고양이"]
const FISH=["일반","대형","희귀"]
const FRAME=Color("a67951")

static func tank(ui):
	var layout=ui.layout
	if layout.wide:return Rect2(16-layout.split.x,171,328,284)
	return Rect2(16,103-layout.pad,328,129+layout.pad)
static func frame(i,layout=null):
	var r=Rect2(16+168*(i%2),278+(i/2)*146,160,138)
	if layout:
		if layout.wide:r.position+=Vector2(layout.split.x,-107)
		else:
			r.position.y+=i/2*layout.pad*.5
			r.size.y+=layout.pad*.5
	return r
static func select(ui,p):
	var s=ui.layout
	if s.home_button().has_point(p) or Rect2(s.menu.position.x-14,s.menu.position.y,96,63).has_point(p):
		ui.state="menu"
		return
	if tank(ui).has_point(p):
		ui.choose(16)
		return
	for i in 4:
		if frame(i,s).has_point(p):
			if i>0:ui.modes[25]=i-1
			ui.choose(22 if not i else 25)
			return

static func portrait(ui,i,p,open):
	ui.draw_rect(Rect2(p-Vector2(47,47),Vector2(94,94)),FRAME if open else ui.SOFT)
	ui.draw_rect(Rect2(p-Vector2(42,42),Vector2(84,84)),ui.BG)
	if not open:
		ui.txt("?",p.x,p.y,27,ui.MUTED)
		return
	if i==0:
		ui.box(p.x-39,p.y-39,78,78,Color("5896ac"))
		ui.draw_circle(p+Vector2(13,-26),9,ui.GOLD)
		var prev=p+Vector2(-39,17)
		for j in 4:
			var q=p+Vector2(-39+(j+1)*19.5,[20,2,17,10][j])
			ui.draw_colored_polygon([prev,q,Vector2(q.x,p.y+23),Vector2(prev.x,p.y+23)],Color("21515f"))
			prev=q
		ui.box(p.x-39,p.y+22,78,17,Color("275087"))
		return
	var width=15./i
	for j in IMAGES[i-1].length():
		if IMAGES[i-1][j]=="1":ui.box(p.x-37.5+(j%(5*i))*width,p.y-37.5+(j/(5*i))*width,width,width,ui.COLORS[i-1])

static func draw(ui):
	var s=ui.layout
	var d=ui.account.data
	var t=tank(ui)
	var h=frame(0,s).position
	ui.txt("← 목록",s.menu.position.x+30,s.menu.position.y+33,14,ui.GREEN)
	ui.txt("수집함",180,s.menu.position.y+33,22,Color.WHITE,0,true)
	ui.txt("낚시 도감",t.position.x,t.position.y-24,17,Color.WHITE,-1,true)
	ui.txt("수조를 누르면 낚시로",t.end.x,t.position.y-24,12,ui.MUTED,1)
	ui.draw_rect(t,Color("19384e"))
	ui.box(t.position.x,t.position.y,328,3,ui.COLORS[3])
	for j in 3:
		var owned=d.fish&(1<<j)
		var c=ui.COLORS[[2,3,1][j]] if owned else ui.SOFT
		var p=Vector2(t.position.x+54+110*j,t.get_center().y-10)
		var r=13+j*3
		ui.draw_circle(p,r,c)
		ui.draw_colored_polygon([p,p+Vector2(1.9*r,-.8*r),p+Vector2(1.9*r,.8*r)],c)
		ui.draw_circle(p+Vector2(-.4*r,-3),3,ui.BG)
		if owned:
			ui.draw_circle(p+Vector2(-22,-18),3,ui.MUTED)
			ui.draw_circle(p+Vector2(-28,-28),2,ui.MUTED)
		ui.txt(FISH[j] if owned else "미발견",p.x,p.y+48,14,c if owned else ui.MUTED)
	ui.txt("퍼즐 액자",h.x,h.y-23,17,Color.WHITE,-1,true)
	ui.txt("완성한 그림이 전시돼요",h.x+328,h.y-23,12,ui.MUTED,1)
	for i in 4:
		var rect=frame(i,s)
		var p=rect.get_center()
		ui.draw_rect(rect,ui.PANEL)
		var open=d.gallery&(1<<i)
		portrait(ui,i,p-Vector2(0,10),open)
		var caption=TITLES[i] if open else "슬라이딩 퍼즐" if not i else "노노그램 %d×%d"%[5*i,5*i]
		ui.txt(caption,p.x,p.y+51,13,ui.GREEN if open else ui.MUTED)
	ui.button(s.home_button(),"목록으로")
