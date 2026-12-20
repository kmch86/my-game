extends RefCounted

# The whole inventory scrolls together. A press only selects on release.
const COLUMNS=6
const TILE=48.
const PITCH=56.
const STEP=55.
const ROWS=4
const HEIGHT=TILE+(ROWS-1)*STEP
const DRAG_THRESHOLD=6.
const AREA=Rect2(0,362,360,HEIGHT+12)
const STRIP=Rect2(16,368,TILE+(COLUMNS-1)*PITCH,HEIGHT)
const TRACK=Rect2(350,368,3,HEIGHT)
var area=AREA
var strip=STRIP
var track=TRACK
var row_step=STEP
var visible_rows=ROWS
var hit_height=TILE
var items=[]
var offset=0.
var target=0.
var limit=0.
var settle_time=0.
var pointer=-1
var origin=Vector2.ZERO
var start_offset=0.
var dragging=false
var on_track=false
var pressed_item=-1

func populate(ids,selected=-1):
	cancel()
	if items!=ids:
		items=ids
		limit=maxi(0,ceili(float(items.size())/COLUMNS)-visible_rows)*row_step
		target=0.
	reveal(selected)
	offset=target

func reveal(selected):
	var index=items.find(selected)
	if index<0:return
	var row=floori(float(index)/COLUMNS)
	target=clampf(target,(row-visible_rows+1)*row_step,row*row_step)

func first_visible():
	return floori(roundf(offset)/row_step)*COLUMNS

func visible_end(first):
	return mini(items.size(),first+(visible_rows+1)*COLUMNS)

func tile_rect(index):
	var x=strip.position.x+(index%COLUMNS)*PITCH
	var y=strip.position.y+floori(float(index)/COLUMNS)*row_step-roundf(offset)
	return Rect2(x,y,TILE,hit_height)

func item_at(p):
	if strip.has_point(p):
		var row=floori((p.y-strip.position.y+roundf(offset))/row_step)
		var index=row*COLUMNS+floori((p.x-strip.position.x)/PITCH)
		if index<items.size() and tile_rect(index).has_point(p):return items[index]
	return -1

func thumb():
	if limit<=0:return Rect2()
	var span=track.size.y
	var height=maxf(24.,span*span/(span+limit))
	var y=track.position.y+(span-height)*offset/limit
	return Rect2(track.position.x,y,track.size.x,height)

func settle(value):return snappedf(value,row_step)

func tick(dt):
	if pointer!=-1:return
	if settle_time>0.:
		settle_time=maxf(0.,settle_time-dt)
		if settle_time==0.:target=settle(target)
	if offset==target:return
	offset=lerpf(offset,target,1.-exp(-24.*dt))
	if absf(offset-target)<.35:offset=target

func wheel(steps):
	if pointer==-1 and limit>0.:
		target=clampf(target-steps*row_step,0.,limit)
		settle_time=.14

func begin(id,p):
	pointer=id
	origin=p
	start_offset=offset
	pressed_item=item_at(p)
	on_track=limit>0 and track.grow(5.).has_point(p)
	dragging=on_track
	if on_track and not thumb().grow(5.).has_point(p):
		var height=thumb().size.y
		offset=clampf((p.y-track.position.y-height*.5)*limit/(track.size.y-height),0.,limit)
		start_offset=offset

func drag(p):
	if not dragging and origin.distance_to(p)<DRAG_THRESHOLD:return
	dragging=true
	var delta=p.y-origin.y
	var ratio=limit/(track.size.y-thumb().size.y) if on_track else -1.
	offset=clampf(start_offset+delta*ratio,0.,limit)

func release(p):
	drag(p)
	var selected=-1
	if not dragging and pressed_item==item_at(p):selected=pressed_item
	cancel()
	if selected>=0:reveal(selected)
	return selected

func cancel():
	target=settle(offset if pointer!=-1 else target)
	settle_time=0.
	pointer=-1
	pressed_item=-1
	dragging=false
	on_track=false
