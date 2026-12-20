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
		targets[i]=[time+duration,rng.randf()<.24]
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
		for side in [-1,1]:disk(p+Vector2(side*21,-18),10,CORAL if friend else SUN)
		disk(p,30,Color("ffc6a0") if friend else Color("b5805f"))
		for side in [-1,1]:
			disk(p+Vector2(side*11,-4),3,INK)
			if friend:disk(p+Vector2(side*9,-25),9,CORAL)
			else:
				for h in [0,6]:line(p+Vector2(side*8,8),p+Vector2(side*29,h+6),PAPER,2)
		disk(p+Vector2(0,6),5,INK)
		if friend:disk(p+Vector2(0,-25),5,SUN)
		ui.draw_arc(p,38,-PI*.5,-PI*.5+TAU*minf(1,targets[i][0]-time),32,MINT,2)
	txt("수염을 찾아요",180,527,16,ACCENT)
