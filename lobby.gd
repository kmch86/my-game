extends RefCounted

const Art=preload("res://ticket_art.gd")
const Preview=preload("res://models/preview.gd")
const TITLES=["골목 오락실","캐릭터 꾸미기","장비","스킬","업적"]
const TABS=["홈","꾸미기","장비","스킬","업적"]
const NAV=Rect2(0,592,360,48)
var tab_width=NAV.size.x/TABS.size()
const Palette=preload("res://ui_palette.gd")
const TINT=Palette.ACCENT
const INK=Palette.BACKGROUND
const SURFACE=Palette.PANEL
const DIM=Palette.MUTED
const LIGHT=Palette.TEXT
const EDGE=Palette.BORDER
const GOLD=Palette.GOLD
const ICON_SCALE=.90
var ui
var game
var account
var view
var mood
var wardrobe=preload("res://equipment.gd").new()
var hair=preload("res://hair_picker.gd").new()
var tab=0
var category=0
var chosen=0
var preview=-1
var page=0
var zones=[]
var toast=""
var duration=0.0
var inspection=preload("res://models/inspection.gd").new()
var spin_to=null
var motion=preload("res://lobby_motion.gd").new()

func setup(root,profile):
	game=root
	ui=root
	account=profile
	view=Preview.new()
	ui.add_child(view)
	view.setup()
	mood=view.expression
	mood.react(mood.HAPPY,1.25)
	motion.setup(root,NAV.position.y)
	motion.draw.connect(paint_page)
	inspection.enter(tab,view)
	refresh()
	view.performance.play(&"Greet")
func editing_hair():
	return tab==1 and category in [2,5]

func resize():
	var extra=game.layout.pad
	motion.resize(tab,extra)
	if tab==0:
		inspection.layout(Vector2(251,344+2*extra))
	# Hit regions are rebuilt on the next draw in the same local space.
	zones.clear()

func refresh():
	var item=wardrobe.fitting if tab==2 and wardrobe.catalog else preview
	var gear=account.worn(item)
	if editing_hair():gear.erase(hair.CAP)
	view.dress_profile(account,gear,view.PREVIEW_SIZE)
func notice(message):
	toast=message
	duration=1.7
func change(index):
	cancel_gestures()
	if index!=tab or (tab==2 and wardrobe.catalog) or hair.expanded:
		motion.begin(index,inspection,index>tab)
	else:
		motion.has_bar=index<=2
		motion.hide_character=false
		motion.settle(index)
	hair.expanded=false
	tab=index
	inspection.enter(tab,view,motion.progress<1.)
	resize()
	preview=-1
	duration=0
	chosen=0
	if tab==2:wardrobe.open(self)
	if tab==4:page=0
	spin_to=0.0
	refresh()
	view.performance.reset_track()
	if editing_hair():hair.focus(self)
	zones.clear()
	ui.queue_redraw()
func tick(dt):
	duration=maxf(0,duration-dt)
	if tab==2 and wardrobe.catalog:wardrobe.tick(self,dt)
	if hair.expanded:hair.grid.tick(dt)
	motion.advance(dt,tab,inspection,view)
	if tab<=2 and motion.opacity>0.:
		mood.lobby_tick(dt,tab==0 and inspection.fingers.is_empty() and inspection.target<=1.)
		if motion.progress>=1.:inspection.tick(view,dt)
		if spin_to!=null:
			view.turn=lerp_angle(view.turn,spin_to,minf(1,dt*10))
			if absf(angle_difference(view.turn,spin_to))<.005:spin_to=null
		view.animate(dt,-1.,tab==0 and inspection.fingers.is_empty() and inspection.target<=1. and motion.progress>=1.)
		if editing_hair():
			view.center_portrait(smoothstep(1.5,3.2,inspection.zoom),inspection.center.x)

func over_character(p):
	if tab>2 or hair.expanded or not motion.accepts_input():return false
	if tab==2 and wardrobe.catalog and (wardrobe.browsing() or wardrobe.filter_menu or wardrobe.over_details(p)):return false
	if not inspection.frame.has_point(p):return false
	for z in zones:
		if z[0].has_point(p):return false
	return true

func magnify(p,factor):
	if not inspection.fingers.is_empty() or not over_character(p):return
	inspection.adjust(factor,p,p)

func wheel(p,steps,allow_zoom=true):
	if not motion.accepts_input() or not inspection.fingers.is_empty():return
	if tab==1 and category==5:
		if hair.expanded:
			if hair.grid.area.has_point(p):hair.grid.wheel(steps)
			return
		if hair.STRIP.has_point(p):
			if steps!=0 and hair.pointer==-1:hair.select(self,"hair_page",1 if steps<0 else -1)
			return
	if tab==2 and not wardrobe.catalog and wardrobe.STRIP.has_point(p):
		if steps!=0 and wardrobe.strip_pointer==-1:wardrobe.page_by(self,1 if steps<0 else -1)
		return
	if tab==2 and wardrobe.catalog and wardrobe.grid.area.has_point(p):
		if not wardrobe.filter_menu:wardrobe.grid.wheel(steps)
		return
	if allow_zoom:magnify(p,pow(inspection.STEP,clampf(steps,-8.,8.)))

func cancel_gestures():
	inspection.release_all()
	hair.cancel()
	wardrobe.strip_pointer=-1
	wardrobe.grid.cancel()

func touch(id,p,pressed):
	if not pressed:
		if hair.release(self,id,p):return
		if wardrobe.strip_pointer==id:
			wardrobe.release_strip(self,p)
			return
		if wardrobe.grid.pointer==id:
			var item=wardrobe.grid.release(p)
			if item>=0:act("inspect",item)
			return
		if inspection.end(id):
			spin_to=0.0
			if absf(p.x-inspection.frame.get_center().x)<inspection.frame.size.y*.24*inspection.zoom:
				mood.tap()
				view.performance.play(&"Touch_L" if p.x<inspection.frame.get_center().x else &"Touch_R")
			ui.beep(800)
		return
	# A second finger belongs to the ongoing gesture, even over a slot button.
	if not inspection.fingers.is_empty():
		if id!=99 and not inspection.fingers.has(99):inspection.begin(id,p)
		return
	# Navigation stays live when the old page is fading or another tab is tapped.
	var next=navigation_at(p)
	if next>=0:
		if tab==0:game.directory.open(game,next)
		elif tab!=next or (tab==2 and wardrobe.catalog) or hair.expanded:act("tab",next)
		return
	if next==-2:return
	if not motion.accepts_input():return
	if tab==1 and category==5 and hair.press(id,p):return
	if wardrobe.strip_pointer!=-1:return
	if tab==2 and not wardrobe.catalog and wardrobe.STRIP.has_point(p):
		wardrobe.press_strip(self,id,p)
		return
	if tab==2 and wardrobe.catalog:
		if wardrobe.grid.pointer!=-1:return
		if wardrobe.filter_menu:
			for z in zones:
				if z[1]=="filter" and z[0].has_point(p):
					act("filter",z[2])
					return
			act("filters",0)
			return
		if not wardrobe.grid.items.is_empty() and wardrobe.grid.area.has_point(p):
			wardrobe.grid.begin(id,p)
			return
	for z in zones:
		if z[0].has_point(p):
			act(z[1],z[2])
			return
	if over_character(p):
		inspection.begin(id,p)
		spin_to=null
func drag(id,p):
	if hair.grid.pointer==id:
		hair.grid.drag(p)
		return
	if wardrobe.grid.pointer==id:
		wardrobe.grid.drag(p)
		return
	inspection.drag(id,p,view)
func act(action,i):
	var d=account.data
	duration=0
	ui.beep(510)
	match action:
		"zoom":
			inspection.step(i,inspection.frame.get_center())
			if i>0 and tab==2:
				inspection.show_slot(account.ITEMS[chosen][2],d.sex)
		"turn":
			spin_to=(view.turn if spin_to==null else spin_to)+i*PI*.5
		"tab":change(i)
		"hair_style","hair_turn","hair_page","hair_filter","hair_all","hair_uncap":
			hair.select(self,action,i)
			if action=="hair_style":view.performance.play(&"Fix_Hair")
		"catalog","catalog_group","layout","filters","filter","inspect","dismiss","group","slot","gear_page","item","cancel_preview","dye":
			wardrobe.select(self,action,i)
		"audio":
			ui.muted=not ui.muted
			ui.save()
		"souvenirs":game.souvenirs.open(game,"lobby")
		"games":
			ui.state="menu"
			zones.clear()
		"sex":
			var switched=i!=d.sex
			if switched:
				mood.reset()
				mood.react(mood.HAPPY,1.1)
			d.sex=i
			spin_to=0.0
			account.save()
			if tab==2 and switched:
				wardrobe.focus_slot(self,account.ITEMS[chosen][2],false)
				zones.clear()
			else:refresh()
			if switched:view.performance.play(&"Greet")
			if switched and editing_hair():hair.sync(self)
		"part":
			var was_hair=editing_hair()
			category=i
			if was_hair!=editing_hair():
				refresh()
				if editing_hair():hair.focus(self)
				else:hair.leave(self)
			zones.clear()
		"build":
			if d.builds[d.sex]!=i:mood.react(mood.CURIOUS,.65)
			d.builds[d.sex]=i
			account.save()
			refresh()
		"tier_info":notice("도장 등급 %d부터 사용할 수 있어요"%account.tier_needed(i))
		"belt_info":notice("수련 수첩에서 띠를 관리해요")
		"belt_rank":
			if account.member:return
			mood.react(mood.HAPPY)
			account.appearance().belt_rank=i
			account.save()
			refresh()
		"retro":
			d.retro=not d.retro
			account.save()
			refresh()
		"paint":
			if account.appearance().colors[category]!=i:mood.react(mood.CONTENT,.8)
			view.performance.play(&"Fix_Hair" if category==2 else &"Look_Clothes")
			account.appearance().colors[category]=i
			account.save()
			refresh()
		"wear":
			if i==wardrobe.selected_id(self) and account.equip(i):
				preview=-1
				wardrobe.fitting=-1
				refresh()
				var worn=account.wearing(i)
				outfit_reaction(i,worn)
				mood.react(mood.DELIGHT if worn else mood.CONTENT,.95,2)
				var name=account.ITEMS[i][1]
				if i>=account.Kit.FIRST_LOOK:
					notice("코디를 적용했어요" if worn else "기본 복장으로 돌아왔어요")
				elif wardrobe.catalog and name.length()>8:
					notice("착용했어요" if worn else "해제했어요")
				else:notice(name+(" 착용" if worn else " 해제"))
		"purchase":
			if i!=wardrobe.selected_id(self) or account.owned(i):return
			if account.buy(i):
				if wardrobe.catalog:
					if wardrobe.filter==2:wardrobe.filter=1
					wardrobe.sync_selection(account,i)
				preview=-1
				wardrobe.fitting=-1
				refresh()
				outfit_reaction(i,true)
				notice("구매하고 착용했습니다")
				mood.react(mood.DELIGHT,1.2,2)
			else:
				notice("코인이 부족해요. 게임에서 모아 보세요")
				mood.react(mood.WORRIED,.85,2)
		"goal":
			change(4)
			page=0
		"skill":
			d.skill=i
			account.save()
			notice(account.TALENTS[i]+" 적용 중")
		"upgrade":
			if account.upgrade(i):
				notice(account.TALENTS[i]+" 강화 완료")
				mood.react(mood.HAPPY,1.,2)
			else:
				notice("코인이 부족해요. 게임에서 모아 보세요")
				mood.react(mood.WORRIED,.85,2)
		"claim":
			if account.claim(i):
				mood.react(mood.DELIGHT,1.25,3)
				notice(account.prize(i)+" 획득"+("  ·  장비에서 착용" if i in [0,2] else ""))
				ui.beep(960)
		"page":page=i
	ui.queue_redraw()

func outfit_reaction(i,worn):
	if worn and account.ITEMS[i][2]==2:
		# The authored turn already presents the back of the bag.
		spin_to=0.
		view.performance.play(&"Show_Bag")
	else:view.performance.play(&"Outfit_Pose" if worn else &"Look_Clothes")

func hit(r,action,value=0):
	if ui==motion:r.position+=motion.position
	zones.append([r,action,value])
func label(text,x,y,size=14,col=LIGHT,align=0,strong=false):
	var font_size=size - (2 if size>=19 else (1 if size>=12 else 0))
	ui.txt(text,x,y,font_size,col,align,strong)
func panel(r,c,border=Color.TRANSPARENT):
	if c.a>0:ui.draw_rect(r,c)
	if border.a>0:ui.draw_rect(r.grow(-.5),border,false,1.)
func btn(r,title,action,i=0,selected=false,fs=14):
	Art.button(self,r,title,selected,fs,action!="")
	if action!="":hit(r,action,i)
func line(points,c,width=1.8):
	ui.draw_polyline(PackedVector2Array(points),c,width,true)
func ring(p,r,c,w=1.7):ui.draw_arc(p,r,0,TAU,36,c,w,true)
func disc(p,r,c):ui.draw_circle(p,r,c,true,-1,true)
func icon(k,x,y,c,scale=1.0):
	ui.draw_set_transform(Vector2(x,y),0,Vector2.ONE*scale*ICON_SCALE)
	match k:
		0:
			line([Vector2(-10,0),Vector2(0,-9),Vector2(10,0)],c)
			line([Vector2(-7,-2),Vector2(-7,8),Vector2(-2,8),Vector2(-2,2),Vector2(2,2),Vector2(2,8),Vector2(7,8),Vector2(7,-2)],c)
		1:
			line([Vector2(-4,-8),Vector2(-11,-4),Vector2(-8,1),Vector2(-6,0),Vector2(-6,9),Vector2(6,9),Vector2(6,0),Vector2(8,1),Vector2(11,-4),Vector2(4,-8)],c)
			ui.draw_arc(Vector2(0,-8),4,0,PI,14,c,1.8,true)
		2:
			line([Vector2(-4,-6),Vector2(-4,-10),Vector2(4,-10),Vector2(4,-6)],c)
			line([Vector2(-8,9),Vector2(-8,-4),Vector2(-6,-6),Vector2(6,-6),Vector2(8,-4),Vector2(8,9),Vector2(-8,9)],c)
			line([Vector2(-5,1),Vector2(5,1),Vector2(5,6),Vector2(-5,6),Vector2(-5,1)],c,1.5)
		3,8:
			line([Vector2(1,-10),Vector2(-7,1),Vector2(-1,1),Vector2(-3,10),Vector2(7,-2),Vector2(1,-2),Vector2(1,-10)],c,2)
		4:
			line([Vector2(-6,-8),Vector2(6,-8),Vector2(5,0),Vector2(2,3),Vector2(-2,3),Vector2(-5,0),Vector2(-6,-8)],c)
			for s in [-1,1]:
				line([Vector2(6*s,-6),Vector2(10*s,-6),Vector2(9*s,-2),Vector2(5*s,0)],c)
			line([Vector2(0,3),Vector2(0,8)],c)
			line([Vector2(-5,9),Vector2(5,9)],c)
		5:
			line([Vector2(-12,-7),Vector2(12,-7),Vector2(12,8),Vector2(-12,8),Vector2(-12,-7)],c)
			line([Vector2(-8,0),Vector2(-2,0)],c)
			line([Vector2(-5,-3),Vector2(-5,3)],c)
			disc(Vector2(7,-1.6),1.6,c)
			disc(Vector2(3.5,1.6),1.6,c)
		6:
			line([Vector2(-9,-3),Vector2(-5,-3),Vector2(1,-8),Vector2(1,8),Vector2(-5,3),Vector2(-9,3),Vector2(-9,-3)],c)
			if ui.muted:
				line([Vector2(5,-3),Vector2(11,3)],c)
				line([Vector2(5,3),Vector2(11,-3)],c)
			else:
				for r in [5,9]:ui.draw_arc(Vector2.ZERO,r,-.69,.69,14,c,1.8,true)
		7:
			disc(Vector2.ZERO,9,GOLD)
			ring(Vector2.ZERO,6,Color("dc8d32"),1.2)
			line([Vector2(0,-3),Vector2(0,3)],Color("bc732b"),2)
		10:
			ring(Vector2.ZERO,10,c)
			line([Vector2(-5,5),Vector2(-2,-2),Vector2(5,-5),Vector2(2,2),Vector2(-5,5)],c)
		11:
			for side in [-1,1]:
				line([Vector2(0,-6),Vector2(10*side,-9),Vector2(10*side,6),Vector2(0,9),Vector2(0,-6)],c)
		9:
			line([Vector2(-5,0),Vector2(-1,4),Vector2(6,-4)],c,2.5)
	ui.draw_set_transform(Vector2.ZERO)

func header():
	var inset=game.layout.pad if tab==0 else 0.
	if tab==0:
		panel(Rect2(15,11-inset,34,32),Art.RED)
		icon(5,32,27-inset,Art.PAPER,1.12)
		label(TITLES[0],58,27-inset,24,Art.PAPER,-1,true)
		Art.check(ui,184,21-inset,6,6,Art.Y)
		return
	var title="인벤토리" if tab==2 and wardrobe.catalog else TITLES[tab]
	if hair.expanded:title="헤어 목록"
	var compact=tab==2 or hair.expanded
	var x=12 if compact else 16
	var width=26 if compact else 33
	ui.box(x,13,width,33,Art.RED)
	icon(tab,x+width*.5,29,Art.PAPER,.95 if compact else 1.1)
	label(title,x+width+6,29,18 if compact else 20,Art.PAPER,-1,true)
	if not compact:
		if tab==1:Art.check(ui,181,24,6,6,Art.Y)
		else:Art.barcode(ui,169,20,17,Art.Y)
func wallet():
	var y=30-(game.layout.pad if tab==0 else 0.)
	if tab==0:y-=3
	panel(Rect2(231,y-15,73,31),SURFACE,EDGE)
	icon(7,247,y,GOLD,.9)
	label(account.data.coins,277,y,13,GOLD,0,true)
	icon(6,326,y,DIM,.93)
	hit(Rect2(306,y-23,50,48),"audio")
func navigation_at(p):
	if game.layout.wide:
		for i in TABS.size():
			if game.layout.rail_button(true,i).has_point(p):return i
			if game.layout.rail_button(false,i).has_point(p):
				cancel_gestures()
				if i<4:
					game.page=i
					game.state="menu"
				else:game.state="collection"
				game.beep(510)
				return -2
	else:
		var area=game.layout.nav()
		if area.has_point(p):return clampi(floori((p.x-area.position.x)*TABS.size()/area.size.x),0,TABS.size()-1)
	return -1

func nav_weight(i):
	if tab!=0:return motion.active_colors[i]
	return 1. if game.state=="directory" and game.directory.section==i else 0.

func side_navigation():
	var layout=game.layout
	var left=layout.rail_button(true,0).position.x
	var right=layout.rail_button(false,0).position.x
	label("메뉴",left,127,20,LIGHT,-1,true)
	label("미니게임",right,127,20,LIGHT,-1,true)
	label("40종",right+layout.sidebar,127,15,TINT,1)
	for i in TABS.size():
		var r=layout.rail_button(true,i)
		var y=r.get_center().y
		var selected=nav_weight(i)
		var c=LIGHT.lerp(Art.K,selected)
		panel(r,SURFACE.lerp(Art.Y,selected))
		if selected>0:ui.box(left,y-28,3,56,Color(Art.RED,selected))
		icon(game.directory.ICONS[i] if tab==0 else i,left+32,y,c,1.1)
		label(game.directory.NAMES[i] if tab==0 else TABS[i],left+61,y,17,c,-1,true)
		if i==4 and account.pending():disc(Vector2(r.end.x-18,y),4,game.RED)
		r=layout.rail_button(false,i)
		panel(r,Art.PAPER)
		var color=Palette.cover(i*10) if i<4 else Art.Y
		ui.box(right,r.position.y,40,56,color)
		if i<4:game.artwork.draw(ui,i*10,Vector2(right+20,y),35)
		else:icon(4,right+20,y,INK)
		for j in 8:ui.box(right+39,y-25+7*j,2,4,INK)
		label(game.GROUPS[i] if i<4 else "수집함",right+52,y,16,INK,-1,true)
		if i<4:label("%02d–%02d"%[i*10+1,i*10+10],r.end.x-9,y,12,INK,1,true)

func nav():
	if game.layout.wide:
		side_navigation()
		return
	var area=game.layout.nav()
	var top=area.position.y
	var start=area.position.x
	tab_width=area.size.x/TABS.size()
	panel(area,Palette.GUTTER)
	ui.box(start,top,area.size.x,1,EDGE)
	var indicator=motion.indicator if tab!=0 else (game.directory.section if game.state=="directory" else -1)
	if indicator>=0:
		panel(Rect2(start+indicator*tab_width,top,tab_width,area.size.y),Art.Y)
		ui.box(start+indicator*tab_width,top,tab_width,3,Art.RED)
	for i in TABS.size():
		var cell=Rect2(start+i*tab_width,top,tab_width,area.size.y)
		var x=cell.get_center().x
		var c=LIGHT.lerp(Art.K,nav_weight(i))
		icon(game.directory.ICONS[i] if tab==0 else i,x,top+16,c,.97)
		label(game.directory.NAMES[i] if tab==0 else TABS[i],x,top+36,12,c,0,true)
	if account.pending()>0:disc(Vector2(area.end.x-tab_width*.5+14,top+9),3.5,ui.RED)
func stage():
	var frame=motion.frame(inspection.frame)
	if not frame.has_area() or motion.opacity<=0.:return
	var span=frame.size.y*inspection.zoom
	var p=frame.get_center()+(Vector2(0,.443)-inspection.center)*span
	if p.y<=frame.end.y:
		var r=frame.size.y*minf(.40,.30*inspection.zoom)
		var cx=frame.get_center().x
		ui.draw_set_transform(Vector2(clampf(p.x,cx-35,cx+35),p.y),0,Vector2(1,.18))
		disc(Vector2(0,24),r,Color(Art.RED if tab==0 else Color("4a261e"),motion.opacity))
		disc(Vector2.ZERO,r,Color(Art.Y if tab==0 else Color("70371f"),motion.opacity))
		ring(Vector2.ZERO,r,Color(TINT,motion.opacity),1.6)
		ring(Vector2.ZERO,r*.84,Color(Color("c46129"),motion.opacity),1.7)
		disc(Vector2.ZERO,r*.4,Color(Art.BRICK if tab==0 else Color("321c18"),motion.opacity))
		ui.draw_set_transform(Vector2.ZERO)
	ui.draw_texture_rect(view.get_texture(),frame,false,Color(1,1,1,motion.opacity))

func zoom_bar(y,alpha):
	var scale=inspection.zoom if motion.progress<1. else inspection.target
	var enlarged=scale>1.
	panel(Rect2(16,y-16,134,32),Color(SURFACE,alpha),Color(EDGE,alpha))
	for side in [-1,1]:
		var x=83+side*48
		var enabled=enlarged if side<0 else scale<inspection.MAX_ZOOM
		var col=TINT if enabled else Palette.DISABLED
		col.a=alpha
		var arm=6*ICON_SCALE
		line([Vector2(x-arm,y),Vector2(x+arm,y)],col,2)
		if side>0:line([Vector2(x,y-arm),Vector2(x,y+arm)],col,2)
		if motion.has_bar:hit(Rect2(x-20,y-19,40,38),"zoom",side)
	if enlarged:
		var c=Vector2(65,y)
		ui.draw_arc(c,5,-PI*.75,PI*.95,20,Color(TINT,alpha),1.6,true)
		line([c+Vector2(-4,-7),c+Vector2(-4,-3),c+Vector2(0,-3)],Color(TINT,alpha),1.4)
	label("%.1f×"%scale,91 if enlarged else 83,y,13,Color(LIGHT,alpha),0,true)
	if motion.has_bar:hit(Rect2(55,y-19,56,38),"zoom",0)

func zoom_hint(y):
	label("좌우로 회전  ·  위아래로 이동" if inspection.target>1. else "드래그 회전  ·  휠/핀치 확대",249,y,12,DIM)

func selector(y,x=92):
	for i in 2:
		btn(Rect2(x+91*i,y,85,35),["진","미나"][i],"sex",i,account.data.sex==i,14)

func home():
	var pad=game.layout.pad
	label("Lv. %d"%account.level(),19,60-pad,15,TINT,-1,true)
	if account.member:
		panel(Rect2(0,85-pad,360,25),Art.K)
		var info=account.member
		var tier=info.tier.n.left(6) if info.tier.n else "등급 %d"%info.tier.i
		label(tier+("  ·  출석" if info.att.today else ""),170,60-pad,13,GOLD,0,true)
		if account.belt:
			var c=Color(account.belt.color)
			panel(Rect2(20,93-pad,33,10),c,EDGE)
			if account.belt.stripe:panel(Rect2(20,96-pad,33,4),Color(account.belt.stripe))
			label(account.belt.name.left(13),60,98-pad,12,LIGHT,-1)
		if info.bday:
			label("생일 축하해요!",339,98-pad,13,GOLD,1,true)
			for pos in [Vector2(295,133-pad),Vector2(70,155-pad),Vector2(265,169-pad)]:
				for axis in [Vector2.RIGHT,Vector2.DOWN]:line([pos-axis*4,pos+axis*4],GOLD,2)
	label("%d / 100 XP"%(account.data.xp%100),341,60-pad,12,DIM,1)
	panel(Rect2(19,72-pad,322,5),EDGE)
	var xp=account.data.xp%100
	if xp>0:panel(Rect2(19,72-pad,xp*3.22,5),TINT)
	var cy=inspection.frame.get_center().y
	for s in [-1,1]:
		var close_up=inspection.zoom>1.01
		var x=180+s*(158 if close_up else 121)
		hit(Rect2(x-21,cy-30,42,60),"turn",s)
		panel(Rect2(x-15,cy-17,30,34),Art.K,Art.PAPER)
		var arm=5
		line([Vector2(x-s*arm,cy-arm),Vector2(x,cy),Vector2(x-s*arm,cy+arm)],Art.Y,2.5)
	zoom_hint(motion.bar_goal(0))
	for i in 2:
		var r=Rect2(92+91*i,467+pad,85,35)
		var active=account.data.sex==i
		panel(r,Art.PAPER if active else SURFACE,Art.PAPER if active else EDGE)
		label(["진","미나"][i],r.get_center().x,r.get_center().y,16,INK if active else LIGHT,0,true)
		if active:ui.box(r.position.x+8,r.position.y+14,7,7,Art.RED)
		hit(r,"sex",i)
	var start=Rect2(18,516+pad,177,56)
	panel(Rect2(start.position+Vector2(0,4),start.size),Art.BRICK)
	Art.coupon(ui,start,45,Art.RED,Art.Y,Art.K)
	icon(5,41,544+pad,Art.PAPER,1.3)
	label("미니게임 시작",129,543+pad,19,INK,0,true)
	hit(start,"games")
	game.souvenirs.lobby_stub(self)

func style():
	if hair.expanded:
		hair.gallery(self)
		return
	if editing_hair() and hair.CAP in account.worn():
		btn(Rect2(15,62,89,32),"볼캡 벗기","hair_uncap",0,false,13)
		label("미리보기 중 숨김",60,108,11,DIM)
	else:
		btn(Rect2(15,62,89,32),"장비 착용  ›","tab",2,false,13)
	var retro=account.data.retro
	panel(Rect2(254,62,91,32),Art.K,Art.PAPER)
	label("레트로",282,78,13,LIGHT,0,true)
	panel(Rect2(305,69,32,18),TINT if retro else EDGE)
	panel(Rect2(322 if retro else 308,72,12,12),INK if retro else LIGHT)
	hit(Rect2(249,57,100,43),"retro")
	selector(348,168)
	panel(Rect2(14,399,332,177),Art.PAPER)
	if category not in [2,5]:
		Art.seam(ui,20,449,320)
		for x in [14,346]:Art.punch(ui,x,449,INK)
	var parts=[0,1,5,2,3,4]
	for n in parts.size():
		var i=parts[n]
		var r=Rect2(18+n*54,403,54,35)
		Art.tab_label(self,r,account.PARTS[i],i==category,13)
		hit(r,"part",i)
	if category==5:
		hair.draw(self)
		return
	if category==2:
		hair.colors(self)
		return
	if category==4:
		build_picker()
		return
	for i in 6:
		var p=Vector2(50+i*52,487)
		var c=Color(account.PALETTES[category][i])
		if category==0 and i==0 and account.wearing(9):c=Color("2961bf")
		if account.appearance().colors[category]==i:
			ring(p,22,Art.K,2)
			ring(p,19,Art.RED,2)
			disc(p,17,c)
			icon(9,p.x,p.y,INK if c.get_luminance()>.32 else LIGHT)
		else:
			disc(p,17,c)
			ring(p,17,Art.RULE,1)
		hit(Rect2(p-Vector2(23,24),Vector2(46,48)),"paint",i)
	label("첫 번째 색을 누르면 원본 색으로 돌아가요",180,542,13,Art.FADED)

func build_picker():
	var atlas=view.fitted.art.Builds
	for i in account.SHAPES.size():
		var x=23+i*53
		var active=i==account.shape()
		var r=Rect2(x,459,49,80)
		panel(r,Art.K if active else SURFACE,Art.RED if active else EDGE)
		ui.draw_texture_rect_region(atlas,Rect2(x+2,462,45,57),Rect2(i*128,0,128,164))
		label(account.SHAPES[i],x+24,527,13,TINT if active else LIGHT,0,true)
		hit(r,"build",i)
	label("체형과 착장, 색상은 캐릭터별로 저장돼요",180,557,12,Art.FADED)

func skills():
	label("한 번에 한 가지 효과를 적용할 수 있어요",18,77,14,DIM,-1)
	for i in 3:
		var y=110+i*156
		var selected=account.data.skill==i
		var color=[Art.Y,Art.TEAL,Color("ff987b")][i]
		var card=Rect2(17,y,326,134)
		panel(card,Art.PAPER)
		ui.box(265,y,78,72,color)
		Art.seam(ui,265,y+4,68,true,Art.FADED)
		Art.punch(ui,265,y,INK)
		Art.seam(ui,25,y+72,310)
		Art.talent(ui,i,Vector2(50,y+36))
		label(account.TALENTS[i],82,y+23,19,Art.K,-1,true)
		label(account.skill_text(i),82,y+49,14,Art.FADED,-1)
		var rank=account.data.ranks[i]
		label("Lv. %d / 3"%rank,304,y+24,14,Art.K,0,true)
		for k in 3:panel(Rect2(279+k*18,y+42,14,9),Art.K if k<rank else Art.PAPER,Art.K)
		if selected:
			ui.draw_rect(card.grow(2),Art.Y,false,2)
			ui.box(17,y,4,134,Art.RED)
		btn(Rect2(31,y+80,112,40),"적용 중" if selected else "적용","skill",i,selected)
		var cost=account.cost(i)
		btn(Rect2(151,y+80,178,40),"강화   ·   %d 코인"%cost if cost else "최대 레벨","upgrade" if cost else "",i)
func awards():
	label("수령 %d / %d"%[account.data.claimed.size(),account.REWARDS.size()],18,78,14,DIM,-1)
	label("받을 보상 %d개"%account.pending(),342,78,14,GOLD,1)
	var pages=ceili(account.REWARDS.size()/4.0)
	for j in 4:
		var i=page*4+j
		if i>=account.REWARDS.size():break
		var y=105+j*100
		var ready=account.ready(i)
		var claimed=i in account.data.claimed
		var stub=Art.Y if ready else (Art.TEAL if claimed else Art.CREAM)
		Art.coupon(ui,Rect2(16,y,328,86),222,Art.PAPER,stub,INK)
		ui.box(26,y+12,26,20,Art.K)
		label("%02d"%(i+1),39,y+22,12,Art.PAPER,0,true)
		label(account.goal(i),60,y+22,15,Art.K,-1,true)
		icon(4,35,y+46,Art.RUST,.78)
		label(account.prize(i),51,y+46,13,Art.RUST,-1,true)
		var n=account.needed(i)
		var v=mini(n,account.progress(i))
		panel(Rect2(28,y+65,194,7),Art.RULE)
		if v>0:panel(Rect2(28,y+65,194.0*v/n,7),Art.RED)
		label("%d / %d"%[v,n],222,y+46,13,Art.FADED,1,true)
		if ready:
			var r=Rect2(242,y+20,87,46)
			panel(r,Art.K)
			label("받기",286,y+43,15,Art.Y,0,true)
			hit(r,"claim",i)
		else:
			if claimed:icon(9,291,y+24,Art.K,1.25)
			else:Art.barcode(ui,269,y+18,15,Art.FADED)
			label("수령 완료" if claimed else "진행 중",291,y+55,14,Art.K,0,true)
	btn(Rect2(18,518,91,43),"이전","page",(page+pages-1)%pages)
	btn(Rect2(251,518,91,43),"다음","page",(page+1)%pages)
	label("%d / %d"%[page+1,pages],180,539,15)
	for k in pages:
		for j in 4:
			var i=k*4+j
			if i<account.REWARDS.size() and account.ready(i):
				disc(Vector2(153+18*k,561),3,GOLD)
				break

func paint():
	zones.clear()
	if motion.opacity>0.:
		if tab==0:Art.street(ui,game.layout.pad)
		elif tab in [1,2]:Art.studio(ui,tab,tab==2 and wardrobe.catalog)
		stage()
	game.layout.mask(ui,game.layout.safe,game.layout.BACK)
	if motion.bar_alpha>0.:zoom_bar(motion.bar_y,motion.bar_alpha)
	wallet()
	nav()
	motion.present()

func paint_page():
	if motion.progress<motion.SWAP:return
	motion.ready_to_draw=true
	ui=motion
	header()
	match tab:
		0:home()
		1:style()
		2:wardrobe.draw(self)
		3:skills()
		4:awards()
	if duration>0 and tab!=2:
		var y=65
		panel(Rect2(18,y-16,324,32),LIGHT)
		label(toast,180,y,13,INK,0,true)
	ui=game
