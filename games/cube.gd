extends "game.gd"
const CENTER=Vector2(180,314)
const SCALE=57.0
const AXES=[Vector3.RIGHT,Vector3.UP,Vector3.BACK]
var stickers=[]
var view=Basis(Vector3.RIGHT,.54)*Basis(Vector3.UP,-.63)
var moves=0
var history=[]
var picked=null
var origin=Vector2.ZERO
var spinning=false
var axis=Vector3.ZERO
var layer=0
var angle=0.0
var tangent=Vector2.ZERO
var target=0.0
var settling=false
var elapsed=0.0
var faces=[]
var undoing=false
const SCRAMBLES=[1,2,3,5,7,10,15,20,25]

func setup():
	if level in [2,5,8]:rng.seed=413781+[2,5,8].find(level)*741
	course="%d / 9단계   ·   %d회 섞기"%[level+1,SCRAMBLES[level]]
	hint="블록 밀기   ·   빈 곳을 끌어 시점 변경"
	for i in 3:
		for side in [-1,1]:
			var n=AXES[i]*side
			for u in range(-1,2):
				for v in range(-1,2):
					stickers.append({"n":n,"p":n+AXES[(i+1)%3]*u+AXES[(i+2)%3]*v,"color":2*i+int(side==1)})
	while solved():
		var prev=-1
		for i in SCRAMBLES[level]:
			var a=rng.randi_range(0,2)
			while a==prev:a=rng.randi_range(0,2)
			prev=a
			turn(AXES[a],1 if rng.randf()<.5 else -1,1 if rng.randf()<.5 else -1)
	rebuild()
func turn(ax,k,d):
	var rot=Basis(ax,d*PI/2)
	for s in stickers:
		if roundi(s.p.dot(ax))==k:
			s.p=(rot*s.p).round()
			s.n=(rot*s.n).round()
func solved():
	var colors={}
	for s in stickers:
		if colors.has(s.n) and colors[s.n]!=s.color:return false
		colors[s.n]=s.color
	return colors.size()==6
func any_face_complete():
	var colors={}
	for s in stickers:
		if not colors.has(s.n):colors[s.n]=s.color
		elif colors[s.n]!=s.color:colors[s.n]=-1
	return colors.values().any(func(c):return c!=-1)
func project(p):return Vector2(p.x,-p.y)*SCALE
func rebuild():
	faces.clear()
	for s in stickers:
		var basis=view
		if angle!=0 and roundi(s.p.dot(axis))==layer:basis=view*Basis(axis,angle)
		var norm=basis*s.n
		if norm.z<.001:continue
		var u=Vector3.UP if abs(s.n.y)<.5 else Vector3.RIGHT
		var v=s.n.cross(u)
		var c=s.p+s.n*.5
		var pts=PackedVector2Array()
		for corner in [u+v,v-u,-u-v,u-v]:pts.append(CENTER+project(basis*(c+corner*.48)))
		faces.append([pts,s,(basis*c).z])
	faces.sort_custom(func(a,b):return a[2]<b[2])
func orbit():
	if settling:return
	picked=null
	spinning=true
	angle=0
	axis=Vector3.ZERO
func down(p):
	if settling:return
	if level<=2 and Rect2(100,508,160,48).has_point(p):
		if history:
			var last=history.pop_back()
			axis=last[0]
			layer=last[1]
			target=-last[2]*PI/2
			undoing=true
			settling=true
		return
	origin=p
	orbit()
	for i in range(faces.size()-1,-1,-1):
		if Geometry2D.is_point_in_polygon(p,faces[i][0]):
			picked=faces[i][1]
			spinning=false
			return
func drag(p,delta):
	if settling:return
	if spinning:
		view=(Basis(Vector3.UP,delta.x*.012)*Basis(Vector3.RIGHT,delta.y*.012)*view).orthonormalized()
		rebuild()
	elif picked!=null:
		var shift=p-origin
		if axis==Vector3.ZERO and shift.length()>6:
			var alignment=0.0
			for a in AXES:
				if abs(a.dot(picked.n))>.5:continue
				var t=project(view*(a.cross(picked.n))).normalized()
				if absf(t.dot(shift))>alignment:
					alignment=absf(t.dot(shift))
					tangent=t
					axis=a
					layer=roundi(a.dot(picked.p))
		if axis!=Vector3.ZERO:
			angle=clampf(shift.dot(tangent)/80,-1,1)*PI/2
			rebuild()
func up(p):
	if settling:return
	if picked!=null:
		drag(p,Vector2.ZERO)
		if axis!=Vector3.ZERO:
			target=sign(angle)*PI/2 if absf(angle)>=PI/4 else 0.0
			settling=true
			if not moves and target!=0:time=0.0
	spinning=false
	picked=null
func cancel():
	if settling:return
	picked=null
	spinning=false
	angle=0
	rebuild()
func result():return [clock_ms(),moves]
func step(dt):
	if not moves and not settling:time=0.0
	if settling:
		angle=move_toward(angle,target,dt*12)
		if angle==target:
			if target!=0:
				turn(axis,layer,sign(target))
				if level<=2 and not undoing:history.append([axis,layer,sign(target)])
				moves+=1
				sound(630)
				if solved():finish("여섯 면 완성!")
				elif undoing:face.react(face.CURIOUS,.78,2)
				elif any_face_complete():face.react(face.CONTENT,.7)
				elif moves%3==1:face.react(face.CURIOUS,.65)
			settling=false
			undoing=false
			angle=0
			axis=Vector3.ZERO
		rebuild()
	status=("연습" if level<=2 else "기본" if level<=5 else "도전")+"   ·   %d회"%moves
func paint():
	for f in faces:ui.draw_colored_polygon(f[0],ui.COLORS[f[1].color])
	if level<=2:ui.button(Rect2(100,508,160,48),"되돌리기",not history.is_empty())
	if picked!=null:txt("%d°"%roundi(absf(rad_to_deg(angle))),180,117,16,ui.ACCENT)
	elif not moves:txt("처음 층을 돌리면 시간 측정 시작",180,117,13,ui.MUTED)
