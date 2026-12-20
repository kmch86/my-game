extends "extra.gd"
var balloons=[]
var next=0.
var streak=0
func setup():
	hint="위의 문양과 같은 풍선만 터뜨리세요"
	course="정답 +10   ·   다른 문양 −5"
func phase():return mini(3,int(time/10))
func step(dt):
	if time>=40:
		note="10초씩 네 구간 완료"
		finish("시간 종료")
		return
	if time>=next:
		var n=mini(4,phase()+2)
		var lane=rng.randi_range(0,4)
		if balloons and lane==balloons.back()[2]:lane=(lane+1)%5
		balloons.append([Vector2(48+lane*66,594),rng.randi_range(0,n-1),lane])
		next+=.51-.055*phase()
	for a in balloons:a[0].y-=(101+phase()*17)*dt
	while balloons and balloons[0][0].y<130:balloons.pop_front()
	status="연속 %d회   ·   %.1f초"%[streak,40-time]
func down(p):
	if p.y<162:return
	for j in range(balloons.size()-1,-1,-1):
		var b=balloons[j]
		if p.distance_squared_to(b[0])>30*30:continue
		balloons.remove_at(j)
		if b[1]==phase():
			good(b[0])
			streak+=1
			tie=maxi(tie,streak)
		else:
			miss(b[0])
			streak=0
		return
func paint():
	for b in balloons:
		var p=b[0]
		line(p,p+Vector2.DOWN*42,FAINT,1)
		disk(p,25,TILE)
		ring(p,25,ui.COLORS[b[1]])
		ui.symbol(p,b[1],13)
	box(0,84,360,78,INK)
	box(14,98,332,55,TILE)
	label("목표",59,125)
	ui.symbol(Vector2(112,125),phase(),16)
	if phase()<3 and fmod(time,10.)>=9:
		txt("다음",232,125,16,FAINT)
		ui.symbol(Vector2(291,125),phase()+1,14)
	else:txt("10초마다 변경",250,125,14,FAINT)
