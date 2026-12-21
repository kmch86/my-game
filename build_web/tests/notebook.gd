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
	test_grants(Codec,a)
	await test_tiers(Codec,a)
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
	p.game_tier=7 # Exercise the full score codec with all games available.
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


func test_grants(codec,app):
	var p=codec.Profile.new()
	p.test=true
	var first=app.account
	app.account=p
	var list=p.ITEMS.duplicate()
	list.reverse()
	var reversed=p.key_index(list)
	var pattern=RegEx.create_from_string("^[a-z0-9_]{1,40}$")
	check(p.item_by_key.size()==p.ITEMS.size(),"unique keys")
	for i in p.ITEMS.size():
		var k=p.ITEMS[i][p.KEY]
		check(pattern.search(k)!=null and p.item_by_key[k]==i and reversed[k]==list.size()-1-i,"stable key "+k)
	p.apply_grants(["backpack"])
	check(not p.owned(5),"standalone unaffected")
	p.bind_member({"tier":{"i":0},"belt":{"mma":{"name":"test"}}})
	check(p.buy(4),"buy before grant")
	var keys=["sunglasses","backpack","star_pin","boxing_gloves_leather","gi_reinforced","unknown","backpack",null,1,{}]
	p.apply_grants(keys)
	p.apply_grants(keys)
	check(p.data.owned.size()==7 and p.data.owned.count(5)==1,"dedup and unknown")
	check(p.owned(17) and p.owned(58) and not p.owned(18),"tier and subset")
	for sex in 2:
		p.data.sex=sex
		check(p.equip(17) and p.equip(52) and p.equip(5),"equip both")
		check(p.appearance().slots[9]==53 and not p.equip(54),"automatic belt")
	p.data.rounds=1
	check(p.claim(0) and p.data.owned.count(1)==1,"earn during grant")
	var raw=codec.encode(app,111,0).data
	check(raw.owned==[0,3,4,1] and not raw.has("grants"),"earned-only wire")
	var restored=codec.decode(JSON.parse_string(JSON.stringify(raw)),app)
	check(not restored.is_empty(),"grant save decodes")
	p.restore_player(restored.data)
	p.apply_grants(keys)
	check(p.wearing(17) and p.wearing(5) and p.wearing(52),"restore with grants")
	check(p.apply_grants([]),"revocation changed outfit")
	check(not p.owned(5) and not p.owned(17) and not p.owned(52) and p.owned(1) and p.owned(4),"revoke only temporary")
	for style in p.data.styles:
		check(style.slots[2]==-1 and style.slots[6]==-1 and style.slots[8]==-1 and style.slots[9]==-1,"remove revoked gear")
	p.apply_grants(["look_gi_black"])
	check(p.equip(66) and not p.align_uniform() and p.wearing(66),"granted outfit")
	p.apply_grants(null)
	check(not p.wearing(66) and not p.owned(66),"missing grants")
	p.apply_grants(["backpack"])
	var legacy=codec.Profile.new().data
	legacy.owned.append(5)
	p.restore_player(legacy)
	p.apply_grants(["backpack"])
	p.apply_grants([])
	check(p.owned(5),"legacy earnings survive")
	app.account=first


func test_tiers(codec,a):
	var original=a.account
	var p=codec.Profile.new()
	p.test=true
	a.account=p
	var expected=[16,21,26,30,34,37,39,40]
	check(p.game_count()==40,"standalone")
	p.bind_member({"tier":{"i":0,"n":"입문"},"belt":{}})
	check(p.sync_tier(-1,-1) and p.promoted_from==-1,"baseline")
	for t in 8:
		p.member.tier.i=t
		p.sync_tier(-1,t-1)
		check(p.game_count()==expected[t],"tier count "+str(t))
		for i in 40:
			a.choose(i)
			if p.GAME_TIERS[i]>t:
				check(a.state=="locked","locked "+str(i))
				a.start()
				check(a.state=="locked" and a.game==null,"start rejected")
			else:check(a.state=="ready","ready")
			a.back()
		if t>0:
			a.show_promotion()
			a.queue_redraw()
			await process_frame
			check(a.state=="promotion" and a.reward_tier==t,"promotion")
			a.click(a.TierUI.ACTION.get_center())
			check(a.state=="lobby","return home")
		p.sync_tier(t,t)
		check(p.promoted_from==-1,"no repeat")
	p.member.tier.i=0
	p.sync_tier(7,3)
	check(p.game_count()==40 and not p.owned(17),"games retained, gear current")
	var raw=codec.encode(a,125,0).data
	check(codec.decode(raw,a).arcade.game_tier==7,"peak persisted")
	raw.arcade.erase("game_tier")
	check(codec.decode(raw,a).arcade.game_tier==-1,"old save")
	# Simulate a separate launch, without badges from the T7 test.
	a.fresh_games.clear()
	p.game_tier=0
	p.member.tier.i=3
	p.sync_tier(0,0)
	a.show_promotion()
	for i in range(1,4):
		check(a.reward_tier==i,"multi-tier page")
		a.advance_reward()
	check(a.state=="lobby" and a.fresh_games.size()==14,"multi-tier total")
	a.state="collection"
	a.modes[25]=0
	a.click(a.Collection.frame(3,a.layout).get_center())
	check(a.state=="locked" and a.modes[25]==0,"collection locked")
	a.back()
	check(a.state=="collection","back to collection")
	a.click(a.Collection.tank(a).get_center())
	check(a.state=="ready" and a.id==16,"fishing unlock")
	a.home()
	a.fresh_games.clear()
	a.account=original
