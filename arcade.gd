extends Node2D

const Ranking=preload("res://games/ranking.gd")
const GROUPS=["기본","아케이드","퍼즐","스포츠"]
const Collection=preload("res://games/collection.gd")
var souvenirs=preload("res://souvenirs.gd").new()
var page=0
var last_choice=-1
const TierUI=preload("res://tier_display.gd")
var reward_tier=0
var locked_origin="menu"
var fresh_games={}

func show_promotion():
	reward_tier=account.promoted_from+1
	for i in GAMES.size():
		if account.GAME_TIERS[i]>account.promoted_from and not account.game_locked(i):
			fresh_games[i]=true
	state="promotion"
	beep(880)

func advance_reward():
	if reward_tier<account.game_tier:
		reward_tier+=1
		beep(784)
	else:home()

func close_lock():
	state=locked_origin
	leave_round()

var artwork=preload("res://game_icons.gd").new()
const ACTOR_GAMES=[0,7,11,12,14,17,18,35,37,38]
const GAMES = [
	preload("res://games/runner.gd"), preload("res://games/shooter.gd"),
	preload("res://games/bubble.gd"), preload("res://games/merge.gd"),
	preload("res://games/cube.gd"), preload("res://games/match.gd"),
	preload("res://games/slice.gd"), preload("res://games/rope.gd"),
	preload("res://games/snake.gd"), preload("res://games/pong.gd"),
	preload("res://games/moles.gd"),
	preload("res://games/dodge.gd"),
	preload("res://games/bricks.gd"),
	preload("res://games/tower.gd"),
	preload("res://games/jump.gd"),
	preload("res://games/balloons.gd"),
	preload("res://games/fishing.gd"),
	preload("res://games/balance.gd"),
	preload("res://games/basket.gd"),
	preload("res://games/reaction.gd"),
	preload("res://games/pairs.gd"),
	preload("res://games/sequence.gd"),
	preload("res://games/sliding.gd"),
	preload("res://games/mines.gd"),
	preload("res://games/sudoku.gd"),
	preload("res://games/nonogram.gd"),
	preload("res://games/maze.gd"),
	preload("res://games/pipes.gd"),
	preload("res://games/spot.gd"),
	preload("res://games/numbers.gd"),
	preload("res://games/hoops.gd"),
	preload("res://games/archery.gd"),
	preload("res://games/darts.gd"),
	preload("res://games/bowling.gd"),
	preload("res://games/golf.gd"),
	preload("res://games/penalty.gd"),
	preload("res://games/punch.gd"),
	preload("res://games/weights.gd"),
	preload("res://games/long_jump.gd"),
	preload("res://games/pool.gd")]
const NAMES = ["무한 러너","슈팅 게임","버블 슈터","과일 합치기","트위스티 퍼즐","매치 3 퍼즐","과일 썰기","줄넘기","스네이크 게임","핑퐁 게임",
	"두더지 잡기","장애물 피하기","벽돌 깨기","탑 쌓기","수직 점프","풍선 터뜨리기","낚시","균형 잡기","물건 받아내기","반응속도 테스트","카드 짝 맞추기","순서 기억하기","슬라이딩 퍼즐","지뢰 찾기","스도쿠","노노그램","미로 탈출","파이프 연결","다른 그림 찾기","숫자 순서 누르기","농구 자유투","양궁","다트","볼링","미니 골프","승부차기","샌드백 치기","역도","멀리뛰기","당구"]
const GUIDE = [
	["발밑에 초록 선이 오면 점프하세요.","상자와 통로는 짧게, 구덩이와 울타리는 길게!","달릴수록 빨라집니다. 별 하나는 5점이에요."],
	["화면 아래쪽을 끌어 기체를 움직이세요.","자동 발사로 적을 맞히고 탄을 피하세요.","30초마다 남은 하트당 20점을 받습니다."],
	["발사 방향으로 끌었다 놓으세요.","같은 색을 3개 이상 연결하면 사라집니다.","5번 연속 실패하면 천장이 내려옵니다."],
	["좌우로 끌고 놓아 같은 숫자를 합치세요.","놓을수록 미리 보이는 과일이 줄어들어요.","경계선을 2초 넘으면 끝납니다."],
	["블록을 밀어 여섯 면을 각각 한 색으로 맞추세요.","빈 곳을 끌면 시점이 바뀝니다.","1~3단계에서는 되돌리기를 쓸 수 있어요."],
	["옆 조각과 바꿔 같은 모양을 3개 이으세요.","얼음 칸은 직접 옮길 수 없어요.","얼음 위 조각을 줄에 포함하면 녹아요."],
	["과일을 가로질러 선을 그으세요.","0.5초 안에 3개 이상 썰면 추가 점수!","가시를 베거나 과일을 놓치면 하트가 줄어요."],
	["준비 박자 세 번 뒤 점프하세요.","초록 구간 가운데에서 한 번만 누르세요.","20회부터 다음 박자의 변화를 살펴보세요."],
	["밀거나 방향키로 방향을 바꾸세요.","먹이 5개마다 속도가 올라갑니다.","먹이가 점차 벽과 모서리 근처에 나옵니다."],
	["아래쪽을 좌우로 끌어 공을 받아치세요.","라켓 끝으로 상대의 빈틈을 노리세요.","양쪽 합계 2점마다 상대가 빨라져요. 5점 선승!"],
	["수염 난 두더지를 눌러 10점을 얻으세요.","리본을 단 친구나 빈칸은 5점 감점이에요.","30초 동안 점점 빨라져요."],
	["하단을 좌우로 끌어 빈 길을 찾으세요.","주황색 표식은 0.6초 뒤 떨어질 위치예요.","하트 3개로 오래 버티세요."],
	["아래를 끌어 발판으로 공을 튕기세요.","발판 끝으로 맞히면 크게 꺾여요.","하트 3개로 세 구역을 돌파하세요."],
	["화면을 눌러 움직이는 블록을 놓으세요.","겹치지 않는 부분은 잘려 나가요.","오차 3px 이내는 폭 유지와 5점 추가!"],
	["좌우로 끌어 다음 발판을 밟으세요.","착지하면 자동으로 점프해요.","최고 높이 10px마다 1점이에요."],
	["위에 표시된 문양과 같은 풍선을 누르세요.","정답 10점, 다른 문양은 5점 감점이에요.","10초마다 목표가 바뀌어요."],
	["찌가 잠기면 0.7초 안에 누르세요.","누르면 장력이 오르고 떼면 내려가요.","초록 구간에서 총 3초를 버티세요."],
	["한쪽을 누르면 그쪽으로 기울어요.","예고된 바람을 보고 반대쪽을 누르세요.","35도를 0.5초 넘기면 떨어져요."],
	["드래그로 주문한 물건만 받으세요.","다른 물건은 5점 감점이에요.","주문을 3개 놓치면 끝나요."],
	["원이 별로 바뀌면 즉시 누르세요.","미리 누르거나 놓치면 1,000ms예요.","5회 중 가운데 기록을 비교해요."],
	["처음 2초 동안 그림을 기억하세요.","같은 그림의 카드 두 장을 누르세요.","60초 안에 8쌍을 찾으면 시간 보너스!"],
	["불빛이 꺼지면 같은 순서로 누르세요.","성공할 때마다 신호가 하나 늘어나요.","각 입력은 3초 안에 끝내세요."],
	["빈칸 옆의 조각을 눌러 이동하세요.","작은 원본 그림처럼 번호를 맞추세요.","첫 이동부터 180초까지 기록해요."],
	["숫자는 주변 여덟 칸의 지뢰 수예요.","짧게 눌러 열고 길게 눌러 깃발을 꽂아요.","180초 안에 안전한 71칸을 여세요."],
	["빈칸을 고른 뒤 숫자를 누르세요.","가로·세로·구역에 같은 숫자는 한 번씩!","메모를 켜면 후보만 적을 수 있어요."],
	["숫자만큼 이어 칠하고 한 칸 이상 띄우세요.","누르거나 끌어서 칠하고 다시 눌러 지워요.","힌트를 쓰면 연습으로 전환돼요."],
	["밀거나 방향키로 다음 갈림길까지 가세요.","열쇠를 모두 모아 출구를 여세요.","제한 시간은 90초예요."],
	["관을 눌러 시계 방향으로 돌리세요.","물이 새는 빨간 끝까지 연결하세요.","60초 안에 적은 회전으로 완성하세요."],
	["두 그림의 달라진 부분 5곳을 찾아요.","위아래 어느 쪽을 눌러도 돼요.","오답마다 남은 시간이 3초 줄어요."],
	["1부터 16까지 차례대로 누르세요.","같은 방식으로 세 판을 완성하세요.","오답마다 기록에 1초가 더해져요."],
	["공을 뒤로 당겼다가 놓으세요.","공이 내려오며 링을 지나면 성공이에요.","총 10번, 연속 득점에 보너스가 붙어요."],
	["누른 채 끌어 조준한 뒤 놓으세요.","바람만큼 화살이 좌우로 이동해요.","총 9발, 5초 후에는 자동 발사돼요."],
	["첫 터치로 방향, 두 번째로 거리를 정해요.","빛나는 칸은 두 배, 중앙은 12점이에요.","12발의 합계로 겨뤄요."],
	["아래에서 위치를 잡고 위로 밀어 주세요.","끝을 옆으로 휘면 회전이 생겨요.","5세트 동안 세트마다 두 번 던져요."],
	["공을 뒤로 당겼다가 놓으세요.","홀 근처에서 느려져야 들어가요.","홀마다 6번, 실패하면 8타로 기록해요."],
	["공에서 골대의 한 칸으로 밀어 슛하세요.","수비할 때는 상대 자세를 보고 칸을 눌러요.","5회씩 차고 비기면 최대 3회 연장해요."],
	["신호와 같은 쪽을 박자에 맞춰 누르세요.","원이 표적에 닿을 때가 완벽한 타이밍!","10연속마다 50점이 추가돼요."],
	["게이지가 초록 구간일 때 누르세요.","든 뒤 좌우를 눌러 중심을 맞추세요.","5초 안에 연속 2초간 버티면 성공이에요."],
	["아래 좌우 버튼을 번갈아 눌러 달리세요.","초록 구간에서 화면 위쪽을 눌러 뛰세요.","선을 넘으면 무효, 총 세 번 도전해요."],
	["흰 공에서 뒤로 당겼다가 놓으세요.","10타 안에 1번부터 차례대로 넣으세요.","흰 공이 빠지면 해당 타는 취소돼요."]]
const MODES = {24:["4 × 4","6 × 6"],25:["5 × 5","10 × 10","15 × 15"],26:["기본 · 9 × 9","도전 · 13 × 13"],27:["5 × 5","분기 · 6 × 6"],4:["1회","2회","3회","5회","7회","10회","15회","20회","25회"],5:["기본 · 4→5종","도전 · 5→6종"]}
const DisplayUI=preload("res://arcade_display.gd")
const HandProps=preload("res://models/hand_props.gd")
const Palette=preload("res://ui_palette.gd")
const BG=Palette.BACKGROUND
const PANEL=Palette.PANEL
const SOFT=Palette.BUTTON
const MUTED=Palette.MUTED
const GREEN=Palette.SAFE
const ACCENT=Palette.ACCENT
const TEXT=Palette.TEXT
const RED=Palette.DANGER
const GOLD=Palette.GOLD
const COLORS=[RED,GOLD,GREEN,Color("71acff"),Color("c594ff"),Color("f7f8ff")]
var font
var bold
var updater
var exit_card
var last_back_ms=-1000
var is_web=OS.has_feature("web")
var web_screen=""
var layout=preload("res://screen_layout.gd").new()
var previous_mode=Window.MODE_WINDOWED
var safe_timer=0.
var show_impact=false
var impact_age=0.
var state="lobby":
	set(value):
		var was_playing=state=="play" or show_impact
		if value!="over":
			show_impact=false
			impact_age=0.
		state=value
		if was_playing!=(state=="play" or show_impact) and layout.wide and is_node_ready():
			place_canvas(layout.canvas,layout.area)
var directory=preload("res://lobby_directory.gd").new()
var lobby=preload("res://lobby.gd").new()
var portrait
const BallView=preload("res://models/ball_view.gd")
var ball_view
var account=preload("res://profile.gd").new()
const Parts=preload("res://models/parts.gd")
var parts=Parts.new()
var booting=false
var id=0
var modes=[0,0,0,0,0,0,0,0,0,0]
var game
var records={}
var last=[]
var previous=[]
var best=false
var reason=""
var active=-1
var pointer=Vector2.ZERO
var contacts={}
var fx=[]
var muted=false
# Combination sounds can produce a new pitch for every chain length.
const MAX_TONES=48
var tones={}
var tone_keys=[]
var next_tone=0
var voices:Array[AudioStreamPlayer]=[]
var test=false
var wait=0.0
var notebook
var score_path="user://scores.cfg"
var blocked=false

func _ready():
	get_tree().quit_on_go_back=false
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	if is_web:
		# Browsers cannot supply OS fonts to Godot's text renderer.
		font=load("res://fonts/NanumGothic-Regular.ttf")
		bold=load("res://fonts/NanumGothic-Bold.ttf")
	else:
		font=SystemFont.new()
		bold=SystemFont.new()
		for f in [font,bold]:
			f.font_names=PackedStringArray(["Malgun Gothic","Noto Sans KR","Apple SD Gothic Neo","Noto Sans CJK KR"])
		bold.font_weight=700
	if is_web and not test:
		var link=get_node_or_null("/root/JmLink")
		if link and link.bridge:
			notebook=link
			if not notebook.prepare(self):
				blocked=true
				set_process(false)
				set_process_input(false)
				notebook.bridge.stop("수첩의 저장 형식을 확인해 주세요. 기존 기록은 변경하지 않았습니다.")
				return
	load_scores(score_path)
	for i in 4:
		var voice=AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)
	account.setup(test,records,notebook==null)
	if notebook:notebook.load_game()
	souvenirs.refresh(self)
	parts.game=self
	parts.z_index=100
	add_child(parts)
	var first=Parts.missing(account)
	if not first.is_empty():
		# The HTML loading screen is still up, so wait here and retry quietly.
		booting=true
		set_process(false)
		set_process_input(false)
		while not first.is_empty():
			parts.fetch(first)
			while not parts.active.is_empty():await get_tree().process_frame
			first=Parts.missing(account)
			if not first.is_empty():await get_tree().create_timer(3.).timeout
		parts.close()
		booting=false
		set_process(true)
		set_process_input(true)
	lobby.setup(self,account)
	if notebook:notebook.launch()
	var window=get_window()
	if not test and not is_web and not OS.has_feature("mobile") and DisplayServer.get_name()!="headless" and window.mode==Window.MODE_WINDOWED:
		var usable=DisplayServer.screen_get_usable_rect(window.current_screen)
		var available=usable.size-Vector2i(32,80)
		if available.x>0 and available.y>0 and window.size==Vector2i(450,800) and available.y<800:
			window.size=Vector2i(Vector2(window.size)*minf(available.x/450.,available.y/800.))
			window.position=usable.get_center()-window.size/2
	window.size_changed.connect(update_display)
	update_display()
	if OS.has_feature("android") and not test:
		updater=preload("res://android_update.gd").new()
		add_child(updater)
		updater.check()
	if is_web:
		RenderingServer.frame_post_draw.connect(_web_ready,CONNECT_ONE_SHOT)

func _web_ready():
	# The HTML shell hides the loading screen only after the first frame.
	print("GOLMOK_READY")

func update_display():
	var window=get_window()
	var view=window.get_visible_rect()
	if not view.has_area() or window.size.x<=0 or window.size.y<=0:return
	var safe=view
	# Web safe area padding is already applied by the HTML shell.
	if not is_web and OS.has_feature("mobile"):
		var pixels=DisplayServer.get_display_safe_area()
		pixels.position-=window.position
		var matrix=window.get_final_transform()
		if pixels.has_area() and matrix.determinant()!=0.:
			safe=(matrix.affine_inverse()*Rect2(pixels)).intersection(view)
			if not safe.has_area():safe=view
	if view==layout.canvas and safe==layout.area and is_node_ready():return
	if view!=layout.canvas or safe!=layout.area:
		# A drag from the old orientation cannot be continued in the new one.
		lobby.cancel_gestures()
		if state=="play" and active!=-1:game.cancel()
		contacts.clear()
		active=-1
	place_canvas(view,safe)

func place_canvas(view,safe):
	layout.configure(view,safe,state=="play" or show_impact)
	position=layout.offset
	scale=Vector2.ONE*layout.scale
	if state=="lobby":lobby.resize()
	if updater and updater.visible:updater.queue_redraw()
	if exit_card and exit_card.visible:exit_card.queue_redraw()
	queue_redraw()

func toggle_fullscreen():
	if is_web or OS.has_feature("mobile") or DisplayServer.get_name()=="headless":return
	var window=get_window()
	if window.mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]:
		window.mode=previous_mode
	else:
		previous_mode=window.mode
		window.mode=Window.MODE_FULLSCREEN

func load_scores(path):
	var config=ConfigFile.new()
	if not test and config.load(path)==OK:
		records=config.get_value("arcade","records",{})
		muted=config.get_value("arcade","mute",false)
		modes=config.get_value("arcade","modes",modes)
		if config.get_value("arcade","rules",2)<3:
			modes[4]=[2,5,8][modes[4]] if records.has("4/"+str(modes[4])) else 0
	while modes.size()<GAMES.size():modes.append(0)

func save(sync=true):
	if test:return
	var config=ConfigFile.new()
	config.set_value("arcade","records",records)
	config.set_value("arcade","mute",muted)
	config.set_value("arcade","modes",modes)
	config.set_value("arcade","rules",3)
	config.save(score_path)
	if notebook and sync:account.save()

func _exit_tree():
	for voice in voices:
		voice.stop()
		voice.stream=null
	tones.clear()
	tone_keys.clear()

func beep(hz=660):
	if muted or test:return
	for voice in voices:
		if not voice.playing:
			voice.stream=tone(hz)
			voice.play()
			return

func tone(hz):
	if not tones.has(hz):
		var wav=AudioStreamWAV.new()
		wav.format=AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate=22050
		var data=PackedByteArray()
		data.resize(3600)
		for i in 1800:
			data.encode_s16(i*2,int(4800*sin(TAU*i*hz/22050)*minf(1,i/50.0)*(1-i/1800.0)))
		wav.data=data
		if tone_keys.size()==MAX_TONES:
			tones.erase(tone_keys[next_tone])
			tone_keys[next_tone]=hz
			next_tone=(next_tone+1)%MAX_TONES
		else:tone_keys.append(hz)
		tones[hz]=wav
	return tones[hz]

func burst(p,c,n=6):
	for i in n:
		fx.append([p,Vector2.from_angle(TAU*i/n)*(46+17*(i%3)),c,0.28])

func tag(i):return mode_tag(i,modes[i])
func mode_tag(i,mode):
	if i>=10:return "arc1/%d/%d"%[i,mode]
	if i==0:return "runner/2"
	if i==4 and mode in [2,5,8]:return "4/"+str([2,5,8].find(mode))
	return "v3/%d/%d"%[i,mode]
func record(i):
	return records.get(tag(i),[])
func measure(i,a,full=false):
	if a.is_empty():return "기록 없음"
	if i>=10:return Ranking.measure(i,a,full)
	var v=str(a[0])+["점","점","점","점","","점","점","회","칸","실점"][i]
	if i==4:v="%.3f초"%(a[0]/1000.0)
	if not full:return v
	var extra=["%d px","%.2f초","%d단계","수박 %d개","%d회","%d연쇄","한 획 %d개","완벽 %d회","%.2f초","%.2f초"]
	return v+"   ·   "+(extra[i]%(a[1]/1000.0 if i in [1,8,9] else a[1]))

func better(a,b):
	if b.is_empty():return true
	if id>=10:return Ranking.better(id,a,b)
	if a[0]!=b[0]:return a[0]<b[0] if id in [4,9] else a[0]>b[0]
	return a[1]<b[1] if id in [4,8,9] else a[1]>b[1]

func prepare_portrait():
	if not portrait:
		portrait=lobby.Preview.new()
		add_child(portrait)
		portrait.setup()
		portrait.expression=lobby.mood
	# Use the equipped look, even when starting directly from a wardrobe preview.
	var d=account.data
	portrait.dress_profile(account,account.worn(),Vector2i(256,256))
	portrait.performance.reset_track()
	var span=2.01/(5.3 if d.sex else 4.95)
	var height=1.46 if d.sex else 1.555
	if portrait.fitted.style_id!=0 and portrait.fitted.hair.visible:
		var box=portrait.fitted.hair.mesh.get_aabb()
		var extra=maxf(0.,box.end.y+.032-height-span*.5)
		span=maxf(span+extra,box.size.x+.04)
		height+=extra*.5
	portrait.frame_character(2.01/span,Vector2(0,(.89-height)/2.01))
	portrait.center_portrait()

func start():
	if account.game_locked(id) or state in ["locked","promotion"]:return
	if not Parts.missing(account).is_empty():return
	var retry=state in ["over","paused"]
	fx.clear()
	lobby.mood.reset(lobby.mood.ALERT if id in [1,6,7,9] else lobby.mood.NEUTRAL)
	prepare_portrait()
	portrait.age=0.
	portrait.performance.start(id,lobby.mood,retry)
	state="play"
	if id in BallView.SCENES:
		if not ball_view:
			ball_view=BallView.new()
			add_child(ball_view)
			ball_view.setup(id)
	game=GAMES[id].new()
	game.init(self,modes[id])
	if id in ACTOR_GAMES:
		lobby.view.begin_play(account,id not in [0,38])
		game.action=preload("res://models/actions.gd").new(lobby.view.motion,account.data.sex)
		game.pose()
	active=-1
	contacts.clear()
	beep(400 if id==7 else 784)

func finish(why,values,valid):
	if state!="play":return
	reason=why
	last=values if valid else []
	previous=record(id)
	best=valid and better(last,previous)
	if best:
		records[tag(id)]=last
		save()
	account.finish(id,last,best)
	souvenirs.result(self)
	lobby.mood.result(id,game,valid,best and not previous.is_empty())
	if best and previous.is_empty() and game.score>0:lobby.mood.rest=lobby.mood.CONTENT
	show_impact=game.action!=null and game.time-game.action.hit_at<.06
	portrait.performance.results(id,game,best,valid)
	state="over"
	wait=0.35
	active=-1
	contacts.clear()
	beep(988 if best else 196)

func pause():
	if state=="play":
		game.cancel()
		state="paused"
		active=-1
		contacts.clear()
func unpause():
	state="play"
	game.resume()
func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED] and is_node_ready():
		if exit_card:exit_card.cancel()
		if not test:
			lobby.cancel_gestures()
			pause()
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:device_back()

func device_back():
	if not is_node_ready() or booting or parts.busy:return
	# Some keyboards also report Escape for the same Android navigation gesture.
	var now=Time.get_ticks_msec()
	if now-last_back_ms<220:return
	last_back_ms=now
	if exit_card and exit_card.visible:
		exit_card.cancel()
		return
	if updater and updater.visible:
		updater.dismiss()
		return
	if state=="lobby":
		lobby.cancel_gestures()
		if lobby.tab==0:
			if lobby.inspection.target>1.:
				lobby.inspection.step(0,Vector2.ZERO)
				return
			if not exit_card:
				exit_card=preload("res://exit_card.gd").new()
				add_child(exit_card)
			exit_card.show()
			exit_card.queue_redraw()
			return
	back()

func leave_round():
	if ball_view:
		ball_view.queue_free()
		ball_view=null
	game=null
	fx.clear()
	contacts.clear()
	active=-1

func home():
	souvenirs.refresh(self)
	state="lobby"
	leave_round()
	if portrait:
		portrait.queue_free()
		portrait=null
	lobby.mood.rest=lobby.mood.NEUTRAL
	lobby.mood.hold=minf(lobby.mood.hold,.55)
	lobby.change(0)
	lobby.resize()

func back():
	if state=="souvenirs":
		souvenirs.close(self)
		return
	if state=="promotion":home()
	elif state=="locked":close_lock()
	elif state=="play":pause()
	elif state=="paused":unpause()
	elif state=="lobby" and lobby.hair.expanded:lobby.act("hair_all",0)
	elif state=="lobby" and lobby.tab==2 and lobby.wardrobe.catalog:
		if lobby.wardrobe.filter_menu:lobby.act("filters",0)
		elif lobby.wardrobe.inspected>=0:lobby.act("dismiss",0)
		else:lobby.act("catalog",0)
	elif state=="lobby" and lobby.tab==2 and lobby.preview>=0:lobby.act("cancel_preview",0)
	elif state in ["menu","lobby","directory"]:home()
	else:
		state="menu"
		leave_round()

# Stable in-place compaction keeps draw order and releases expired effects.
func update_effects(dt):
	var kept=0
	for i in fx.size():
		var f=fx[i]
		f[3]-=dt
		if f[3]<=0:continue
		f[0]+=f[1]*dt
		if kept!=i:fx[kept]=f
		kept+=1
	if kept!=fx.size():fx.resize(kept)

func _process(dt):
	# Mobile system bars can move without a window resize.
	if not is_web and OS.has_feature("mobile"):
		safe_timer-=dt
		if safe_timer<=0.:
			safe_timer=.4
			update_display()
	wait=maxf(0,wait-dt)
	fetch_parts()
	if show_impact:
		impact_age+=minf(dt,.1)
		if wait<=.035:
			show_impact=false
			impact_age=0.
			place_canvas(layout.canvas,layout.area)
	if state=="lobby":lobby.tick(dt)
	if state=="play":
		var left=minf(dt,0.2)
		while left>0.000001 and state=="play":
			var part=minf(left,1.0/120)
			game.time+=part
			game.step(part)
			left-=part
		if not fx.is_empty():update_effects(dt)
	if portrait and state in ["play","over","ready"]:
		lobby.mood.tick(minf(dt,.1))
		if state=="ready":
			portrait.animate(minf(dt,.1))
			portrait.center_portrait()
		else:
			if (state=="play" or show_impact) and id in ACTOR_GAMES:game.pose()
			if show_impact:
				portrait.sync_items(dt)
			else:portrait.performance.update(portrait,id,game,minf(dt,.1),state=="over")
	queue_redraw()

func fetch_parts():
	var editing=state=="lobby" and (lobby.editing_hair() or lobby.hair.expanded)
	var need=Parts.missing(account,editing)
	parts.remember(account)
	if not parts.busy:
		if not need.is_empty():
			lobby.cancel_gestures()
			parts.fetch(need)
	elif parts.active.is_empty() and not parts.failed:
		parts.close()
		lobby.refresh()
		if lobby.editing_hair():lobby.hair.focus(lobby)

func _input(e):
	if e is InputEventKey and e.keycode==KEY_ESCAPE and (OS.has_feature("android") or (exit_card and exit_card.visible)):
		if e.pressed and not e.echo:device_back()
		get_viewport().set_input_as_handled()
		return
	if exit_card and exit_card.visible:
		exit_card.handle(e)
		get_viewport().set_input_as_handled()
		return
	if parts.busy:
		# Only the retry button works until the files are here.
		var press=(e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed)
		if press and parts.failed and parts.Notice.RETRY.has_point(to_local(e.position)):
			parts.fetch(Parts.missing(account,lobby.editing_hair() or lobby.hair.expanded))
		return
	if updater and updater.visible:
		updater.handle(e)
		get_viewport().set_input_as_handled()
		return
	if notebook and notebook.choosing:
		if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed:notebook.select_legacy(to_local(e.position))
		elif e is InputEventScreenTouch and e.pressed:notebook.select_legacy(to_local(e.position))
		elif e is InputEventKey and e.pressed and e.keycode==KEY_ENTER:notebook.select_legacy(Vector2(160,340))
		return
	if e is InputEventKey and not e.echo:
		var k=e.keycode
		if e.pressed:
			if k==KEY_F11:
				toggle_fullscreen()
			elif k==KEY_ESCAPE or k==KEY_P:
				back()
			elif state in ["lobby","menu"] and k>=KEY_0 and k<=KEY_9:
				choose((page*10 if state=="menu" else 0)+(k-KEY_0+9)%10)
			elif state=="menu" and k in [KEY_LEFT,KEY_RIGHT]:page=posmod(page+(1 if k==KEY_RIGHT else -1),4)
			elif k==KEY_ENTER and wait<=0:
				if state=="promotion":advance_reward()
				elif state=="locked":close_lock()
				elif state=="lobby":state="menu"
				elif next_cube():click(Vector2(180,480)+layout.split)
				elif state in ["ready","over"]:start()
				elif state=="paused":unpause()
			elif state=="play":
				if k==KEY_SPACE and id in [0,7]:game.down(Vector2.ZERO)
				else:game.key(k)
		elif k==KEY_SPACE and state=="play" and id==0:game.up(Vector2.ZERO)
	elif e is InputEventMouseButton:
		var p=to_local(e.position)
		if e.button_index==MOUSE_BUTTON_LEFT:
			touch(99,p,e.pressed)
		elif not layout.safe.has_point(p):return
		elif state=="menu" and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			page=clampi(page+(1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1),0,3)
		elif state=="lobby" and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var strength=e.factor if e.factor>0.0 else 1.0
			var steps=strength if e.button_index==MOUSE_BUTTON_WHEEL_UP else -strength
			lobby.wheel(p,steps)
	elif state=="lobby" and e is InputEventPanGesture:
		var p=to_local(e.position)
		if layout.safe.has_point(p):lobby.wheel(p,-e.delta.y,false)
	elif state=="lobby" and e is InputEventMagnifyGesture:
		var p=to_local(e.position)
		if layout.safe.has_point(p):lobby.magnify(p,e.factor)
	elif e is InputEventMouseMotion:
		move(99,to_local(e.position))
	elif e is InputEventScreenTouch:
		if state=="lobby" and e.canceled:lobby.cancel_gestures()
		elif state=="play" and e.canceled and active==e.index:
			game.cancel()
			contacts.clear()
			active=-1
		else:touch(e.index,to_local(e.position),e.pressed)
	elif e is InputEventScreenDrag:
		move(e.index,to_local(e.position))

func choose(i):
	last_choice=i
	page=floori(i/10.)
	id=i
	if account.game_locked(i):
		locked_origin="collection" if state=="collection" else "menu"
		state="locked"
		beep(262)
		return
	fresh_games.erase(i)
	state="ready"
	lobby.mood.reset()
	lobby.mood.react(lobby.mood.CURIOUS if i in [2,3,4,5] else lobby.mood.CONTENT,1.15)
	prepare_portrait()
	beep(520)

func touch(idx,p,pressed):
	if pressed and not layout.safe.has_point(p):return
	if state=="lobby":
		lobby.touch(idx,p,pressed)
		return
	if pressed:
		if state!="play":
			if wait<=0:click(p)
			return
		if active==-1 and layout.pause_area().has_point(p):
			pause()
			return
		if layout.wide:
			if layout.play_button(false).has_point(p):
				toggle_audio()
				return
			if not layout.FIELD.has_point(p):return
		elif not Rect2(0,0,360,640).has_point(p):return
		if active!=-1:
			if id==4:
				contacts[idx]=p
				game.orbit()
			return
		active=idx
		pointer=p
		contacts[idx]=p
		game.down(p)
	else:
		contacts.erase(idx)
		if state=="play" and active==idx:
			active=-1
			game.up(p)
			contacts.clear()

func move(idx,p):
	if state=="lobby":
		lobby.drag(idx,p)
		return
	if state!="play" or not contacts.has(idx):return
	var delta=p-contacts[idx]
	contacts[idx]=p
	if id==4 and contacts.size()>1:
		game.drag(p,delta/contacts.size())
	elif active==idx:
		game.drag(p,delta)
	pointer=p

func tile(i):return layout.tile(i)
func tab_rect(i):return layout.tab(i)
func option(i):
	if id==4:return Rect2(Vector2(24+105*(i%3),286+40*floori(i/3.0))+layout.split,Vector2(101,36))
	var w=312.0/MODES[id].size()
	return Rect2(Vector2(24+i*w,341)+layout.split,Vector2(w-4,44))
func next_cube():
	return id==4 and state=="over" and modes[4]<8
func toggle_audio():
	muted=not muted
	save()
	beep()
func click(p):
	if state=="souvenirs":
		souvenirs.select(self,p)
		return
	if state=="directory":
		directory.select(self,p)
		return
	if state=="promotion":
		if TierUI.ACTION.has_point(p):advance_reward()
		return
	if state=="locked":
		if TierUI.ACTION.has_point(p):close_lock()
		elif TierUI.HOME.has_point(p):home()
		return
	if state=="collection":
		Collection.select(self,p)
		return
	if state=="menu":
		if layout.collection_button().has_point(p):
			state="collection"
			beep()
			return
		if layout.home_button().has_point(p):
			home()
			return
		if layout.mute_button().has_point(p):
			toggle_audio()
			return
		for j in 4:
			if tab_rect(j).has_point(p):
				page=j
				beep(510)
		for i in range(page*10,page*10+10):
			if tile(i).has_point(p):choose(i)
		return
	if state=="ready" and MODES.has(id):
		for i in MODES[id].size():
			if option(i).has_point(p):
				modes[id]=i
				save()
				beep()
				return
	p-=layout.split
	if not Rect2(0,0,360,640).has_point(p):return
	if p.y>570:
		home()
		return
	if state=="over" and souvenirs.summary!="":
		if souvenirs.REPORT.has_point(p):
			souvenirs.open(self,"over")
			return
		if souvenirs.PAIR.has_point(p):
			leave_round()
			choose(souvenirs.partner(id))
			return
		if p.y>=522 and not souvenirs.LIST.has_point(p):return
	if next_cube() and Rect2(24,458,312,52).has_point(p):
		modes[4]+=1
		save()
		start()
	elif next_cube() and Rect2(24,522,151,48).has_point(p):
		start()
	elif Rect2(24,458,312,52).has_point(p):
		if state=="paused":unpause()
		else:start()
	elif Rect2(24,522,312,48).has_point(p):
		state="menu"
		leave_round()
		beep(392)
	elif state=="paused" and Rect2(24,390,312,52).has_point(p):start()

func box(x,y,w,h,c):draw_rect(Rect2(x,y,w,h),c)
func txt(s,x,y,size=15,c=TEXT,align=0,strong=false,canvas=self):
	var f=bold if strong else font
	var st=str(s)
	var w=f.get_string_size(st,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	canvas.draw_string(f,Vector2(round(x-w*(align+1)/2.0),round(y+(f.get_ascent(size)-f.get_descent(size))/2)),st,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)
func button(rect,label,accent=false,offset=Vector2.ZERO):
	if state in ["menu","ready","paused","play","over"]:
		DisplayUI.control(self,rect,label,accent,offset)
		return
	draw_rect(rect,ACCENT if accent else SOFT)
	var p=rect.get_center()
	txt(label,p.x,p.y,15,BG if accent else TEXT,0,true)
func symbol(p,i,r):
	var c=COLORS[i]
	if i==0:draw_circle(p,r,c)
	elif i==1:box(p.x-r*.83,p.y-r*.83,r*1.66,r*1.66,c)
	elif i==2:draw_colored_polygon([p+Vector2(0,-r),p+Vector2(r,r*.85),p+Vector2(-r,r*.85)],c)
	elif i==3:draw_colored_polygon([p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r,p+Vector2.LEFT*r],c)
	elif i==4:draw_arc(p,r*.78,0,TAU,32,c,r*.38,true)
	else:
		box(p.x-r,p.y-r*.28,2*r,r*.56,c)
		box(p.x-r*.28,p.y-r,.56*r,2*r,c)

func _draw():
	if blocked or booting:return
	if notebook and notebook.choosing:
		notebook.draw_choice()
		return
	if is_web and state!=web_screen:
		web_screen=state
		print("GOLMOK_SCREEN ",state," ",id)
	draw_rect(layout.bounds().grow(1),layout.BACK)
	if state in ["menu","lobby"] or (state=="play" and not layout.wide):
		var panel=Rect2(-minf(layout.spread,120.),layout.safe.position.y,360+2*minf(layout.spread,120.),layout.safe.size.y)
		if state=="menu":panel=layout.safe
		elif layout.wide:panel=Rect2(0,0,360,640)
		draw_rect(panel,BG)
	elif state=="collection":
		draw_rect(layout.safe,BG)
	elif not layout.wide:
		box(0,0,360,640,BG)
	if state=="lobby":
		lobby.paint()
		return
	if lobby.motion.visible:lobby.motion.leave()
	if state=="souvenirs":
		souvenirs.draw(self)
		return
	if state=="directory":
		directory.draw(self)
		return
	if state=="promotion":
		TierUI.reward(self)
		return
	if state=="locked":
		TierUI.locked(self)
		return
	if state=="collection":
		Collection.draw(self)
		return
	if state=="menu":
		DisplayUI.menu(self)
		return
	if state=="play" or show_impact:
		game.paint()
		for f in fx:draw_circle(f[0],2.3,f[2])
		var points=game.points() if id>=10 else str(game.score)+" 점"
		if id==4:points="%.2f 초"%(game.time if game.moves else 0.0)
		if id==9:points="%d  :  %d"%[game.score,game.cpu]
		if layout.wide:
			DisplayUI.landscape_play(self,points)
			return
		layout.mask(self,Rect2(0,0,360,640),layout.BACK)
		var inset=minf(layout.spread,64.)
		box(-inset,-layout.pad,360+2*inset,84+layout.pad,PANEL)
		box(-inset,576,360+2*inset,64+layout.pad,PANEL)
		draw_set_transform(Vector2(0,layout.hud_offset()))
		var tint=Palette.cover(id)
		box(4,6,72,72,tint)
		HandProps.draw(self,Rect2(4,6,72,72))
		txt(NAMES[id],83,23,16,TEXT,-1,true)
		if game.lives>0:
			for i in 3:draw_circle(Vector2(240+i*17,24),6,RED if i<game.lives else SOFT)
		box(310,5,44,38,Palette.PAPER)
		box(83,41,209,1,SOFT)
		for x in [326,335]:box(x,17,4,15,Palette.INK)
		var available=345-83-10-bold.get_string_size(points,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x
		var status_size=13
		while status_size>10 and font.get_string_size(game.status,HORIZONTAL_ALIGNMENT_LEFT,-1,status_size).x>available:status_size-=1
		txt(points,83,61,19,tint,-1,true)
		txt(game.status,345,61,status_size,TEXT,1)
		draw_set_transform(Vector2.ZERO)
		if layout.pad>=42:
			var y=84+layout.hud_offset()*.5
			box(16,84+layout.hud_offset(),328,1,SOFT)
			txt("개인 최고 기록",16,y,13,MUTED,-1)
			txt(measure(id,record(id)),344,y,14,GOLD,1,true)
		var gap=layout.pad*.5
		if game.course:
			DisplayUI.fit(self,game.course,180,594+gap*.84,336,15 if gap>12 else 14,tint,true)
			DisplayUI.fit(self,game.hint,180,620+gap*1.16,336,14 if gap>12 else 13,MUTED)
		else:DisplayUI.fit(self,game.hint,180,606+gap,336,15 if gap>12 else 14,MUTED)
		return
	if layout.wide:
		DisplayUI.split_screen(self)
	else:
		DisplayUI.banner(self)
		txt("로비로",180,601,15,ACCENT,0,true)
		if account.pending()>0:draw_circle(Vector2(212,597),4,RED)
		if state=="over":
			DisplayUI.result(self,180)
			if previous and last and id>=10:
				txt("이전 최고   "+measure(id,previous),180,401,13,MUTED)
			elif previous and last:
				var diff=last[0]-previous[0]
				txt("이전 최고 대비  "+("%+.3f초"%(diff/1000.0) if id==4 else "%+d"%diff),180,401,13,MUTED)
		else:
			var select_cube=id==4 and state=="ready"
			DisplayUI.guide(self,180,select_cube)
			if state=="ready":
				if select_cube:txt("섞기 횟수 선택    ·    %d / 9단계"%(modes[4]+1),180,263,14,ACCENT)
				if MODES.has(id):
					for i in MODES[id].size():button(option(i),MODES[id][i],modes[id]==i)
				DisplayUI.best_strip(self,425 if select_cube else 414)
				var legacy="%d/%d"%[id,modes[id]]
				if id not in [0,4] and records.has(legacy):
					txt("이전 규칙 최고    "+measure(id,records[legacy]),180,315 if MODES.has(id) else 364,13,MUTED)
				if id==0 and records.has("0/0"):
					txt("이전 코스 최고    "+measure(0,records["0/0"]),180,365,13,MUTED)
			else:button(Rect2(24,390,312,52),"처음부터")
	draw_set_transform(layout.split)
	if next_cube():
		button(Rect2(24,458,312,52),"다음 단계   ·   "+MODES[4][modes[4]+1]+" 섞기",true,layout.split)
		button(Rect2(24,522,151,48),"다시 하기",false,layout.split)
		button(Rect2(185,522,151,48),"목록으로",false,layout.split)
		return
	button(Rect2(24,458,312,52),{"ready":"시작","paused":"계속하기","over":"다시 하기"}[state],true,layout.split)
	if state=="over" and souvenirs.summary!="":
		draw_rect(souvenirs.REPORT,PANEL)
		DisplayUI.fit(self,souvenirs.summary+"  ›",180,432,300,14,GOLD,true)
		button(souvenirs.PAIR,NAMES[souvenirs.partner(id)]+"  ›",false,layout.split)
		button(souvenirs.LIST,"목록으로",false,layout.split)
	else:button(Rect2(24,522,312,48),"목록으로",false,layout.split)
