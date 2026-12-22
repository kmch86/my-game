extends "extra.gd"
const TABLE=Rect2(41,133,278,369)
const HOME=[Vector2(180,407),Vector2(180,245),Vector2(142,203),Vector2(228,188)]
const POCKETS=[Vector2(43,135),Vector2(317,135),Vector2(43,317),Vector2(317,317),Vector2(43,500),Vector2(317,500)]
var pos=HOME.duplicate()
var vel=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var taken=[false,false,false,false]
var aim=false
var pull=Vector2.ZERO
var moving=false
var target=1
var prior=1
var pocketed=[]
func setup():
	hint="흰 공에서 뒤로 당겼다가 놓으세요"
func down(p):
	if moving or p.distance_to(pos[0])>49:return
	aim=true
	gestures.prepare(&"Pool_Aim",&"Pool_Stroke","impact")
	drag(p,Vector2.ZERO)
func drag(p,_d):
	if aim:pull=(pos[0]-p).limit_length(112)
func cancel():
	aim=false
	drop_aim()
func up(p):
	if not aim:return
	drag(p,Vector2.ZERO)
	aim=false
	if pull.length()<4:
		drop_aim()
		return
	gestures.strike(&"Pool_Stroke","impact")
	prior=target
	pocketed.clear()
	tie+=1
	moving=true
	vel[0]=pull*6.
	sound(352)
func free_at(p):
	if not TABLE.grow(-11).has_point(p):return false
	for i in 4:
		if not taken[i] and p.distance_squared_to(pos[i])<441:return false
	return true
func restore(i):
	var base=HOME[i]
	var best=base
	var best_dist=INF
	if not free_at(base):
		# Find the nearest open pixel, checking concentric square shells.
		for r in range(1,110):
			if r*r>best_dist:break
			for j in range(-r,r+1):
				for offset in [Vector2(j,r),Vector2(j,-r),Vector2(r,j),Vector2(-r,j)]:
					if offset.length_squared()<best_dist and free_at(base+offset):
						best=base+offset
						best_dist=offset.length_squared()
	pos[i]=best
	taken[i]=false
	vel[i]=Vector2.ZERO
func settle():
	moving=false
	if taken[0]:
		score-=20
		target=prior
		for j in pocketed:restore(j)
		flash("흰 공 반칙  −20",false)
	else:
		for j in pocketed:
			if j==target:
				score+=100
				target+=1
				flash("성공 +100")
			else:restore(j)
	if target==4:
		score+=(10-tie)*10
		finish("세 공을 모두 넣었어요")
	elif tie==10:finish("열 타 종료")
func collide(i,j):
	var gap=pos[j]-pos[i]
	if gap.length_squared()>=400:return
	var d=gap.normalized() if gap!=Vector2.ZERO else Vector2.RIGHT
	var fix=d*(20.-gap.length())*.5
	pos[i]-=fix
	pos[j]+=fix
	var speed=(vel[i]-vel[j]).dot(d)
	if speed>0:
		vel[i]-=d*.96*speed
		vel[j]+=d*.96*speed
		if speed>46:sound(585)
func step(dt):
	status="%d / 10타"%tie
	course="목표 %d번   ·   남은 기회 %d회"%[target,10-tie]
	if not moving:return
	var bounds=TABLE.grow(-10)
	for i in 4:
		if taken[i]:continue
		pos[i]+=vel[i]*dt
		vel[i]=vel[i].move_toward(Vector2.ZERO,204*dt)
		for h in POCKETS:
			if pos[i].distance_squared_to(h)<=17*17:
				taken[i]=true
				pocketed.append(i)
				vel[i]=Vector2.ZERO
				sound(670)
				break
		if taken[i]:continue
		for axis in 2:
			if pos[i][axis]<bounds.position[axis] or pos[i][axis]>bounds.end[axis]:
				pos[i][axis]=clampf(pos[i][axis],bounds.position[axis],bounds.end[axis])
				vel[i][axis]*=-.88
	for i in 4:
		if taken[i]:continue
		for j in range(i+1,4):
			if not taken[j]:collide(i,j)
	for v in vel:
		if v.length_squared()>.01:return
	settle()
func paint():
	label("목표   %d번"%target,180,104,15,SUN)
	ui.draw_rect(TABLE.grow(10),Color("81583f"))
	ui.draw_rect(TABLE,Color("196354"))
	for h in POCKETS:disk(h,14,INK)
	if aim:
		var d=pull.normalized()
		var end=pos[0]
		for i in 110:
			if not free_at(end+d):break
			end+=d
		dashed(pos[0],end,PAPER)
		if pull.length()>14:
			var length=pull.length()-14
			Props.at(ui,Props.CUE,pos[0]-d*(14+length*.5),Vector2(length,5),(-d).angle())
		bar(40,541,280,6,pull.length()/112)
	for i in 4:
		if taken[i]:continue
		Props.at(ui,Props.BALLS[i],pos[i],Vector2(20,20))
		if i:label(str(i),pos[i].x,pos[i].y,12,INK)
		if i==target:ring(pos[i],14,MINT)
	if not aim:notice(541)
