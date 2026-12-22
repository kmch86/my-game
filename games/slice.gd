extends "game.gd"
var items=[]
var trail=[]
var drawing=false
var last=Vector2.ZERO
var group=0
var largest=0
var group_left=0.0
var spawn=.55
var total=0
var notice=0.0
var message=""
var batch=0
var stage=0
const NAMES=["한 줄 베기","가시 피하기","두 갈래","높낮이 변화","교차 궤적","연속 베기"]
func setup():
	lives=3
	hint="원은 긋고   ·   붉은 가시는 피하세요"
func result():return [score,largest]
func detail():return "과일 %d개   ·   한 획 최대 %d개"%[total,largest]
func down(p):
	drawing=true
	last=p
	group_left=.5
	trail.clear()
	trail.append([p,time])
func drag(p,_d):
	if not drawing or p==last:return
	var kept=0
	for i in items.size():
		var a=items[i]
		if Geometry2D.get_closest_point_to_segment(a.p,last,p).distance_squared_to(a.p)<=a.r*a.r:
			pop(a.p,a.c)
			if a.bad:
				lose(true)
				if lives<=0:
					close_gap(items,kept,i+1)
					return
			else:
				if group_left<=0:group_left=.5
				group+=1
				total+=1
				if group==1:face.react(face.CONTENT,.42)
				score+=10
				largest=maxi(largest,group)
				sound(580+group*85)
		else:
			if kept!=i:items[kept]=a
			kept+=1
	if kept!=items.size():items.resize(kept)
	trail.append([p,time])
	last=p
func settle():
	if group>=3:
		face.react(face.LAUGH if group>=5 else face.DELIGHT,.86,2)
		score+=5*group
		message="%d개 연속   +%d"%[group,group*5]
		notice=.7
	group=0
	group_left=0
func up(p):
	drag(p,Vector2.ZERO)
	cancel()
func cancel():
	drawing=false
	settle()
func lose(spike=false):
	lives-=1
	face.react(face.DISGUST if spike else face.DOWN,.75,3)
	if lives==1:face.rest=face.WORRIED
	sound(160)
	if lives==0:
		settle()
		finish("하트를 모두 잃었어요")
func launch():
	stage=0 if time<10 else mini(5,1+int(time/15))
	course="%d단계   ·   %s"%[stage+1,NAMES[stage]]
	var n=mini(5,1+batch%2+int(time/15))
	var spike=stage==1 or (stage>=2 and batch%4!=0)
	var count=n+int(spike)
	var bad=-1
	if spike:
		bad=(0 if batch%2 else count-1) if stage<=2 else rng.randi_range(1,count-2)
	var center_y=rng.randf_range(685,745)
	# Keep the hazard in a separate lane. Only safe fruit may cross paths.
	for i in count:
		var x=180.0 if count==1 else lerpf(36,324,float(i)/(count-1))
		var vx=0.0
		var speed=center_y
		if stage<2:
			if i!=bad:x=lerpf(x,180,.42)
		elif stage==2:
			vx=(180-x)*.18 if i!=bad else 0.0
		elif stage>=3:
			speed+=45 if i%2==0 else -45
			if stage>=4 and i!=bad:
				var left=0 if bad<0 or i<bad else bad+1
				var right=count-1 if bad<0 or i>bad else bad-1
				var partner=i+1 if (i-left)%2==0 else i-1
				if partner<=right:vx=(partner-i)*288.0/(count-1)/2.24
		items.append({"p":Vector2(x,604),"v":Vector2(vx,-speed),"r":21,"bad":i==bad,"c":ui.RED if i==bad else ui.COLORS[rng.randi_range(1,4)]})
	batch+=1
	spawn=[2.32,2.24,2.20,2.15,2.08,1.96][stage]
func step(dt):
	notice-=dt
	spawn-=dt
	# Never launch into a descending spike left over from the last group.
	if spawn<=0 and items.is_empty():launch()
	if group_left>0:
		group_left-=dt
		if group_left<=0:settle()
	var expired=0
	while expired<trail.size() and time-trail[expired][1]>.14:expired+=1
	if expired:close_gap(trail,0,expired)
	var kept=0
	for i in items.size():
		var a=items[i]
		a.v.y+=730*dt
		a.p+=a.v*dt
		if a.p.y>598 and a.v.y>0:
			if not a.bad:
				lose()
				if lives==0:
					close_gap(items,kept,i+1)
					return
		else:
			if kept!=i:items[kept]=a
			kept+=1
	if kept!=items.size():items.resize(kept)
	status="한 획 최대 %d개"%largest
func paint():
	Alley.market(ui,true)
	for a in items:
		if a.bad:
			var pts=PackedVector2Array()
			for i in 22:pts.append(a.p+Vector2.from_angle(i*TAU/22+time)*(28 if i%2 else 17))
			ui.draw_colored_polygon(pts,a.c)
			txt("!",a.p.x,a.p.y,21,ui.BG)
		else:
			# Reuse the existing colour roll so cosmetic variety never consumes gameplay RNG.
			var kind=[2,7,4,1][ui.COLORS.find(a.c)-1]
			Props.fruit(ui,kind,a.p,a.r,clampf(a.v.x*.002,-.42,.42))
	for i in range(1,trail.size()):line(trail[i-1][0],trail[i][0],Color.WHITE,3)
	if notice>0:
		box(83,100,194,38,ui.BG)
		txt(message,180,120,17,ui.GOLD)
