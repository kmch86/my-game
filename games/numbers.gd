extends "extra.gd"
var target=1
var nums=[]
var round_id=1
func setup():
	board(4,324,166)
	nums=shuffled(16)
	hint="1부터 16까지 차례대로   ·   오답 +1초"
func points():return "%.2f초"%(time+tie)
func result():return [clock_ms()+tie*1000,tie]
func down(p):
	var i=cell(p)
	if i<0:return
	if nums[i]!=target-1:
		tie+=1
		miss(at(i),0)
		return
	sound(440+target*25)
	if target%4==0:face.react(face.CONTENT,.4)
	target+=1
	if target==17:
		if round_id==3:
			note="실제 %.2f초   ·   벌점 %d초"%[time,tie]
			finish("세 판 완성!")
			return
		round_id+=1
		target=1
		nums=shuffled(16)
func step(_dt):
	course="%d / 3판   ·   오답 %d회"%[round_id,tie]
	if time>=90:finish("시간 종료",false)
func paint():
	countdown(90,time)
	label("찾을 숫자   %d"%target,180,129,24,ACCENT)
	for i in 16:
		var used=nums[i]+1<target
		tile(i,INK if used else TILE)
		mark(i,str(nums[i]+1),24,LIT if used else PAPER)
	txt("시간 보정 +%d초"%tie,180,535,15,FAINT)
