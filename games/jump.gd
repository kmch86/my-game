extends "extra.gd"
var x=180.
var target=180.
var height=0.
var peak=0.
var velocity=535.
var pads=[[180.,0.,0.,0]]
var last_x=180.
var count=0
var contact=0.
func setup():
	hint="좌우로 끌어 발판 위에 착지하세요"
	generate()
func generate():
	while pads.back()[1]<peak+480:
		count+=1
		last_x=clampf(last_x+rng.randf_range(-119,119),51,309)
		pads.append([last_x,count*89.,0.,count])
		if rng.randf()<minf(.85,.12+.16*(count/20)):
			pads.append([85. if last_x>180 else 275.,count*89.+38,38.,count])
func px(a):return a[0]+sin(time*2+a[3])*a[2]
func down(p):target=clampf(p.x,20,340)
func drag(p,_d):down(p)
func key(k):
	if k in [KEY_LEFT,KEY_RIGHT]:target=clampf(target+(55 if k==KEY_RIGHT else -55),20,340)
func result():return [int(peak),tie]
func pose():
	var v=ui.lobby.view
	var now=pose_time()
	action.vertical(now,velocity,clampf((target-x)/46.,-1.,1.),now-contact)
	v.pose_ready(now,height*.003)
func step(dt):
	x=move_toward(x,target,355*dt)
	var old=height
	velocity-=1060*dt
	height+=velocity*dt
	if velocity<0:
		for a in pads:
			if old>=a[1] and height<=a[1] and absf(x-px(a))<=42:
				height=a[1]
				contact=time
				velocity=535.
				tie+=1
				sound(590)
				break
	peak=maxf(height,peak)
	while pads and pads[0][1]<peak-330:pads.pop_front()
	generate()
	score=int(peak/10)
	course="최고 %d px   ·   착지 %d회"%[int(peak),tie]
	status="%d px"%int(height)
	if height<peak-311:
		note="%d점"%score
		finish("발판을 놓쳤어요")
func paint():
	for a in pads:
		var y=277+peak-a[1]
		if y>=90 and y<570:
			var left=px(a)-36
			Alley.rect(ui,Alley.SPRING,left,y,72,24)
			box(left,y,72,5,SUN if a[2] else MINT)
	actor(Vector2(x,277+peak-height),85)
	for i in 7:
		var y=100+i*78+fmod(peak,78)
		box(5,y,8,1,FAINT)
