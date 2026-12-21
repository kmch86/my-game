extends RefCounted

const P=preload("res://ui_palette.gd")
const K=P.INK
const PAPER=Color("fff9e9")
const Y=Color("ffce56")
const RED=Color("ed452d")
const TEAL=Color("52d3b5")
const BRICK=Color("82342c")

static func check(a,x,y,n,size,c):
	for j in n:a.box(x+j*size,y+(j%2)*size,size,size,c)

static func punch(a,x,y,background):
	a.draw_circle(Vector2(x,y),5,background,true,-1,true)

static func star(a,pt,s,c):
	a.draw_colored_polygon([pt+Vector2(0,-s),pt+Vector2(s*.22,-s*.24),pt+Vector2(s*.83,0),pt+Vector2(s*.22,s*.24),pt+Vector2(0,s),pt+Vector2(-s*.22,s*.24),pt+Vector2(-s*.83,0),pt+Vector2(-s*.22,-s*.24)],c)

static func barcode(a,x,y,h,c):
	var cursor=x
	for w in [2,1,3,1,1,2,4,1,2,1,3,2]:
		a.box(cursor,y,w,h,c)
		cursor+=w+2

# Cabinet faces the centre of the stage. All details stay behind the avatar.
static func cabinet(a,x,y,side,tint):
	a.draw_set_transform(Vector2(x,y),0,Vector2(side,1))
	a.draw_colored_polygon([Vector2(0,0),Vector2(48,0),Vector2(54,19),Vector2(45,22),Vector2(40,59),Vector2(60,70),Vector2(60,80),Vector2(52,82),Vector2(52,135),Vector2(0,135)],K)
	a.box(3,3,42,14,tint)
	check(a,6,6,9,4,K)
	a.box(4,22,31,36,Color("533335"))
	a.box(7,25,25,28,Color("182129"))
	a.box(9,27,21,2,Color("47535c"))
	for j in 3:
		for i in 5:
			if ["01110","11111","10101"][j][i]=="1":a.box(12+i*3,34+j*3,3,3,tint)
	a.box(13,47,13,2,Y)
	a.box(4,62,36,4,tint)
	a.box(3,71,54,6,tint)
	a.box(45,58,3,12,K)
	a.draw_circle(Vector2(46,56),5,K)
	a.draw_circle(Vector2(46,56),3,RED)
	a.box(23,67,9,3,Y)
	a.box(4,82,44,46,BRICK)
	a.box(8,85,36,39,K)
	a.box(20,88,12,15,tint)
	a.box(24,91,4,8,K)
	check(a,9,113,8,4,tint)
	a.draw_set_transform(Vector2.ZERO)

static func street(a,pad):
	var top=84-pad
	var floor_y=360+pad
	var span=floor_y-top
	var center=Vector2(180,top+span*.56)
	a.box(0,top,360,span,Color("ff9951"))
	var bounds=PackedVector2Array([Vector2(0,top),Vector2(360,top),Vector2(360,floor_y),Vector2(0,floor_y)])
	for edge in 4:
		var start=bounds[edge]
		var delta=bounds[(edge+1)%4]-start
		var steps=5 if edge%2==0 else 6
		for j in steps:
			var corner=start+delta*j/steps
			a.draw_colored_polygon([center,corner,corner+delta*(.45/steps)],Color("ffb954"))
	a.draw_circle(center,117,Y)
	a.draw_circle(center,109,Color("ffe99c"))
	for i in 8:
		a.box(70,center.y+22+i*10,220,1+i*.6,Color("ffb954"))
	for i in 12:
		var h=[125,98,65,79,56,42,48,62,74,64,102,136][i]
		var x=i*30
		a.box(x,floor_y-h,30,h,Color("cb5734"))
		if i%3==0:a.box(x+8,floor_y-h-12,15,12,Color("cb5734"))
		for j in 3:
			a.box(x+6+j*7,floor_y-h+6,4,8,Y)
			a.box(x+6+j*7,floor_y-h+18,4,6,BRICK)
	a.box(0,floor_y-19,360,19,BRICK)
	a.box(0,floor_y,360,66,K)
	for i in range(-5,6):
		var end=clampf(180+i*70,1,359)
		var depth=66. if i==0 else 66.*(end-180-i*29)/(i*41.)
		a.draw_line(Vector2(180+i*29,floor_y),Vector2(end,floor_y+depth),BRICK,1)
	for j in [5,15,30,52]:a.box(0,floor_y+j,360,1,BRICK)
	cabinet(a,0,floor_y-130,1,RED)
	cabinet(a,360,floor_y-130,-1,TEAL)
	for i in 12:
		var col=RED if i%2 else PAPER
		a.box(i*30,top,30,12,col)
		a.box(i*30,top+12,30,5,col.darkened(.25))
		a.box(i*30,top+17,30,2,K)
	for v in [[48,58,11],[74,93,5],[271,76,11],[302,50,6],[99,44,5]]:
		star(a,Vector2(v[0],top+v[1]),v[2],PAPER)
	a.box(0,top-1,360,2,K)
	a.box(0,425+pad,360,168,K)

static func admit(a,r):
	a.draw_rect(Rect2(r.position+Vector2(0,4),r.size),Color("b74721"))
	a.draw_rect(r,Y)
	var y=r.get_center().y
	a.box(r.position.x,y-28,62,56,RED)
	for j in 9:a.box(79,y-26+6*j,2,3,K)
	for edge in [-28,28]:punch(a,80,y+edge,K)
	barcode(a,283,y-13,26,K)
	star(a,Vector2(98,y),8,PAPER)
	star(a,Vector2(260,y),8,PAPER)

# Finger and dotted motion track, in the blank portion of a full-size stub.
static func gesture(a,id,x,y,tint):
	var origin=Vector2(x,y)
	var dirs=[]
	if id in [1,3,9,11,12,14,18]:dirs=[Vector2.LEFT,Vector2.RIGHT]
	elif id in [2,33,35]:dirs=[Vector2.UP]
	elif id in [30,31,34,39]:dirs=[Vector2(-1,.45).normalized()]
	elif id==6:dirs=[Vector2(1,-.36).normalized()]
	elif id==8:dirs=[Vector2.RIGHT,Vector2.UP]
	var target=origin+Vector2(0,-9)
	var twin=id in [17,36,38,20,32]
	for side in [-1,1]:
		var line_x=x-130 if side<0 else x+80
		for j in 6:a.box(line_x+8*j,y,4,2,Color("d3bfa4"))
	for v in dirs:
		var start=origin
		if v.y==0: start=origin+Vector2(0,-4)
		if v==Vector2.UP or v==Vector2.DOWN:
			start=origin+Vector2(24,-20*v.y)
		var end=start+v*(40 if v.x==0 else 56)
		for j in range(3,9):
			a.draw_circle(start.lerp(end,j*.1),2,K)
		a.draw_colored_polygon([end,end-v*10+v.orthogonal()*6,end-v*10-v.orthogonal()*6],K)
	if twin:
		finger(a,target+Vector2(-26,0),tint)
		finger(a,target+Vector2(26,0),tint)
	else:finger(a,target,tint)

static func finger(a,pt,tint):
	a.draw_circle(pt,17,tint)
	a.draw_circle(pt,12,K,false,1.5,true)
	var outline=PackedVector2Array()
	for v in [Vector2(-3,0),Vector2(3,0),Vector2(3,7),Vector2(8,7),Vector2(8,10),Vector2(13,10),Vector2(13,13),Vector2(17,13),Vector2(17,24),Vector2(13,29),Vector2(1,29),Vector2(-10,17),Vector2(-10,13),Vector2(-7,13),Vector2(-3,16)]:
		outline.append(pt+v)
	a.draw_colored_polygon(outline,PAPER)
	outline.append(outline[0])
	a.draw_polyline(outline,K,2.2,true)
	a.draw_line(pt+Vector2(3,8),pt+Vector2(3,14),K,2)
	a.draw_line(pt+Vector2(8,10),pt+Vector2(8,16),K,2)

const FADED=Color("775445")
const RUST=Color("a33320")
const RULE=Color("d7b995")
const CREAM=Color("ffe6ad")
const TOFFEE=Color("422c27")

static func seam(a,x,y,length,vertical=false,c=RULE):
	var step=Vector2.DOWN if vertical else Vector2.RIGHT
	var p=Vector2(x,y)
	for j in range(0,int(length)-3,7):
		a.draw_line(p+step*j,p+step*(j+4),c,1.5)

static func coupon(a,r,split,fill,stub,back):
	var x=r.position.x+split
	a.draw_rect(r,fill)
	a.box(x,r.position.y,r.end.x-x,r.size.y,stub)
	seam(a,x,r.position.y+4,r.size.y-5,true,FADED)
	for y in [r.position.y,r.end.y]:punch(a,x,y,back)

static func tab_label(l,r,text,active,fs=14):
	var mid=r.get_center()
	l.panel(r,Y if active else TOFFEE)
	if active:l.ui.box(r.position.x,r.end.y-3,r.size.x,3,RED)
	l.label(text,mid.x,mid.y-1,fs,K if active else PAPER,0,true)

static func button(l,r,text,selected,fs,enabled=true):
	var hover=enabled and not OS.has_feature("mobile") and r.has_point(l.ui.get_local_mouse_position())
	var fill=Y if selected else PAPER
	if hover:fill=CREAM if not selected else Color("ffe389")
	if not enabled:fill=RULE
	l.panel(r,fill,K)
	if selected or hover:
		l.ui.box(r.position.x+1,r.end.y-4,r.size.x-2,3,RED)
		var p=r.end-Vector2(10,10)
		l.ui.draw_colored_polygon([p,p+Vector2(6,0),p+Vector2(6,-6)],K)
	var mid=r.get_center()
	l.label(text,mid.x,mid.y-1,fs,K if enabled else FADED,0,true)

# The preview retains its own zoom and clipping. Only draw the set behind it.
static func studio(a,tab,catalog):
	var bottom=315 if catalog else (319 if tab==2 else 347)
	var mid=Vector2(180,(bottom+52)*.5)
	a.box(0,52,360,bottom-52,Color("72332a"))
	a.draw_colored_polygon([Vector2(100,52),Vector2(260,52),Vector2(335,bottom),Vector2(25,bottom)],Color("aa4d2b"))
	var radius=(bottom-65)*.47
	a.draw_circle(mid,radius,Color("ef8844"))
	a.draw_circle(mid,radius-6,Y)
	a.draw_circle(mid,radius-13,Color("ffdf8b"))
	for i in 18:
		var x=i*20
		a.box(x,52,20,7,PAPER if i%2 else RED)
		a.box(x,59,20,3,BRICK)
	for side in [-1,1]:
		for j in 8:a.box(180+side*172-2,83+j*26,4,4,Y)
		for v in [[95,55,10],[79,85,5],[93,169,7]]:
			star(a,Vector2(180+side*v[0],52+v[1]),v[2],PAPER)
	a.box(0,bottom-28,360,28,TOFFEE)
	check(a,0,bottom-28,36,10,Color("6c4131"))
	a.box(0,bottom-30,360,2,BRICK)

static func talent(a,i,center):
	a.draw_set_transform(center)
	var ink=K
	if i==0:
		for j in 3:
			var p=Vector2(-5+j*5,6-j*6)
			a.draw_circle(p,13,ink)
			a.draw_circle(p,11,Y)
			a.draw_circle(p,8,Color("ce721d"),false,2)
			a.draw_line(p-Vector2(0,5),p+Vector2(0,5),ink,3)
	elif i==1:
		var bolt=PackedVector2Array([Vector2(-3,-17),Vector2(13,-17),Vector2(3,-4),Vector2(14,-4),Vector2(-10,18),Vector2(-5,3),Vector2(-15,3)])
		a.draw_colored_polygon(bolt,Y)
		bolt.append(bolt[0])
		a.draw_polyline(bolt,ink,2.5,true)
	else:
		for s in [-1,1]:
			a.draw_circle(Vector2(s*10,-6),7,Y)
			a.draw_circle(Vector2(s*10,-6),7,ink,false,2)
		a.box(-3,2,6,12,ink)
		a.box(-11,12,22,5,ink)
		a.draw_circle(Vector2(0,-3),11,ink)
		a.draw_circle(Vector2(0,-3),9,Y)
		a.box(-11,-15,22,12,Y)
		a.draw_polyline([Vector2(-11,-3),Vector2(-11,-15),Vector2(11,-15),Vector2(11,-3)],ink,2)
		star(a,Vector2(0,-5),6,RED)
	a.draw_set_transform(Vector2.ZERO)
