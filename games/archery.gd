extends "extra.gd"
const CENTER=Vector2(180,310)
var shots=0
var wind=0
var radius=137.
var target=CENTER
var aiming=false
var release=0.
var hit=null
var lock=0.
func setup():
	hint="눌러 조준하고 놓으세요   ·   5초 후 자동 발사"
	prepare()
func prepare():
	radius=137.-shots/3*16
	wind=rng.randi_range(-2-shots/3,2+shots/3)*8
	target=CENTER
func down(p):
	if time<lock:return
	aiming=true
	gestures.prepare(&"Bow_Draw",&"Bow_Aim")
	release=time+5
	target=p
func drag(p,_d):
	if aiming:target=p
func cancel():
	aiming=false
	drop_aim()
func scope():return target+Vector2(sin(time*4),cos(time*3.1))*(3+shots/3*1.7)
func value(dist):return clampi(11-maxi(1,ceili(dist*10./radius-0.000001)),0,10)
func fire():
	gestures.strike(&"Bow_Release","release")
	aiming=false
	hit=scope()+Vector2(wind,0)
	var pts=value(hit.distance_to(CENTER))
	if pts==10:tie+=1
	good(hit,pts)
	flash("%d점"%pts,pts>0)
	shots+=1
	lock=time+.85
	if shots==9:
		note="9발 합계   ·   90점 만점"
		finish("사격 완료")
func up(p):
	if aiming:
		target=p
		fire()
func step(_dt):
	if aiming and time>=release:fire()
	if hit!=null and time>=lock:
		hit=null
		prepare()
	status="%d / 9발   ·   만점 %d회"%[mini(9,shots+int(hit==null)),tie]
	course="거리 %dm   ·   바람 %s %dpx"%[10+int((shots-int(hit!=null))/3)*10,"오른쪽" if wind>0 else "왼쪽" if wind<0 else "없음",abs(wind)]
func paint():
	for j in range(10,0,-1):
		var r=radius*j/10
		disk(CENTER,r,[SUN,CORAL,BLUE,TILE,PAPER][(j-1)/2])
		ring(CENTER,r,INK,1)
	label("바람  %s %d px"%["←" if wind<0 else "→" if wind>0 else "·",abs(wind)],180,129,18,ACCENT)
	if aiming:
		var p=scope()
		ring(p,19,MINT,3)
		for d in [Vector2.RIGHT,Vector2.DOWN]:line(p-d*24,p+d*24,INK,2)
		disk(p,3,MINT)
		bar(40,507,280,6,(release-time)/5)
	if hit!=null:
		var tilt=-.72 if hit.x<180 else -2.42
		Props.at(ui,Props.ARROW,hit+Vector2.from_angle(tilt)*35,Vector2(70,12),tilt)
		disk(hit,6,PAPER)
		disk(hit,4,INK)
		notice(507)
