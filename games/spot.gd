extends "extra.gd"
const Icons=preload("res://equipment_icons.gd")
const ITEMS=[2,9,6,7,12,4,1,0,3,10,13,8,11,5,2,0,12,3]
const DIFF={1:2,5:0,9:4,13:7,16:1}
var found={}
var penalty=0
func setup():
	hint="두 진열대 중 바뀐 곳을 어느 쪽이든 누르세요"
	course="차이 5곳   ·   오답은 3초 차감"
func pos(i,k):return Vector2(45+54*(i%6),155+(i/6)*62+222*k)
func remaining():return maxf(0,60-time-penalty)
func down(p):
	for k in 2:
		for i in ITEMS.size():
			if pos(i,k).distance_to(p)>26:continue
			if found.has(i):return
			if DIFF.has(i):
				found[i]=true
				good(pos(i,k),100)
				if found.size()==5:
					score+=floori(remaining())*5
					finish("모두 찾았어요!")
				return
	penalty+=3
	tie+=1
	miss(p,0)
	if remaining()<=0:finish("시간 종료")
func step(_dt):
	if remaining()<=0:finish("시간 종료")
func paint():
	countdown(60,time+penalty)
	for k in 2:
		box(14,119+k*222,332,207,TILE)
		for row in 3:box(17,182+k*222+row*62,326,6,Color("906453"))
		for i in ITEMS.size():
			var id=DIFF.get(i,ITEMS[i]) if k else ITEMS[i]
			Icons.paint(ui.lobby,pos(i,k),id,1.28)
			if i in found:ring(pos(i,k),25,MINT,3)
	label("%d / 5"%found.size(),180,333,13,SUN)
