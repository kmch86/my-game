extends RefCounted

# Drawing and picking use the same rectangles from screen_layout.gd.
static func menu(a):
	var s=a.layout
	var pos=s.menu.position
	var title_y=pos.y+(43 if s.wide else 29)
	a.txt("미니게임",pos.x,title_y,24,a.COLORS[5],-1,true)
	a.txt("40종",pos.x+103,title_y+2,14,a.GREEN,-1,true)
	a.button(s.collection_button(),"수집함")
	a.txt("소리 끔" if a.muted else "소리 켬",s.mute_button().get_center().x,title_y,14,a.GREEN)
	for j in 4:a.button(a.tab_rect(j),a.GROUPS[j],a.page==j)
	var hover=a.get_local_mouse_position()
	for i in range(a.page*10,a.page*10+10):
		var rect=a.tile(i)
		var p=rect.position
		var w=rect.size.x
		var h=rect.size.y
		var score=a.record(i)
		var highlighted=rect.has_point(hover) and not OS.has_feature("mobile")
		a.draw_rect(rect,a.SOFT if highlighted else a.PANEL)
		if highlighted:a.draw_rect(rect.grow(-1),a.GREEN,false,2.)
		var left=p.x+14
		var num_size=15 if s.wide else 12
		var title_size=19 if w>=181 else 16
		while title_size>12 and a.bold.get_string_size(a.NAMES[i],HORIZONTAL_ALIGNMENT_LEFT,-1,title_size).x>w-24:title_size-=1
		a.txt("%02d"%(i+1),left,p.y+h*.22,num_size,a.GREEN,-1,true)
		a.txt(a.NAMES[i],left,p.y+h*.50,title_size,Color.WHITE,-1,true)
		if s.wide:
			a.box(left,p.y+h*.68,w-28,1,a.SOFT)
			if score:a.lobby.icon(4,p.x+w-25,p.y+h*.22,a.GOLD,.85)
		a.txt(a.measure(i,score),left,p.y+h*.80,14 if s.wide else 12,a.GOLD if score else a.MUTED,-1)
	var home=s.home_button()
	a.draw_rect(home,a.SOFT)
	a.lobby.icon(0,140,home.get_center().y,a.GREEN)
	a.txt("로비로",191,home.get_center().y,15,a.GREEN,0,true)

static func fit(a,st,x,y,width,sz,c=Color.WHITE,strong=false):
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
	a.draw_rect(left,a.PANEL)
	a.txt("%s   /   %02d"%[a.GROUPS[a.id/10],a.id+1],x,119,13,a.GREEN,0,true)
	a.draw_texture_rect(a.portrait.get_texture(),Rect2(x-57,147,114,114),false)
	fit(a,a.NAMES[a.id],x,293,w-16,21,Color.WHITE,true)
	fit(a,points,x,342,w-16,26,a.GREEN,true)
	if game.lives>0:
		for j in 3:a.draw_circle(Vector2(x+22*(j-1),387),6,a.RED if j<game.lives else a.SOFT)
	lines(a,game.status,Rect2(left.position.x+8,406,w-16,57),14,Color.WHITE)
	a.box(left.position.x+15,473,w-30,1,a.SOFT)
	a.txt("개인 최고 기록",x,503,13,a.MUTED)
	fit(a,a.measure(a.id,a.record(a.id)),x,538,w-20,17,a.GOLD,true)
	a.draw_rect(Rect2(right.position,Vector2(w,344)),a.PANEL)
	a.txt("게임 안내",y,121,18,Color.WHITE,0,true)
	a.box(right.position.x+12,151,w-24,1,a.SOFT)
	var text=game.course if game.course else a.GUIDE[a.id][2]
	lines(a,text,Rect2(right.position.x+12,167,w-24,91),16,a.GREEN)
	var hint=game.hint if game.hint else a.GUIDE[a.id][1]
	lines(a,hint,Rect2(right.position.x+12,263,w-24,126),15,Color.WHITE)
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
	a.txt("%s   /   %02d"%[a.GROUPS[id/10],id+1],x,110,15,a.GREEN,0,true)
	if a.portrait:a.draw_texture_rect(a.portrait.get_texture(),Rect2(x-77,145,154,154),false)
	a.txt(a.NAMES[id],x,338,25,Color.WHITE,0,true)
	a.box(x-125,382,250,1,a.SOFT)
	a.txt("개인 최고 기록 경신!" if over and a.best else "개인 최고 기록",x,427,15,a.MUTED)
	fit(a,a.measure(id,a.record(id),true),x,471,332,18,a.GOLD,true)
	if over:
		fit(a,a.reason,y,132,326,20,a.GOLD,true)
		fit(a,a.measure(id,a.last,true) if a.last else ("패배" if id==9 else "기록 제외"),y,199,326,22,Color.WHITE,true)
		fit(a,a.game.detail(),y,239,322,15,a.MUTED)
		fit(a,a.account.reward,y,289,322,16,a.GREEN,true)
		if a.previous and a.last:fit(a,"이전 최고   "+a.measure(id,a.previous),y,344,314,14,a.MUTED)
	else:
		a.txt("일시 정지" if paused else "게임 방법",y,95 if cube else 116,17,a.GOLD,0,true)
		for j in 3:fit(a,a.GUIDE[id][j],y,(121+j*23 if cube else 158+j*31),327,15)
		if ready and a.MODES.has(id):
			if cube:a.txt("섞기 횟수 선택",y,200,13,a.GREEN)
			for i in a.MODES[id].size():a.button(a.option(i),a.MODES[id][i],a.modes[id]==i)
		if paused:a.button(Rect2(y-156,326,312,52),"처음부터")
		var legacy="0/0" if id==0 else "%d/%d"%[id,a.modes[id]]
		if ready and id!=4 and a.records.has(legacy):
			fit(a,"이전 기록   "+a.measure(id,a.records[legacy]),y,351,320,13,a.MUTED)
	a.txt("로비로",y,537,15,a.GREEN,0,true)
	if a.account.pending()>0:a.draw_circle(Vector2(y+32,533),4,a.RED)
