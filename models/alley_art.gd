extends RefCounted
# Transparent, orthographic Blender renders. All coordinates are in board units.
const Props=preload("res://models/prop_art.gd")
const Art=preload("res://ticket_art.gd")
const AWNING=preload("res://models/alley/awning.png")
const CRATE=preload("res://models/alley/crate.png")
const SCALE=preload("res://models/alley/scale.png")
const SIGN=preload("res://models/alley/sign.png")
const LAUNCHER=preload("res://models/alley/launcher.png")
const SHELF=preload("res://models/alley/shelf.png")
const FENCE=preload("res://models/alley/fence.png")
const BENCH=preload("res://models/alley/bench.png")
const SCOREBOARD=preload("res://models/alley/scoreboard.png")
const MOLE=preload("res://models/alley/mole.png")
const PLANK=preload("res://models/alley/plank.png")
const SPRING=preload("res://models/alley/spring.png")

static func rect(a,tex,x,y,w,h,opacity=1.):
	a.draw_texture_rect(tex,Rect2(x,y,w,h),false,Color(1,1,1,opacity))

static func shop_sign(a,x,y,w):
	var h=w*.34
	rect(a,SIGN,x-w*.5,y-h*.5,w,h)
	a.txt("문방구",x,y+1,roundi(w*.14),Art.K,0,true)

static func scale_with_apple(a,x,y,h):
	a.box(x-29,y-34,58,61,Art.PAPER)
	rect(a,SCALE,x-h*.5,y-h*.5,h,h)
	Props.fruit(a,3,Vector2(x,y-h*.59),h*.18)

static func market(a,slicing):
	a.box(0,84,360,492,Color("392126"))
	# Shutter, side beams and counter sit behind every moving target.
	for i in 16:a.box(0,154+i*24,360,2,Color("41262a"))
	for x in [0,348]:
		a.box(x,116,12,450,Color("643732"))
		a.box(x+4,120,4,435,Color("774437"))
	if slicing:
		rect(a,CRATE,4,506,154,67,.55)
		rect(a,CRATE,208,506,154,67,.55)
		a.box(0,553,360,23,Color("7a3f2d"))
		a.box(0,553,360,4,Color("ce7443"))
		rect(a,AWNING,0,84,360,62)
	else:
		rect(a,AWNING,0,84,360,42)
		a.box(193,86,163,34,Art.K)
		a.box(0,122,360,449,Color("2b1d23"))
		# Reveal the planks only outside the simulation's 20..340 interior.
		for j in 3:rect(a,CRATE,6,170+127*j,348,142)
		a.box(20,170,320,386,Color("352328"))
		for i in 8:a.box(20,194+i*46,320,2,Color("40272a"))
		a.box(16,171,4,389,Color("ffc275"))
		a.box(340,171,4,389,Color("ffc275"))
		a.box(16,556,328,4,Color("ffc275"))

static func toy_shop(a,match_board):
	a.box(0,84,360,492,Color("162735"))
	if match_board:
		rect(a,SHELF,-4,132,368,383,.9)
		a.box(17,165,326,329,Color("11202b"))
		shop_sign(a,180,105,111)
		for x in [68,292]:Art.check(a,x-20,101,8,5,Art.TEAL)
	else:
		# Keep the play grid clear even when the ceiling descends.
		rect(a,SHELF,-9,84,378,402,.62)
		a.box(12,84,336,400,Color("18242f"))
		shop_sign(a,66,536,100)

static func cannon(a,base,heading):
	a.draw_set_transform(base,Vector2.UP.angle_to(heading))
	rect(a,LAUNCHER,-22,-46,44,64)
	a.draw_set_transform(Vector2.ZERO)

static func playground(a,floor_y,travel=0.):
	# Repeating skyline and fence move more slowly than the collision plane.
	a.box(0,84,360,492,Color("293145"))
	var sky=Color("293145")
	for i in 14:
		a.box(0,154+i*14,360,14,sky.lerp(Color("c97868"),i/15.))
	a.draw_circle(Vector2(286,243),29,Color("ffd489"))
	for i in 4:a.box(254,249+6*i,65,2,Color("a76365"))
	var shift=fmod(travel*.07,288.)
	for i in 15:
		var x=i*48-shift
		var y=floor_y-122-[21,57,32,8,39,18][i%6]
		a.box(x,y,49,floor_y-y,Color("4e4354"))
		a.box(x+7,y-7,20,7,Color("4e4354"))
		for k in 3:a.box(x+6+k*13,y+9,7,6,Color("a97869") if (i+k)%3==0 else Color("665266"))
	var rail=fmod(travel*.24,232.)
	for i in 3:rect(a,FENCE,i*232-rail,floor_y-101,233,62,.48)
	a.box(0,floor_y-40,360,40,Color("3d4147"))
	a.box(0,floor_y-40,360,3,Color("59606a"))
	var bench_x=fposmod(284.-travel*.24+100.,490.)-100.
	rect(a,BENCH,bench_x-22,floor_y-76,99,43,.48 if travel>0 else .86)

static func court(a):
	playground(a,428)
	a.box(0,407,360,169,Color("315052"))
	a.box(0,409,360,3,Color("68817c"))
	for j in [0,1]:
		var x=46+268*j
		a.draw_line(Vector2(x,412),Vector2(x+(-40 if j==0 else 40),468),Color("69877f"),2)
	a.box(0,467,360,2,Color("69877f"))
	a.box(0,473,360,103,Color("201b22"))

static func board(a,x,y,value):
	rect(a,SCOREBOARD,x-50,y-26,100,52)
	a.txt(value,x,y-9,14 if value.length()<7 else 11,Art.Y,0,true)

static func stamp_scene(a,lane,mid,first,second,gold):
	# Reveal both props independently of the existing achievement/claim flags.
	var x=mid.x
	var y=mid.y
	var tint=Color.WHITE if first and second else Color(.28,.2,.25,.64)
	var sign_tex=[AWNING,FENCE,SIGN][lane]
	a.draw_texture_rect(sign_tex,Rect2(x-34,y-10,68,20),false,tint)
	if lane==2 and first and second:a.txt("문방구",x,y,10,Art.K,0,true)
	if first:
		match lane:
			0:rect(a,SCALE,x-35,y-2,16,16)
			1:rect(a,BENCH,x-34,y+1,32,14)
			2:rect(a,LAUNCHER,x-35,y-7,15,22)
	if second:
		match lane:
			0:rect(a,CRATE,x+5,y,29,14)
			1:rect(a,SCOREBOARD,x+5,y-2,30,16)
			2:rect(a,SHELF,x+19,y-4,17,18)
	if gold:
		for dx in [-39,39]:Art.star(a,mid+Vector2(dx,-5),5,Art.PAPER)
