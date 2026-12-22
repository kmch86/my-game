extends "extra.gd"
const C=Vector2(180,320)
var shots=0
var target=0
var angle=0.
var fixed=false
var distance=0.
var start=0.
var lock=0.
var hit=null
func setup():
	hint="첫 터치로 방향   ·   두 번째로 거리"
	target=rng.randi_range(0,7)
func sector():return int(fposmod(angle,TAU)/(PI/4))%8
func down(_p):
	if time<lock:return
	if not fixed:
		fixed=true
		gestures.prepare(&"Dart_Throw",&"","release")
		start=time
		distance=0
		sound(435)
		return
	gestures.strike(&"Dart_Throw","release",1.15)
	hit=C+Vector2.RIGHT.rotated(angle)*distance
	var pts=0
	if distance<=27:pts=12
	elif distance<=137:
		pts=sector()+1
		if sector()==target:
			pts*=2
			tie+=1
	if pts:good(hit,pts)
	flash("+%d점"%pts,pts>0)
	shots+=1
	if shots>=12:
		finish("열두 발 완료")
		return
	lock=time+.62
	fixed=false
func step(dt):
	if time>=lock:
		if hit!=null:
			target=rng.randi_range(0,7)
			hit=null
		if fixed:distance=162-absf(fmod((time-start)*222,324)-162)
		else:angle=fposmod(angle+dt*(2.2+shots/4*.7),TAU)
	status="%d / 12발"%mini(12,shots+1)
	course="노란 칸 2배   ·   중앙 12점"
func paint():
	label("거리를 정하세요" if fixed else "방향을 정하세요",180,126,18,ACCENT)
	for i in 8:
		var pts=PackedVector2Array([C])
		for j in 13:pts.append(C+Vector2.from_angle((i+j/12.)*PI/4)*137)
		ui.draw_colored_polygon(pts,SUN if i==target else LIT if i%2 else TILE)
		var p=C+Vector2.from_angle((i+.5)*PI/4)*99
		label(str(i+1),p.x,p.y,20,INK if target==i else PAPER)
	ring(C,137,FAINT)
	disk(C,27,CORAL)
	label("12",C.x,C.y,17,INK)
	var d=Vector2.from_angle(angle)
	if hit!=null:
		var tilt=-.73 if hit.x<180 else -2.41
		Props.at(ui,Props.DART,hit+Vector2.from_angle(tilt)*32,Vector2(64,16),tilt)
		disk(hit,4,MINT)
		notice(511)
	else:
		arrow(C+d*29,C+d*153,MINT)
		if fixed:
			disk(C+d*distance,9,INK)
			disk(C+d*distance,6,MINT)
	txt("보너스 %d회"%tie,180,546,14,FAINT)
