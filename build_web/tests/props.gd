extends SceneTree
# Detached smoke test. Run on an imported project with --script build_web/tests/props.gd.
# Set SHOTS to an existing directory to capture composed test fixtures.
var a
var fails=0
func _initialize():call_deferred("run")
func check(ok,label):
	if not ok:
		printerr("FAIL ",label)
		fails+=1
func snap(tag):
	a.queue_redraw()
	await process_frame
	await process_frame
	if DisplayServer.get_name()!="headless" and OS.get_environment("SHOTS")!="":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("SHOTS")+"/"+tag+".png")
func run():
	a=load("res://Main.tscn").instantiate()
	a.test=true
	root.add_child(a)
	a.muted=true
	a.set_process(false)
	await process_frame
	for id in a.GAMES.size():
		a.choose(id)
		a.start()
		var g=a.game
		check(a.state=="play","start")
		for n in 10:a._process(.016)
		match id:
			0:
				g.objects.clear()
				for k in 3:g.objects.append({"x":g.distance+121+k*82,"kind":k,"width":[29,16,27][k],"height":[18,82,19][k],"mark":g.distance+80+k*82})
			1:
				for n in 26:a._process(.08)
				g.shield=0
				g.enemies.clear()
				for k in 3:g.enemies.append({"kind":k,"age":1.,"aim":Vector2.ZERO,"p":Vector2(80+k*99,218),"r":17 if k==1 else 11,"hp":3})
			16:
				g.hooked=true
				g.species=2
				g.stable=.5
			18:
				for n in 11:a._process(.08)
			31:
				g.hit=Vector2(201,311)
			39:
				g.down(g.pos[0])
				g.drag(g.pos[0]+Vector2(20,85),Vector2.ZERO)
			3:
				for k in 8:
					var pt=[Vector2(46,538),Vector2(82,535),Vector2(58,482),Vector2(123,481),Vector2(172,514),Vector2(97,396),Vector2(255,387),Vector2(266,490)][k]
					g.fruits.append(g.Ball.new(pt,k))
			6:
				for n in 15:a._process(.06)
			32:
				g.hit=g.C+Vector2(20,50)
				g.lock=10
		await snap(str(id))
		if id in [30,33,35]:
			check(a.ball_view!=null,"ball")
			if id==30:
				g.down(g.pos)
				g.up(g.pos+Vector2(12,94))
			elif id==33:
				g.down(g.pos)
				g.up(g.pos+Vector2(0,-170))
			else:
				g.down(g.BALL)
				g.up(g.zone(0).get_center())
			for n in 8:a._process(.02)
			await snap(str(id)+"moving")
			a.pause()
			var ball=a.ball_view
			a.start()
			check(a.ball_view==ball,"reuse")
		a.home()
		check(a.ball_view==null,"cleanup")
		await process_frame
	a.state="collection"
	a.account.data.fish=7
	await snap("fish")
	print("PROP TEST DONE ",fails," / ",a.GAMES.size())
	quit(fails)
