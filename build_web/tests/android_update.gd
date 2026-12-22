extends SceneTree
const U = preload("res://android_update.gd")
var errors = 0
func expect(ok, msg):
	if not ok:
		printerr("FAIL ", msg)
		errors += 1

func _initialize():
	call_deferred("run")

func run():
	var a = load("res://Main.tscn").instantiate()
	a.test = true
	root.add_child(a)
	await process_frame
	var u = U.new()
	a.updater = u
	a.add_child(u)
	var code = ProjectSettings.get_setting("application/config/android_code")
	var data = {"versionCode":code+1,"version":"0.8.0","forceUpdate":false,"notes":["새로운 운동장 소품을 추가했어요","문방구 진열대를 꾸몄어요","게임 플레이를 개선했어요"],"downloadUrl":U.RELEASES+"v0.8.0/Golmok-0.8.0.apk"}
	for raw in ["null","{}","[]","not json"]:
		expect(U.parse_offer(raw, code).is_empty(), raw)
	for pair in [["versionCode",code],["versionCode",code-1],["versionCode",code+0.5],["versionCode","35"],["version","../../path"],["forceUpdate","true"],["notes",[1]],["downloadUrl","https://example.org/app.apk"]]:
		var bad = data.duplicate()
		bad[pair[0]] = pair[1]
		expect(U.parse_offer(JSON.stringify(bad),code).is_empty(),str(pair))
	for pair in [[HTTPRequest.RESULT_TIMEOUT,0],[HTTPRequest.RESULT_SUCCESS,404]]:
		var req = HTTPRequest.new()
		u.add_child(req)
		u.receive(pair[0],pair[1],[],JSON.stringify(data).to_utf8_buffer(),req)
		expect(u.offer.is_empty(), "network failure")
	a.choose(0)
	a.start()
	var request = HTTPRequest.new()
	u.add_child(request)
	u.receive(HTTPRequest.RESULT_SUCCESS,200,[],JSON.stringify(data).to_utf8_buffer(),request)
	await process_frame
	await process_frame
	expect(not u.visible and a.state=="play","play uninterrupted")
	a.home()
	await create_timer(0.65).timeout
	expect(u.visible,"new version")
	if DisplayServer.get_name()!="headless" and OS.get_environment("PREVIEW")!="":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("PREVIEW"))
	var click = InputEventScreenTouch.new()
	click.pressed = true
	click.position = a.to_global(Vector2(100,547))
	a._input(click)
	expect(a.state=="lobby","no click through")
	click.position = a.to_global(U.SKIP.get_center())
	a._input(click)
	expect(not u.visible,"defer")
	data.forceUpdate = true
	u.offer = U.parse_offer(JSON.stringify(data), code)
	u.show()
	a._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	expect(u.visible,"mandatory back")
	print("UPDATE TEST failures ",errors)
	quit(errors)
