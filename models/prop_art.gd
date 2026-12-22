extends RefCounted
# Pre-rendered Blender props in playfield coordinates. Keep the board in 2D.
const FRUIT=[
	preload("res://models/props/cherry.png"),
	preload("res://models/props/strawberry.png"),
	preload("res://models/props/mandarin.png"),
	preload("res://models/props/apple.png"),
	preload("res://models/props/pear.png"),
	preload("res://models/props/peach.png"),
	preload("res://models/props/melon.png"),
	preload("res://models/props/watermelon.png")
]
const PIN=preload("res://models/props/bowling_pin.png")
const GOLF=preload("res://models/props/golf_ball.png")
const BAG=preload("res://models/props/punching_bag.png")
const GRIP=preload("res://models/props/grip.png")
const HOOPS=preload("res://models/props/basketball.png")
const BOWL=preload("res://models/props/bowling_ball.png")
const PLATE=preload("res://models/props/plate.png")
const DART=preload("res://models/props/dart.png")
const POST=preload("res://models/props/post.png")
const GATE=preload("res://models/props/gate.png")
const STAR=preload("res://models/props/star.png")
const CRATE=preload("res://models/props/crate.png")

const BOARD=preload("res://models/props/backboard.png")
const NET=preload("res://models/props/net.png")
const CUE=preload("res://models/props/cue_stick.png")
const ARROW=preload("res://models/props/arrow.png")
const SHIP=preload("res://models/props/ship.png")
const BASKET=preload("res://models/props/basket.png")
const FLOAT=preload("res://models/props/float.png")
const BALLS=[
	preload("res://models/props/cue_0.png"),
	preload("res://models/props/cue_1.png"),
	preload("res://models/props/cue_2.png"),
	preload("res://models/props/cue_3.png")
]
const FISH=[
	preload("res://models/props/fish_mint.png"),
	preload("res://models/props/fish_blue.png"),
	preload("res://models/props/fish_gold.png")
]
const ENEMIES=[
	preload("res://models/props/enemy_red.png"),
	preload("res://models/props/enemy_purple.png"),
	preload("res://models/props/enemy_gold.png")
]

static func at(a,texture,p,size,angle=0.,alpha=1.):
	if angle==0.:
		a.draw_texture_rect(texture,Rect2(p-size*.5,size),false,Color(1,1,1,alpha))
	else:
		a.draw_set_transform(p,angle)
		a.draw_texture_rect(texture,Rect2(-size*.5,size),false,Color(1,1,1,alpha))
		a.draw_set_transform(Vector2.ZERO)

static func fruit(a,kind,p,r,angle=0.):
	var texture=FRUIT[kind]
	var dims=texture.get_size()
	var size=Vector2(2*r,clampf(2*r*dims.y/dims.x,1.9*r,2.4*r))
	at(a,texture,p+Vector2.UP*(size.y*.5-r),size,angle)
