extends "game.gd"
const HALF=38.0
const CENTER=Vector2(180,330)
var cpu=0
var pos=CENTER
var velocity=Vector2.UP*220
var player=180.0
var opponent=180.0
var target=180.0
var think=0.0
var delay=0.0
var toward=-1
var dragging=false
var rally=0
var peak=0
var tier=0
const TACTICS=["기본 수비","좌우 추적","빠른 복귀","예측 수비","코너 공략"]
func setup():
	hint="화면 아래를 좌우로 끌어 받아치세요"
	set_tier()
func set_tier():
	tier=mini(4,int((score+cpu)/2))
	course="상대 %d단계   ·   %s"%[tier+1,TACTICS[tier]]
	if tier>=2:hint="라켓 가장자리로 각도를 크게 바꿔 보세요"
func defend():
	if delay>0 or velocity.y>=0:return 180.0
	var lead=[0.0,.025,.045,.07,.09][tier]
	var x=pos.x+velocity.x*minf(lead,maxf(0,(pos.y-139)/-velocity.y))
	if x<7:x=14-x
	if x>353:x=706-x
	# Offset the return to break straight rallies and aim away from the player.
	var side=1 if player<180 else -1
	if tier<3:side=1 if (rally+score+cpu)%3==0 else -1
	return clampf(x-side*[5,8,10,13,17][tier],HALF,360-HALF)
func result():return [cpu,clock_ms()]
func detail():return "%d 대 %d   ·   최장 랠리 %d회"%[score,cpu,peak]
func down(p):
	dragging=p.y>=330
	if dragging:drag(p,Vector2.ZERO)
func drag(p,_d):
	if dragging:player=clampf(p.x,HALF,360-HALF)
func up(_p):dragging=false
func cancel():dragging=false
func point(won):
	if won:score+=1
	else:cpu+=1
	delay=1
	set_tier()
	toward=-1 if won else 1
	if won:face.react(face.SMIRK if score-cpu>=3 else face.HAPPY,.7,3)
	elif cpu==4 and score==0:face.react(face.FURIOUS,.62,3)
	else:face.react(face.ANGRY if cpu-score>=2 else face.IRRITATED,.6,3)
	if cpu==4:face.rest=face.TENSE
	sound(960 if won else 155)
	if score==5 or cpu==5:finish("승리!" if score==5 else "경기 종료",score==5)

func bounce(x,paddle,d):
	var angle=clampf((x-paddle)/HALF,-1,1)*PI/3
	var speed=minf(480,velocity.length()*1.05)
	velocity=Vector2(sin(angle),d*cos(angle))*speed
	rally+=1
	if rally==4:face.react(face.TENSE,.75)
	elif rally==10:face.react(face.UNEASY,.65,2)
	peak=maxi(peak,rally)
	sound(560 if d<0 else 400)
	pop(pos,ui.GREEN if d<0 else ui.RED,4)

func step(dt):
	status="5점 선승   ·   %.1f초"%time
	if Input.is_key_pressed(KEY_LEFT):player=maxf(HALF,player-360*dt)
	if Input.is_key_pressed(KEY_RIGHT):player=minf(360-HALF,player+360*dt)
	think-=dt
	if think<=0:
		think+=[.27,.245,.22,.195,.17][tier]
		target=defend()
	opponent=move_toward(opponent,target,dt*[124,139,154,170,187][tier])
	if delay>0:
		delay-=dt
		if delay<=0:
			rally=0
			var angle=deg_to_rad(6+tier*3)*(1 if (score+cpu)%2 else -1)
			velocity=Vector2(sin(angle),toward*cos(angle))*220
			pos=CENTER
		return
	var old=pos
	pos+=velocity*dt
	if pos.x<7 or pos.x>353:
		pos.x=14-pos.x if pos.x<7 else 706-pos.x
		velocity.x*=-1
	var lower=velocity.y>0
	var plane=521 if lower else 139
	var pad=player if lower else opponent
	if (lower and old.y<plane and pos.y>=plane) or (not lower and old.y>plane and pos.y<=plane):
		var t=(plane-old.y)/(pos.y-old.y)
		var x=lerpf(old.x,pos.x,t)
		if absf(x-pad)<=HALF+6:
			pos=Vector2(x,plane)
			bounce(x,pad,-1 if lower else 1)
			pos+=velocity*dt*(1-t)
	if pos.y<77:point(true)
	elif pos.y>583:point(false)

func paint():
	for i in 18:box(i*20,329,11,2,ui.SOFT)
	box(player-HALF,528,HALF*2,10,ui.GREEN)
	box(opponent-HALF,122,HALF*2,10,ui.RED)
	if delay<=0:disk(pos,7,Color.WHITE)
	else:txt("%d   :   %d"%[score,cpu],180,288,33,Color.WHITE)
	txt("나",player,557,12,ui.GREEN)
	txt("CPU",opponent,103,12,ui.RED)
