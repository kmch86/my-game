extends Node2D

const ART = preload("res://ticket_art.gd")
const ENDPOINT = "https://my-game-ruby-two.vercel.app/android.json"
const RELEASES = "https://github.com/kmch86/my-game/releases/download/"
const GET_APK = Rect2(46,365,268,50)
const SKIP = Rect2(46,427,268,44)
var offer = {}
var opened = false
var failed = false
var game

func _ready():
	game = get_parent()
	z_index = 4000
	hide()
	set_process(false)

func check():
	var http = HTTPRequest.new()
	http.timeout = 6.0
	http.body_size_limit = 8192
	http.max_redirects = 0
	add_child(http)
	http.request_completed.connect(receive.bind(http), CONNECT_ONE_SHOT)
	if http.request(ENDPOINT, ["Cache-Control: no-cache"]) != OK:
		http.queue_free()

func receive(result, status, _headers, body, http):
	http.queue_free()
	if result != HTTPRequest.RESULT_SUCCESS or status != 200:
		return
	var data = parse_offer(body.get_string_from_utf8(), ProjectSettings.get_setting("application/config/android_code"))
	if not data.is_empty():
		offer = data
		set_process(true)

static func parse_offer(raw, local_code):
	var parser = JSON.new()
	if parser.parse(raw) != OK: return {}
	var data = parser.data
	if not data is Dictionary: return {}
	var code = data.get("versionCode")
	var version = data.get("version")
	var notes = data.get("notes")
	if typeof(code) not in [TYPE_FLOAT, TYPE_INT] or code <= local_code or code > 2100000000 or code != floor(code): return {}
	if not version is String or version.length() > 14 or version.count(".") != 2: return {}
	for part in version.split("."):
		if part.is_empty() or not part.is_valid_int() or part != str(int(part)) or int(part) < 0: return {}
	if not data.get("forceUpdate") is bool or not notes is Array or notes.size() > 3: return {}
	for line in notes:
		if not line is String or line.length() > 22 or line.contains("\n") or line.contains("\r"): return {}
	# Never launch arbitrary URIs from the network.
	if data.get("downloadUrl") != RELEASES + "v" + version + "/Golmok-" + version + ".apk": return {}
	return data

func _process(_dt):
	if game.exit_card and game.exit_card.visible: return
	if game.state != "lobby" or game.lobby.tab != 0 or game.lobby.motion.progress < 1.: return
	game.lobby.cancel_gestures()
	show()
	queue_redraw()
	set_process(false)

func dismiss():
	if not offer.forceUpdate:
		hide()
		offer = {}

func handle(e):
	if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		dismiss()
		return
	if not ((e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT) or e is InputEventScreenTouch): return
	if not e.pressed: return
	var p = to_local(e.position)
	if GET_APK.has_point(p):
		failed = OS.shell_open(offer.downloadUrl) != OK
		opened = not failed
		queue_redraw()
	elif SKIP.has_point(p):
		if offer.forceUpdate: get_tree().quit()
		else: dismiss()

func box(x,y,w,h,color):
	draw_rect(Rect2(x,y,w,h),color)

func label(s,x,y,size,color,align=0):
	game.txt(s,x,y,size,color,align,true,self)

func _draw():
	if not visible or offer.is_empty(): return
	draw_rect(game.layout.bounds().grow(2),Color("130e13d9"))
	draw_rect(Rect2(29,134,308,378),ART.K)
	draw_rect(Rect2(26,130,308,378),ART.PAPER)
	draw_rect(Rect2(26,130,308,44),ART.Y)
	label("골목 오락실",45,152,15,ART.K,-1)
	ART.barcode(self,252,142,20,ART.K)
	label("업데이트가 필요해요" if offer.forceUpdate else "새 버전이 나왔어요!",180,207,21,ART.K)
	label(ProjectSettings.get_setting("application/config/version")+"   →   "+offer.version,180,242,16,ART.BRICK)
	for i in offer.notes.size():
		draw_rect(Rect2(47,274+i*23,5,5),ART.RED)
		label(offer.notes[i],61,276+i*23,12,ART.K,-1)
	draw_dashed_line(Vector2(36,345),Vector2(324,345),ART.BRICK,1,5)
	for x in [26,334]: draw_circle(Vector2(x,345),7,ART.K)
	draw_rect(GET_APK,ART.RED)
	label("다시 다운로드" if opened or failed else "업데이트 파일 받기",180,390,16,ART.PAPER)
	draw_rect(SKIP,ART.K)
	label("게임 종료" if offer.forceUpdate else "다음에 하기",180,449,14,ART.PAPER)
	label("브라우저를 열 수 없어요. 다시 시도해 주세요." if failed else "다운로드한 APK를 열고 업데이트를 눌러 주세요.",180,490,11,ART.BRICK)
