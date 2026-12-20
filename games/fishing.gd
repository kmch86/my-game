extends "extra.gd"
var bite=0.
var hooked=false
var held=false
var tension=50.
var stable=0.
var lost=0.
var species=0
var catches=[0,0,0]
const KINDS=["일반","대형","희귀"]
func setup():
	hint="찌가 잠기면 누르세요   ·   누르면 감기"
	cast()
func cast():
	if hooked and gestures:gestures.play(&"")
	hooked=false
	held=false
	tension=50.
	stable=0.
	lost=0.
	bite=time+rng.randf_range(1.5,3.2)
	species=[0,1,0,2,0,1][rng.randi_range(0,5)]
func down(_p):
	if hooked:held=true
	elif time>=bite and time<=bite+.7:
		hooked=true
		gestures.strike(&"Fish_Hook","hook")
		gestures.then(&"Fish_Reel")
		held=true
		sound(920)
func up(_p):held=false
func cancel():held=false
func step(dt):
	if time>=60:
		note="일반 %d   ·   대형 %d   ·   희귀 %d"%catches
		finish("낚시 종료")
		return
	status="%d마리  ·  %.1f초"%[tie,60-time]
	if hooked:
		tension=clampf(tension+(42+species*9)*(1 if held else -1)*dt,0,100)
		if tension>=35 and tension<=70:stable+=dt
		lost=lost+dt if tension==0 or tension==100 else 0.
		if stable>=3:
			var pts=50*(species+1)
			good(Vector2(180,279),pts)
			tie+=1
			catches[species]+=1
			if not (ui.account.data.fish & (1<<species)):
				ui.account.data.fish|=1<<species
				ui.account.save()
			flash(KINDS[species]+"  +%d"%pts)
			cast()
		elif lost>=.5:
			flash("줄이 풀렸어요",false)
			cast()
	elif time>bite+.7:
		drop_aim()
		cast()
	elif time>=bite and gestures.key!=&"Fish_Hook":
		gestures.prepare(&"Fish_Hook",&"","hook")
	course="초록 구간 누적 %.1f / 3초"%stable if hooked else "입질을 기다리세요"
func paint():
	box(0,266,360,310,Color("293439"))
	for j in 12:
		var x=fposmod(j*73+time*13,400)-40
		box(x,272+j*21,28,2,LIT)
	var y=311 if hooked or time>=bite else 248+sin(time*5)*6
	line(Vector2(28,157),Vector2(180,y),FAINT,2)
	box(174,y-22,12,39,PAPER)
	box(174,y-22,12,18,CORAL)
	for i in 3:
		var known=ui.account.data.fish&(1<<i)
		txt(KINDS[i]+("  발견" if known else "  ?"),70+i*110,122,14,MINT if known else FAINT)
	label("장력 조절" if hooked else ("지금!" if time>=bite else "기다려요"),180,186,22,SUN)
	if hooked:
		var p=Vector2(180+sin(time*6)*30,352)
		disk(p,19,ui.COLORS[species])
		ui.draw_colored_polygon([p,p+Vector2(33,-15),p+Vector2(33,15)],ui.COLORS[species])
		disk(p-Vector2(8,4),3,INK)
	box(30,430,300,22,INK)
	box(135,430,105,22,MINT)
	box(27+tension*3,423,6,36,SUN)
	txt("장력  %d"%roundi(tension),180,405)
	bar(30,493,300,9,stable/3.)
	notice(537)
