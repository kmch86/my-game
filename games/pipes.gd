extends "extra.gd"
# Direction bits clockwise from north. Only pipes reached by the inlet matter.
const DIRS=[Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]
var pipes=[]
var wet={}
var leaks=[]
var solved=[]
var end=0
func setup():
	board(5+level,325,158)
	end=grid_n*grid_n-1
	pipes.resize(end+1)
	pipes.fill(0)
	if not level:connect_path([0,1,6,5,10,11,12,7,8,9,14,13,18,23,24])
	else:
		connect_path([0,1,7,8,9,15,16,22,28,29,35])
		connect_path([7,13,19,20,21,22])
	for i in end+1:
		if not pipes[i]:pipes[i]=[3,5,6,9][rng.randi_range(0,3)]
	solved=pipes.duplicate()
	for i in range(1,end):
		for j in rng.randi_range(0,3):rotate(i)
	if flow():
		rotate(1)
		flow()
	hint="관을 눌러 회전   ·   빨간 끝은 누수"
func connect_path(seq):
	for i in range(1,seq.size()):
		var a=seq[i-1]
		var b=seq[i]
		var d=[-grid_n,1,grid_n,-1].find(b-a)
		pipes[a]|=1<<d
		pipes[b]|=1<<((d+2)%4)
func rotate(i):pipes[i]=((pipes[i]<<1)&15)|(pipes[i]>>3)
func flow():
	wet={0:true}
	leaks=[]
	var todo=[0]
	while todo:
		var i=todo.pop_back()
		for d in 4:
			if not pipes[i]&(1<<d):continue
			var j=i+[-grid_n,1,grid_n,-1][d]
			if j<0 or j>end or abs(j%grid_n-i%grid_n)>1 or not pipes[j]&(1<<((d+2)%4)):
				leaks.append(at(i)+DIRS[d]*(size/2-4))
			elif not wet.has(j):
				wet[j]=true
				todo.append(j)
	return wet.has(end) and not leaks
func points():return "%d 회"%score
func result():return [score,clock_ms()]
func down(p):
	var i=cell(p)
	if i<=0 or i==end:return
	rotate(i)
	score+=1
	sound(450+20*wet.size())
	var reached=wet.size()
	if flow():finish("물길 완성!",time<=60)
	elif wet.size()>reached:face.react(face.CONTENT,.45)
func step(_dt):
	status="누수 %d곳"%leaks.size()
	course="연습 모드" if time>60 else "남은 시간 %.1f초"%(60-time)
func paint():
	label("입구에서 출구까지",180,121,17,ACCENT)
	for i in pipes.size():
		tile(i,TILE,1)
		var p=at(i)
		var c=MINT if wet.has(i) else FAINT
		for j in 4:
			if pipes[i]&(1<<j):line(p,p+DIRS[j]*size*.5,c,11)
		disk(p,6,c)
		if i in [0,end]:
			disk(p,20,BLUE if i==0 else SUN)
			mark(i,"입구" if i==0 else "출구",12,INK)
	for p in leaks:disk(p,5,CORAL)
	txt("물 흐름  %d칸    ·    누수  %d곳"%[wet.size(),leaks.size()],180,524,15,FAINT)
