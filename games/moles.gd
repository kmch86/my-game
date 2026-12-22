extends "extra.gd"
var targets={}
var next=.25
var hits=0
func setup():
	board(3,318,172)
	hint="수염은 +10  ·  리본과 빈칸은 −5"
func step(_dt):
	var phase=mini(2,int(time/10))
	var duration=[.9,.7,.5][phase]
	for i in targets.keys():
		if time>=targets[i][0]:targets.erase(i)
	if time>=next and targets.size()<2:
		var i=rng.randi_range(0,8)
		while targets.has(i):i=(i+1)%9
		targets[i]=[time+duration,rng.randf()<.24,time]
		next=time+duration*.63
	course="%d단계   ·   노출 %.1f초"%[phase+1,duration]
	status="잡은 수 %d   ·   실수 %d"%[hits,tie]
	if time>=30:
		note="두더지 %d마리"%hits
		finish("시간 종료")
func down(p):
	var i=cell(p)
	if i<0:return
	var ok=targets.has(i) and not targets[i][1]
	targets.erase(i)
	if ok:
		hits+=1
		good(at(i))
		if ui.account.appearance().slots[6]>=0:pop(at(i),SUN,7)
	else:
		tie+=1
		miss(p)
func paint():
	label("%.1f초"%maxf(0,30-time),180,125,23)
	bar(22,148,316,5,1-time/30)
	for i in 9:
		var p=at(i)
		tile(i,TILE,4)
		disk(p,38,INK)
		if not targets.has(i):continue
		var friend=targets[i][1]
		var remaining=targets[i][0]-time
		var rise=smoothstep(0.,.075,minf(time-targets[i][2],remaining))
		var center=p+Vector2.DOWN*5*(1.-rise)
		Props.at(ui,Alley.MOLE,center,Vector2(65,53)*lerpf(.86,1.,rise))
		for side in [-1,1]:
			if friend:
				disk(center+Vector2(side*10,-22),10,INK)
				disk(center+Vector2(side*10,-22),8,CORAL)
			else:
				for h in [-1,1]:
					var start=center+Vector2(side*10,8+h*2)
					var tip=center+Vector2(side*32,9+h*6)
					line(start,tip,INK,5)
					line(start,tip,PAPER,3)
		if friend:disk(center+Vector2(0,-22),5,SUN)
		ui.draw_arc(p,38,-PI*.5,-PI*.5+TAU*minf(1,targets[i][0]-time),32,MINT,2)
	txt("수염을 찾아요",180,527,16,ACCENT)
