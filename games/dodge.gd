extends "extra.gd"
var x=180.
var target=180.
var waves=[]
var release=.35
var shield=0.
var next_hit=0
func setup():
	lives=3
	hint="하단을 끌어 낙하 표식을 피하세요"
func result():return [clock_ms(),next_hit]
func down(p):
	if p.y>305:target=clampf(p.x,24,336)
func drag(p,_d):target=clampf(p.x,24,336)
func pose():
	var now=pose_time()
	action.lateral(now,x,85.)
	action.stumble(now,face,ui.show_impact)
	ui.lobby.view.pose_ready(now)
func key(k):
	if k in [KEY_LEFT,KEY_RIGHT]:target=clampf(target+(56 if k==KEY_RIGHT else -56),24,336)
func step(dt):
	x=move_toward(x,target,420*dt)
	var phase=mini(6,int(time/15))
	var gap=1.-.1*phase
	if time>=release:
		# Six lanes, at most three blocked. Keep a reachable opening near the player.
		var lanes=shuffled(6).slice(0,mini(3,1+int(phase/2)))
		var near=clampi(int((x-12)/56),0,5)
		var safe=clampi(near+rng.randi_range(-1,1),0,5)
		if safe in lanes:
			for j in 6:
				if j not in lanes:
					lanes[lanes.find(safe)]=j
					break
		for j in lanes:waves.append([40.+56*j,time+.6,113.])
		release+=gap
	score=int(time)*10
	course="낙하 간격 %.1f초   ·   1초마다 10점"%gap
	status="%.2f초"%time
	for i in range(waves.size()-1,-1,-1):
		var a=waves[i]
		if time<a[1]:continue
		a[2]+=dt*(325+phase*32)
		if time>=shield and Vector2(a[0]-x,a[2]-493).length_squared()<29*29:
			waves.remove_at(i)
			if lives==3:next_hit=clock_ms()
			lives-=1
			shield=time+1.
			action.hit(time,a[0]-x)
			miss(Vector2(x,493),0)
			if lives==0:
				note="%d점   ·   첫 충돌 %.2f초"%[score,next_hit*.001]
				finish("하트를 모두 썼어요")
				return
		elif a[2]>576:waves.remove_at(i)
func paint():
	for j in 6:box(14+j*56,91,52,472,TILE)
	for a in waves:
		var p=Vector2(a[0],a[2])
		if time<a[1]:
			label("!",p.x,116,24,ACCENT)
			bar(p.x-19,138,38,3,(a[1]-time)/.6,ACCENT)
		else:
			disk(p,16,CORAL)
			arrow(p+Vector2.UP*8,p+Vector2.DOWN*7,INK,2)
	actor(Vector2(x,531),85)
	if time<shield:ring(Vector2(x,493),30,MINT)
	box(x-16,553,32,4,MINT)
