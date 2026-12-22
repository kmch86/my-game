extends "extra.gd"
var combo=0
var beat=.8
var side=0
var judged=false
var perfects=0
var strikes=0
var impact=-1.
func setup():
	hint="움직이는 링이 표적과 겹칠 때 해당 쪽 터치"
	side=rng.randi_range(0,1)
func target():return Vector2(91+178*side,410)
func down(p):
	if judged or time<beat-.32:return
	judged=true
	var left=p.x<180
	gestures.strike(&"Punch_L" if left else &"Punch_R","impact_L" if left else "impact_R")
	var error=absf(beat-time)
	if int(p.x>=180)!=side or error>.140001:
		fail()
		return
	var perfect=error<=.060001
	perfects+=int(perfect)
	strikes+=1
	combo+=1
	tie=maxi(tie,combo)
	var amt=(20 if perfect else 10)+(50 if combo%10==0 else 0)
	good(target(),amt)
	impact=time
	flash(("완벽" if perfect else "성공")+"  +%d"%amt)
func fail():
	combo=0
	flash("빗나감",false)
func step(_dt):
	if not judged and time>=beat-.25 and time<beat+.14:
		var k=&"Punch_L" if side==0 else &"Punch_R"
		if gestures.key!=k or gestures.stop<0.:gestures.play(k,1.,0.,gestures.marker(k,"impact_L" if side==0 else "impact_R")-1.)
	if time>=30:
		note="완벽 %d회   ·   성공 %d회"%[perfects,strikes-perfects]
		finish("라운드 종료")
		return
	if time>beat+.14:
		if not judged:
			drop_aim()
			fail()
		beat+=.8-.1*int(time/10)
		side=rng.randi_range(0,1)
		judged=false
	status="연속 %d회   ·   %.1f초"%[combo,30-time]
	course="완벽 ±60ms   ·   성공 ±140ms"
func paint():
	bar(16,98,328,4,1-time/30)
	var x=180+24*exp(-10*(time-impact))*sin(29*(time-impact))
	line(Vector2(180,106),Vector2(x,148),FAINT,5)
	Props.at(ui,Props.BAG,Vector2(x,220.5),Vector2(82,145))
	label(str(combo),x+1,221,32,INK)
	label(str(combo),x,219,32)
	for j in 2:
		var p=Vector2(91+178*j,410)
		var active=side==j and not judged and beat<=30.
		var c=MINT if active else LIT
		ring(p,39,c,4)
		txt("왼쪽" if j==0 else "오른쪽",p.x,p.y,16,c)
		if active:
			ring(p,clampf(39+(beat-time)*96,22,81),SUN,3)
			arrow(p+Vector2.UP*102,p+Vector2.UP*85,SUN)
	notice(526)
