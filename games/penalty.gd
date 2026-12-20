extends "extra.gd"
var attack=true
var cpu=0
var saves=0
var chosen=0
var rounds=0
var kick=null
var selected=-1
var reset=0.
var blocked=false
const BALL=Vector2(180,478)
func setup():
	hint="공에서 골대까지 밀어 슛하세요"
	choose()
func choose():
	chosen=rng.randi_range(0,5)
	selected=-1
	kick=null
	hint="공에서 골대까지 밀어 슛하세요" if attack else "상대가 기우는 쪽을 보고 방어할 칸을 터치"
func points():return "%d : %d"%[score,cpu]
func result():return [1+int(sign(score-cpu)),score-cpu,saves]
func zone(i):return Rect2(18+i%3*109,175+i/3*91,106,88)
func pick(p):
	for i in 6:
		if zone(i).has_point(p):return i
	return -1
func down(p):
	if selected>=0:return
	if attack:
		if p.distance_to(BALL)<84:kick=p
	elif pick(p)>=0:shoot(pick(p))
func cancel():kick=null
func up(p):
	if kick==null or not attack:return
	var diff=p-kick
	kick=null
	if diff.y>=-20:return
	var col=1+int(sign(diff.x)) if absf(diff.x)>25 else 1
	shoot(pick(p) if pick(p)>=0 else col+(0 if diff.y< -142 else 3))
func shoot(i):
	selected=i
	blocked=selected==chosen
	if attack:
		if not blocked:score+=1
	elif blocked:saves+=1
	else:cpu+=1
	flash(("막혔어요" if blocked else "골!") if attack else ("선방!" if blocked else "실점"),attack!=blocked)
	reset=time+.95
func step(_dt):
	if selected>=0 and time>=reset:
		if not attack:
			rounds+=1
			if rounds>=5 and (score!=cpu or rounds==8):
				note="내 골 %d   ·   상대 골 %d"%[score,cpu]
				finish("승부 종료")
				return
		attack=not attack
		choose()
	course=("공격" if attack else "수비")+"   ·   선방 %d회"%saves
	status="연장 %d / 3"%(rounds-4) if rounds>=5 else "%d / 5회"%(rounds+1)
func paint():
	label("공격" if attack else "수비",180,126,20,ACCENT)
	for i in 6:
		var r=zone(i)
		ui.draw_rect(r,TILE if i!=selected else LIT)
		ui.draw_rect(r,FAINT,false,2)
		for j in 4:box(r.position.x+21*(j+1),r.position.y+3,1,82,LIT)
	var p=BALL
	if selected>=0:
		var f=clampf((time-reset+.95)/.29,0,1)
		p=BALL.lerp(zone(selected if attack else chosen).get_center(),f)
		actor(zone(chosen if attack else selected).get_center()+Vector2.DOWN*38,90)
	elif not attack:
		var v=Vector2((chosen%3-1)*25,-27 if chosen<3 else 10)
		var q=Vector2(180,429)
		line(q,q+v+Vector2.UP*31,MINT,9)
		head(q+v+Vector2.UP*31,18)
		arrow(q+Vector2(0,17),q+Vector2(v.x*1.5,17+(-20 if chosen<3 else 20)),SUN)
	else:actor(BALL+Vector2(-33,15),113)
	disk(p,17,PAPER)
	disk(p,7,INK)
	notice(538)
