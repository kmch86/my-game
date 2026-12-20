extends "res://inventory_grid.gd"

# The overview and the small tray keep independent scroll positions.
# Layout is computed only when the category or its contents change.
var category=-2
var cells=[]
var headings=[]

func _init():
	area=Rect2(0,140,360,451)
	strip=Rect2(16,144,328,438)
	track=Rect2(350,144,3,438)

func arrange(p,section,ids):
	if category==section and items==ids:return
	cancel()
	category=section
	items=ids
	cells.clear()
	headings.clear()
	offset=0.
	target=0.
	var columns=[7,4,7,6,5][section+1]
	var size=[44.,76.,44.,50.,60.][section+1]
	var gap=[4.,10.,4.,8.,8.][section+1]
	var header=[0.,42.,29.,40.,0.][section+1]
	var pitch=(strip.size.x-size)/(columns-1)
	var y=strip.position.y
	var start=0
	while start<items.size():
		var finish=items.size()
		if header>0:
			var slot=p.ITEMS[items[start]][2]
			finish=start+1
			while finish<items.size() and p.ITEMS[items[finish]][2]==slot:finish+=1
			headings.append([p.SLOTS[slot],finish-start,y+header*.5])
			y+=header
		for index in range(start,finish):
			var col=(index-start)%columns
			if col==0 and index>start:y+=size+gap
			cells.append(Rect2(roundf(strip.position.x+col*pitch),y,size,size))
		y+=size
		start=finish
	limit=maxf(0.,y-strip.end.y)

func tile_rect(index):return Rect2(cells[index].position-Vector2(0,roundf(offset)),cells[index].size)

# The layout is row-major with variable header heights. Find the first
# row whose bottom lies below y. This also works in the header gaps.
func first_below(y:float)->int:
	var lo=0
	var hi=cells.size()
	while lo<hi:
		var mid=(lo+hi)>>1
		if cells[mid].end.y<=y:lo=mid+1
		else:hi=mid
	return lo

func first_visible():
	return first_below(strip.position.y+roundf(offset))

func visible_end(first):
	var bottom=strip.end.y+roundf(offset)
	var last=first
	while last<cells.size() and cells[last].position.y<bottom:last+=1
	return last

func item_at(point):
	if not strip.has_point(point):return -1
	var local=point+Vector2(0,roundf(offset))
	for i in range(first_below(local.y),cells.size()):
		if cells[i].position.y>local.y:break
		if cells[i].has_point(local):return items[i]
	return -1

# Section headers have different heights, so do not snap to a fixed row pitch.
func settle(value):return clampf(value,0.,limit)

func reveal(selected):
	var index=items.find(selected)
	if index==-1:return
	var r=cells[index]
	target=clampf(target,r.end.y-strip.end.y,r.position.y-strip.position.y)
