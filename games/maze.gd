extends "extra.gd"
var paths=[]
var keys=[]
var pos=0
var target=0
var previous=0
var progress=1.
var door=0
var touch
func setup():
	board(9+level*4,326,157)
	door=grid_n*grid_n-1
	for i in door+1:paths.append([])
	# Reserve the exit as a leaf. All other cells form a connected spanning tree.
	var stack=[0]
	var visited={0:true}
	while stack:
		var i=stack.back()
		var options=[]
		for j in [i-1,i+1,i-grid_n,i+grid_n]:
			if j>=0 and j<door and abs(i%grid_n-j%grid_n)<=1 and not visited.has(j):options.append(j)
		if not options:
			stack.pop_back()
			continue
		var q=options[rng.randi_range(0,options.size()-1)]
		paths[i].append(q)
		paths[q].append(i)
		stack.append(q)
		visited[q]=true
	paths[door-1].append(door)
	paths[door].append(door-1)
	for i in range(door-2,0,-1):
		if paths[i].size()==1:keys.append(i)
		if keys.size()==level+1:break
	while keys.size()<level+1:
		var q=rng.randi_range(1,door-1)
		if q not in keys:keys.append(q)
	hint="밀기 또는 방향키   ·   갈림길에서 멈춰요"
func points():return "%.1f초"%time
func result():return [clock_ms(),tie]
func go(d):
	if target!=pos:return
	var step_id=int(d.x+d.y*grid_n)
	if pos+step_id not in paths[pos]:return
	target=pos+step_id
	progress=0.
func key(k):
	var idx=[KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN].find(k)
	if idx>=0:go([Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN][idx])
func down(p):touch=p
func drag(p,_d):
	if touch!=null and touch.distance_to(p)>13:
		go(dir(p-touch))
		touch=null
func up(p):
	drag(p,Vector2.ZERO)
	touch=null
func cancel():touch=null
func step(dt):
	if time>=90:
		finish("시간 종료",false)
		return
	if target!=pos:
		progress=minf(1,progress+dt*11)
		if progress>=1:
			previous=pos
			pos=target
			tie+=1
			if pos in keys:
				keys.erase(pos)
				good(at(pos),0)
			if pos==door and keys.is_empty():
				finish("탈출 성공!")
				return
			if paths[pos].size()==2 and pos+(pos-previous) in paths[pos]:
				go(Vector2(sign(pos-previous),0) if abs(pos-previous)==1 else Vector2(0,sign(pos-previous)))
	status="이동 %d칸"%tie
	course="열쇠 %d개 남음"%keys.size() if keys else "출구가 열렸어요"
func paint():
	countdown(90,time)
	label("열쇠 %d개 남음"%keys.size() if keys else "출구로 가세요",180,123,17,SUN)
	for i in paths.size():
		tile(i,LIT,2)
		for j in paths[i]:
			if j>i:line(at(i),at(j),LIT,size-4)
	for i in keys:star(at(i),size*.41)
	tile(door,CORAL if keys else MINT,3)
	mark(door,"문",13,INK)
	var p=at(pos).lerp(at(target),progress)
	disk(p,size*.33,PAPER)
	disk(p,size*.21,BLUE)
	for j in paths[pos]:arrow(p,p+p.direction_to(at(j))*size*.58,MINT,2)
	txt("남은 시간 %.1f초"%(90-time),180,531,15,FAINT)
