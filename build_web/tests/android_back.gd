extends SceneTree
var a
var errors=0
var checks=0

func _initialize():call_deferred("run")

func expect(condition,label):
	checks+=1
	if not condition:
		printerr("FAIL ",label)
		errors+=1

func device_back():
	a.last_back_ms=-1000
	a._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)

func tap(point,down,cancel=false):
	var e=InputEventScreenTouch.new()
	e.position=a.to_global(point)
	e.pressed=down
	e.canceled=cancel
	a._input(e)

func run():
	a=load("res://Main.tscn").instantiate()
	a.test=true
	root.add_child(a)
	await process_frame
	expect(not quit_on_go_back,"system quit disabled")
	a.lobby.inspection.step(1,Vector2(180,250))
	device_back()
	expect(a.lobby.inspection.target==1 and not a.exit_card,"reset zoom")
	device_back()
	var card=a.exit_card
	expect(card.visible,"prompt")
	a._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	expect(card.visible,"duplicate")
	if DisplayServer.get_name()!="headless" and OS.get_environment("PREVIEW")!="":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("PREVIEW"))
	var stay=card.STAY.get_center()
	var exit_point=card.EXIT.get_center()
	tap(Vector2(100,547),true)
	tap(exit_point,false)
	expect(card.visible and a.state=="lobby","background")
	tap(exit_point,true)
	tap(exit_point,false,true)
	expect(card.visible,"canceled touch")
	tap(exit_point,true)
	tap(stay,false)
	expect(card.visible,"drag out")
	tap(stay,true)
	tap(stay,false)
	expect(not card.visible,"stay")
	device_back()
	device_back()
	expect(not card.visible,"back dismiss")
	device_back()
	tap(exit_point,true)
	a._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	expect(not card.visible and card.pointer==-1,"focus loss")
	a.lobby.change(2)
	a.lobby.act("catalog",0)
	a.lobby.act("filters",0)
	device_back()
	expect(not a.lobby.wardrobe.filter_menu and a.lobby.wardrobe.catalog,"filters")
	a.lobby.wardrobe.inspected=0
	device_back()
	expect(a.lobby.wardrobe.inspected<0 and a.lobby.wardrobe.catalog,"details")
	device_back()
	expect(not a.lobby.wardrobe.catalog and a.lobby.tab==2,"inventory")
	device_back()
	expect(a.lobby.tab==0 and not card.visible,"home")
	a.state="collection"
	device_back()
	expect(a.state=="menu","collection")
	a.choose(0)
	device_back()
	expect(a.state=="menu","ready")
	a.choose(0)
	a.start()
	device_back()
	expect(a.state=="paused" and a.active==-1 and a.contacts.is_empty(),"pause")
	a._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	expect(a.state=="paused","no resume on duplicate")
	device_back()
	expect(a.state=="play","resume")
	a.finish("test",a.game.result(),true)
	device_back()
	expect(a.state=="menu" and a.game==null,"result")
	device_back()
	expect(a.state=="lobby" and not card.visible,"menu")
	a.souvenirs.open(a,"lobby")
	device_back()
	expect(a.state=="lobby" and not card.visible,"souvenirs")
	var u=load("res://android_update.gd").new()
	a.updater=u
	a.add_child(u)
	device_back()
	u.offer={"forceUpdate":false,"version":"1.0.0","notes":[]}
	u._process(0.)
	expect(not u.visible and card.visible,"no popup stacking")
	device_back()
	a.lobby.motion.progress=1.
	u._process(0.)
	device_back()
	expect(not card.visible and not u.visible,"dismiss update")
	print("BACK TEST ",checks," checks, ",errors," errors")
	if errors:quit(1);return
	device_back()
	tap(exit_point,true)
	tap(exit_point,false)
	await create_timer(.3).timeout
	printerr("FAIL explicit exit")
	quit(1)
