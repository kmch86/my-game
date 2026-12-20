extends RefCounted

# Blender Rig.Expression numbers. This clock is shared between the HUD and the player.
enum {NEUTRAL, TENSE, IRRITATED, ANGRY, FURIOUS, SMIRK, ANNOYED, DISGUST, GRIMACE,
	WORRIED, UNEASY, AFRAID, HORRIFIED, CONTENT, HAPPY, DELIGHT, LAUGH,
	DOWN, GLOOMY, SAD, HEARTBROKEN, ALERT, CURIOUS, SURPRISE, SHOCK}
const CLOSED=[GRIMACE,LAUGH,SAD,HEARTBROKEN]
var rest=NEUTRAL
var reaction=NEUTRAL
var priority=0
var hold=0.
var start=NEUTRAL
var end=NEUTRAL
var progress=1.
var duration=.24
var i=0
var j=0
var brow=0.
var lids=0.
var jaw=0.
var tile=0
var texture
var tile_id=-1
var source
var idle=0.
var glance=0
var taps=0
var tap_window=0.
var authored=false
var signal_id=0
var signal_face=0

func reset(base=NEUTRAL):
	authored=false
	rest=base
	reaction=NEUTRAL
	start=base
	end=base
	progress=1.
	hold=0.
	priority=0
	idle=0.
	tap_window=0.
	sample()

func react(id,seconds=.75,importance=1):
	signal_id+=1
	signal_face=id
	idle=0.
	if hold>0. and importance<priority:return
	if hold>0. and importance==priority:
		# Bursts of rewards should read as one reaction. Only interrupt a settled cue.
		if id==reaction or progress<1. or hold>.35:return
	reaction=id
	priority=importance
	hold=seconds

func tap():
	taps=(taps+1)%5 if tap_window>0. else 0
	tap_window=2.2
	react([CURIOUS,SURPRISE,HAPPY,DELIGHT,LAUGH][taps],.85,3)

func result(game_id,game,won,record):
	# Strong expressions are brief, then settle on a softer face on the score screen.
	var victory=game_id==4 or (game_id==9 and won) or (game_id==8 and game.length==game.CAPACITY)
	if game_id>=10 and won:
		victory=game_id in [22,23,24,25,26,27] or (game_id==35 and game.score>game.cpu)
	var success=victory or record or (game_id>=10 and won and game.score>0 and game_id!=35)
	rest=CONTENT if success else NEUTRAL
	var cue=DOWN
	if success:cue=LAUGH if victory and record else DELIGHT
	elif game_id==9:
		cue=HEARTBROKEN if game.score==4 else SAD
	elif game_id==5:cue=CONTENT if game.score>0 else DOWN
	elif game_id==0:cue=HORRIFIED if game.foot>554 else SHOCK
	elif game_id==7:cue=GLOOMY if game.peak>0 else DOWN
	elif game_id==8:cue=SHOCK
	elif game_id==3:cue=GLOOMY
	elif game_id==1:cue=SURPRISE
	react(cue,1.35 if success else .95,5)

func lobby_tick(dt,home):
	tap_window=maxf(0.,tap_window-dt)
	idle+=dt
	if home and idle>7.5:
		react([CONTENT,CURIOUS,HAPPY,CONTENT][glance],1.25)
		glance=(glance+1)%4
	tick(dt)

func tick(dt):
	if authored:
		authored=false
		sample()
	var target=reaction if hold>0. else rest
	if progress>=1.:
		if end==target:
			hold=maxf(0.,hold-dt)
			if hold==0.:priority=0
			return
		start=end
		var adjacent=absi(start-target) in [1,23]
		end=target if start==0 or target==0 or adjacent else 0
		duration=.32 if start and end else (.16 if priority>=2 or rest!=NEUTRAL else .22)
		progress=0.
	# Finish the current short segment before changing direction. Never jump
	# between two unrelated mouth textures when an event interrupts a pose.
	progress=minf(1.,progress+dt/duration)
	sample()

# Clip-local neutral → target → neutral keys. Keep the normal reaction
# clock running underneath so interrupts never corrupt its transition state.
func track(keys,frame):
	for k in keys:
		if frame<k[0] or frame>k[3]:continue
		var amount=1.
		if frame<k[1]:amount=(frame-k[0])/(k[1]-k[0])
		elif frame>k[2]:amount=(k[3]-frame)/(k[3]-k[2])
		authored=true
		sample(0,int(k[4]),amount)
		return

func sample(from_id=start,to_id=end,u=progress):
	# Same atlas routing and staggered easing as the two Blender armatures.
	i=from_id
	j=to_id
	if i==j:
		i=0
		u=1.
	elif j==0 or (i>0 and j%24+1==i):
		i=to_id
		j=from_id
		u=1.-u
	var s=u*u*(3.-2.*u)
	var middle=s*(1.-s)
	lids=s+.21*middle
	jaw=s-.41*middle
	brow=s+.53*middle
	var steps=16 if i else 9
	var frame=roundi(u*steps)
	if frame==0:tile=i
	elif frame==steps:tile=j
	elif i:tile=25*frame+i
	else:tile=25*(15+frame)+j

func atlas(art):
	if tile==0:return art.Head
	if tile_id!=tile or source!=art.Head:
		var rgb=art.Flow[tile].decompress(160*160*3,FileAccess.COMPRESSION_ZSTD)
		var img=Image.create_from_data(160,160,false,Image.FORMAT_RGB8,rgb)
		if texture==null:texture=ImageTexture.create_from_image(img)
		else:texture.update(img)
		tile_id=tile
		source=art.Head
	return texture
