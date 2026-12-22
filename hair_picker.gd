extends RefCounted

const STRIP=Rect2(10,477,340,55)
const CAP="K48"
const GROUPS=[[[127,158],[1,42],[43,84],[85,126]],[[33,48],[17,32],[1,16]]]
const DYES=["기본 색상","다크 브라운","코퍼","골드","퍼플","애시 그레이"]
var expanded=false
var grid=preload("res://inventory_grid.gd").new()
var sex=-1
var tiles
var order=[]
var page=0
var group=0
var pointer=-1
var start=Vector2.ZERO
var return_zoom=1.
var return_focus=Vector2.ZERO
var auto_zoom=0.
var auto_focus=Vector2.ZERO

func _init():
	grid.area=Rect2(0,131,360,448)
	grid.strip=Rect2(16,131,328,448)
	grid.track=Rect2(350,131,3,448)
	grid.visible_rows=7
	grid.row_step=64.
	grid.hit_height=62.

func cancel():
	pointer=-1
	grid.cancel()

func focus(l):
	var lens=l.inspection
	return_zoom=lens.target
	return_focus=lens.focus
	sync(l,true)

func leave(l):
	cancel()
	l.inspection.target=return_zoom
	l.inspection.focus=return_focus
	l.spin_to=0.

func sync(l,entering=false):
	var lens=l.inspection
	var changed=sex!=l.account.data.sex
	if changed:
		var path="res://models/hair/"+["Jin","Mina"][l.account.data.sex]+"Tiles.res"
		# Not downloaded yet (web): arcade fetches it and calls focus() again.
		if not (ResourceLoader.has_cached(path) or ResourceLoader.exists(path)):return
		sex=l.account.data.sex
		tiles=load(path)
		order=[0]
		for pair in GROUPS[sex]:order.append_array(range(pair[0],pair[1]+1))
	page=floori(order.find(l.account.appearance().hair)/6.)
	# Leave room for the moving tips. Only reframe on selection and
	# respect manual zoom or pan instead of chasing the hair each frame.
	if entering or (lens.target==auto_zoom and lens.focus==auto_focus):
		var box=l.view.fitted.hair.mesh.get_aabb()
		var height=1.55 if sex==0 else 1.45
		var reach=maxf(smoothstep(.19,.36,height-box.position.y),smoothstep(.28,.39,box.size.x))
		lens.target=lerpf(3.2,2.55,reach)
		lens.focus=Vector2(0,(.89-height+.093*reach)/2.01)
		lens.constrain()
		auto_zoom=lens.target
		auto_focus=lens.focus
	elif changed:lens.show_slot(1,sex)

func filter_by(l,index):
	group=index
	var items=order
	if index>0:
		var pair=GROUPS[sex][index-1]
		items=range(pair[0],pair[1]+1)
	grid.populate(items,l.account.appearance().hair)

func toggle(l):
	cancel()
	expanded=not expanded
	l.motion.begin(1,l.inspection,expanded,expanded,expanded)
	if expanded:filter_by(l,0)
	l.zones.clear()

func select(l,action,i):
	match action:
		"hair_all":toggle(l)
		"hair_filter":filter_by(l,i)
		"hair_page":
			page=wrapi(page+i,0,ceili(order.size()/6.))
		"hair_turn":l.spin_to=0. if behind(l) else PI
		"hair_uncap":
			var hat=l.account.equipped()[0]
			if hat>=0 and l.account.ITEMS[hat][0]==CAP and l.account.equip(hat):l.refresh()
		"hair_style":
			var look=l.account.appearance()
			if not i in order:return
			if i!=look.hair:
				look.hair=i
				l.account.save()
				l.mood.react(l.mood.CONTENT,.8)
				l.refresh()
			sync(l)
			if expanded:toggle(l)

func behind(l):
	return cos(l.view.turn if l.spin_to==null else l.spin_to)<0.

func press(id,p):
	if pointer!=-1 or grid.pointer!=-1:return true
	if expanded and grid.area.has_point(p):
		grid.begin(id,p)
		return true
	if not expanded and STRIP.has_point(p):
		pointer=id
		start=p
		return true
	return false

func release(l,id,p):
	if grid.pointer==id:
		var item=grid.release(p)
		if item>=0:l.act("hair_style",item)
		return true
	if pointer!=id:return false
	pointer=-1
	var diff=p-start
	if absf(diff.x)>26 and absf(diff.x)>absf(diff.y):
		l.act("hair_page",1 if diff.x<0 else -1)
	elif diff.length()<10:
		for z in l.zones:
			if z[1]=="hair_style" and z[0].has_point(start) and z[0].has_point(p):
				l.act("hair_style",z[2])
				break
	return true

func tile(l,id,pos,active):
	var r=Rect2(pos,Vector2(48,48))
	l.panel(r,l.Art.Y if active else l.Art.CREAM)
	l.ui.draw_texture_rect_region(tiles,r,Rect2((id%16)*96,floori(id/16.)*96,96,96))
	if active:
		l.ui.draw_rect(r.grow(-1),l.Art.RED,false,2.)
		l.panel(Rect2(pos+Vector2(34,0),Vector2(14,14)),l.TINT)
		l.icon(9,pos.x+41,pos.y+7,l.INK,.65)
	return r

func caption(l,y):
	var id=l.account.appearance().hair
	l.label("#%03d"%id,18,y,13,l.TINT if expanded else l.Art.RUST,-1,true)
	l.label(l.view.fitted.hair_book.names[id],60,y,15,l.LIGHT if expanded else l.Art.K,-1,true)

func draw(l):
	caption(l,458)
	l.btn(Rect2(250,442,94,32),"전체 보기  ›","hair_all",0,false,13)
	var current=l.account.appearance().hair
	for n in 6:
		var index=page*6+n
		if index>=order.size():break
		var id=order[index]
		var r=tile(l,id,Vector2(16+56*n,481),current==id)
		l.hit(r,"hair_style",id)
	l.btn(Rect2(16,538,88,34),"기본 헤어","hair_style",0,false,13)
	l.btn(Rect2(111,538,88,34),"앞모습" if behind(l) else "뒷모습","hair_turn",0,false,13)
	l.btn(Rect2(211,538,36,34),"‹","hair_page",-1,false,21)
	l.label("%d / %d"%[page+1,ceili(order.size()/6.)],278,555,13,l.Art.K,0,true)
	l.btn(Rect2(308,538,36,34),"›","hair_page",1,false,21)

func gallery(l):
	l.ui.box(0,54,360,538,l.INK)
	var current=l.account.appearance().hair
	var first=grid.first_visible()
	for i in range(first,grid.visible_end(first)):
		var r=grid.tile_rect(i)
		if not grid.strip.intersects(r):continue
		var id=grid.items[i]
		tile(l,id,r.position,id==current)
		l.label("%03d"%id,r.position.x+24,r.position.y+55,11,l.TINT if id==current else l.DIM,0,true)
	if grid.limit>0.:
		l.panel(grid.track,l.EDGE)
		l.panel(grid.thumb(),l.TINT)
	l.ui.box(0,54,360,77,l.INK)
	l.ui.box(0,579,360,13,l.INK)
	l.btn(Rect2(126,13,88,34),"‹  돌아가기","hair_all",0,false,13)
	var filters=["전체"]
	for pair in GROUPS[sex]:filters.append("%d–%d"%pair)
	var pitch=332./filters.size()
	for i in filters.size():
		l.btn(Rect2(16+pitch*i,59,pitch-4,35),filters[i],"hair_filter",i,group==i,13)
	caption(l,112)
	l.label("%d개"%grid.items.size(),344,112,13,l.DIM,1)

func colors(l):
	var picked=l.account.appearance().colors[2]
	var names=l.view.fitted.hair_book.colors
	var title=DYES[picked] if picked<6 else names[picked-5]
	if picked==0 and l.account.appearance().hair!=0:title=names[0]
	l.label(title,180,457,14,l.Art.K,0,true)
	for i in 13:
		var pos=Vector2(50+i*52,490) if i<6 else Vector2(42+(i-6)*46,542)
		var c=l.account.hair_color(i)
		l.ring(pos,19 if i==picked else 15,l.Art.RED if i==picked else l.Art.RULE,2)
		l.disc(pos,15,c)
		if i==picked:l.icon(9,pos.x,pos.y,l.INK if c.get_luminance()>.32 else l.LIGHT)
		l.hit(Rect2(pos-Vector2(22,23),Vector2(44,46)),"paint",i)
