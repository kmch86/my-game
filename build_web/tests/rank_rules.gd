extends SceneTree

func _initialize():
	call_deferred("verify")

func verify():
	var a=load("res://Main.tscn").instantiate()
	a.test=true
	root.add_child(a)
	a.set_process(false)
	var cases=[]
	for i in a.GAMES.size():
		a.id=i
		for mode in a.MODES.get(i,["기본"]).size():
			a.modes[i]=mode
			var base=[2,1,1] if i==35 else [20,5]
			var variations=[[1,0,2],[2,2,1],[2,1,2],[0,-1,0]] if i==35 else [[21,4],[19,6],[20,6],[20,4]]
			for other in variations:
				cases.append([a.tag(i),base,other,a.better(other,base)])
	print("RANK_RULES "+JSON.stringify(cases))
	a.queue_free()
	quit()
