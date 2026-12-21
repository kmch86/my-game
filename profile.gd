extends RefCounted

signal saved
var FILE="user://player.cfg"
var member={}
var belt={}
var bonus_day=0
# This is the highest observed notebook tier, independent of XP and belt.
var game_tier=-1
var promoted_from=-1
const GAME_TIERS=[
	0,0,0,0,0,0,0,0,0,0,
	0,2,2,1,2,1,3,4,1,0,
	0,2,3,6,5,4,3,4,0,1,
	0,4,2,3,6,5,0,5,1,7]

func access_tier():
	return 7 if not member else maxi(game_tier,int(member.tier.i))

func game_locked(id):
	return GAME_TIERS[id]>access_tier()

func game_count():
	var tier=access_tier()
	var n=0
	for value in GAME_TIERS:
		if value<=tier:n+=1
	return n

func sync_tier(cached,cloud):
	promoted_from=-1
	if not member:return false
	var prior=maxi(game_tier,maxi(cached,cloud))
	game_tier=maxi(prior,int(member.tier.i))
	if prior>=0 and prior<game_tier:promoted_from=prior
	return cloud!=game_tier

var updated_ms=0
const UNLOCKS={19:1,17:2,42:3,55:4,52:5,56:6,18:7}

func tier_needed(i):
	if not member:return 0
	if i<Kit.FIRST_LOOK:return UNLOCKS.get(i,0)
	var needed=0
	for part in Kit.SETS[i-Kit.FIRST_LOOK]:
		if not granted.has(part):needed=maxi(needed,UNLOCKS.get(part,0))
	return needed

func tier_locked(i):
	return not member.is_empty() and not granted.has(i) and member.tier.i<tier_needed(i)

func belt_id():
	return -1 if not belt else (54 if belt.jj else 53)

func bind_member(info):
	member=info
	belt={}
	for style in ["mma","jj","hap"]:
		if info.belt.get(style):
			belt=info.belt[style].duplicate()
			belt.jj=style=="jj"
			break

func align_uniform():
	if not member:return false
	var changed=false
	for style in data.styles:
		var slots=style.slots
		# Looks are saved as equipped parts. An intact granted look may
		# retain its locked parts without granting them as standalone items.
		var covered={}
		for id in granted:
			if id<Kit.FIRST_LOOK:continue
			var parts=Kit.SETS[id-Kit.FIRST_LOOK]
			if parts.all(func(part):return ITEMS[part][2]==9 or slots[ITEMS[part][2]]==part):
				for part in parts:covered[part]=true
		for j in slots.size():
			var item=slots[j]
			if j!=9 and item>=0 and not covered.has(item) and not owned(item):
				slots[j]=DEFAULTS[j]
				changed=true
		var synced=belt_id() if slots[8]>=0 else -1
		if slots[9]!=synced:
			slots[9]=synced
			changed=true
	return changed

const Kit=preload("res://fight_kit.gd")
const PARTS=["상의","하의","머리색","피부","체형","헤어"]
const HAIR_COUNTS=[159,49]
# Entries 0–5 retain the original save IDs. Each library adds seven authored dyes.
const HAIR_SWATCHES=[
	["434c60","874932","d3ad7a","cfdae9","983249","8e61af","228a8d"],
	["573225","902744","edc077","e7e0f4","b494e3","ed829e","18737e"]]
const SHAPES=["-100","-50","기본","+30","+60","+100"]
const SLOTS=["머리","얼굴","등","상의","하의","신발","손","정강이","도복","띠","세트"]
const DEFAULTS=[-1,-1,-1,6,7,-1,-1,-1,-1,-1]
const BASE_STYLE={"slots":DEFAULTS,"colors":[0,0,0,0],"belt_rank":0,"hair":0}
const PALETTES=[
	["f9f9f5","26b6a5","ee6251","ffb534","977ada","384560"],
	["203250","2a8d94","bb4349","526bc2","834480","181b24"],
	["171d30","49323a","a75235","edb36a","6550a0","c1cfde"],
	["ffc997","ffdbba","de986c","c07955","945638","663c30"]]
# Mesh, name, slot, price, description, tip, immutable notebook key.
# Preserve legacy numeric save IDs. Never rename or recycle published keys.
const ORIGINAL=[
	["Phones","헤드폰",0,0,"노란 이어패드가 귀를 감싸는 헤드폰이에요.","안경이나 선글라스와 함께 쓸 수 있어요.","headphones"],
	["Star","별핀",0,-1,"앞머리 한쪽에 꽂는 금빛 별 모양 핀이에요.","어두운 머리색에 별이 더 선명하게 보여요.","star_pin"],
	["Crown","왕관",0,-1,"붉은 보석으로 장식한 작은 금빛 왕관이에요.","머리 위에 얹어 얼굴을 가리지 않아요.","crown"],
	["Specs","안경",1,0,"얇고 둥근 테에 투명한 렌즈를 끼웠어요.","헤드폰과 함께 써도 눈매가 잘 보여요.","glasses"],
	["Shades","선글라스",1,60,"짙은 푸른빛 렌즈의 원형 선글라스예요.","안경과 같은 부위에 착용해요.","sunglasses"],
	["Pack","백팩",2,80,"주황색 몸판에 남색 앞주머니를 달았어요.","미리보기에서 가방 뒷면을 볼 수 있어요.","backpack"],
	["Ribtank","민소매",3,0,"어깨가 드러나는 기본 운동용 민소매예요.","다른 상의를 해제하면 이 옷으로 돌아와요.","tank_top"],
	["Trackshorts","반바지",4,0,"옆선을 따라 줄무늬가 들어간 반바지예요.","다른 하의를 해제하면 이 옷으로 돌아와요.","shorts"],
	["Tee","반팔 티",3,0,"가슴에 두 줄을 넣은 반팔 티셔츠예요.","색을 바꿔도 가슴의 배색은 그대로예요.","tshirt"],
	["Jersey","농구 저지",3,0,"등번호 07을 새긴 민소매 농구 저지예요.","농구 팬츠와 맞춰 입으면 한 벌이 돼요.","basketball_jersey"],
	["Tights","레깅스",4,0,"반바지 안에 긴 레깅스를 겹쳐 입어요.","발목의 민트색 줄이 운동화 위로 보여요.","leggings"],
	["Hoops","농구 팬츠",4,0,"무릎까지 내려오는 넉넉한 농구 팬츠예요.","옆선과 밑단에 붉은 줄이 들어가요.","basketball_shorts"],
	["Sneakers","운동화",5,0,"파란색과 흰색을 조합한 낮은 운동화예요.","레깅스와 신으면 발목 장식이 잘 보여요.","sneakers"],
	["HighTops","하이탑",5,0,"발목까지 감싸는 빨간 하이탑 운동화예요.","농구 팬츠의 붉은 줄과 색을 맞췄어요.","high_tops"]]
const ITEMS=ORIGINAL+Kit.ITEMS
const KEY=6
static var item_by_key=key_index(ITEMS)

static func key_index(items):
	var ids={}
	for id in items.size():
		var key=items[id][KEY]
		assert(not ids.has(key),"Duplicate notebook item key: "+key)
		ids[key]=id
	return ids

# Grants are session entitlements. Only independently earned IDs are serialized.
var granted={}
var grant_only={}

func saved_owned():
	if grant_only.is_empty():return data.owned
	return data.owned.filter(func(id):return not grant_only.has(id))

func restore_player(restored):
	# A replacement snapshot contains only earned items, even if a previous
	# snapshot on this device had the same IDs as temporary grants.
	grant_only.clear()
	granted.clear()
	data=restored
	index_owned()

func apply_grants(keys):
	data.owned=saved_owned()
	granted.clear()
	grant_only.clear()
	index_owned()
	if member and keys is Array:
		for key in keys:
			if not key is String:continue
			var id=item_by_key.get(key,-1)
			if id<0 or granted.has(id):continue
			granted[id]=true
			if not owned_flags[id]:
				grant_only[id]=true
				data.owned.append(id)
				owned_flags[id]=1
	indexed_count=data.owned.size()
	return align_uniform()

func earn(id):
	if id not in data.owned:data.owned.append(id)
	grant_only.erase(id)

const TALENTS=["동전 수집","빠른 성장","기록 도전"]
const CONDITIONS=["게임 한 판 완료","게임 3종 완료","게임 10종 완료","세 부위에 장비 착용"]
const GOALS=["러너에서 200점","슈팅에서 100점","버블 2단계 도달","과일 합치기 50점","큐브 한 문제 완성","매치 3에서 500점","한 획에 과일 3개","줄넘기 5회 연속","스네이크 길이 8칸","핑퐁 한 경기 승리"]
const NEED=[200,100,2,50,1,500,3,5,8,1]
const REWARDS=[0,45,0,40,25,25,30,25,35,30,30,25,25,40]
var data={
	"sex":0,"retro":true,"owned":[0,3],"builds":[2,2],
	"styles":[BASE_STYLE.duplicate(true),BASE_STYLE.duplicate(true)],
	"coins":100,"xp":0,"skill":0,"ranks":[1,1,1],"played":[],
	"stats":[0,0,0,0,0,0,0,0,0,0],"claimed":[],"outfit":false,"rounds":0,"fish":0,"gallery":0}
var reward=""
var test=false
# Keep save IDs in the existing array. Ownership is append-only during play.
var owned_flags=PackedByteArray()
var indexed_count=-1
var indexed_list
func index_owned():
	owned_flags.resize(ITEMS.size())
	owned_flags.fill(0)
	for id in data.owned:
		if id>=0 and id<ITEMS.size():owned_flags[id]=1
	indexed_list=data.owned
	indexed_count=data.owned.size()


func setup(is_test,records,create=true):
	test=is_test
	var conf=ConfigFile.new()
	if not test and conf.load(FILE)==OK:
		for key in data.keys():data[key]=conf.get_value("player",key,data[key])
		if member:game_tier=clampi(int(conf.get_value("link","game_tier",-1)),-1,7)
		bonus_day=conf.get_value("link","bonus_day",0)
		updated_ms=conf.get_value("link","updated_ms",0)
		if not conf.has_section_key("player","styles"):
			import_shared_style(conf)
		for sex in 2:
			var style=data.styles[sex]
			var n=int(style.get("hair",0))
			style.hair=n if n>=0 and n<HAIR_COUNTS[sex] else 0
			if style.colors[2] not in range(13):style.colors[2]=0
		return
	# Prior local scores count as evidence of play. No retroactive currency.
	for key in records:
		var parts=key.split("/")
		var id=-1
		if key=="runner/2":id=0
		elif (key.begins_with("v3/") or key.begins_with("arc1/")) and parts.size()==3:id=int(parts[1])
		elif parts.size()==2 and parts[0].is_valid_int():id=int(parts[0])
		if id>=0 and id<40 and records[key].size()>=2:track(id,records[key])
	data.rounds=data.played.size()
	if create:save()

func import_shared_style(conf):
	# Up to 0.6.0 both characters wore the same outfit. Keep the hidden
	# layers under a gi as well, and never share mutable arrays between them.
	var old=BASE_STYLE.duplicate(true)
	var gear=DEFAULTS.slice(0,3)
	if conf.get_value("player","tank_shorts",false):
		gear=conf.get_value("player","gear",gear)
		old.colors=conf.get_value("player","colors",old.colors)
	var clothes=conf.get_value("player","clothes",DEFAULTS.slice(3,6))
	var extras=conf.get_value("player","extras",DEFAULTS.slice(6))
	old.slots=gear+clothes+extras
	old.belt_rank=conf.get_value("player","belt_rank",0)
	data.styles=[old,old.duplicate(true)]

func save(notify=true):
	if test:return
	if member and notify:updated_ms=maxi(updated_ms+1,int(Time.get_unix_time_from_system()*1000))
	var cfg=ConfigFile.new()
	cfg.set_value("player","tank_shorts",true)
	for key in data:cfg.set_value("player",key,saved_owned() if key=="owned" else data[key])
	if member:
		cfg.set_value("link","game_tier",game_tier)
		cfg.set_value("link","updated_ms",updated_ms)
		cfg.set_value("link","bonus_day",bonus_day)
	cfg.save(FILE)
	if notify:saved.emit()

func track(id,values):
	if id not in data.played:data.played.append(id)
	if not values or id>=10:return
	var value=values[0]
	if id in [2,6]:value=values[1]
	if id in [4,9]:value=1
	data.stats[id]=maxi(data.stats[id],value)

func finish(id,values,best):
	var previous_level=level()
	track(id,values)
	data.rounds+=1
	var xp=20
	var coins=10
	var rank=data.ranks[data.skill]
	match data.skill:
		0:coins+=rank*3
		1:xp+=rank*8
		2:
			if best:coins+=rank*10
	data.coins+=coins
	data.xp+=xp
	reward="+%d 코인    +%d XP"%[coins,xp]
	if level()>previous_level:reward+="    Lv. %d 달성"%level()
	save()

func level():return 1+int(data.xp/100)

func appearance():return data.styles[data.sex]

func hair_color(n):
	return Color(PALETTES[2][n] if n<6 else HAIR_SWATCHES[data.sex][n-6])

func colors():
	var palette=appearance().colors
	var out=[]
	for i in 4:
		if palette[i]==0:out.append(null)
		elif i==2:out.append(hair_color(palette[i]))
		else:out.append(Color(PALETTES[i][palette[i]]))
	return out

func shape():return data.builds[data.sex]

func outfit(item=-1):
	# The saved shirt and shorts remain underneath a gi until it is removed.
	var slots=DEFAULTS.duplicate() if item>=Kit.FIRST_LOOK else appearance().slots.duplicate()
	if item>=Kit.FIRST_LOOK:
		for id in Kit.SETS[item-Kit.FIRST_LOOK]:slots[ITEMS[id][2]]=id
	elif item>=0:
		var slot=ITEMS[item][2]
		if slot in [3,4]:
			slots[8]=-1
			slots[9]=-1
		if slot==8 and slots[8]<0:slots[9]=54
		if slot==9 and slots[8]<0:slots[8]=50
		slots[slot]=item
	if member:slots[9]=belt_id() if slots[8]>=0 else -1
	return slots

func equipped(preview=-1):
	var slots=outfit(preview)
	if slots[8]>=0:
		slots[3]=-1
		slots[4]=-1
	return slots

func worn(preview=-1):
	var names=[]
	for item in equipped(preview):
		if item>=0:names.append(ITEMS[item][0])
	return names

func owned(i):
	if i<0 or i>=ITEMS.size():return false
	if tier_locked(i):return false
	if ITEMS[i][3]==0:return true
	if indexed_count!=data.owned.size() or not is_same(indexed_list,data.owned):index_owned()
	return owned_flags[i]!=0
func wearing(i):
	if i<0 or i>=ITEMS.size():return false
	if i>=Kit.FIRST_LOOK:return equipped()==equipped(i)
	var slots=appearance().slots
	var slot=ITEMS[i][2]
	if (slot==3 or slot==4) and slots[8]>=0:return false
	return slots[slot]==i
func equipped_count():
	var slots=equipped()
	var count=0
	for slot in slots.size():
		if slots[slot]>=0 and slots[slot]!=DEFAULTS[slot]:count+=1
	return count
func equip(i):
	if not owned(i) or (member and ITEMS[i][2]==9):return false
	var slot=ITEMS[i][2]
	var slots=outfit(i)
	if wearing(i):
		if slot==10:slots=DEFAULTS.duplicate()
		elif i==DEFAULTS[slot]:return false
		else:
			slots[slot]=DEFAULTS[slot]
			if slot==8:slots[9]=-1
	appearance().slots=slots
	if equipped_count()>=3:data.outfit=true
	save()
	return true

func buy(i):
	if tier_locked(i) or (member and ITEMS[i][2]==9):return false
	var cost=ITEMS[i][3]
	if owned(i) or cost<0 or cost>data.coins:return false
	data.coins-=cost
	earn(i)
	return equip(i)

func skill_text(i):
	var rank=data.ranks[i]
	return ["매 판 코인 +%d"%(rank*3),"매 판 경험치 +%d"%(rank*8),"최고 기록 달성 시 코인 +%d"%(rank*10)][i]
func cost(i):return [0,50,100,0][data.ranks[i]]
func upgrade(i):
	var price=cost(i)
	if not price or data.coins<price:return false
	data.coins-=price
	data.ranks[i]+=1
	save()
	return true

func goal(i):return CONDITIONS[i] if i<4 else GOALS[i-4]
func needed(i):return [1,3,10,3][i] if i<4 else NEED[i-4]
func progress(i):
	match i:
		0:return data.rounds
		1,2:return data.played.size()
		3:return 3 if data.outfit else mini(3,equipped_count())
	return data.stats[i-4]
func ready(i):return i not in data.claimed and progress(i)>=needed(i)
func pending():
	var n=0
	for i in REWARDS.size():
		if ready(i):n+=1
	return n
func prize(i):
	if i==0:return "별핀"
	if i==2:return "왕관"
	return "%d 코인"%REWARDS[i]
func claim(i):
	if not ready(i):return false
	data.claimed.append(i)
	if i==0:earn(1)
	elif i==2:earn(2)
	else:data.coins+=REWARDS[i]
	save()
	return true
