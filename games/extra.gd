extends "game.gd"
const Palette=preload("res://ui_palette.gd")
const INK=Palette.BACKGROUND
const TILE=Palette.TILE
const LIT=Palette.RAISED
const FAINT=Palette.MUTED
const MINT=Palette.SAFE
const ACCENT=Palette.ACCENT
const CORAL=Palette.DANGER
const SUN=Palette.GOLD
const BLUE=Color("71acff")
const PAPER=Palette.TEXT
const PURPLE=Color("bb9afa")
var tie=0
var note=""
var grid_n=0
var size=0.
var origin=Vector2.ZERO
var feedback=""
var until=0.

func result():return [score,tie]
func pose():
	var view=ui.lobby.view
	view.motion.skip(time*.45,0.,.24)
	view.pose_ready(time)
func actor(foot,height):
	var view=ui.lobby.view
	var frame=view.screen_rect(foot,height)
	ui.draw_texture_rect(view.get_texture(),frame,false)
	return frame
func detail():return note
func points():return "%d 점"%score
func good(p,n=10):
	score+=n
	pop(p,MINT,5)
	sound(810)
	face.react(face.HAPPY,.45)
func miss(p,n=5):
	score=maxi(0,score-n)
	pop(p,CORAL,4)
	sound(200)
	face.react(face.WORRIED,.42)
func flash(msg,ok=true):
	feedback=msg
	until=time+.53
	sound(780 if ok else 190)
	face.react(face.HAPPY if ok else face.WORRIED,.5)
func notice(y=540):
	if time<until:txt(feedback,180,y,17,SUN)
func label(s,x,y,f=16,c=PAPER):
	ui.txt(s,x,y,f,c,0,true)
func bar(x,y,w,h,t,c=ACCENT):
	box(x,y,w,h,LIT)
	box(x,y,w*clampf(t,0.,1.),h,c)
func countdown(limit,elapsed):
	var left=maxf(0.,limit-elapsed)
	status="%.1f초 남음"%left
	bar(16,92,328,4,left/limit,CORAL if left<=5 else ACCENT)
func ring(p,r,c,w=2):
	ui.draw_arc(p,r,0,TAU,56,c,w,true)
func shuffled(n):
	var a=range(n)
	for i in range(n-1,0,-1):
		var j=rng.randi_range(0,i)
		var v=a[i]
		a[i]=a[j]
		a[j]=v
	return a
func board(n,width,y,x=-1.):
	grid_n=n
	size=float(width)/n
	origin=Vector2((360.-width)*.5 if x<0 else x,y)
func cell(p):
	var q=(p-origin)/size
	if q.x<0 or q.y<0 or q.x>=grid_n or q.y>=grid_n:return -1
	return floori(q.y)*grid_n+floori(q.x)
func at(i):
	return origin+Vector2(i%grid_n+.5,floori(i/float(grid_n))+.5)*size
func tile(i,c=TILE,gap=3):
	var m=size*.5-gap
	var p=at(i)
	box(p.x-m,p.y-m,m*2,m*2,c)
func mark(i,s,f=18,c=PAPER):
	var p=at(i)
	label(s,p.x,p.y,f,c)
func keycap(rect,s,selected=false):
	ui.button(rect,s,selected)
func head(p,r):
	disk(p,r+1,ACCENT)
	disk(p,r,TILE)
	ui.draw_texture_rect(ui.portrait.get_texture(),Rect2(p-Vector2.ONE*r,Vector2.ONE*2*r),false)
func star(p,r,c=SUN):
	var pts=PackedVector2Array()
	for i in 10:pts.append(p+Vector2.UP.rotated(i*PI/5.)*r*(1. if i%2==0 else .45))
	ui.draw_colored_polygon(pts,c)
func dashed(a,b,c):
	var n=maxi(1,ceili(a.distance_to(b)/10))
	for j in n:disk(a.lerp(b,float(j)/n),1.7,c)
func arrow(a,b,c,w=3.):
	if a.distance_squared_to(b)<1:return
	line(a,b,c,w)
	var d=(a-b).normalized()*9
	for k in [-1,1]:line(b,b+d.rotated(.55*k),c,w)
