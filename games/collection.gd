extends RefCounted
const Props=preload("res://models/prop_art.gd")
# Local display. Selecting a locked exhibit opens the corresponding game.
const IMAGES=preload("res://games/boards.gd").IMAGES
const TITLES=["산과 호수","하트","로켓","고양이"]
const FISH=["일반","대형","희귀"]
const Art=preload("res://ticket_art.gd")
const SEA=Color("154456")
const DEEP=Color("102f40")
const TINT=[Color("79c4e0"),Color("ff957f"),Art.Y,Art.TEAL]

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
static func book_button(s):
	return Rect2(s.menu.end.x-75,s.menu.position.y+12,75,42)
static func select(ui,p):
	if book_button(ui.layout).has_point(p):
		ui.souvenirs.open(ui,"collection")
		return
	var s=ui.layout
	if s.home_button().has_point(p) or Rect2(s.menu.position.x-14,s.menu.position.y,96,63).has_point(p):
		ui.state="menu"
		return
	if tank(ui).has_point(p):
		ui.choose(16)
		return
	for i in 4:
		if frame(i,s).has_point(p):
			if i>0 and not ui.account.game_locked(25):ui.modes[25]=i-1
			ui.choose(22 if not i else 25)
			return

static func portrait(ui,i,p,open):
	if not open:
		ui.draw_circle(p,31,Color(Art.PAPER,.56))
		ui.draw_arc(p+Vector2(0,-5),10,PI,TAU,18,Art.K,5,true)
		ui.box(p.x-16,p.y-6,32,24,Art.K)
		ui.draw_circle(p+Vector2(0,3),3,Art.Y)
		ui.box(p.x-1.5,p.y+3,3,8,Art.Y)
		return
	ui.draw_rect(Rect2(p-Vector2(43,43),Vector2(86,86)),Art.K)
	ui.draw_rect(Rect2(p-Vector2(40,40),Vector2(80,80)),DEEP)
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

static func heading(ui,x,y,title,bits,total,hint):
	var count=0
	for j in total:count+=(bits>>j)&1
	ui.txt(title,x,y,17,Art.PAPER,-1,true)
	ui.box(x+81,y-10,43,20,Art.TEAL if count==total else Art.Y)
	ui.txt("%d / %d"%[count,total],x+102,y,12,Art.K,0,true)
	ui.txt(hint,x+328,y,12,ui.MUTED,1)

static func fish(ui,center,index,owned,scale):
	var size=Vector2(62,36)*scale
	ui.draw_texture_rect(Props.FISH[index],Rect2(center-size*.5,size),false,Color.WHITE if owned else Color("15293d"))
	if not owned:ui.txt("?",center.x,center.y,18,Color("a7dad0"),0,true)
	elif index==2:Art.star(ui,center+Vector2(18,-21)*scale,8,Art.PAPER)

static func aquarium(ui,r,bits):
	var x=r.position.x
	var y=r.position.y
	var base=r.end.y-29
	ui.draw_rect(r,SEA)
	ui.box(x,y,328,5,Art.TEAL)
	ui.box(x,y+5,328,6,Color("25777b"))
	for j in 3:
		var cx=x+54+j*110
		var cy=(y+base)*.5+5
		var owned=bits&(1<<j)
		ui.draw_colored_polygon([Vector2(cx-12,y+5),Vector2(cx+27,y+5),Vector2(cx-13,base),Vector2(cx-51,base)],Color(1,1,1,.055))
		for k in 3:
			ui.draw_circle(Vector2(cx-32+k%2*7,cy-12-k*9),3-k*.5,Color("77cfc5"),false,1.2,true)
		fish(ui,Vector2(cx-2,cy),j,owned,(.79+j*.18)*minf(1.32,(base-y)/100.))
		for k in 2:
			var px=cx-53+100*k
			for n in 3:ui.box(px+3*n,base-9-6*((n+j+k)%3),3,22,Color("308780"))
	ui.box(x,base,328,29,Art.PAPER)
	for j in 3:
		var cx=x+54+j*110
		var owned=bits&(1<<j)
		if j:Art.seam(ui,cx-55,base+3,24,true)
		ui.txt(FISH[j] if owned else "미발견",cx,base+15,13,Art.K if owned else Art.FADED,0,true)
	for edge in [x,r.end.x]:Art.punch(ui,edge,base,ui.BG)

static func exhibit(ui,r,i,unlocked):
	var x=r.position.x
	var y=r.position.y
	var bottom=r.end.y-31
	var p=Vector2(x+80,(y+bottom)*.5)
	ui.draw_rect(r,TINT[i])
	ui.box(x,y,32,20,Art.K)
	ui.txt("%02d"%(i+1),x+16,y+10,12,TINT[i],0,true)
	Art.check(ui,x+128,y+8,6,4,Color(Art.K,.48))
	Art.star(ui,Vector2(x+24,p.y+16),8,Art.PAPER)
	Art.star(ui,Vector2(x+135,p.y-11),6,Art.PAPER)
	portrait(ui,i,p,unlocked)
	ui.box(x,bottom,160,31,Art.PAPER)
	Art.seam(ui,x+5,bottom,150,false,Art.FADED)
	for edge in [x,r.end.x]:Art.punch(ui,edge,bottom,ui.BG)
	var caption=TITLES[i] if unlocked else "슬라이딩 퍼즐" if not i else "노노그램 %d×%d"%[5*i,5*i]
	ui.txt(caption,p.x,bottom+16,13,Art.K,0,true)

static func draw(ui):
	var s=ui.layout
	var d=ui.account.data
	var t=tank(ui)
	var h=frame(0,s).position
	var top=s.menu.position.y+33
	var left=s.menu.position.x
	ui.box(left,top-16,69,33,Art.PAPER)
	ui.txt("‹  목록",left+34,top,14,Art.K,0,true)
	ui.box(127,top-16,32,32,Art.RED)
	ui.lobby.icon(4,143,top,Art.PAPER)
	ui.txt("수집함",168,top,21,Art.PAPER,-1,true)
	ui.draw_rect(book_button(s),Art.Y)
	ui.txt("기념표 ›",s.menu.end.x-37,top,14,Art.K,0,true)
	heading(ui,t.position.x,t.position.y-22,"낚시 도감",d.fish,3,"T3 해금  ·  낚시" if ui.account.game_locked(16) else "수조를 누르면 낚시로")
	aquarium(ui,t,d.fish)
	heading(ui,h.x,h.y-22,"퍼즐 액자",d.gallery,4,"완성한 그림이 전시돼요")
	for i in 4:
		var r=frame(i,s)
		exhibit(ui,r,i,d.gallery&(1<<i))
		var game=22 if i==0 else 25
		if ui.account.game_locked(game):
			ui.box(r.end.x-35,r.position.y,35,20,Art.K)
			ui.txt("T%d"%ui.account.GAME_TIERS[game],r.end.x-17,r.position.y+10,12,Art.Y,0,true)
	var home=s.home_button()
	ui.draw_rect(home,Art.Y)
	ui.box(home.position.x,home.end.y-4,home.size.x,4,Art.RED)
	Art.check(ui,home.position.x+16,home.get_center().y-6,6,6,Art.K)
	ui.txt("목록으로",180,home.get_center().y-1,16,Art.K,0,true)
