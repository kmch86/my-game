extends RefCounted

const PAPER=Color("eaf3ff")
const BLUE=Color("4a8aef")
const NAVY=Color("49628d")
const INK=Color("14233b")
const SUN=Color("ffc456")
const RED=Color("ff765e")
const MINT=Color("60e3ba")

static func shape(l,points,c):
	var polygon=PackedVector2Array()
	for i in range(0,points.size(),2):polygon.append(Vector2(points[i],points[i+1]))
	l.ui.draw_colored_polygon(polygon,c)
	polygon.append(polygon[0])
	l.line(polygon,Color("593c35"),.9)

# Single-colour slot symbols keep empty equipment distinct from owned pieces.
# All paths fit in a 24 x 24 square above the label.
const OUTLINES=[
	[[ -10,2,-9,-3,-6,-7,0,-9,6,-7,9,-2,9,2,-10,2,-5,6,11,6,9,2 ],[0,-8,3,-4,4,2]],
	[[-12,-3,-10,-3,-9,3,-6,5,-3,4,-1,-2,1,-2,3,4,6,5,9,3,10,-3,12,-3],[-10,-3,-4,-4,-1,-2],[1,-2,4,-4,10,-3]],
	[[-8,9,-8,-3,-6,-6,6,-6,8,-3,8,9,-8,9],[-4,-6,-4,-10,4,-10,4,-6],[-5,6,-5,1,5,1,5,6,-5,6]],
	[[-4,-8,-11,-4,-8,2,-6,1,-6,9,6,9,6,1,8,2,11,-4,4,-8,2,-5,-2,-5,-4,-8]],
	[[-8,-8,8,-8,10,8,2,8,0,1,-2,8,-10,8,-8,-8],[-8,-4,8,-4]],
	[[-10,-5,-6,-3,-2,-6,3,0,10,2,11,7,-10,7,-10,-5],[-10,4,10,4],[0,1,3,-1]],
	[[-5,9,-5,5,-9,1,-9,-3,-6,-4,-4,-2,-4,-8,0,-10,6,-9,8,-6,8,0,6,5,6,9,-5,9],[-5,5,6,5]],
	[[-7,-8,0,-10,7,-8,4,7,0,10,-4,7,-7,-8],[-4,-5,0,-6,4,-5],[0,-6,0,6]],
	[[-4,-9,-9,-6,-11,3,-8,4,-6,0,-7,9,7,9,6,0,8,4,11,3,9,-6,4,-9,-4,-9],[-4,-9,1,-2],[4,-9,-1,1],[-6,2,6,2]],
	[[-10,-5,10,-5,10,-1,-10,-1,-10,-5],[-2,-6,2,-6,2,0,-2,0,-2,-6],[-1,0,-6,7,-3,8,0,4,4,8,7,6,2,0]]
]
static func empty_slot(l,p,slot,color):
	for path in OUTLINES[slot]:
		var points=PackedVector2Array()
		for i in range(0,path.size(),2):points.append(p+Vector2(path[i],path[i+1]))
		l.line(points,color,1.55)

static func paint(l,p,id,scale):
	if id>=l.account.Kit.FIRST:
		var look=id>=l.account.Kit.FIRST_LOOK
		var n=id-(l.account.Kit.FIRST_LOOK if look else l.account.Kit.FIRST)
		var cols=7 if look else 8
		var cell=Vector2(134,232) if look else Vector2(164,140)
		var region=Rect2(Vector2(n%cols,floori(float(n)/cols))*cell,cell)
		var atlas=l.view.fitted.art.Looks if look else l.view.fitted.art.Gear
		var size=cell*(48. if look else 44.)*scale/maxf(cell.x,cell.y)
		var tint=Color(l.wardrobe.RANKS[l.account.appearance().belt_rank]) if id==54 else Color.WHITE
		l.ui.draw_texture_rect_region(atlas,Rect2(p-size*.5,size),region,tint)
		return
	l.ui.draw_set_transform(p,0,Vector2.ONE*scale*l.ICON_SCALE)
	var tint=null
	var slot=l.account.ITEMS[id][2]
	if slot in [3,4]:tint=l.account.colors()[slot-3]
	match id:
		0:
			l.ui.draw_arc(Vector2(0,1),10,PI,TAU,24,NAVY,2.5,true)
			for s in [-1,1]:
				l.panel(Rect2(s*10-3,0,6,9),SUN)
				l.panel(Rect2(s*7-2,-1,4,11),NAVY)
		1:
			l.line([Vector2(-8,8),Vector2(9,-7)],RED,4)
			var pts=PackedVector2Array()
			for j in 10:pts.append(Vector2(-2,-1)+Vector2.UP.rotated(PI*j/5)*(11 if j%2==0 else 5.6))
			l.ui.draw_colored_polygon(pts,SUN)
			l.disc(Vector2(-2,-2),2,PAPER)
		2:
			shape(l,[-11,-6,-5,-1,0,-9,5,-1,11,-6,9,6,-9,6],SUN)
			l.panel(Rect2(-9,7,18,3),Color("ec9443"))
			l.disc(Vector2(0,1),2.4,RED)
			for pt in [Vector2(-11,-6),Vector2(0,-10),Vector2(11,-6)]:l.disc(pt,1.7,PAPER)
		3,4:
			l.line([Vector2(-13,-3),Vector2(-9,-2),Vector2(9,-2),Vector2(13,-3)],NAVY,2)
			for s in [-1,1]:
				var center=Vector2(6*s,1)
				if id==4:l.disc(center,5.5,BLUE)
				l.ring(center,5,NAVY if id==3 else INK,1.8)
				if id==4:l.line([center+Vector2(-3,1),center+Vector2(0,-2)],PAPER,1.3)
		5:
			l.ring(Vector2(0,-7),5,NAVY,1.8)
			l.panel(Rect2(-10,-8,20,20),SUN)
			l.panel(Rect2(-8,1,16,9),NAVY)
			l.panel(Rect2(-3,-5,6,3),INK)
			l.ui.box(-5,3,10,1,PAPER)
		6,9:
			var fabric=tint if tint!=null else (PAPER if id==6 else BLUE)
			shape(l,[-8,-10,-4,-11,-3,-6,0,-5,3,-6,4,-11,8,-10,7,-4,10,0,9,11,-9,11,-10,0,-7,-4],fabric)
			l.ui.box(-9,8,18,2,NAVY if id==6 else SUN)
			if id==9:l.label("07",0,1,9,PAPER,0,true)
		8:
			shape(l,[-5,-10,-2,-8,2,-8,5,-10,13,-6,10,1,7,0,7,10,-7,10,-7,0,-10,1,-13,-6],PAPER if tint==null else tint)
			l.ui.box(-7,-2,14,2,NAVY)
			l.ui.box(-7,0,14,2,RED)
		7,10,11:
			if id==10:
				for s in [-1,1]:
					l.panel(Rect2(s*5-3,0,6,12),Color("32496a"))
					l.ui.box(s*5-3,8,6,2,MINT)
			var y=3 if id==10 else 10
			shape(l,[-9,-9,9,-9,11,y,2,y,0,0,-2,y,-11,y],NAVY if tint==null else tint)
			l.ui.box(-9,-9,18,3,BLUE if id==7 else INK)
			l.ui.box(-1,-7,2,4,PAPER)
			for s in [-1,1]:
				if id==11:
					l.ui.box(s*6-4,y-5,8,2,RED)
					l.ui.box(s*6-4,y-3,8,1,PAPER)
				else:l.ui.box(8*s-1,-5,2,y+4,SUN)
		12,13:
			var accent=BLUE if id==12 else RED
			var top=-5 if id==12 else -10
			shape(l,[-12,6,-11,top,-6,top+2,-2,top,-1,-4,5,1,11,3,12,7],accent)
			l.panel(Rect2(-12,5,25,4),PAPER)
			l.line([Vector2(-5,-2),Vector2(-1,2),Vector2(5,2)],PAPER,2)
			l.ui.box(-10,0,4,2,SUN)
	l.ui.draw_set_transform(Vector2.ZERO)
