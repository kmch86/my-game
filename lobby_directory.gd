extends RefCounted

const Art=preload("res://ticket_art.gd")
const P=preload("res://ui_palette.gd")
const NAMES=["골목 탐험","미니게임","내 캐릭터","수집 도감","커뮤니티"]
const ICONS=[10,5,1,11,4]
const DESCRIPTIONS=["오늘 들를 세 곳을 골랐어요","전체 목록과 오늘의 추천","모습을 바꾸고 장비를 관리해요","모은 물고기와 그림을 살펴보세요","도장 소식과 나의 성과"]
const AREAS=["골목길","운동장","문방구","시장","물가","오락실"]
# Indexed by the same stable game order as arcade.NAMES. New games default to the arcade.
const AREA=[0,0,4,3,2,3,3,1,0,1,3,0,2,3,0,3,4,1,3,5,2,5,2,2,2,2,0,4,3,5,1,1,5,5,4,1,1,1,1,5]
const HOME=Rect2(16,22,74,42)
var section=-1
var rows=[]

func add(title,detail,action="",value=0,symbol=5):
	rows.append([title,detail,action,value,symbol])

func picks(a,day,explore):
	var groups=[]
	for area in AREAS:groups.append([])
	var fresh=[]
	var played=[]
	for i in a.NAMES.size():
		if a.account.game_locked(i):continue
		groups[AREA[i] if i<AREA.size() else AREAS.size()-1].append(i)
		if a.record(i).is_empty():fresh.append(i)
		else:played.append(i)
	if explore:
		for j in AREAS.size():
			var area=posmod(day+j*2+j/3,AREAS.size())
			var pool=groups[area]
			if pool.is_empty():continue
			var i=pool[posmod(day/2+area,pool.size())]
			add(AREAS[area],a.NAMES[i],"play",i)
			if rows.size()==3:break
	else:
		add("전체 %d종"%a.NAMES.size(),"열린 게임 %d종  ·  목록 보기"%(fresh.size()+played.size()),"menu")
		for pool in [fresh,played]:
			for j in pool.size():
				var i=pool[posmod(day+j,pool.size())]
				var record=a.record(i)
				add(a.NAMES[i],"첫 기록 도전" if record.is_empty() else "내 기록  "+a.measure(i,record),"play",i)
				if rows.size()==4:return

func open(a,index):
	a.lobby.cancel_gestures()
	a.lobby.zones.clear()
	section=index
	rows.clear()
	var p=a.account
	match index:
		0,1:
			var date=Time.get_date_string_from_system()
			var day=int(Time.get_unix_time_from_datetime_string(date+"T00:00:00")/86400)
			picks(a,day,index==0)
			if index==0:
				add("특별 입장권 · 활동 보상","탐험 기록과 함께 준비 중","",0,10)
		2:
			add("꾸미기","체형 · 헤어 · 의상","tab",1,1)
			add("장비","착용 중인 아이템","tab",2,2)
			add("인벤토리","보유 아이템 전체 보기","inventory",2,11)
			add("스킬","보유 스킬과 레벨","tab",3,3)
		3:
			var fish=0
			var pictures=0
			for i in 3:fish+=(p.data.fish>>i)&1
			for i in 4:pictures+=(p.data.gallery>>i)&1
			add("수집함","물고기 %d / 3   ·   완성 그림 %d / 4"%[fish,pictures],"collection",0,11)
			add("골목 친구","준비 중","",0,10)
			add("골목 기념표","시장 · 운동장 · 문방구","souvenirs",0,5)
		4:
			var enabled=a.is_web and a.notebook!=null
			add("랭킹","게임별 순위와 내 기록" if enabled else "수련 수첩 웹에서 이용 가능","rank" if enabled else "",0,4)
			add("업적","받을 보상 %d개"%p.pending() if p.pending() else "달성한 과제와 보상","tab",4,4)
			add("도장 기록","준비 중","",0,11)
			add("공동 도전","준비 중","",0,5)
	a.state="directory"
	a.beep(510)

func card(i):
	return Rect2(16,160+96*i,328,80)

func select(a,p):
	var next=a.lobby.navigation_at(p)
	if next>=0:
		if next==section:a.home()
		else:open(a,next)
		return
	if HOME.has_point(p):
		a.home()
		return
	for i in rows.size():
		if not card(i).has_point(p):continue
		var row=rows[i]
		match row[2]:
			"play":a.choose(row[3])
			"menu":a.state="menu"
			"souvenirs":a.souvenirs.open(a,"directory")
			"collection":a.state="collection"
			"tab","inventory":
				a.state="lobby"
				a.lobby.change(row[3])
				if row[2]=="inventory":a.lobby.wardrobe.select(a.lobby,"catalog",0)
			"rank":
				var button=JavaScriptBridge.get_interface("document").getElementById("rank-open")
				if button and not button.hidden:button.click()
		return

func draw(a):
	var l=a.lobby
	a.draw_rect(a.layout.safe,P.BACKDROP)
	a.box(0,-a.layout.pad,360,640+2*a.layout.pad,P.BACKGROUND)
	a.draw_rect(HOME,Art.PAPER)
	a.txt("‹  홈",53,43,15,Art.K,0,true)
	Art.barcode(a,295,31,23,Art.Y)
	Art.check(a,18,95,6,7,Art.Y)
	a.txt(NAMES[section],70,100,24,Art.PAPER,-1,true)
	a.txt(DESCRIPTIONS[section],18,134,14,P.MUTED,-1)
	for i in rows.size():
		var row=rows[i]
		var active=row[2]!=""
		var r=card(i)
		var y=r.get_center().y
		var ink=Art.K if active else P.MUTED
		a.draw_rect(r,Art.PAPER if active else P.PANEL)
		a.box(16,y-40,68,80,Art.Y if active else P.BUTTON)
		if row[2]=="play":
			a.artwork.draw(a,row[3],Vector2(50,y),48)
		else:l.icon(row[4],50,y,ink,1.45)
		for k in 9:a.box(83,y-33+k*8,2,4,ink)
		for dy in [-40,40]:Art.punch(a,84,y+dy,P.BACKGROUND)
		a.txt(row[0],100,y-11,17,ink,-1,true)
		a.txt(row[1],100,y+14,12,ink,-1)
		if active:a.txt("›",322,y,24,ink,0,true)
	l.nav()
