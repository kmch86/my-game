extends "extra.gd"
var tiles=[]
var empty=15
var start=-1.
var path=[]
const SOLVED=[1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,0]
func setup():
	board(4,328,194)
	hint="빈칸 옆 조각을 눌러 원본대로 복원하세요"
	while tiles.is_empty() or tiles==SOLVED:
		tiles=SOLVED.duplicate()
		empty=15
		path.clear()
		var prev=-1
		for j in 60:
			var options=[]
			for k in [empty-4,empty+4,empty-1,empty+1]:
				if k!=prev and adjacent(k):options.append(k)
			prev=empty
			path.append(empty)
			shift(options[rng.randi_range(0,options.size()-1)])
func adjacent(i):return i>=0 and i<16 and abs(i/4-empty/4)+abs(i%4-empty%4)==1
func shift(i):
	tiles[empty]=tiles[i]
	tiles[i]=0
	empty=i
func points():return "%.1f초"%maxf(0,time-start if start>=0 else 0)
func result():return [roundi((time-start)*1000),tie]
func down(p):
	var i=cell(p)
	if not adjacent(i):return
	if start<0:start=time
	shift(i)
	tie+=1
	sound(510)
	if tie%4==1:face.react(face.CONTENT,.35)
	if tiles==SOLVED:
		ui.account.data.gallery|=1
		finish("그림 완성!",time-start<=180)
func step(_dt):
	status="이동 %d회"%tie
	course="첫 이동부터 시간 측정" if start<0 else ("연습 모드" if time-start>180 else "남은 시간 %.1f초"%(180-time+start))
func part(v,p,w,small):
	if v==0:return
	var j=v-1
	var c=Color("295578").lerp(Color("73c8ce"),(j/4)*.29)
	box(p.x,p.y,w,w,c)
	var a=p+Vector2(w*.5,0)
	if v==3:disk(p+Vector2.ONE*w*.48,w*.32,SUN)
	var peaks=[.53,.68,.12,.64,.38]
	if j/4==2:
		var m=peaks[j%4]
		var n=peaks[j%4+1]
		ui.draw_colored_polygon([p+Vector2(0,w*m),p+Vector2(w,w*n),p+Vector2(w,w),p+Vector2(0,w)],Color("21515f"))
	if j/4==3:box(p.x,p.y,w,w,Color("275087"))
	if not small:
		disk(a+Vector2(0,w*.55),17,INK)
		label(str(v),a.x,p.y+w*.55,17)
func paint():
	for i in 16:
		part(i+1 if i<15 else 0,Vector2(225+i%4*20,99+i/4*20),20,true)
		part(tiles[i],at(i)-Vector2.ONE*39,78,false)
	label("산과 호수",95,125,18,ACCENT)
	txt("원본 →",95,157,14,FAINT)
	txt("1부터 15까지, 마지막 칸은 비워요",180,549,14,FAINT)
