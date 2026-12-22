extends RefCounted
const Alley=preload("res://models/alley_art.gd")

const Art=preload("res://ticket_art.gd")
const P=preload("res://ui_palette.gd")
const LANES=[
	["시장", [6,3], Color("ff977a")],
	["운동장", [7,0], Art.TEAL],
	["문방구", [2,5], Color("91caff")]
]
const GOALS={6:"한 획에 3개",3:"50점",7:"연속 5회",0:"200점",2:"2단계",5:"500점"}
const LOBBY=Rect2(203,516,139,56)
const RETURN=Rect2(16,20,74,42)
const REPORT=Rect2(24,412,312,40)
const PAIR=Rect2(24,522,165,48)
const LIST=Rect2(197,522,139,48)
var origin="lobby"
var today=0
var refresh_at=0
var entries={}
var summary=""

func lane_of(id):
	for i in LANES.size():
		if id in LANES[i][1]:return i
	return -1

func partner(id):
	var lane=lane_of(id)
	if lane<0:return -1
	var ids=LANES[lane][1]
	return ids[1] if id==ids[0] else ids[0]

# Reuse all saved modes without selecting one or changing the leaderboard.
func entry(a,id):
	var top=[]
	var label=""
	var count=a.MODES[id].size() if a.MODES.has(id) else 1
	for mode in count:
		for key in [a.mode_tag(id,mode),"%d/%d"%[id,mode]]:
			var score=a.records.get(key,[])
			if not score is Array or score.size()!=2:continue
			if not (score[0] is int or score[0] is float) or score[0]<0:continue
			if not (score[1] is int or score[1] is float) or score[1]<0:continue
			if top.is_empty() or score[0]>top[0]:
				top=score
				label="이전 " if key.begins_with(str(id)+"/") else ""
				if count>1:label+=("기본 " if mode==0 else "도전 ")
	var got=not top.is_empty()
	# Achievement slots 0..3 are general milestones, followed by the first ten games.
	var progress=a.account.progress(id+4)
	var need=a.account.needed(id+4)
	return {"got":got,"star":got and progress>=need,"record":label+a.measure(id,top) if got else "한 판 도전","left":maxi(0,need-progress)}

func refresh(a):
	for lane in LANES:
		for id in lane[1]:entries[id]=entry(a,id)

func update_day():
	var now=Time.get_ticks_msec()
	if now<refresh_at:return
	refresh_at=now+1000
	var date=Time.get_date_string_from_system()
	today=posmod(int(Time.get_unix_time_from_datetime_string(date+"T00:00:00")/86400),LANES.size())

func open(a,source):
	origin=source
	if source=="lobby":a.lobby.cancel_gestures()
	if source=="over":
		a.leave_round()
		origin="menu"
	update_day()
	refresh(a)
	a.state="souvenirs"
	a.beep(610)

func close(a):
	if origin=="lobby":a.home()
	else:a.state=origin

func result(a):
	var id=a.id
	var lane=lane_of(id)
	summary=""
	if lane<0:return
	refresh(a)
	var here=entries[id]
	var other=entries[partner(id)]
	var note=""
	if not here.got:note="기록을 남기면 그림 획득"
	elif not here.star:
		match id:
			6:note="한 획에 %d개 더 썰면 별"%here.left
			7:note="연속 5회 성공하면 별"
			2:note="2단계 도달하면 별"
			_:note="최고 기록에서 %d점 더 올리면 별"%here.left
	elif not other.got:note="별 달성 · 짝 그림을 모아 보세요"
	elif not other.star:note="표 완성 · 짝 종목 별에 도전"
	else:note="별 두 개 · 금박 기념표 완성!"
	var count=int(here.got)+int(other.got)
	summary="%s  그림 %d/2   %s"%[LANES[lane][0],count,note]

func card(a,i):
	var order=posmod(i-today,LANES.size())
	if a.layout.wide:
		var w=(a.layout.menu.size.x-32)/3.
		return Rect2(a.layout.menu.position.x+order*(w+16),133,w,388)
	var extra=a.layout.pad
	return Rect2(16,111+order*(158+extra*.30),328,144+extra*.30)

func halves(a,i,j):
	var r=card(a,i)
	var top=r.position+Vector2(0,36)
	if a.layout.wide:
		var h=(r.size.y-36)*.5
		return Rect2(top+Vector2(0,j*h),Vector2(r.size.x,h))
	return Rect2(top+Vector2(j*164,0),Vector2(164,r.size.y-36))

func select(a,p):
	if RETURN.has_point(p) or a.layout.home_button().has_point(p):
		close(a)
		return
	for i in LANES.size():
		if not card(a,i).has_point(p):continue
		var ids=LANES[i][1]
		var index=1 if halves(a,i,1).has_point(p) else 0
		if p.y<card(a,i).position.y+36 and entries[ids[0]].got and not entries[ids[1]].got:index=1
		a.choose(ids[index])
		return

func stamp(a,center,r,earned):
	var pts=PackedVector2Array()
	for i in 10:
		pts.append(center+Vector2.UP.rotated(i*PI/5.)*r*(1. if i%2==0 else .49))
	a.draw_colored_polygon(pts,Art.Y if earned else Art.PAPER)
	pts.append(pts[0])
	a.draw_polyline(pts,Art.K if earned else Color("99866e"),1.6,true)

func lobby_stub(l):
	update_day()
	var r=LOBBY
	r.position.y+=l.game.layout.pad
	var y=r.get_center().y
	var lane=LANES[today]
	l.panel(Rect2(r.position+Vector2(0,4),r.size),Art.BRICK)
	Art.coupon(l.ui,r,51,Art.PAPER,lane[2],Art.K)
	for j in 2:
		var id=lane[1][j]
		l.game.artwork.draw(l.ui,id,Vector2(220+16*j,y-9+18*j),27,not entries[id].got)
	l.label(lane[0],298,y-11,13,Art.K,0,true)
	l.label("기념표  ›",298,y+10,17,Art.K,0,true)
	l.hit(r,"souvenirs")

func draw_game(a,i,j):
	var r=halves(a,i,j)
	var id=LANES[i][1][j]
	var info=entries[id]
	var c=r.get_center()
	var wide=a.layout.wide
	var scale=.3 if wide else clampf((r.size.y-108)/68.,0.,1.)
	var size=72 if wide else 37+scale*24
	var pic=Vector2(c.x,r.position.y+size*.5+6+scale*6)
	a.artwork.draw(a,id,pic,size,not info.got)
	var baseline=r.end.y
	a.txt(a.NAMES[id],c.x,baseline-(69 if wide else 54+scale*7),16,Art.K,0,true)
	a.txt(info.record,c.x,baseline-(46 if wide else 35+scale*4),13,Color("775445"))
	var earned=info.star
	var y=baseline-(21 if wide else 15)
	a.box(c.x-63,y-11,126,22,Art.Y if earned else Color("f2e4ca"))
	stamp(a,Vector2(c.x-49,y),8,earned)
	a.txt(GOALS[id]+(" 달성" if earned else ""),c.x+8,y,12,Art.K,0,true)
	a.txt("›",r.end.x-13,pic.y,19,Art.K,0,true)

func draw(a):
	update_day()
	var wide=a.layout.wide
	a.draw_rect(a.layout.safe,P.BACKGROUND)
	a.draw_rect(RETURN,Art.PAPER)
	a.txt("‹  뒤로",53,41,14,Art.K,0,true)
	a.txt("골목 기념표",180,41,21,Art.PAPER,0,true)
	Art.barcode(a,296,31,20,Art.Y)
	var stars=0
	var total=0
	for info in entries.values():
		if info.star:stars+=1
		if info.got:total+=1
	a.txt("그림  %d / 6      ·      별 도장  %d / 6"%[total,stars],180,83,15,Art.Y,0,true)
	for i in LANES.size():
		var lane=LANES[i]
		var one=entries[lane[1][0]]
		var two=entries[lane[1][1]]
		var complete=one.got and two.got
		var gold=one.star and two.star
		var r=card(a,i)
		var x=r.position.x
		var y=r.position.y
		var w=r.size.x
		a.draw_rect(r,Art.PAPER)
		a.box(x,y,w,36,Art.Y if gold else lane[2])
		a.txt(lane[0],x+13,y+18,17,Art.K,-1,true)
		if i==today:
			a.box(x+68,y+7,34,22,Art.K)
			a.txt("오늘",x+85,y+18,11,Art.PAPER,0,true)
		var scale=minf(1.,(w-188.)/84.)
		a.draw_set_transform(Vector2(x+w*.5+14,y+17),0.,Vector2.ONE*scale)
		Alley.stamp_scene(a,i,Vector2.ZERO,one.got,two.got,gold)
		a.draw_set_transform(Vector2.ZERO)
		a.txt("금박 완성" if gold else "표 완성" if complete else "그림 %d/2"%int(one.got or two.got),r.end.x-12,y+18,13,Art.K,1,true)
		for j in 2:draw_game(a,i,j)
		var mid=halves(a,i,1).position
		if not complete:Art.seam(a,mid.x,mid.y,w if wide else r.size.y-36,not wide)
		elif wide:a.box(x+6,mid.y,w-12,2,lane[2])
		else:a.box(mid.x,y+36,2,r.size.y-36,lane[2])
		if gold:
			a.draw_rect(r.grow(-2),Art.Y,false,4)
		for edge in [x,r.end.x]:Art.punch(a,edge,y+36,P.BACKGROUND)
	var back=a.layout.home_button()
	a.draw_rect(back,Art.Y)
	a.box(back.position.x,back.end.y-4,back.size.x,4,Art.RED)
	a.txt({"lobby":"로비로","menu":"목록으로","collection":"수집함으로","directory":"수집 도감으로"}[origin],180,back.get_center().y,16,Art.K,0,true)
