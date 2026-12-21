extends RefCounted

const Art=preload("res://ticket_art.gd")
const Gear=preload("res://equipment_icons.gd")
const Display=preload("res://arcade_display.gd")
const ACTION=Rect2(24,528,312,52)
const HOME=Rect2(90,582,180,46)
const COLORS=[Art.PAPER,Art.TEAL,Color("80cafa"),Color("ff987b"),Color("c2adff"),Color("ffb94e"),Color("ff878e"),Art.Y]

static func lock_icon(a,p,scale,c):
	a.draw_arc(p+Vector2.UP*2*scale,4*scale,PI,TAU,14,c,2*scale,true)
	a.draw_rect(Rect2(p-Vector2(6,2)*scale,Vector2(12,9)*scale),c)

static func backdrop(a):
	a.draw_rect(a.layout.bounds().grow(1),Art.K)
	a.box(8,12,344,616,Art.TOFFEE)
	for i in 16:
		a.box(8+i*21.5,12,21.5,8,Art.PAPER if i%2 else Art.RED)
		a.box(8+i*21.5,620,21.5,8,Art.PAPER if i%2 else Art.RED)

static func action(a,label):
	a.draw_rect(ACTION,Art.Y)
	a.box(24,576,312,4,Art.RED)
	Art.check(a,39,548,6,6,Art.K)
	a.txt(label,180,553,17,Art.K,0,true)
	a.draw_colored_polygon([Vector2(311,546),Vector2(320,553),Vector2(311,560)],Art.K)

static func locked(a):
	backdrop(a)
	var p=a.account
	var need=p.GAME_TIERS[a.id]
	var tint=Art.P.cover(a.id)
	a.box(24,41,312,146,tint)
	a.box(24,41,43,26,Art.K)
	a.txt("%02d"%(a.id+1),45,54,14,Art.PAPER,0,true)
	a.artwork.draw(a,a.id,Vector2(180,96),89)
	Display.fit(a,a.NAMES[a.id],180,157,294,23,Art.K,true)
	a.box(24,187,312,318,Art.PAPER)
	Art.seam(a,32,187,297)
	for x in [24,336]:Art.punch(a,x,187,Art.TOFFEE)
	lock_icon(a,Vector2(80,226),1.6,Art.RUST)
	a.txt("T%d에서 해금"%need,191,226,22,Art.RUST,0,true)
	var current="현재 T%d  ·  %s"%[int(p.member.tier.i),p.member.tier.get("n","")]
	Display.fit(a,current.trim_suffix("  ·  "),180,264,285,15,Art.FADED,true)
	for i in 8:
		var x=45+i*34
		var reached=i<=p.access_tier()
		a.box(x,289,31,27,Art.TEAL if reached else (Art.Y if i==need else Art.CREAM))
		a.txt("T%d"%i,x+15,303,12,Art.K,0,true)
	Art.seam(a,37,341,286)
	a.txt("게임 방법",180,369,14,Art.RUST,0,true)
	for j in 3:Display.fit(a,a.GUIDE[a.id][j],180,398+25*j,290,14,Art.K,j==0)
	if a.record(a.id):Display.fit(a,"최고 기록   "+a.measure(a.id,a.record(a.id)),180,480,290,14,Art.RUST,true)
	else:a.txt("수련 수첩에서 등급을 올려 보세요",180,480,13,Art.FADED)
	action(a,"수집함으로" if a.locked_origin=="collection" else "목록으로")
	a.txt("로비로",180,603,14,Art.PAPER,0,true)

static func reward(a):
	backdrop(a)
	var p=a.account
	var level=a.reward_tier
	var color=COLORS[level]
	var games=[]
	for i in a.GAMES.size():
		if p.GAME_TIERS[i]==level:games.append(i)
	a.box(24,38,312,105,color)
	Art.check(a,32,47,8,5,Art.K)
	Art.check(a,288,47,8,5,Art.K)
	for side in [-1,1]:
		Art.star(a,Vector2(180+side*114,99),13,Art.PAPER)
		Art.star(a,Vector2(180+side*91,118),6,Art.PAPER)
	a.txt("승급을 축하해요!",180,63,16,Art.K,0,true)
	var name=p.member.tier.get("n","") if level==p.game_tier else ""
	Display.fit(a,"T%d"%level+("  "+name if name else ""),180,104,200,30,Art.K,true)
	a.box(24,143,312,363,Art.PAPER)
	for seam_y in [143,404]:
		Art.seam(a,33,seam_y,294)
		for x in [24,336]:Art.punch(a,x,seam_y,Art.TOFFEE)
	a.txt("새 미니게임  %d종"%games.size(),40,166,16,Art.K,-1,true)
	Art.barcode(a,270,156,18,Art.K)
	var step=mini(83,210/games.size())
	var top=290-step*games.size()*.5
	for j in games.size():
		var id=games[j]
		var y=top+step*(j+.5)
		var size=mini(52,step-5)
		a.box(40,y-size*.5,size,size,Art.P.cover(id))
		a.artwork.draw(a,id,Vector2(40+size*.5,y),size*.91)
		a.txt("%02d"%(id+1),115,y,13,Art.FADED,0,true)
		a.txt(a.NAMES[id],142,y,16,Art.K,-1,true)
		if j<games.size()-1:a.box(103,y+step*.5,211,1,Art.RULE)
	for item in p.UNLOCKS:
		if p.UNLOCKS[item]!=level:continue
		a.box(39,424,62,62,Art.CREAM)
		Gear.paint(a.lobby,Vector2(70,455),item,1.3)
		a.txt("등급 장비  ·  이미 지급됨" if p.granted.has(item) else "장비 해금",117,438,13,Art.RUST,-1,true)
		a.txt(p.ITEMS[item][1],117,467,16,Art.K,-1,true)
	action(a,"다음 티어 보상" if level<p.game_tier else "확인")
	a.txt("T%d → T%d    ·    %d / %d종 이용 가능"%[p.promoted_from,p.game_tier,p.game_count(),a.GAMES.size()],180,602,13,Art.PAPER)
