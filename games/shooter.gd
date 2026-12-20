extends "game.gd"
var ship=Vector2(180,510)
var enemies=[]
var bullets=[]
var danger=[]
var cooldown=0.0
var shield=0.0
var wave=0.0
var section=0
var moving=false
var kills=0
var formation=0
var group=0
const PATTERNS=[
	[[0],[0,0]],
	[[1,0],[1,1]],
	[[2,0],[1,2]],
	[[0,1,0],[1,0,2],[2,1]],
	[[1,2,1],[0,2,2],[2,1,0]],
	[[2,1,2],[1,0,1,0],[0,2,0,2],[2,2,1]]]
const NAMES=["직선 비행","좌우 이동","조준 사격","혼합 편대","교차 사격","집중 공세"]
func setup():
	lives=3
	hint="아래쪽에서 끌어 이동   ·   자동 발사"
func result():return [score,clock_ms()]
func detail():return "격추 %d기   ·   구간 %d"%( [kills,section+1] )
func down(p):moving=p.y>=310
func drag(_p,d):
	if moving:ship=(ship+d).clamp(Vector2(14,320),Vector2(346,555))
func hit():
	if shield>0:return
	lives-=1
	shield=1.5
	face.react(face.IRRITATED if lives==2 else face.ANGRY,.82,3)
	if lives==1:face.rest=face.WORRIED
	sound(165)
	pop(ship,ui.RED)
	if lives==0:finish("기체가 파괴됐어요")
func launch():
	formation=mini(5,int((time+.8)/10))
	var waves=PATTERNS[formation]
	var kinds=waves[group%waves.size()]
	var lanes=[42,111,180,249,318]
	var count=mini(8-enemies.size(),kinds.size())
	if count<=0:
		wave=.12
		return
	wave+=maxf(1.10,2.15-.13*formation-.06*section)
	for i in count:
		var x=180 if group==0 else lanes.pop_at(rng.randi_range(0,lanes.size()-1))
		var big=formation>=1 and i==0 and group%maxi(2,6-formation)==0
		enemies.append({"x":x,"p":Vector2(x,94),"age":-.8,"kind":kinds[i],"hp":3 if big else 1,"r":17 if big else 11,"shot":false,"aim":Vector2.ZERO,"fire":1.83+i*.12,"side":1 if i%2 else -1})
	group+=1
	course="%d단계   ·   %s"%[formation+1,NAMES[formation]]
	if formation>=2:hint="노란 적의 조준선을 보고 옆으로 피하세요"
func step(dt):
	if int(time/30)>section:
		section+=1
		score+=lives*20
		face.react(face.DELIGHT,1.,2)
		sound(1000)
	shield-=dt
	cooldown-=dt
	wave-=dt
	if cooldown<=0:
		cooldown+=.2
		bullets.append(ship+Vector2.UP*10)
	if wave<=0:launch()
	var spd=94*minf(1.5,1.0+section*.05)
	var kept=0
	for i in enemies.size():
		var e=enemies[i]
		e.age+=dt
		if e.age<0:
			if kept!=i:enemies[kept]=e
			kept+=1
			continue
		if e.kind==1:e.p.x=e.x+sin(e.age*3)*e.side*26
		if e.kind==2 and e.age>=1.25 and e.age<e.fire+.24:
			if e.aim==Vector2.ZERO:e.aim=e.p.direction_to(ship)
			if not e.shot and e.age>=e.fire:
				e.shot=true
				danger.append([e.p,e.aim*minf(250,165+section*12)])
		else:e.p.y+=spd*dt
		var radius=e.r+5
		if ship.distance_squared_to(e.p)<radius*radius:
			hit()
			if lives<=0:
				close_gap(enemies,kept,i+1)
				return
		elif e.p.y<=595:
			if kept!=i:enemies[kept]=e
			kept+=1
	if kept!=enemies.size():enemies.resize(kept)
	# Process the newest bullets first, preserving simultaneous hit priority.
	var start=bullets.size()
	for i in range(bullets.size()-1,-1,-1):
		var bullet=bullets[i]
		bullet.y-=440*dt
		if bullet.y<82:continue
		var struck=false
		for j in enemies.size():
			var e=enemies[j]
			var radius=e.r+3
			if e.age>=0 and e.p.distance_squared_to(bullet)<=radius*radius:
				struck=true
				e.hp-=1
				if not e.hp:
					score+=30 if e.r>11 else 10
					kills+=1
					if e.r>11 or kills%5==0:face.react(face.HAPPY,.72,2)
					elif kills==1:face.react(face.CONTENT,.55)
					pop(e.p,ui.GOLD)
					sound(680)
					enemies.remove_at(j)
				break
		if not struck:
			start-=1
			bullets[start]=bullet
	if start:close_gap(bullets,0,start)
	kept=0
	for i in danger.size():
		var b=danger[i]
		b[0]+=b[1]*dt
		if b[0].distance_squared_to(ship)<121:
			hit()
			if lives==0:
				close_gap(danger,kept,i+1)
				return
		elif Rect2(0,80,360,500).has_point(b[0]):
			if kept!=i:danger[kept]=b
			kept+=1
	if kept!=danger.size():danger.resize(kept)
	status="격추 %d기   ·   %.1f초"%[kills,time]
func paint():
	for e in enemies:
		if e.age<0:
			box(e.x-14,88,28,5,ui.GOLD if int(e.age*10)%2==0 else ui.SOFT)
		else:
			if e.aim!=Vector2.ZERO and not e.shot:
				for i in 28:line(e.p+e.aim*(i*16),e.p+e.aim*(i*16+7),ui.GOLD,1)
			disk(e.p,e.r,[ui.RED,ui.COLORS[4],ui.GOLD][e.kind])
			if e.r>11:txt(e.hp,e.p.x,e.p.y,14,ui.BG)
	for b in bullets:box(b.x-2,b.y-5,4,10,ui.GREEN)
	for b in danger:disk(b[0],5,ui.RED)
	if shield<=0 or int(shield*12)%2==0:
		ui.draw_colored_polygon([ship+Vector2(0,-15),ship+Vector2(15,12),ship+Vector2(-15,12)],ui.GREEN)
	disk(ship,5,Color.WHITE)
