extends Node

# Browser-only. boot.js verifies the parent window and origin before starting
# the engine. A normal launch never reads or writes a student's files.
const Codec=preload("res://jm_save.gd")
const Preview=preload("res://models/preview.gd")
const BONUS=20
const MOVED="user://player.moved"
var bridge
var game
var grants=[]
var remote={}
var snapshot={}
var local_exists=false
var choosing=false
var active=false
var queued=false
var needs_upload=false
var last_look=""
var shot_revision=0
var capturing=false
var legacy
var legacy_scores

func _ready():
	if OS.has_feature("web"):bridge=JavaScriptBridge.get_interface("window").GolmokNotebook

func prepare(app):
	game=app
	var packet=JSON.parse_string(str(bridge.read()))
	if not packet is Dictionary or not packet.has("save"):return false
	if not (packet.get("att") is Dictionary and packet.get("belt") is Dictionary and packet.get("tier") is Dictionary):return false
	var kid=packet.get("kid","")
	if not kid is String or kid.length()!=12 or not RegEx.create_from_string("^[a-f0-9]{12}$").search(kid):return false
	if packet.save!=null:
		remote=Codec.decode(packet.save,app)
		if not remote:return false
	var cached=str(bridge.local())
	if not cached.is_empty():snapshot=Codec.decode(JSON.parse_string(cached),app)
	var p=app.account
	p.FILE="user://player_%s.cfg"%kid
	app.score_path="user://scores_%s.cfg"%kid
	local_exists=FileAccess.file_exists(p.FILE) or FileAccess.file_exists(app.score_path)
	if packet.get("grants") is Array:grants=packet.grants
	packet.erase("grants")
	packet.erase("kid")
	packet.erase("save")
	p.bind_member(packet)
	return true

func load_game():
	var p=game.account
	# Merge this monotonic value independently of the newest save timestamp.
	var cached_peak=snapshot.get("arcade",{}).get("game_tier",-1)
	var cloud_peak=remote.get("arcade",{}).get("game_tier",-1)
	# A fresh device must restore first. A locally newer save may be an
	# unacknowledged write from the previous session.
	if snapshot and (not local_exists or snapshot.stamp>=p.updated_ms):
		apply_save(snapshot)
		local_exists=true
	snapshot.clear()
	if remote and (not local_exists or remote.stamp>p.updated_ms):
		apply_save(remote)
	elif local_exists:needs_upload=not remote or p.updated_ms>remote.stamp
	else:
		needs_upload=true
		if p.belt:
			for style in p.data.styles:style.slots[8]=50
		find_legacy()
	if remote:p.bonus_day=maxi(p.bonus_day,remote.day)
	remote.clear()
	if p.sync_tier(cached_peak,cloud_peak):needs_upload=true
	if p.apply_grants(grants):needs_upload=true

func apply_save(source):
	var p=game.account
	p.restore_player(source.data)
	p.updated_ms=source.stamp
	p.bonus_day=maxi(source.day,p.bonus_day)
	if source.arcade:
		game.records=source.arcade.records
		game.modes=source.arcade.modes
		game.muted=source.arcade.mute

func find_legacy():
	if FileAccess.file_exists(MOVED):return
	if not FileAccess.file_exists("user://player.cfg") and not FileAccess.file_exists("user://scores.cfg"):return
	legacy_scores=ConfigFile.new()
	legacy_scores.load("user://scores.cfg")
	legacy=Codec.Profile.new()
	legacy.setup(false,legacy_scores.get_value("arcade","records",{}),false)
	choosing=legacy.data!=Codec.Profile.new().data or not legacy_scores.get_value("arcade","records",{}).is_empty()

func draw_choice():
	game.draw_rect(game.layout.bounds(),game.BG)
	game.box(15,182,330,271,game.PANEL)
	game.txt("이 기기의 이전 기록",180,218,20,game.TEXT,0,true)
	game.txt("본인이 만든 캐릭터와 기록만 가져오세요.",180,260,14)
	game.txt("한 학생에게만 복사할 수 있습니다.",180,284,14,game.GOLD)
	game.button(Rect2(30,316,300,50),"새로 시작",true)
	game.button(Rect2(30,377,300,50),"내 기록 가져오기")

func select_legacy(pos):
	var copy=Rect2(30,377,300,50).has_point(pos)
	if not copy and not Rect2(30,316,300,50).has_point(pos):return
	if copy:
		if FileAccess.file_exists(MOVED):return
		var marker=FileAccess.open(MOVED,FileAccess.WRITE)
		if not marker:return
		marker.store_string("copied")
		marker.close()
		game.account.restore_player(legacy.data)
		game.account.apply_grants(grants)
		game.load_scores("user://scores.cfg")
		game.souvenirs.refresh(game)
		game.lobby.change(0)
	choosing=false
	legacy=null
	legacy_scores=null
	launch()

static func date_kst():
	var now=Time.get_datetime_dict_from_unix_time(int(Time.get_unix_time_from_system())+9*3600)
	return now.year*10000+now.month*100+now.day

func award(day):
	var p=game.account
	if not p.member.att.today or p.bonus_day>=day:return false
	p.bonus_day=day
	p.data.coins+=BONUS
	return true

func launch():
	if choosing or active:return
	active=true
	var p=game.account
	var bonus=award(date_kst())
	if bonus:
		game.lobby.notice("오늘 출석 보너스  +%d 코인"%BONUS)
		needs_upload=true
	var perks=[]
	for id in p.UNLOCKS:
		if p.member.tier.i>=p.UNLOCKS[id]:perks.append(p.ITEMS[id][1])
	var msg="오늘 출석 보상  +%d 코인 지급 완료"%BONUS if p.member.att.today else "오늘 출석하면 +%d 코인"%BONUS
	bridge.info("도장 띠  ·  "+(p.belt.name if p.belt else "등록 전"),msg,
		"게임 %d / %d종  ·  "%[p.game_count(),game.GAMES.size()]+("등급 1부터 해금" if not perks else ", ".join(perks)))
	# Save the hydrated snapshot locally even if it came from the server.
	game.save(false)
	p.saved.connect(queue_sync)
	p.save(needs_upload)
	if p.promoted_from>=0:game.show_promotion()
	if not needs_upload:
		bridge.cache(JSON.stringify(Codec.encode(game,p.updated_ms,p.bonus_day).data))
		if OS.has_feature("web"):JavaScriptBridge.force_fs_sync()
	request_photo()

func queue_sync():
	if not active or queued:return
	queued=true
	flush.call_deferred()

func flush():
	queued=false
	if not active or not is_instance_valid(game):return
	var p=game.account
	if OS.has_feature("web"):JavaScriptBridge.force_fs_sync()
	var packet=Codec.encode(game,p.updated_ms,p.bonus_day)
	if JSON.stringify(packet.data).length()>Codec.LIMIT:
		bridge.problem("저장 용량을 초과했어요. 기기에서 기록을 확인해 주세요.")
	else:bridge.save(JSON.stringify(packet))
	request_photo()

func request_photo():
	var p=game.account
	var look=JSON.stringify([p.data.sex,p.shape(),p.appearance(),p.data.retro,p.belt])
	if look==last_look:return
	last_look=look
	shot_revision+=1
	if not capturing:capture()

func capture():
	capturing=true
	while active and is_instance_valid(game):
		var token=shot_revision
		await get_tree().create_timer(.16).timeout
		if token!=shot_revision:continue
		if not is_instance_valid(game):break
		# Wait for the character files (web) before posing for the photo.
		if not game.parts.missing(game.account).is_empty():continue
		# The lobby may be rotated, zoomed in or previewing an unowned item.
		# Use only the committed outfit and a neutral, deterministic pose.
		var camera=Preview.new()
		add_child(camera)
		camera.setup()
		var p=game.account
		camera.dress_profile(p,p.worn(),Vector2i(480,640))
		camera.performance.perform(&"Idle_Shift",0.)
		camera.model.rotation=Vector3.ZERO
		camera.model.position=Vector3.ZERO
		camera.model.position.y=-camera.motion.floor_height()
		camera.camera.size=2.12 if p.data.sex==0 else 2.02
		camera.camera.position=Vector3(0,camera.camera.size*.45,6)
		# Dynamic hair weights and custom skins are uploaded on the first
		# draw. Render the settled pose before reading the transparent frame.
		for i in 3:
			camera.sync_items(1./60.)
			await RenderingServer.frame_post_draw
		var image=camera.get_texture().get_image()
		camera.queue_free()
		if token!=shot_revision:continue
		if not image or image.is_empty() or image.get_used_rect().size.y<100:
			bridge.problem("캐릭터를 찍지 못했어요. 수첩을 다시 열어 주세요.")
			break
		var png=image.save_png_to_buffer()
		if png.size()>0 and png.size()<1800000:bridge.photo(Marshalls.raw_to_base64(png))
		break
	capturing=false
