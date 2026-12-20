extends "extra.gd"
var paddle=180.
var ball=Vector2(180,469)
var vel=Vector2.ZERO
var stage=1
var bricks=[]
var ready=0.
func setup():
	lives=3
	hint="하단을 끌어 공을 받아치세요"
	fill()
func fill():
	bricks.clear()
	for i in 24:bricks.append(2 if (stage==2 and i<6) or (stage==3 and i%2==0) else 1)
	serve()
func serve():
	ready=time+.85
	vel=Vector2.ZERO
	ball=Vector2(paddle,508)
func down(p):paddle=clampf(p.x,55,305)
func drag(p,_d):down(p)
func key(k):
	if k in [KEY_LEFT,KEY_RIGHT]:down(Vector2(paddle+(26 if k==KEY_RIGHT else -26),0))
func rect(i):return Rect2(18+54*(i%6),140+31*(i/6),50,26)
func result():return [score,clock_ms()]
func pose():
	var v=ui.lobby.view
	action.lateral(pose_time(),paddle,53.)
	v.motion.aim("Head",-.24,0.,clampf((ball.x-paddle)*.006,-.75,.75))
	v.pose_ready(time)
func step(dt):
	course="%d / 3 구역   ·   줄무늬 벽돌은 두 번"%stage
	status="남은 벽돌 %d개"%(24-bricks.count(0))
	if time<ready:
		ball.x=paddle
		return
	var speed=298.+stage*28
	if vel==Vector2.ZERO:vel=Vector2(.32,-1).normalized()*speed
	var old=ball
	ball+=vel*dt
	if ball.x<21 or ball.x>339:
		vel.x=-vel.x
		ball.x=clampf(ball.x,21,339)
	if ball.y<118:
		vel.y=absf(vel.y)
		ball.y=118
	if old.y<=513 and ball.y>=513 and absf(ball.x-paddle)<=49:
		ball.y=513
		vel=Vector2.UP.rotated(clampf((ball.x-paddle)/42.,-1,1)*PI/3.)*speed
		sound(520)
	if ball.y>564:
		lives-=1
		if lives==0:finish("공을 모두 놓쳤어요")
		else:serve()
		return
	if ball.y>270:return
	for i in 24:
		if not bricks[i]:continue
		var r=rect(i)
		var nearest=ball.clamp(r.position,r.end)
		var delta=ball-nearest
		if delta.length_squared()>49 or delta.dot(vel)>=0:continue
		var normal=delta.normalized()
		ball=nearest+normal*7.1
		vel=vel.bounce(normal)
		bricks[i]-=1
		if not bricks[i]:good(nearest)
		else:sound(480)
		if bricks.count(0)==24:
			score+=100
			if stage==3:finish("세 구역 완주!")
			else:
				stage+=1
				fill()
		break
func paint():
	ui.draw_rect(Rect2(13,110,334,452),LIT,false,2)
	for i in 24:
		if not bricks[i]:continue
		var r=rect(i)
		ui.draw_rect(r,ui.COLORS[(i/6+stage)%5])
		if bricks[i]==2:
			for j in 3:line(r.position+Vector2(5+12*j,21),r.position+Vector2(15+12*j,5),INK,3)
	if time<ready:label("준비",180,380,19)
	disk(ball,7,PAPER)
	box(paddle-42,520,84,10,MINT)
	actor(Vector2(paddle,576),53)
