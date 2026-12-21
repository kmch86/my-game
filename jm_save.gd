extends RefCounted

# Only the game's own fields cross the notebook boundary. Membership and the
# opaque student ID stay out of the save payload and score summary.
const FORMAT=1
const LIMIT=48000
const Profile=preload("res://profile.gd")

static func number(n,low=0,high=2147483647):
	return (n is int or n is float) and n>=low and n<=high and int(n)==n

static func integers(values,low,high,count=-1):
	if not values is Array or (count>=0 and values.size()!=count):return false
	for i in values.size():
		if not number(values[i],low,high):return false
		values[i]=int(values[i])
	return true

static func ids(values,limit):
	if not values is Array or values.size()>limit or not integers(values,0,limit-1):return false
	var seen={}
	for id in values:
		if seen.has(id):return false
		seen[id]=true
	return true

static func player(raw):
	if not raw is Dictionary:return {}
	var d=Profile.new().data
	for field in d:
		if not raw.has(field):return {}
		d[field]=raw[field]
	for field in ["sex","skill","coins","xp","rounds","fish","gallery"]:
		if not number(d[field]):return {}
		d[field]=int(d[field])
	if d.sex>1 or d.skill>2 or d.fish>7 or d.gallery>15:return {}
	if not d.retro is bool or not d.outfit is bool:return {}
	if not ids(d.owned,Profile.ITEMS.size()) or not ids(d.claimed,Profile.REWARDS.size()) or not ids(d.played,40):return {}
	if not integers(d.builds,0,5,2) or not integers(d.stats,0,2147483647,10) or not integers(d.ranks,1,3,3):return {}
	if not d.styles is Array or d.styles.size()!=2:return {}
	for sex in 2:
		var s=d.styles[sex]
		if not s is Dictionary or not number(s.get("hair"),0,Profile.HAIR_COUNTS[sex]-1) or not number(s.get("belt_rank"),0,4):return {}
		if not integers(s.get("colors"),0,12,4) or not integers(s.get("slots"),-1,Profile.Kit.FIRST_LOOK-1,10):return {}
		for j in [0,1,3]:
			if s.colors[j]>=Profile.PALETTES[j].size():return {}
		for j in 10:
			var id=s.slots[j]
			if id>=0 and Profile.ITEMS[id][2]!=j:return {}
			if id<0 and j in [3,4]:return {}
		d.styles[sex]={"hair":int(s.hair),"belt_rank":int(s.belt_rank),"colors":s.colors,"slots":s.slots}
	return d

static func board(raw,a):
	if not raw is Dictionary or not raw.get("mute") is bool or not raw.get("records") is Dictionary:return {}
	if not integers(raw.get("modes"),0,8,a.GAMES.size()):return {}
	for i in raw.modes.size():
		if raw.modes[i]>0 and (not a.MODES.has(i) or raw.modes[i]>=a.MODES[i].size()):return {}
	if raw.records.size()>200:return {}
	var pattern=RegEx.create_from_string("^(?:(?:v3/|arc1/)?([0-9]{1,2})/[0-9]|runner/2)$")
	for key in raw.records:
		if not key is String:return {}
		var found=pattern.search(key)
		if not found:return {}
		var id=int(found.get_string(1))
		var row=raw.records[key]
		if id>=40 or not integers(row,-2147483647,2147483647,3 if id==35 else 2):return {}
		if id==35 and row[0] not in [0,1,2]:return {}
	var peak=raw.get("game_tier",-1)
	if not number(peak,-1,7):peak=-1
	return {"records":raw.records,"modes":raw.modes,"mute":raw.mute,"game_tier":int(peak)}

static func decode(value,a):
	if not value is Dictionary:return {}
	var raw=value.get("data",value)
	if not raw is Dictionary or raw.get("jm_format",FORMAT)!=FORMAT:return {}
	if JSON.stringify(raw).length()>LIMIT:return {}
	var data=player(raw)
	if not data:return {}
	var scores={}
	if raw.has("arcade"):
		scores=board(raw.arcade,a)
		if not scores:return {}
	var stamp=raw.get("updated_ms",0)
	var day=raw.get("bonus_day",0)
	if not number(stamp,0,9007199254740991) or not number(day,0,99999999):return {}
	return {"data":data,"arcade":scores,"stamp":int(stamp),"day":int(day)}

static func encode(a,stamp,day):
	var data=a.account.data.duplicate()
	data.owned=a.account.saved_owned()
	data.jm_format=FORMAT
	data.updated_ms=stamp
	data.bonus_day=day
	data.arcade={"records":a.records,"modes":a.modes,"mute":a.muted,"rules":3}
	if a.account.member and a.account.game_tier>=0:data.arcade.game_tier=a.account.game_tier
	var achievements=[]
	for i in a.account.data.claimed:
		if achievements.size()<60:achievements.append(a.account.goal(i))
	var best=[]
	for i in a.GAMES.size():
		var row=a.record(i)
		if row:best.append({"g":a.NAMES[i],"s":row[0]})
	var rec={"lv":a.account.level(),"coins":data.coins,"played":data.rounds,"best":best,"ach":achievements}
	return {"data":data,"rec":rec}
