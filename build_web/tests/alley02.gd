extends SceneTree
# Smoke test of the alley props and the original timing/physics under deterministic input.
var a
var bad=0
var traces=[]
var shots=OS.get_environment("SHOTS")
func check(ok,label):
	if not ok:
		printerr("FAIL ",label)
		bad+=1
func snap(label):
	a.queue_redraw()
	await process_frame
	await process_frame
	if not shots.is_empty() and DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(shots+"/"+label+".png")
func _initialize():call_deferred("run")
func run():
	a=load("res://Main.tscn").instantiate()
	a.test=true
	root.add_child(a)
	a.muted=true
	a.set_process(false)
	await process_frame
	for id in [0,2,3,5,6,7,10,14,17]:
		a.choose(id)
		await snap("ready"+str(id))
		a.start()
		var g=a.game
		check(a.state=="play",str(id))
		for n in 480:
			if a.state!="play":break
			var pt=Vector2(71+n%200,215)
			if n%55==4:g.down(pt)
			if n%55==12:g.drag(pt+Vector2(98,6),Vector2(98,6))
			if n%55==21:g.up(pt+Vector2(98,6))
			if a.state!="play":break
			a._process(1./60)
			if n%30==0:traces.append([id,n,g.score,g.lives,g.result(),g.status])
			if n==70 or (n==15 and id==2) or (n==337 and id==0):
				await snap(str(id)+"_"+str(n))
		traces.append([id,a.state,a.account.data.rounds,g.score,g.time,g.result(),a.account.data.coins])
		if a.state=="play":a.finish("테스트 종료",g.result(),true)
		a.show_impact=false
		await snap("end"+str(id))
		a.home()
		await process_frame
	a.souvenirs.open(a,"lobby")
	await snap("album")
	for item in a.souvenirs.entries.values():
		item.got=true
		item.star=true
	await snap("gold")
	a.home()
	if not shots.is_empty() and DisplayServer.get_name()!="headless":
		for size in [Vector2i(360,640),Vector2i(360,840),Vector2i(1100,640)]:
			root.size=size
			await create_timer(.22).timeout
			for id in [0,2,3,5,6,7,10,14,17]:
				a.choose(id)
				a.start()
				var g=a.game
				for i in 10:a._process(.05)
				if id==10:g.targets={1:[1.1,false,.25],5:[1.2,true,.4]}
				if id==17:g.angle=17.
				if id==2:g.down(Vector2(328,360))
				if id==0:
					g.objects[0].x=g.distance+195
					g.objects[0].mark=g.distance+147
				if id==6:g.items=[{"p":Vector2(112,300),"v":Vector2.ZERO,"c":a.COLORS[2],"r":21,"bad":false},{"p":Vector2(244,245),"v":Vector2.ZERO,"c":a.RED,"r":21,"bad":true}]
				await snap("%d_%d_%d"%[size.x,size.y,id])
				a.home()
				await process_frame
			a.souvenirs.open(a,"lobby")
			await snap("book"+str(size.y)+str(size.x))
			a.home()
	if OS.get_environment("TRACE")!="":
		var file=FileAccess.open(OS.get_environment("TRACE"),FileAccess.WRITE)
		file.store_string(JSON.stringify(traces))
		file.close()
	print("ALLEY TEST ",bad," failed, ",traces.size()," checkpoints")
	quit(bad)
