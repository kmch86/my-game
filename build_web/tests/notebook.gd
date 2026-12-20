extends SceneTree
# Run only in an isolated test profile.
var errors=0
var checks=0
class Parent:
	var packet={}
	var snapshot=""
	func read():return JSON.stringify(packet)
	func local():return snapshot
	func cache(value):snapshot=value
	func info(_a,_b,_c):pass
	func save(_x):pass
	func photo(_x):pass
	func problem(_x):pass
func check(ok,title):
	checks+=1
	if not ok:
		errors+=1
		print("FAIL ",title)
func _initialize():call_deferred("run")
func run():
	if OS.get_environment("GOLMOK_TEMP_TEST")!="1" or FileAccess.file_exists("user://player.cfg") or FileAccess.file_exists("user://scores.cfg") or FileAccess.file_exists("user://player.moved"):
		printerr("Run with the isolated profile in check.py")
		quit(2)
		return
	var a=load("res://Main.tscn").instantiate()
	a.test=true
	root.add_child(a)
	a.set_process(false)
	var Codec=load("res://jm_save.gd")
	var Link=load("res://jm_link.gd")
	var link=Link.new()
	root.add_child(link)
	var p=a.account
	var b=Parent.new()
	link.bridge=b
	b.packet={"kid":"b00000000000","att":{"today":true},"tier":{"i":2,"n":"파이터"},"bday":false,"save":null,
		"belt":{"jj":{"name":"회색띠","color":"#909090","stripe":"#ffffff","gr":4}}}
	check(link.prepare(a),"prepare")
	check(p.FILE=="user://player_b00000000000.cfg" and a.score_path=="user://scores_b00000000000.cfg","paths")
	link.load_game()
	check(p.belt_id()==54 and p.worn().has("K45"),"uniform")
	check(not p.equip(53) and not p.equip(54),"no manual switch")
	a.lobby.act("belt_rank",4)
	check(p.appearance().belt_rank==0,"rank locked")
	check(not p.equip(42) and not p.buy(42) and not p.owned(42+0),"tier")
	check(not p.equip(58+11) and not p.owned(58+11),"bundle lock")
	check(p.equip(17),"threshold")
	check(link.award(20261220) and not link.award(20261220) and link.award(20261221),"one per day")
	check(p.data.coins==140,"balance")
	for i in a.GAMES.size():
		a.choose(i)
		a.start()
		a.finish("test",a.game.result(),true)
		a.home()
	p.data.claimed=[0,1,2]
	p.data.fish=7
	p.data.gallery=15
	for i in a.MODES:
		for mode in a.MODES[i].size():
			a.modes[i]=mode
			a.records[a.tag(i)]=[25,14]
	var saved=Codec.encode(a,121322,20261221)
	check(saved.rec.ach.size()==3 and saved.rec.best.size()==40 and saved.rec.played==40,"summary")
	check(JSON.stringify(saved.data).length()<=48000,"cap")
	var parsed=Codec.decode(JSON.parse_string(JSON.stringify(saved.data)),a)
	check(parsed and parsed.data==p.data and parsed.arcade.records==a.records and parsed.arcade.modes==a.modes,"round trip")
	for i in 9:
		var d=saved.data.duplicate(true)
		match i:
			0:d.styles[1].slots[0]=1000
			1:d.styles[0].colors[3]=32
			2:d.styles[1].hair=200
			3:d.ranks=[200]
			4:d.arcade.modes[7]=2
			5:d.arcade.records["arc1/35/0"]=[8,0,0]
			6:d.arcade.records["v3/8/0"]=["malformed",1]
			7:d.jm_format=99
			8:d.extra="x".repeat(48000)
		check(not Codec.decode(d,a),"bad data "+str(i))
	if parsed:
		link.local_exists=true
		p.updated_ms=121330
		p.data.coins=800
		link.remote=parsed
		link.load_game()
		check(p.data.coins==800 and link.needs_upload,"local newer")
		parsed=Codec.decode(JSON.parse_string(JSON.stringify(saved.data)),a)
		parsed.stamp=121335
		parsed.data.coins=900
		link.remote=parsed
		link.load_game()
		check(p.data.coins==900 and p.updated_ms==121335,"remote newer")
	var old=Codec.Profile.new()
	old.data.coins=222
	old.save()
	link.find_legacy()
	check(link.choosing,"legacy requires consent")
	link.active=true
	link.select_legacy(Vector2(160,400))
	check(p.data.coins==222 and FileAccess.file_exists("user://player.moved"),"transfer")
	link.find_legacy()
	check(not link.choosing,"no second transfer")
	print("NOTEBOOK ",checks," checks, ",errors," failures, all modes ",JSON.stringify(saved.data).length()," chars")
	a.queue_free()
	link.queue_free()
	await process_frame
	quit(1 if errors else 0)
