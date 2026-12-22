# Run against a Godot-imported project with --headless --path . --script build_web/tests/souvenirs.gd
extends SceneTree
var a
var bad=0
func _initialize():call_deferred("run")
func check(ok,label):
	if not ok:
		print("FAIL ",label)
		bad+=1
func tap(p):
	a.touch(1,p,true)
	a.touch(1,p,false)
func snap(n):
	await process_frame
	await process_frame
	if DisplayServer.get_name()!="headless" and OS.get_environment("SNAPS")!="":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("SNAPS")+"/"+n+".png")
func run():
	a=load("res://Main.tscn").instantiate()
	a.test=true
	root.add_child(a)
	a.muted=true
	var b=a.souvenirs
	await snap("home")
	tap(Vector2(258,544+a.layout.pad))
	check(a.state=="souvenirs","lobby entry")
	await snap("empty")
	check(b.entries.size()==6 and not b.entries[6].got,"six")
	var d=a.account.data
	check(b.partner(4)==-1,"unrelated game")
	a.records["v3/6/0"]=[]
	check(not b.entry(a,6).got,"empty record")
	a.records.erase("v3/6/0")
	var before=JSON.stringify(d)
	for lane in 3:
		for j in 2:
			tap(b.halves(a,lane,j).get_center())
			check(a.state=="ready" and a.id==b.LANES[lane][1][j],"game route")
			a.back()
			b.open(a,"lobby")
	check(before==JSON.stringify(d),"no extra rewards")
	tap(b.halves(a,0,0).get_center())
	tap(Vector2(180,480))
	check(a.state=="play","start")
	a.game.largest=2
	a.game.total=9
	a.finish("과일 썰기 종료",[90,2],true)
	a.wait=0.
	await snap("first")
	check(b.entries[6].got and not b.entries[6].star,"draw")
	tap(b.PAIR.get_center())
	check(a.state=="ready" and a.id==3,"partner")
	tap(Vector2(180,480))
	a.finish("테스트",[50,0],true)
	a.wait=0.
	tap(b.REPORT.get_center())
	check(a.state=="souvenirs" and b.entries[3].star,"report")
	await snap("partial")
	tap(b.halves(a,0,0).get_center())
	a.start()
	a.finish("테스트",[30,3],true)
	check(b.entries[6].star and a.record(6)[0]==90,"low scoring stamp")
	a.wait=0.
	tap(b.LIST.get_center())
	check(a.state=="menu","list")
	tap(a.layout.collection_button().get_center())
	await snap("collection")
	tap(a.Collection.book_button(a.layout).get_center())
	check(a.state=="souvenirs","collection entry")
	d.claimed.append(10)
	d.stats[2]=2
	d.stats[5]=500
	d.stats[7]=5
	d.stats[0]=200
	a.records["v3/5/1"]=[500,3]
	a.records["v3/7/0"]=[5,1]
	a.records["2/0"]=[200,2]
	a.records["runner/2"]=[200,500]
	b.refresh(a)
	for id in b.entries:check(b.entries[id].star,"gold "+str(id))
	check(a.modes[5]==0 and b.entries[5].record.contains("도전"),"alt mode")
	await snap("gold")
	a.back()
	check(a.state=="collection","collection return")
	a.home()
	root.size=Vector2i(360,850)
	await create_timer(.35).timeout
	b.open(a,"lobby")
	await snap("tall")
	a.back()
	root.size=Vector2i(1100,640)
	await create_timer(.4).timeout
	b.open(a,"lobby")
	await snap("wide")
	tap(b.halves(a,1,1).get_center())
	tap(Vector2(180,480)+a.layout.split)
	for i in 500:
		if a.state!="play":break
		a._process(.1)
	check(a.state=="over","runner over")
	a.wait=0.
	a.show_impact=false
	await snap("result")
	tap(b.PAIR.get_center()+a.layout.split)
	check(a.state=="ready" and a.id==7,"wide partner")
	a.home()
	a.directory.open(a,3)
	tap(a.directory.card(2).get_center())
	check(a.state=="souvenirs","directory route")
	a.back()
	check(a.state=="directory","directory return")
	print("TEST DONE ",bad)
	quit(bad)
