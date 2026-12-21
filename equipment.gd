extends RefCounted

# The equipment screen and the collection both work with stable profile IDs.
const Icons=preload("res://equipment_icons.gd")
const Grid=preload("res://inventory_grid.gd")
const GROUPS=["액세서리","의상","장비","코디"]
const FILTERS=["모두","보유","미보유"]
const SLOTS=[[0,1],[3,4,8,9],[2,5,6,7],[10]]
const SLOT_ORDER=[0,1,2,6,7,3,4,5,8,9]
const PLACEHOLDER=[0,3,5,6,7,12,17,20,50,54,58]
const SLOT_TURN=[-.24,-.09,2.6,.10,.16,.62,.35,.18,.06,.02,.08]
const RANKS=["f2f4ff","347be5","a570dc","a46946","0b0c10"]
const PER_PAGE=6
const STRIP=Rect2(12,433,336,55)
const Art=preload("res://ticket_art.gd")
const Palette=preload("res://ui_palette.gd")
const SELECTED=Palette.SELECTED
const CELL=Palette.CELL
const CELL_EDGE=Palette.CELL_EDGE
const ACCENT=Palette.ACCENT
const GOLD=Palette.GOLD
const MUTED=Palette.MUTED
var group=1
var catalog=false
var catalog_group=-1
var filter=0
var inspected=-1
var fitting=-1
var expanded=true
var tray=Grid.new()
var overview=preload("res://inventory_overview.gd").new()
var grid:
	get:return overview if browsing() else tray
var filter_menu=false
var counts=[0,0,0]
var detail_slide=0.
var strip_pointer=-1
var strip_start=Vector2.ZERO
var strip_item=-1

# Catalogue definitions are immutable. Index once in display order.
const Profile=preload("res://profile.gd")
var by_slot=[]
var position=PackedInt32Array()
var by_group=[]

func _init():
	position.resize(Profile.ITEMS.size())
	for slot in Profile.SLOTS.size():by_slot.append([])
	for id in Profile.ITEMS.size():
		var slot=Profile.ITEMS[id][2]
		position[id]=by_slot[slot].size()
		by_slot[slot].append(id)
	var all_items=[]
	for section in SLOTS.size():
		var ids=[]
		for slot in SLOTS[section]:ids.append_array(by_slot[slot])
		ids.make_read_only()
		by_group.append(ids)
		if section!=3:all_items.append_array(ids)
	all_items.make_read_only()
	by_group.append(all_items)
	for ids in by_slot:ids.make_read_only()

func selected_id(l):
	return inspected if catalog else l.chosen

# Defer the try-on until release so that swiping never commits a tap.
func press_strip(l,pointer,pos):
	strip_pointer=pointer
	strip_start=pos
	strip_item=-1
	for z in l.zones:
		if z[1]=="item" and z[0].has_point(pos):
			strip_item=z[2]
			break

func release_strip(l,pos):
	strip_pointer=-1
	var delta=pos-strip_start
	if absf(delta.x)>26. and absf(delta.x)>absf(delta.y):
		page_by(l,1 if delta.x<0 else -1)
	elif delta.length()<12. and strip_item>=0:
		l.act("item",strip_item)

func page_by(l,side):
	var ids=slot_items(l.account,l.account.ITEMS[l.chosen][2])
	if ids.size()>PER_PAGE:l.act("gear_page",side)

func browsing():return catalog and expanded and inspected<0

func open(l):
	grid.cancel()
	catalog=false
	expanded=true
	catalog_group=-1
	filter=0
	inspected=-1
	fitting=-1
	tray.populate([])
	overview.arrange(l.account,-1,[])
	filter_menu=false
	detail_slide=0.
	group=1
	var slots=l.account.equipped()
	l.chosen=slots[8] if slots[8]>=0 else slots[3]

func group_for(slot):
	for k in SLOTS.size():
		if slot in SLOTS[k]:return k
	return 0

func group_items(_p,category):
	return by_group[category].duplicate()

func sync_selection(p,preferred=-1):
	var lists=collections(p)
	for i in 3:counts[i]=lists[i].size()
	var ids=lists[filter]
	inspected=preferred if preferred in ids else -1
	tray.populate(ids,inspected)
	overview.arrange(p,catalog_group,ids)

func tick(l,dt):
	grid.tick(dt)
	var goal=1. if inspected>=0 else 0.
	if detail_slide==goal:return
	detail_slide=move_toward(detail_slide,goal,dt*6.)
	var t=smoothstep(0.,1.,detail_slide)
	var stage=l.inspection.INVENTORY_STAGE
	l.inspection.layout(Vector2(stage.x,lerpf(stage.y,236.,t)),lerpf(180.,82.,t))

func detail_rect():
	return Rect2(roundf(lerpf(360.,162.,smoothstep(0.,1.,detail_slide))),58,182,248)

func over_details(point):
	return inspected>=0 and detail_rect().has_point(point)

func aim(l,slot):
	l.spin_to=SLOT_TURN[slot]
	if slot==10:
		l.inspection.step(0,l.inspection.frame.get_center())
		return
	l.inspection.show_slot(slot,l.account.data.sex)

func set_catalog(l,enabled):
	grid.cancel()
	if enabled and inspected!=l.chosen:inspected=-1
	catalog=enabled
	l.motion.begin(2,l.inspection,enabled,enabled,browsing())
	fitting=-1
	filter_menu=false
	detail_slide=0.
	l.inspection.layout(l.inspection.INVENTORY_STAGE if enabled else l.inspection.STAGES[2])

func choose(l,id,try_on):
	var p=l.account
	var slot=p.ITEMS[id][2]
	if catalog:
		set_catalog(l,false)
		if slot!=10:l.inspection.target=maxf(1.6,l.inspection.target)
	group=group_for(slot)
	l.chosen=id
	l.preview=id if try_on and not p.wearing(id) else -1
	aim(l,slot)
	l.refresh()

func focus_slot(l,slot,show_empty):
	if slot==10:
		var sets=by_group[3]
		for id in sets:
			if l.account.wearing(id):
				choose(l,id,false)
				return
		choose(l,sets.front(),show_empty)
		return
	# A gold slot points at the visible piece, including a part of a set.
	var id=l.account.equipped(l.preview if show_empty else -1)[slot]
	choose(l,PLACEHOLDER[slot] if id<0 else id,show_empty)

func select(l,action,i):
	var p=l.account
	strip_pointer=-1
	var was_browsing=browsing()
	match action:
		"catalog":
			set_catalog(l,not catalog)
			if catalog:sync_selection(p,inspected if inspected==l.chosen else -1)
			else:inspected=-1
			if l.preview>=0:l.chosen=PLACEHOLDER[p.ITEMS[l.preview][2]]
			l.preview=-1
			var slot=p.ITEMS[l.chosen][2]
			var worn=p.equipped()
			if slot<10 and worn[slot]>=0:l.chosen=worn[slot]
			if not catalog:aim(l,slot)
		"filters":
			filter_menu=not filter_menu
			l.zones.clear()
			return
		"layout":
			grid.cancel()
			expanded=not expanded
			inspected=-1
			filter_menu=false
		"filter":
			filter_menu=false
			filter=i
			sync_selection(p)
		"catalog_group":
			catalog_group=i
			sync_selection(p)
		"inspect":
			if catalog and i in grid.items:
				inspected=-1 if i==inspected else i
				tray.reveal(i)
				overview.reveal(i)
		"dismiss":inspected=-1
		"group":
			if i==3:focus_slot(l,10,true)
			else:
				var first=SLOTS[i][0]
				var slots=p.equipped()
				for slot in SLOTS[i]:
					if slots[slot]>=0:
						first=slot
						break
					if not p.owned(PLACEHOLDER[first]):first=slot
				focus_slot(l,first,false)
		"gear_page":
			var ids=slot_items(p,p.ITEMS[l.chosen][2])
			if ids.size()<=PER_PAGE:return
			var page=floori(float(position[l.chosen])/PER_PAGE)
			var pages=ceili(float(ids.size())/PER_PAGE)
			choose(l,ids[posmod(page+i,pages)*PER_PAGE],true)
		"slot":focus_slot(l,i,true)
		"item":choose(l,i,true)
		"cancel_preview":focus_slot(l,p.ITEMS[l.chosen][2],false)
		"dye":
			l.category=i
			l.change(1)
	if catalog and l.tab==2:
		if action!="catalog" and browsing()!=was_browsing:
			l.motion.begin(2,l.inspection,not browsing(),true,browsing())
			if was_browsing:tray.offset=tray.target
			else:overview.offset=overview.target
		fitting=-1
		if inspected>=0:
			if not p.wearing(inspected):fitting=inspected
			aim(l,p.ITEMS[inspected][2])
		else:
			l.spin_to=0.
			l.inspection.step(0,l.inspection.frame.get_center())
	if (catalog and l.tab==2) or action=="catalog":l.refresh()
	l.zones.clear()

func draw(l):
	if catalog:
		l.btn(Rect2(118,13,85,34),"‹  장비창","catalog",0,false,13)
		if browsing():full_collection(l)
		else:collection(l)
		return
	var p=l.account
	var slot=p.ITEMS[l.chosen][2]
	l.btn(Rect2(80,13,96,34),"인벤토리  ›","catalog",0,false,13)
	draw_slots(l,slot)
	l.selector(l.motion.ZOOM_Y[2]-17,168)
	draw_picker(l,slot)
	equipment_details(l)

func draw_slots(l,slot):
	var p=l.account
	var worn=p.equipped()
	var shown=p.equipped(l.preview) if l.preview>=0 else worn
	for j in SLOT_ORDER.size():
		var s=SLOT_ORDER[j]
		var r=Rect2(16 if j<5 else 296,56+53*(j%5),48,48)
		if s==9 and p.member:
			l.panel(r,l.SURFACE,l.EDGE)
			if p.belt:
				l.panel(Rect2(r.position.x+7,r.position.y+11,34,10),Color(p.belt.color))
				if p.belt.stripe:l.panel(Rect2(r.position.x+7,r.position.y+14,34,4),Color(p.belt.stripe))
			l.label("수첩 띠",r.get_center().x,r.position.y+36,12,l.DIM)
			l.hit(r,"belt_info")
			continue
		var active=slot==s
		var has=shown[s]>=0
		var trying=has and shown[s]!=worn[s]
		var bg=Art.Y if active else (Art.PAPER if has else Art.TOFFEE)
		l.panel(r,Art.TEAL if trying else bg,Art.K)
		if active:l.ui.draw_rect(r.grow(-1),Art.RED,false,2)

		var center=r.position+Vector2(24,16)
		if has:
			Icons.paint(l,center,shown[s],.62 if shown[s]>=p.Kit.FIRST else .91)
			if not trying:check_mark(l,r.position+Vector2(40,8))
		else:Icons.empty_slot(l,center,s,Art.K if active else Art.PAPER)
		var color=Art.K if active or has else Art.PAPER
		l.label(p.SLOTS[s],center.x,r.position.y+37,12,color,0,true)
		l.hit(r.grow(1),"slot",s)

func check_mark(l,c):
	l.ui.box(c.x-6,c.y-6,12,12,Art.TEAL)
	l.line([c+Vector2(-4,0),c+Vector2(-1,3),c+Vector2(4,-3)],Art.K,1.7)

func slot_items(_p,slot):
	return by_slot[slot]

func draw_picker(l,slot):
	l.ui.box(16,391,328,1,l.EDGE)
	for k in GROUPS.size():
		var x=16+82*k
		Art.tab_label(l,Rect2(x,358,82,34),GROUPS[k],k==group,15)
		l.hit(Rect2(x,357,82,37),"group",k)
	var p=l.account
	var ids=slot_items(p,slot)
	var page=floori(float(position[l.chosen])/PER_PAGE)
	var pages=ceili(float(ids.size())/PER_PAGE)
	var slots=[3,4,8] if p.member and group==1 else SLOTS[group]
	if group==3:
		l.label("코디 세트  "+str(ids.size())+"개",16,414,13,MUTED,-1,true)
	else:
		var w=56
		l.panel(Rect2(16,400,w*slots.size(),28),l.SURFACE)
		for i in slots.size():
			var s=slots[i]
			var r=Rect2(16+i*w,400,w,28)
			if s==slot:l.panel(r,l.EDGE)
			l.label(p.SLOTS[s],r.get_center().x,414,13,l.LIGHT if s==slot else MUTED,0,true)
			l.hit(Rect2(r.position.x,396,w,36),"slot",s)
	if pages>1:
		for side in [-1,1]:
			var x=295+side*35
			var c=Vector2(x,414)
			l.panel(Rect2(x-14,400,28,28),l.SURFACE)
			l.line([c+Vector2(-2*side,-5),c+Vector2(3*side,0),c+Vector2(-2*side,5)],ACCENT,1.8)
			l.hit(Rect2(x-17,396,34,36),"gear_page",side)
		l.label("%d/%d"%[page+1,pages],295,414,13,l.LIGHT,0,true)
	else:l.label("%d개"%ids.size(),344,414,13,MUTED,1)
	for n in mini(PER_PAGE,ids.size()-page*PER_PAGE):
		tile(l,ids[page*PER_PAGE+n],Rect2(16+56*n,436,48,48))

func tile(l,id,r,clip=null):
	var p=l.account
	var selected=id==selected_id(l)
	var worn=p.wearing(id)
	var wide=browsing()
	var bg=Art.Y if selected else (Art.CREAM if p.owned(id) else Color("d4bdab"))
	var visible=r if clip==null else r.intersection(clip)
	var hover=not OS.has_feature("mobile") and visible.has_point(l.ui.get_local_mouse_position())
	l.panel(r,Art.PAPER if hover and not selected else bg,Art.K)
	if hover:l.ui.draw_rect(r.grow(-1),Art.RED,false,2)
	if selected:
		var accent=Art.TEAL if not catalog and id==l.preview else Art.RED
		l.ui.draw_rect(r.grow(-1),accent,false,2.)
	var scale=.89 if id>=p.Kit.FIRST else 1.22
	if catalog:scale=r.size.x/(40. if id<p.Kit.FIRST else 52.)
	Icons.paint(l,r.get_center(),id,scale)
	# Only small status marks belong in the grid. All copy stays in the inspector.
	var inset=8. if wide or not catalog else 10.
	var corner=r.position+Vector2(r.size.x-inset,inset)
	if worn:
		check_mark(l,corner)
	elif not p.owned(id):
		l.ui.box(corner.x-6,corner.y-6,12,12,Art.K)
		l.ui.draw_arc(corner+Vector2(0,-1),2.4,PI,TAU,12,GOLD,1.4,true)
		l.ui.box(corner.x-3.5,corner.y-1,7,5,GOLD)
	l.hit(visible,"inspect" if catalog else "item",id)

func status(l,id,x,y):
	var p=l.account
	var text="착용 중" if p.wearing(id) else ("보유" if p.owned(id) else "미보유")
	var color=Art.RUST if p.wearing(id) or not p.owned(id) else Art.FADED
	l.label(text,x,y,12,color,1,true)

func action_for(p,id):
	var info=p.ITEMS[id]
	var slot=info[2]
	if p.member and slot==9:
		return {"text":"수첩 연동","action":"belt_info","value":id,"note":p.belt.name.left(14) if p.belt else "등록된 띠 없음"}
	if p.tier_locked(id):
		return {"text":"등급 잠금","action":"tier_info","value":id,"note":"도장 등급 %d부터 해금"%p.tier_needed(id)}
	if slot==10:
		var worn=p.wearing(id)
		return {"text":"기본 복장" if worn else "코디 적용","action":"wear","value":id,"note":"기본 복장으로 복귀" if worn else "착장 전체 변경"}
	var current=p.equipped()[slot]
	var action="wear"
	var text="착용" if current<0 else "교체"
	var note="착용 가능" if current<0 else "착용 중  "+p.ITEMS[current][1]
	if current>=0 and p.ITEMS[current][1].length()>8:note="같은 부위의 아이템 교체"
	if slot in [3,4] and p.equipped()[8]>=0:note="착용하면 도복이 해제돼요"
	if slot==8 and current<0:note="상의와 하의 위에 입어요"
	if slot==9 and p.equipped()[8]<0:note="배색 도복도 함께 착용해요"
	var value=id
	if p.wearing(id):
		if p.DEFAULTS[slot]==id:
			action="dye"
			text="색상 변경"
			value=slot-3
			note="기본 의상"
		else:
			text="해제"
			if slot in [3,4]:note="해제 시 "+p.ITEMS[p.DEFAULTS[slot]][1]+" 착용"
			elif info[3]<0:note="업적 보상   "+p.goal(0 if id==1 else 2)
			elif slot==8:note="해제하면 상하의가 보여요"
			else:note="코인 구매 완료" if info[3]>0 else "기본 제공"
	elif not p.owned(id):
		if info[3]<0:
			text="업적 보기"
			action="goal"
			note="업적 보상   "+p.goal(0 if id==1 else 2)
		else:
			text="%d 코인 구매"%info[3]
			action="purchase"
			note="구매 후 바로 착용" if p.data.coins>=info[3] else "%d 코인 부족"%(info[3]-p.data.coins)
	if p.granted.has(id):note="도장 지급"
	return {"text":text,"action":action,"value":value,"note":note}

func equipment_details(l):
	var p=l.account
	var id=l.chosen
	var info=p.ITEMS[id]
	var button=action_for(p,id)
	var set_id=id-p.Kit.FIRST_LOOK
	l.ui.box(10,491,340,91,Art.PAPER)
	Art.seam(l.ui,18,538,188)
	Art.punch(l.ui,10,538,l.INK)
	l.label(info[1],16,508,17,Art.K,-1,true)
	if l.preview>=0:
		l.label("미리보기 취소",324,508,13,Art.RUST,1,true)
		for sign in [-1,1]:
			l.line([Vector2(333,508-sign*4),Vector2(341,508+sign*4)],Art.RUST,1.6)
		l.hit(Rect2(236,492,112,33),"cancel_preview")
	else:status(l,id,344,508)
	if info[2]==10:
		var parts=p.Kit.SETS[set_id]
		var explanation="아이템 %d개를 함께 착용해요."%parts.size() if not p.wearing(id) else "기본 복장으로 돌아가면 코디가 해제돼요."
		description(l,explanation)
		for i in parts.size():
			var r=Rect2(16+42*i,541,34,34)
			l.panel(r,CELL)
			Icons.paint(l,r.get_center(),parts[i],.7)
	else:
		description(l,info[4])
		if id==54 and not p.member:belt_colors(l,32,558,38)
		else:l.label(button.note,16,558,13,Art.FADED if p.owned(id) else Art.RUST,-1)
	l.btn(Rect2(216,538,128,40),button.text,button.action,button.value,not (button.action=="wear" and p.wearing(id)),14)

func description(l,caption):
	if l.duration>0:l.label(l.toast,16,528,13,Art.RUST,-1,true)
	else:l.label(caption,16,528,13,Art.FADED,-1)

func collections(p):
	var items=by_group[catalog_group]
	if p.member:items=items.filter(func(id):return Profile.ITEMS[id][2]!=9)
	var lists=[items,[],[]]
	for id in items:lists[1 if p.owned(id) else 2].append(id)
	return lists

func draw_grid(l):
	var wide=browsing()
	var first=grid.first_visible()
	var last=grid.visible_end(first)
	if wide:
		for row in overview.headings:
			var y=row[2]-roundf(grid.offset)
			if y+9<grid.strip.position.y or y-9>grid.strip.end.y:continue
			l.label(row[0],16,y,13,l.LIGHT,-1,true)
			Art.seam(l.ui,16+row[0].length()*13+10,y,283-row[0].length()*13,false,Art.FADED)
			l.label(str(row[1])+"개",344,y,12,MUTED,1)
	for n in range(first,last):
		var r=grid.tile_rect(n)
		if r.intersects(grid.strip):tile(l,grid.items[n],r,grid.strip)
	if grid.limit>0.:
		# Mask partial rows before drawing the controls and navigation.
		var top=56 if wide else 312
		l.ui.box(0,top,360,grid.strip.position.y-top,l.INK)
		l.ui.box(0,grid.strip.end.y,360,l.NAV.position.y-grid.strip.end.y,l.INK)
		l.panel(grid.track,l.EDGE)
		l.panel(grid.thumb(),l.LIGHT if grid.pointer!=-1 else ACCENT)

func layout_button(l,wide):
	var r=Rect2(224,102,120,32) if wide else Rect2(16,62,104,32)
	l.panel(r,Art.PAPER,l.INK)
	var center=r.position+Vector2(17,16)
	# Corners point inward for the tray and outward for the full list.
	for sx in [-1,1]:
		for sy in [-1,1]:
			var corner=center+Vector2(sx,sy)*(2 if wide else 6)
			var arm=4 if wide else -4
			l.line([corner+Vector2(arm*sx,0),corner,corner+Vector2(0,arm*sy)],Art.RUST,1.5)
	var text=["진","미나"][l.account.data.sex]+" 착장 보기" if wide else "목록 펼치기"
	l.label(text,r.get_center().x+11,center.y,13,Art.K,0,true)
	l.hit(r.grow(3),"layout")

func full_collection(l):
	l.ui.box(0,53,360,l.NAV.position.y-53,l.INK)
	draw_grid(l)
	category_tabs(l,true)
	l.label(str(grid.items.size())+"개",16,118,15,l.LIGHT,-1,true)
	l.panel(Rect2(56,102,157,32),l.SURFACE)
	for i in 3:
		var r=Rect2(58+51*i,104,51,28)
		if i==filter:l.panel(r,Art.Y)
		l.label(FILTERS[i],r.get_center().x,118,13,l.INK if i==filter else MUTED,0,true)
		l.hit(Rect2(r.position.x,99,51,38),"filter",i)
	layout_button(l,true)
	if grid.items.is_empty():empty_category(l,305)

func collection(l):
	l.ui.box(0,318,360,l.NAV.position.y-318,l.INK)
	if inspected>=0:inventory_details(l)
	else:layout_button(l,false)
	draw_grid(l)
	category_tabs(l,false)
	if grid.items.is_empty() and not filter_menu:empty_category(l,430)
	ownership_filter(l)

func category_tabs(l,wide):
	var y=73 if wide else 338
	l.ui.box(16,y+18,328,1,l.EDGE)
	var edges=[16,72,156,219,282,344] if wide else [12,54,120,164,208,252]
	for k in range(-1,GROUPS.size()):
		var x=edges[k+1]
		var width=edges[k+2]-x
		var active=k==catalog_group
		Art.tab_label(l,Rect2(x,y-17,width,35),"전체" if k<0 else GROUPS[k],active,15 if wide else 14)
		l.hit(Rect2(x,y-20,width,42),"catalog_group",k)

func empty_category(l,y):
	var section="아이템" if catalog_group<0 else GROUPS[catalog_group]
	var text="모든 "+section+" 보유 완료" if filter==2 else "아직 보유한 아이템이 없어요"
	l.label(text,180,y,15,l.LIGHT,0,true)
	l.btn(Rect2(103,y+27,154,40),section+" 모두 보기","filter",0,true)

func ownership_filter(l):
	var c=ACCENT if filter!=0 or filter_menu else MUTED
	var caption=str(grid.items.size())+"개" if filter==0 else FILTERS[filter]+" "+str(grid.items.size())
	for i in 3:l.ui.box(262+i*2,333+4*i,13-i*4,1.5,c)
	l.label(caption,303,338,13,c,0,true)
	var sign=-1 if filter_menu else 1
	l.line([Vector2(332,338-2*sign),Vector2(336,338+2*sign),Vector2(340,338-2*sign)],c,1.6)
	l.hit(Rect2(254,318,96,42),"filters")
	if not filter_menu:return
	l.panel(Rect2(209,184,139,134),l.INK)
	l.panel(Rect2(206,181,139,134),l.SURFACE,l.EDGE)
	for i in 3:
		var row=Rect2(207,182+44*i,137,44)
		if i==filter:l.panel(row,SELECTED)
		var col=ACCENT if i==filter else l.LIGHT
		l.label(FILTERS[i],221,row.get_center().y,14,col,-1,true)
		l.label(str(counts[i])+"개",329,row.get_center().y,13,col,1)
		l.hit(row,"filter",i)

func paragraph(l,text,x,y,col):
	var line=""
	for word in text.split(" ",false):
		var next=word if line.is_empty() else line+" "+word
		if l.ui.font.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x>158 and not line.is_empty():
			l.label(line,x,y,13,col,-1)
			y+=17
			line=word
		else:line=next
	l.label(line,x,y,13,col,-1)

func belt_colors(l,x,y,step):
	for i in RANKS.size():
		var cx=x+step*i
		l.panel(Rect2(cx-10,y-10,20,20),Color(RANKS[i]),l.EDGE)
		if i==l.account.appearance().belt_rank:l.ui.draw_rect(Rect2(cx-12,y-12,24,24),ACCENT,false,2.)
		l.hit(Rect2(cx-step*.5,y-17,step,34),"belt_rank",i)

func inventory_details(l):
	var p=l.account
	var id=inspected
	var info=p.ITEMS[id]
	var slot=info[2]
	var button=action_for(p,id)
	var panel=detail_rect()
	var x=panel.position.x+12
	l.panel(panel,Art.PAPER,l.INK)
	l.ui.box(panel.position.x,58,182,4,Art.Y)
	l.label(GROUPS[group_for(slot)]+"  ·  "+p.SLOTS[slot],x,79,12,Art.FADED,-1)
	for sign in [-1,1]:
		l.line([Vector2(x+145,78-sign*4.5),Vector2(x+154,78+sign*4.5)],Art.FADED,1.7)
	l.hit(Rect2(x+128,58,42,40),"dismiss")
	l.label(info[1],x,103,16 if info[1].length()>9 else 19,Art.K,-1,true)
	if fitting>=0:l.label("미리보기",x,126,12,Art.RUST,-1,true)
	status(l,id,x+158,126)
	Art.seam(l.ui,x,141,158)
	if slot==10:
		var row=0
		for item in p.Kit.SETS[id-p.Kit.FIRST_LOOK]:
			l.label(p.ITEMS[item][1],x,157+row*19,13,Art.K,-1)
			row+=1
	else:
		paragraph(l,info[4],x,158,Art.K)
		if p.member and slot==9:paragraph(l,"도복을 입으면 수첩의 띠가 적용돼요.",x,197,Art.FADED)
		elif id==54:belt_colors(l,x+15,202,32)
		else:paragraph(l,info[5],x,197,Art.FADED)
	var note=button.note
	var color=Art.FADED if p.owned(id) else Art.RUST
	if l.duration>0:
		note=l.toast
		color=Art.RUST
		if not p.owned(id) and button.action=="purchase":
			note="코인이 부족해요"
			color=Art.RUST
	paragraph(l,note,x,234,color)
	var magnifier=Rect2(x,256,40,40)
	l.panel(magnifier,l.INK,l.EDGE)
	l.ring(Vector2(x+18,274),6,l.LIGHT,1.5)
	l.line([Vector2(x+23,279),Vector2(x+28,284)],l.LIGHT,1.8)
	l.ui.box(x+15,273.5,6,1,l.LIGHT)
	l.ui.box(x+17.5,271,1,6,l.LIGHT)
	l.hit(magnifier,"item",id)
	l.btn(Rect2(x+46,256,112,40),button.text,button.action,button.value,true,14)
