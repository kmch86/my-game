extends "extra.gd"
const START=Vector2(180,433)
const GRAVITY=Vector2(0,935)
var hoop=Vector2(180,252)
var pos=START
var vel=Vector2.ZERO
var aiming=false
var flying=false
var fired=0
var streak=0
var made=false
var hits=0
var reset_at=0.
func setup():
	hint="공에서 아래로 당겼다가 놓으세요"
func down(p):
	if not flying and time>=reset_at and p.distance_to(pos)<58:
		aiming=true
		gestures.prepare(&"Hoop_Load",&"Hoop_Shoot","release")
		drag(p,Vector2.ZERO)
func drag(p,_d):
	if aiming:vel=(START-p).limit_length(124)*6.4
func up(p):
	if not aiming:return
	drag(p,Vector2.ZERO)
	aiming=false
	if vel.y>=-100:
		drop_aim()
		return
	gestures.strike(&"Hoop_Shoot","release")
	flying=true
	fired+=1
	made=false
	sound(443)
func cancel():
	aiming=false
	drop_aim()
func cross():
	if made:return
	made=true
	var bonus=10+mini(10,2*streak)
	streak+=1
	hits+=1
	tie=maxi(tie,streak)
	good(hoop,bonus)
	flash("성공  +%d"%bonus)
func step(dt):
	course="성공 %d회   ·   연속 %d회"%[hits,streak]
	status="%d / 10구"%mini(10,fired+int(not flying))
	if not flying:return
	var old=pos
	pos+=vel*dt+GRAVITY*.5*dt*dt
	vel+=GRAVITY*dt
	if old.y<hoop.y and pos.y>=hoop.y and absf(pos.x-hoop.x)<=31:cross()
	if pos.y>561 or pos.x<0 or pos.x>360:
		if not made:
			streak=0
			flash("아쉬워요",false)
		if fired>=10:
			note="10구 중 %d회 성공"%hits
			finish("자유투 종료")
			return
		flying=false
		reset_at=time+.35
		pos=START
		hoop=Vector2(180+(0 if fired<3 else (-1 if fired%2 else 1)*(64+6*fired)),189 if fired>=7 else 252)
func paint():
	for i in 10:box(24+32*i,105,25,4,ACCENT if i<fired else LIT)
	var p=hoop
	box(p.x-49,p.y-65,98,53,LIT)
	ui.draw_rect(Rect2(p.x-22,p.y-44,44,29),PAPER,false,2)
	for j in 7:line(p+Vector2((j-3)*10,0),p+Vector2((j-3)*6,39),FAINT,1)
	box(p.x-33,p.y-3,66,6,CORAL)
	if aiming:
		for j in 19:
			var t=j*.032
			disk(pos+vel*t+GRAVITY*t*t*.5,2,MINT)
		arrow(pos,pos-vel/6.4,SUN)
	if not flying:bar(51,548,258,6,vel.length()/794. if aiming else 0)
	disk(pos,15,Color("ff984f"))
	ring(pos,15,INK)
	line(pos+Vector2.UP*14,pos+Vector2.DOWN*14,INK)
	line(pos+Vector2.LEFT*14,pos+Vector2.RIGHT*14,INK)
	notice(354)
