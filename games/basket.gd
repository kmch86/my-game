extends "extra.gd"
const HEIGHT=164.
var x=180.
var items=[]
var next=.3
var order=0
var index=0
var caught=-1.
var reaction=&""
func absorption(now):
	var age=now-caught
	return smoothstep(0.,.057,age)*(1.-smoothstep(.057,.25,age))
func setup():
	hint="바구니를 끌어 주문한 물건만 받으세요"
	lives=3
func down(p):x=clampf(p.x,48,312)
func drag(p,_d):down(p)
func pose():
	var v=ui.lobby.view
	var now=pose_time()
	action.lateral(now,x,HEIGHT)
	# Keep the phase-one footwork while the arms cradle the basket.
	var stepping=action.moving or now-action.brake_at<.34
	action.perform(&"Catch_Wait",now*60.,null,1.,stepping)
	var f=(now-caught)*60.
	if reaction and f<action.data_for(reaction).last:
		action.perform(reaction,f,face,1.-smoothstep(action.data_for(reaction).last-4.,action.data_for(reaction).last,f),stepping)
	v.pose_ready(now)
func step(dt):
	if time>=45:
		finish("주문 완료")
		return
	if time>=(order+1)*15 and items.is_empty():order+=1
	var speed=192+order*43
	if time>=next and time+401./speed<(order+1)*15:
		var k=order if index%2==0 else (order+rng.randi_range(1,3))%4
		items.append([Vector2(rng.randf_range(38,322),151),k])
		next=time+.85-.12*order
		index+=1
	for i in range(items.size()-1,-1,-1):
		var a=items[i]
		var y=a[0].y
		a[0].y+=speed*dt
		if y<476 and a[0].y>=476 and absf(x-a[0].x)<=44:
			caught=time
			reaction=&"Catch_Item" if a[1]==order else &"Catch_Wrong"
			if a[1]==order:good(a[0])
			else:
				action.hit(time,a[0].x-x)
				miss(a[0])
			items.remove_at(i)
		elif a[0].y>=550:
			items.remove_at(i)
			if a[1]==order:
				miss(a[0],0)
				tie+=1
				lives-=1
				if lives==0:
					finish("주문 세 개를 놓쳤어요")
					return
	course="%d / 3 주문   ·   정답 +10   오답 −5"%(order+1)
	status="%.1f초 남음"%(45-time)
func paint():
	box(12,94,336,46,TILE)
	label("오늘의 주문",139,116)
	ui.symbol(Vector2(231,117),order,15)
	for a in items:
		disk(a[0],21,TILE)
		ui.symbol(a[0],a[1],14)
	var frame=actor(Vector2(x,572),HEIGHT)
	var dip=absorption(pose_time())*7.
	for s in [1,-1]:
		var hand=ui.lobby.view.grip(".L" if s>0 else ".R",frame)
		line(hand,Vector2(x+36*s,481+dip),SUN,3.)
	box(x-38,482+dip,76,28,Color("ae7341"))
	box(x-44,476+dip,88,7,SUN)
	for i in 5:box(x-32+i*15,489+dip,4,17,SUN)
