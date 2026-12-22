extends RefCounted
const Alley=preload("res://models/alley_art.gd")

# Drawing and picking use the same rectangles from screen_layout.gd.
const P=preload("res://ui_palette.gd")

const Art=preload("res://ticket_art.gd")
const STOCK=Art.PAPER
const MAT=Art.Y
const STAMP=Art.RED

static func ticket(a,r,id,selected):
	var ink=P.INK
	var locked=a.account.game_locked(id)
	var tier=a.account.GAME_TIERS[id]
	var fill=Color("cebaa1") if locked else P.cover(id)
	var w=r.size.x
	var h=r.size.y
	var origin=r.position
	var mid=r.get_center()
	var wide=a.layout.wide
	var strip=roundf(h*.62) if wide else roundf(minf(68,w*.37))
	var stub=Vector2(w,strip) if wide else Vector2(strip,h)
	a.draw_rect(Rect2(origin+Vector2(2,3),r.size),ink)
	a.draw_rect(r,ink if selected else (Color("ecddc9") if locked else STOCK))
	a.draw_rect(Rect2(origin,stub),fill)
	var pos=origin+stub*.5
	if not wide:pos.y+=6
	a.artwork.draw(a,id,pos,strip*.83)
	if locked:
		a.draw_rect(Rect2(origin,stub),Color("bcac9abe"))
		var badge=Art.Y if tier==a.account.access_tier()+1 else Art.PAPER
		var corner=origin+stub-Vector2(22,22)
		a.box(corner.x,corner.y,22,22,ink)
		a.TierUI.lock_icon(a,corner+Vector2(11,10),1.,badge)
	elif a.fresh_games.has(id):
		a.box(origin.x+stub.x-35,origin.y+stub.y-17,35,17,Art.RED)
		a.txt("NEW",origin.x+stub.x-18,origin.y+stub.y-9,10,STOCK,0,true)
	a.box(origin.x,origin.y,27,18,ink)
	a.txt("%02d"%(id+1),origin.x+14,origin.y+9,11,STOCK,0,true)
	var axis=Vector2.RIGHT if wide else Vector2.DOWN
	var seam=origin+(Vector2.DOWN if wide else Vector2.RIGHT)*strip
	var length=int(w if wide else h)
	for n in range(4,length-3,7):
		a.draw_line(seam+axis*n,seam+axis*(n+3),ink,1.5)
	a.draw_rect(r.grow(-1),ink,false,2)
	for end in [seam,seam+axis*length]:
		a.draw_circle(end,5,ink)
		a.draw_circle(end,3,MAT)
	var title=mid+(Vector2.DOWN if wide else Vector2.RIGHT)*strip*.5
	var tw=w-16 if wide else w-strip-9
	var color=STOCK if selected else ink
	var score=a.record(id)
	var name=a.NAMES[id]
	var rows=name.split(" ",false,1) if not wide and a.bold.get_string_size(name,0,-1,15).x>tw else [name]
	if score or locked:title.y-=10
	for j in rows.size():
		fit(a,rows[j],title.x,title.y+(j-(rows.size()-1)*.5)*18,tw,19 if wide else 15,color,true)
	if locked:
		fit(a,"T%d 해금"%tier,title.x,r.end.y-15,tw,13,MAT if selected else Art.RUST,true)
	elif score:
		fit(a,a.measure(id,score),title.x,r.end.y-15,tw,13,MAT if selected else Color("a93219"),true)
	if selected:
		a.draw_rect(r.grow(2),STAMP,false,3)
		var pt=Vector2(r.end.x,origin.y)
		a.draw_colored_polygon([pt,pt+Vector2(-17,0),pt+Vector2(0,17)],STAMP)

static func menu(a):
	var s=a.layout
	a.draw_rect(s.bounds().grow(1),MAT)
	var pos=s.menu.position
	var title_y=pos.y+(43 if s.wide else 30)
	a.txt("미니게임",pos.x,title_y,24,P.INK,-1,true)
	var count="%d/%d"%[a.account.game_count(),a.NAMES.size()] if a.account.member else "%d종"%a.NAMES.size()
	a.box(pos.x+104,title_y-11,53,24,P.INK)
	a.txt(count,pos.x+130,title_y+1,13,STOCK,0,true)
	if s.wide:Art.check(a,pos.x+165,title_y-6,13,6,P.INK)
	a.button(s.collection_button(),"수집함")
	a.button(s.mute_button(),"소리 끔" if a.muted else "소리 켬")
	for j in a.GROUPS.size():a.button(a.tab_rect(j),a.GROUPS[j],a.page==j)
	var hover=a.get_local_mouse_position()
	var focus=a.last_choice
	var ids=range(a.page*10,mini(a.page*10+10,a.NAMES.size()))
	if not OS.has_feature("mobile"):
		for i in ids:
			if a.tile(i).has_point(hover):focus=i
	for i in ids:
		ticket(a,a.tile(i),i,i==focus)
	var home=s.home_button()
	a.button(home,"")
	a.lobby.icon(0,140,home.get_center().y,P.INK)
	a.txt("로비로",191,home.get_center().y,15,P.INK,0,true)

static func fit(a,st,x,y,width,sz,c=preload("res://ui_palette.gd").TEXT,strong=false):
	var font=a.bold if strong else a.font
	while sz>10 and font.get_string_size(st,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>width:sz-=1
	a.txt(st,x,y,sz,c,0,strong)

static func lines(a,st,rect,sz,c):
	# Break Korean instructions between words. The line count stays bounded
	# by the space reserved above the pause control.
	var parts=[]
	var row=""
	for word in st.split(" ",false):
		var next=word if row.is_empty() else row+" "+word
		if not row.is_empty() and a.font.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>rect.size.x:
			parts.append(row)
			next=word
		row=next
	if not row.is_empty():parts.append(row)
	var step=minf(sz+8.,rect.size.y/maxi(1,parts.size()))
	var y=rect.get_center().y-(parts.size()-1)*step*.5
	for phrase in parts:
		fit(a,phrase,rect.get_center().x,y,rect.size.x,sz,c)
		y+=step

static func control(a,rect,label,accent,offset):
	var tint=P.ACCENT if a.state=="menu" else P.cover(a.id)
	var hover=not OS.has_feature("mobile") and rect.has_point(a.get_local_mouse_position()-offset)
	var center=rect.get_center()
	var base=P.INK if accent else STOCK
	if a.state!="menu" and accent:base=tint
	if hover:base=STAMP if a.state=="menu" else MAT
	var dark=base==P.INK or base==STAMP
	var text=STOCK if dark else P.INK
	a.draw_rect(rect,base)
	a.draw_rect(rect.grow(-1),P.INK,false,2)
	if accent:
		if rect.size.x>260 and a.state!="menu":
			Art.check(a,rect.position.x+16,center.y-6,6,6,text)
		a.box(rect.position.x+2,rect.end.y-5,rect.size.x-4,3,MAT if dark else P.INK)
		if rect.size.x>250:
			var pt=rect.end-Vector2(24,rect.size.y*.5)
			a.draw_colored_polygon([pt+Vector2(-4,-7),pt+Vector2(5,0),pt+Vector2(-4,7)],text)
	fit(a,label,center.x,center.y-int(accent),rect.size.x-10,17 if rect.size.x>260 else 15,text,true)

static func banner(a):
	var tint=P.cover(a.id)
	a.box(16,18,328,104,STOCK)
	a.box(16,18,100,104,tint)
	for j in 13:a.box(114,22+j*8,2,4,P.INK)
	Art.punch(a,115,18,P.BACKGROUND)
	Art.punch(a,115,122,P.BACKGROUND)
	if a.portrait:a.draw_texture_rect(a.portrait.get_texture(),Rect2(22,24,92,92),false)
	a.box(122,35,33,21,tint)
	a.txt("%02d"%(a.id+1),139,45,13,P.INK,0,true)
	a.txt(a.GROUPS[a.id/10],164,45,13,P.INK,-1,true)
	a.box(296,24,42,42,tint)
	a.artwork.draw(a,a.id,Vector2(317,45),36)
	var size=24
	while a.bold.get_string_size(a.NAMES[a.id],HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>212:size-=1
	a.txt(a.NAMES[a.id],122,86,size,P.INK,-1,true)
	Art.check(a,123,105,12,5,P.INK)
	Art.barcode(a,284,104,11,P.INK)

# Short labels describe existing controls. The live guide remains authoritative.
const ACTIONS=[
	"점프","좌우 이동","조준 후 놓기","끌어서 놓기","블록 밀기","자리 바꾸기","선 긋기","박자에 맞춰 점프","방향 전환","좌우 이동",
	"터치","좌우 이동","좌우 이동","터치","좌우 이동","터치","눌렀다 떼기","좌우 누르기","끌어서 받기","신호에 터치",
	"짝 선택","순서대로 터치","조각 선택","짧게 · 길게 누르기","숫자 선택","칸 칠하기","방향 전환","눌러서 회전","차이 찾기","순서대로 터치",
	"당겼다 놓기","조준 후 놓기","두 번 터치","밀어 올리기","당겼다 놓기","밀어서 슛","좌우 누르기","타이밍 맞추기","번갈아 누르기","당겼다 놓기"]

static func guide(a,x,cube):
	var wide=a.layout.wide
	var tint=P.cover(a.id)
	var paused=a.state=="paused"
	var action=1 if a.id in [20,23] else 0
	var rows=a.GUIDE[a.id].duplicate()
	var first=rows.pop_at(action)
	var title="일시 정지" if paused else "게임 방법"
	var tag=ACTIONS[a.id] if a.id<ACTIONS.size() else "조작"
	var y=(74 if wide else 133) if cube else (86 if wide else 136)
	var height=(109 if wide else 112) if cube else (171 if wide else 161)
	var full=not paused and not a.MODES.has(a.id)
	var extra=(73 if wide else 63) if full else 0
	height+=extra
	var line_y=y+(27 if cube else 38)
	a.box(x-164,y,328,height,STOCK)
	a.box(x-164,y,328,line_y-y,tint)
	a.box(x-164,y,91,line_y-y,P.INK)
	a.txt(title,x-119,(line_y+y)*.5,14,STOCK,0,true)
	a.txt(tag,x-61,(line_y+y)*.5,14,P.INK,-1,true)
	if a.id in [2,5]:Alley.shop_sign(a,x+112,(line_y+y)*.5,82)
	elif a.id in [3,6]:Alley.rect(a,Alley.AWNING,x+68,y+9,86,19)
	elif a.id in [0,7]:Alley.rect(a,Alley.FENCE,x+68,y+8,85,23)
	else:Art.check(a,x+114,(line_y+y)*.5-5,8,5,P.INK)
	if full:
		Art.gesture(a,a.id,x,line_y+extra*.5+9,tint)
		if a.id==6:Alley.scale_with_apple(a,x-103,line_y+extra*.5+10,48)
		if a.id==2:Alley.rect(a,Alley.SHELF,x-134,line_y+9,56,56)
	var mid=line_y+(16 if cube else 28)+extra
	fit(a,first,x,mid,305,16 if cube else 18,P.INK,true)
	var seam=mid+(14 if cube else 25)
	for j in 32:a.box(x-156+j*10,seam,5,1,Color("c9ae85"))
	for side in [-164,164]:Art.punch(a,x+side,seam,P.GUTTER if wide else P.BACKGROUND)
	for j in 2:
		var yy=seam+(13+j*21 if cube else 20+j*27)
		a.box(x-151,yy-3,6,6,STAMP)
		fit(a,rows[j],x+6,yy,286,13 if cube else 14,P.INK)

static func best_strip(a,y):
	var score=a.record(a.id)
	a.box(16,y-19,328,38,P.PANEL)
	a.lobby.icon(4,37,y,MAT,.88)
	a.txt("최고 기록",55,y,13,MAT,-1,true)
	fit(a,a.measure(a.id,score,true),229,y,214,14,STOCK,true)

static func result(a,x):
	var wide=a.layout.wide
	var tint=P.cover(a.id)
	var value=a.measure(a.id,a.last,true) if a.last else ("패배" if a.id==9 else "기록 제외")
	var parts=value.split("·",true,1)
	var top=112 if wide else 151
	a.box(x-156,top-18,312,145,STOCK)
	for j in 25:a.box(x-147+j*12,top+70,7,1,Color("ad9777"))
	for side in [-156,156]:a.draw_circle(Vector2(x+side,top+70),6,P.BACKGROUND)
	fit(a,a.reason,x,top,313,18,P.INK,true)
	if a.id in [0,7] and a.last:
		var value_text=("%d px"%a.last[1]) if a.id==0 else ("%d회"%a.last[0])
		Alley.board(a,x+92,top+43,value_text)
		fit(a,parts[0].strip_edges(),x-54,top+48,192,37,Color("b82f17"),true)
	else:fit(a,parts[0].strip_edges(),x,top+48,310,39,Color("b82f17"),true)
	if a.id==0 and a.last:
		a.txt("이번 점수",x-54,top+84,13,P.INK,0,true)
		a.txt("달린 거리",x+92,top+84,13,P.INK,0,true)
	elif parts.size()>1:fit(a,parts[1].strip_edges(),x,top+84,310,15,P.INK)
	fit(a,a.game.detail(),x,top+109,312,14,P.INK)
	fit(a,a.account.reward,x,top+143,312,15,P.GOLD,true)
	if not wide:
		a.box(x-156,313,312,67,P.PANEL)
		a.txt("개인 최고 기록 경신!" if a.best else "개인 최고 기록",x,332,14,tint,0,true)
		fit(a,a.measure(a.id,a.record(a.id),true),x,359,300,17,P.PAPER,true)

static func landscape_play(a,points):
	var s=a.layout
	s.mask(a,s.FIELD,s.BACK)
	a.draw_rect(s.FIELD.grow(1),a.SOFT,false,1)
	var left=s.play_panel(true)
	var right=s.play_panel(false)
	var x=left.get_center().x
	var y=right.get_center().x
	var w=left.size.x
	var game=a.game
	var tint=P.cover(a.id)
	a.box(left.position.x,80,w,4,tint)
	a.draw_rect(left,a.PANEL)
	a.txt("%s   /   %02d"%[a.GROUPS[a.id/10],a.id+1],x,119,13,tint,0,true)
	a.HandProps.draw(a,Rect2(x-57,147,114,114))
	fit(a,a.NAMES[a.id],x,293,w-16,21,a.TEXT,true)
	fit(a,points,x,342,w-16,26,tint,true)
	if game.lives>0:
		for j in 3:a.draw_circle(Vector2(x+22*(j-1),387),6,a.RED if j<game.lives else a.SOFT)
	lines(a,game.status,Rect2(left.position.x+8,406,w-16,57),14,a.TEXT)
	a.box(left.position.x+15,473,w-30,1,a.SOFT)
	a.txt("개인 최고 기록",x,503,13,a.MUTED)
	fit(a,a.measure(a.id,a.record(a.id)),x,538,w-20,17,a.GOLD,true)
	a.draw_rect(Rect2(right.position,Vector2(w,344)),a.PANEL)
	a.txt("게임 안내",y,121,18,a.TEXT,0,true)
	a.box(right.position.x+12,151,w-24,1,a.SOFT)
	var text=game.course if game.course else a.GUIDE[a.id][2]
	lines(a,text,Rect2(right.position.x+12,167,w-24,91),16,tint)
	var hint=game.hint if game.hint else a.GUIDE[a.id][1]
	lines(a,hint,Rect2(right.position.x+12,263,w-24,126),15,a.TEXT)
	a.button(s.play_button(true),"일시 정지",true)
	a.button(s.play_button(false),"소리 끔" if a.muted else "소리 켬")

static func split_screen(a):
	var s=a.layout
	var x=180-s.split.x
	var y=180+s.split.x
	var id=a.id
	var ready=a.state=="ready"
	var over=a.state=="over"
	var paused=a.state=="paused"
	var cube=id==4 and ready
	a.draw_rect(Rect2(x-179,67,358,506),a.PANEL)
	a.draw_rect(Rect2(y-179,67,358,506),s.GUTTER)
	var tint=P.cover(id)
	a.box(x-179,67,358,5,tint)
	Art.check(a,x+89,104,10,7,tint)
	Art.barcode(a,x-23,531,19,tint)
	for n in 31:a.box(x-152+n*10,382,5,1,tint)
	a.box(x-165,79,64,64,tint)
	a.artwork.draw(a,id,Vector2(x-133,111),56)
	a.txt("%s   /   %02d"%[a.GROUPS[id/10],id+1],x,110,15,tint,0,true)
	if a.portrait:a.draw_texture_rect(a.portrait.get_texture(),Rect2(x-77,145,154,154),false)
	a.txt(a.NAMES[id],x,338,25,a.TEXT,0,true)

	a.txt("개인 최고 기록 경신!" if over and a.best else "개인 최고 기록",x,427,15,a.MUTED)
	fit(a,a.measure(id,a.record(id),true),x,471,332,18,a.GOLD,true)
	if over:
		result(a,y)
		if a.previous and a.last:fit(a,"이전 최고   "+a.measure(id,a.previous),y,316 if a.souvenirs.summary else 344,314,14,a.MUTED)
	else:
		guide(a,y,cube)
		if ready and a.MODES.has(id):
			if cube:a.txt("섞기 횟수 선택",y,200,13,a.ACCENT)
			for i in a.MODES[id].size():a.button(a.option(i),a.MODES[id][i],a.modes[id]==i)
		if paused:a.button(Rect2(y-156,326,312,52),"처음부터")
		var legacy="0/0" if id==0 else "%d/%d"%[id,a.modes[id]]
		if ready and id!=4 and a.records.has(legacy):
			fit(a,"이전 기록   "+a.measure(id,a.records[legacy]),y,351,320,13,a.MUTED)
	a.txt("로비로",y,537,15,a.ACCENT,0,true)
	if a.account.pending()>0:a.draw_circle(Vector2(y+32,533),4,a.RED)
