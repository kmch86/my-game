extends "extra.gd"
var times=[]
var gate=0.
var stamp=-1
var rest=0.
func setup():
	hint="별이 뜨면 한 번만 누르세요"
	course="개인 기록   ·   다섯 번의 중앙값"
	schedule()
func schedule():
	stamp=-1
	rest=time+(.65 if times else 0.)
	gate=rest+rng.randf_range(1.5,4.)
func points():return "%d / 5회"%times.size()
func answer(ms):
	if ms>=1000:tie+=1
	times.append(mini(1000,ms))
	flash("%d ms"%times.back(),ms<1000)
	if times.size()>=5:
		var sorted=times.duplicate()
		sorted.sort()
		score=sorted[2]
		note="최단 %d ms   ·   실패 %d회"%[sorted.front(),tie]
		finish("다섯 번 측정 완료")
	else:schedule()
func cancel():stamp=-1
func resume():
	if time>=rest:schedule()
func down(_p):
	if time<rest:return
	answer(1000 if stamp<0 else Time.get_ticks_msec()-stamp)
func step(_dt):
	status="실패 %d회"%tie
	if stamp>=0 and Time.get_ticks_msec()-stamp>=1000:answer(1000)
func paint():
	for i in 5:
		box(13+i*68,109,62,43,TILE)
		txt(str(times[i]) if i<times.size() else "·",44+68*i,130,15,SUN if i<times.size() and times[i]==1000 else MINT)
	if time<rest:
		notice(315)
	elif time>=gate:
		star(Vector2(180,321),92,SUN)
		label("지금!",180,465,22,SUN)
		if stamp<0:stamp=Time.get_ticks_msec()
	else:
		disk(Vector2(180,321),73,TILE)
		ring(Vector2(180,321),73,ACCENT,4)
		txt("기다리세요",180,465,18,FAINT)
