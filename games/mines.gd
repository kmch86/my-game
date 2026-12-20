extends "extra.gd"
const BOMBS=preload("res://games/boards.gd").MINES
var numbers=[]
var near=[]
var flags={}
var opened={}
var held=-1
var toggle=0.
func setup():
	board(9,333,151)
	hint="짧게 눌러 열기   ·   길게 눌러 깃발"
	for i in 81:
		var group=[]
		var n=0
		for j in range(maxi(0,i/9-1),mini(9,i/9+2)):
			for k in range(maxi(0,i%9-1),mini(9,i%9+2)):
				var q=j*9+k
				if q!=i:group.append(q)
				if q in BOMBS:n+=1
		near.append(group)
		numbers.append(n)
	reveal(40)
func reveal(i):
	var pending=[i]
	while pending:
		var j=pending.pop_back()
		if opened.has(j) or flags.has(j):continue
		opened[j]=true
		if numbers[j]==0:pending.append_array(near[j])
func points():return "%.1f초"%time
func result():return [clock_ms(),tie]
func down(p):
	held=cell(p)
	if opened.has(held):held=-1
	toggle=time+.42
func drag(p,_d):
	if cell(p)!=held:held=-1
func cancel():held=-1
func step(_dt):
	if time>=180:
		finish("시간 종료",false)
		return
	if held>=0 and time>=toggle:
		if flags.has(held):flags.erase(held)
		else:flags[held]=true
		held=-1
		tie+=1
		sound(720)
	course="안전한 칸  %d / 71   ·   지뢰 10개"%opened.size()
	status="깃발 %d개"%flags.size()
func up(p):
	var i=held
	held=-1
	if i<0 or i!=cell(p) or flags.has(i):return
	if i in BOMBS:
		note="안전한 칸 %d개 발견"%opened.size()
		finish("지뢰를 열었어요",false)
		return
	reveal(i)
	sound(490)
	face.react(face.CONTENT,.35)
	if opened.size()==71:finish("탐사 성공!")
func paint():
	countdown(180,time)
	label("지뢰 10개    깃발 %d개"%flags.size(),180,122,17)
	for i in 81:
		var open=opened.has(i)
		tile(i,TILE if open else Palette.CELL_EDGE if i!=held else SUN,1)
		if open and numbers[i]:mark(i,str(numbers[i]),17,[PAPER,BLUE,MINT,CORAL,SUN,PURPLE][mini(5,numbers[i])])
		if flags.has(i):
			var p=at(i)
			line(p+Vector2(-5,10),p+Vector2(-5,-11),PAPER,2)
			ui.draw_colored_polygon([p+Vector2(-4,-11),p+Vector2(11,-6),p+Vector2(-4,0)],CORAL)
	txt("남은 안전 칸  %d"%(71-opened.size()),180,527,16,ACCENT)
