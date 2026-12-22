extends RefCounted

# Illustrations in a 64-unit square. All paths use local coordinates.
const P=preload("res://ui_palette.gd")
const K=P.INK
const W=P.PAPER
const R=Color("ff5748")
const Y=Color("ffce39")
const G=Color("55db9b")
const B=Color("6ccaff")
var a
var shadow=false

func path(coords,c=K,w=4):
	if shadow:c=K
	var points=PackedVector2Array()
	for j in range(0,coords.size(),2):points.append(Vector2(coords[j],coords[j+1]))
	if w==0:a.draw_colored_polygon(points,c)
	else:a.draw_polyline(points,c,w,true)

func shape(coords,c):
	path(coords,c,0)
	path(coords+coords.slice(0,2),K,3)

func dot(x,y,r,c=K,edge=true):
	a.draw_circle(Vector2(x,y),r,K if shadow else c,true,-1,true)
	if edge and c!=K:a.draw_circle(Vector2(x,y),r,K,false,3,true)

func block(x,y,w,h,c):
	a.box(x,y,w,h,K if shadow else c)
	a.draw_rect(Rect2(x,y,w,h),K,false,3)

func shine(x,y):
	dot(x,y,3,W,false)

func draw(canvas,id,center,size,silhouette=false):
	shadow=silhouette
	a=canvas
	a.draw_set_transform(center-Vector2.ONE*size*.5,0,Vector2.ONE*size/64.)
	match id:
		0:
			path([5,16,24,16])
			path([1,25,17,25])
			shape([8,41,21,21,31,26,38,17,46,33,59,39,60,48,54,53,24,53],W)
			path([10,39,26,48,59,48])
			path([22,32,32,39,49,36],R,5)
			path([37,27,42,24,38,31,45,28],K,3)
		1:
			shape([25,43,32,60,39,43],Y)
			shape([5,49,9,34,23,25,32,6,41,25,55,34,59,49,40,42,24,42],W)
			shape([24,37,32,19,40,37],B)
			path([12,35,12,44],R,4)
			path([52,35,52,44],R,4)
		2:
			for v in [[19,23,15,B],[44,21,13,Y],[35,42,16,R]]:
				dot(v[0],v[1],v[2],v[3])
				shine(v[0]-5,v[1]-5)
		3:
			dot(32,37,22,R)
			path([31,19,35,7],K,5)
			shape([32,17,37,7,52,6,45,16],G)
			shine(22,29)
			dot(26,41,2)
			dot(39,41,2)
		4:
			shape([7,19,32,6,57,19,57,46,32,59,7,46],Y)
			shape([7,19,32,32,32,59,7,46],R)
			shape([32,32,57,19,57,46,32,59],B)
			path([19,13,44,26,44,52],K,3)
			path([45,13,20,26,20,52],K,3)
			path([7,32,32,45,57,32],K,3)
		5:
			for v in [[32,17,Y],[16,43,R],[48,43,G]]:
				var x=v[0]
				var y=v[1]
				shape([x-14,y-3,x-7,y-11,x+7,y-11,x+14,y-3,x,y+13],v[2])
				path([x-8,y-3,x-4,y-7,x+3,y-7],W,3)
		6:
			shape([5,35,48,9,54,24,51,37,39,48,23,49],G)
			shape([5,35,48,9,47,24,39,35,25,41],R)
			dot(33,28,2)
			dot(40,22,2)
			path([9,58,57,7],W,5)
		7:
			a.draw_arc(Vector2(32,31),23,-.4,PI+.4,32,K,5,true)
			for x in [9,55]:block(x-4,13,8,17,R)
			dot(32,15,7,W)
			path([19,24,32,30,46,24,32,30,32,39,21,44],K,5)
			path([32,39,43,44],K,5)
		8:
			var snake=[8,48,39,48,39,33,16,33,16,15,41,15]
			path(snake,K,14)
			path(snake,G,8)
			block(34,6,19,19,G)
			dot(46,13,2)
			path([54,19,62,19],R,3)
			dot(55,43,6,R)
		9:
			shape([7,52,27,31,35,39,15,60],Y)
			dot(38,25,21,R)
			path([19,31,32,44])
			dot(12,13,8,W)
		10:
			block(13,37,38,17,Y)
			dot(32,32,19,Color("ad6844"))
			dot(25,27,3)
			dot(39,27,3)
			dot(32,37,8,W)
			dot(32,33,4)
			path([4,50,60,50],K,6)
		11:
			for v in [[15,25],[50,41]]:
				var x=v[0]
				var y=v[1]
				block(x-10,y-9,20,19,R)
				path([x,y-23,x,y-13])
			path([8,56,31,56,31,10],K,6)
			path([22,19,31,8,40,19],K,5)
		12:
			for i in 6:block(5+18*(i%3),8+13*(i/3),16,11,[R,Y,B][i%3])
			dot(42,41,6,W)
			block(10,51,33,7,W)
		13:
			for i in 4:block([8,15,12,25][i],47-14*i,32,11,[G,W,R,Y][i])
		14:
			path([31,46,31,10],K,8)
			path([15,25,31,8,47,25],K,7)
			block(7,49,50,9,Y)
		15:
			path([32,34,41,49,31,60],K,3)
			dot(20,26,15,Y)
			dot(41,21,16,R)
			shine(36,15)
			shine(15,20)
		16:
			shape([5,21,21,30,34,19,47,19,60,31,49,43,33,44,21,35,5,45],B)
			dot(47,29,3)
			path([37,22,34,32,38,42],K,3)
			path([7,52,52,52],W,4)
		17:
			shape([18,55,32,33,47,55],W)
			path([4,40,60,24],K,6)
			dot(42,16,10,R)
		18:
			shape([7,30,57,30,50,55,14,55],Y)
			block(5,26,54,8,W)
			for x in [22,32,42]:path([x,39,x,50],K,3)
			dot(32,14,9,R)
		19:
			shape([32,4,54,4,37,25,55,25,19,61,26,37,9,37],Y)
		20:
			block(7,9,31,38,R)
			block(24,17,32,40,W)
			shape([40,25,49,37,40,49,31,37],R)
		21,22:
			for i in 4:
				if id==22 and i==3:continue
				block(7+27*(i%2),7+27*(i/2),23,23,[Y,R,B,G][i] if id==21 else W)
			if id==22:path([32,46,52,46,45,39,52,46,45,54],K,4)
			else:shine(15,15)
		23:
			for d in [0.,PI/4,PI/2,3*PI/4]:
				var v=Vector2.from_angle(d)*27
				a.draw_line(Vector2(32,32)-v,Vector2(32,32)+v,K,5,true)
			dot(32,32,19)
			shine(24,23)
			dot(38,37,5,R,false)
		24:
			block(7,7,50,50,W)
			for i in [24,40]:
				path([i,7,i,57],K,3)
				path([7,i,57,i],K,3)
			block(24,24,16,16,Y)
			path([11,12,19,12,15,20],K,2)
			path([44,45,52,45,52,52,44,52],K,2)
		25:
			for j in 5:
				for i in 5:
					a.box(5+i*11,5+j*11,10,10,K if ["01010","11111","11111","01110","00100"][j][i]=="1" else W)
		26:
			path([6,18,6,7,57,7,57,45,44,45,44,19,19,19,19,45,32,45,32,30],K,5)
			path([6,27,6,57,57,57],K,5)
			dot(32,30,5,R)
		27:
			shape([10,55,10,23,22,11,55,11,55,31,31,31,31,55],G)
			block(5,45,31,11,W)
			block(44,6,11,30,W)
		28:
			path([35,36,56,57],K,12)
			dot(26,26,21,W)
			dot(26,26,12,B)
			shine(22,22)
		29:
			for i in 3:
				var x=3+19*i
				var y=36-15*i
				block(x,y,19,22,[W,Y,R][i])
				a.txt(str(i+1),x+10,y+10,15,K,0,true)
		30:
			dot(32,32,26,Color("ff762f"))
			path([8,23,56,41])
			path([23,56,41,8])
			path([11,47,22,39,27,26,24,8],K,3)
			path([40,56,37,38,43,25,53,17],K,3)
		31:
			for i in 4:dot(32,32,26-i*7,[W,R,W,Y][i])
		32:
			shape([9,56,28,26,38,36],W)
			shape([26,31,35,9,45,6,44,19,58,18,55,29,33,38],R)
			path([23,41,49,15],K,3)
		33:
			shape([12,54,10,40,17,22,14,10,18,5,25,5,28,10,26,22,34,40,31,54],W)
			path([16,20,26,20],R,5)
			dot(41,40,18)
			for v in [[36,34],[45,33],[42,41]]:shine(v[0],v[1])
		34:
			path([6,51,57,51],K,7)
			path([26,51,26,6],K,4)
			shape([26,6,55,16,26,27],R)
			dot(45,41,7,W)
		35:
			dot(32,32,26,W)
			shape([32,21,43,29,39,41,25,41,21,29],K)
			for i in 5:
				var v=Vector2.UP.rotated(i*TAU/5)
				a.draw_line(Vector2(32,32)+v*10,Vector2(32,32)+v*24,K,3,true)
				a.draw_circle(Vector2(32,32)+v*22,5,K)
		36:
			shape([15,46,9,29,9,16,18,7,39,7,48,15,48,25,55,29,53,39,45,48],R)
			path([48,25,39,24,35,34],K,4)
			block(16,44,30,13,W)
			path([18,19,22,14,32,14],W,3)
		37:
			path([2,32,62,32],K,8)
			for x in [6,48]:block(x,16,10,32,R)
			for x in [15,39]:block(x,10,10,44,W)
		38:
			path([5,45,12,30,23,21,35,19,46,23,56,36],K,5)
			path([41,34,57,38,58,21],K,5)
			block(4,48,18,8,Y)
			block(42,48,18,8,W)
		39:
			dot(32,32,26)
			dot(35,29,16,W,false)
			a.txt("8",35,28,24,K,0,true)
		_:dot(32,32,21,W)
	a.draw_set_transform(Vector2.ZERO)
	shadow=false
	a=null
