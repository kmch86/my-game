extends "extra.gd"
var pattern=[]
var cursor=0
var start=0.
var deadline=0.
var recent=-1
var light=0.
var elapsed=0.
var last=-1
func setup():
	board(3,306,167)
	hint="불빛이 모두 꺼진 다음 순서대로 터치"
	for k in 2:pattern.append(rng.randi_range(0,8))
	grow()
func grow():
	pattern.append(rng.randi_range(0,8))
	start=time+.54+pattern.size()*.64
	deadline=start+3
	cursor=0
	last=-1
func points():return "길이 %d"%score
func down(p):
	var i=cell(p)
	if time<start or i<0:return
	if pattern[cursor]!=i:
		finish("순서가 달랐어요")
		return
	recent=i
	light=time+.17
	sound(370+i*50)
	cursor+=1
	deadline=time+3
	if cursor==pattern.size():
		elapsed+=time-start
		tie=roundi(elapsed*1000)
		score=cursor
		face.react(face.HAPPY,.65)
		grow()
func signal_cell():
	var t=time-start+pattern.size()*.64
	if t<0 or time>=start or fmod(t,.64)>=.44:return -1
	return pattern[mini(pattern.size()-1,int(t/.64))]
func step(_dt):
	if time>deadline:
		finish("입력 시간 종료")
		return
	var flash_id=signal_cell()
	if flash_id!=last and flash_id>=0:sound(370+50*flash_id)
	last=flash_id
	status="완성 %d단계"%maxi(0,score-2)
	course="이번 순서   %d / %d"%( [cursor,pattern.size()] )
func paint():
	var lit=signal_cell() if time<start else recent if time<light else -1
	label("순서를 기억하세요" if time<start else "이제 따라 하세요",180,126,18,SUN if time<start else MINT)
	for i in 9:
		tile(i,MINT if lit==i else TILE,4)
		disk(at(i),11,INK if lit==i else LIT)
	if time>=start:bar(27,510,306,6,(deadline-time)/3)
	else:txt("재생 중",180,514,15,FAINT)
