extends RefCounted
const Alley=preload("res://models/alley_art.gd")
const Props=preload("res://models/prop_art.gd")
var ui
var face
var action
var gestures
var rng = RandomNumberGenerator.new()
var score = 0
var time = 0.0
var lives = 0
var level = 0
var status = ""
var hint = ""
var course = ""

func init(root, mode):
	ui = root
	face = root.lobby.mood
	if root.portrait:gestures=root.portrait.performance
	level = mode
	rng.seed = 413781 + mode * 741
	setup()

func drop_aim():
	if gestures and (gestures.stop>=0 or gestures.key in [&"Bow_Aim",&"Bow_Draw",&"Hoop_Load",&"Bowl_Back",&"Pool_Aim"]):
		gestures.play(&"")
func setup(): pass
func step(_dt): pass
func down(_p): pass
func drag(_p,_delta): pass
func up(_p): pass
func key(_k): pass
func resume(): pass
func cancel(): pass
func paint(): pass
func detail(): return ""
func result(): return [score,0]
func pose_time():
	# The score and simulation stop at contact. Only the recoil finishes.
	return time+ui.impact_age
func finish(reason,valid=true):
	ui.finish(reason,result(),valid)
func sound(note=660):
	ui.beep(note)
func pop(p,c,n=9):
	ui.burst(p,c,n)
func box(x,y,w,h,c):
	ui.box(x,y,w,h,c)
func txt(s,x,y,size=15,c=Color.WHITE):
	ui.txt(s,x,y,size,c)
func line(a,b,c,w=2):
	ui.draw_line(a,b,c,w)
func disk(p,r,c):
	ui.draw_circle(p,r,c)
func dir(v):
	if abs(v.x)>abs(v.y):return Vector2i(sign(v.x),0)
	return Vector2i(0,sign(v.y))
func clock_ms():return roundi(time*1000)

# Delete a contiguous interval in place. Also used to retain the untouched
# suffix when a collision ends a round during a compaction pass.
func close_gap(values:Array,write:int,read:int):
	if write==read:return
	for i in range(read,values.size()):
		values[write]=values[i]
		write+=1
	values.resize(write)
