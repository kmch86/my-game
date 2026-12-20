extends "extra.gd"
var floors=0
var left=120.
var width=120.
var x=20.
var direction=1
var tower=[[120.,120.,0]]
var until_drop=0.
var cut=[]
func setup():
	hint="터치해서 내려놓기   ·   오차 3px 이내 완벽"
	course="겹친 만큼 다음 층이 남아요"
func result():return [floors,tie]
func step(dt):
	if time>=until_drop:
		x+=direction*dt*minf(600,123*pow(1.05,floors/5))
		if x<=14 or x+width>=346:
			x=clampf(x,14,346-width)
			direction*=-1
	for t in cut:
		t[3]+=dt*800
		t[2]+=t[3]*dt
	while cut and cut[0][2]>590:cut.pop_front()
	status="%d층   ·   완벽 %d회"%[floors,tie]
func down(_p):
	if time<until_drop:return
	var overlap=width-absf(x-left)
	if overlap<=0:
		note="합계 %d점"%score
		finish("탑이 엇갈렸어요")
		return
	if absf(x-left)<=3:
		tie+=1
		score+=5
		flash("완벽 +15")
	else:
		cut.append([x if x<left else left+width,width-overlap,504.-mini(13,floors+1)*25,0.])
		width=overlap
		left=maxf(left,x)
	floors+=1
	good(Vector2(left+width/2,504-mini(floors,13)*25))
	tower.append([left,width,floors%5])
	if tower.size()>14:tower.pop_front()
	direction=1 if floors%2==0 else -1
	x=14 if direction==1 else 346-width
	until_drop=time+.18
func paint():
	for i in tower.size():
		var t=tower[i]
		box(t[0],504-25*i,t[1],23,ui.COLORS[t[2]])
	var y=504-tower.size()*25
	for t in cut:box(t[0],t[2],t[1],22,CORAL)
	if time>=until_drop:
		for dx in [0,width]:dashed(Vector2(x+dx,y-20),Vector2(x+dx,y+24),FAINT)
		box(x,y-21,width,23,ui.COLORS[(floors+1)%5])
	bar(14,530,332,4,width/120.)
	txt("폭 %d px"%roundi(width),180,552,14,FAINT)
	notice(109)
