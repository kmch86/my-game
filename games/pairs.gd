extends "extra.gd"
const Icons=preload("res://equipment_icons.gd")
const SET=[0,1,2,3,4,5,6,7]
var cards=[]
var done={}
var shown=[]
var hide=0.
func setup():
	board(4,328,157)
	for j in shuffled(16):cards.append(SET[j%8])
	hint="같은 그림 두 장씩   ·   남은 1초마다 +5"
func down(p):
	var i=cell(p)
	if time<2 or i<0 or i in done or i in shown or shown.size()==2:return
	shown.append(i)
	sound(550)
	if shown.size()<2:return
	tie+=1
	if cards[i]!=cards[shown[0]]:
		face.react(face.WORRIED,.4)
		hide=time+.7
		return
	for j in shown:done[j]=true
	shown.clear()
	good(at(i),100)
	if done.size()==16:
		var bonus=maxi(0,floori(62-time))*5
		score+=bonus
		note="남은 시간 보너스 +%d점"%bonus
		finish("여덟 쌍 완성!")
func step(_dt):
	if time>=hide and shown.size()==2:shown.clear()
	course="%d / 8쌍   ·   %d번 시도"%[done.size()/2,tie]
	if time>=62:finish("시간 종료")
func paint():
	countdown(60,maxf(0,time-2))
	label("위치를 기억하세요" if time<2 else "같은 그림을 찾으세요",180,127,17,ACCENT)
	for i in 16:
		var opened=time<2 or done.has(i) or i in shown
		tile(i,Palette.SELECTED if i in done else LIT if opened else TILE)
		if opened:Icons.paint(ui.lobby,at(i),cards[i],1.63)
		else:
			ring(at(i),16,LIT)
			mark(i,"?",17,FAINT)
	txt("%d쌍 남음"%(8-done.size()/2),180,529,16,FAINT)
