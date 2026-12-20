extends RefCounted

# The score panel is a miniature of the action, independent of the board's
# hit areas. Resolve both hands with the same camera as the character.
static func draw(a,r):
	var v=a.portrait
	a.draw_texture_rect(v.get_texture(),r,false)
	var track=v.performance
	if not track.sport or track.finishing or not track.key:return
	if track.data_for(track.key).phase!=3:return
	var l=v.grip(".L",r)
	var h=v.grip(".R",r)
	var c=(l+h)*.5
	var scale=r.size.x/100.
	var k=track.key
	var f=track.frame
	var white=a.TEXT
	var gold=a.GOLD
	var red=a.RED
	var tip
	match track.mode:
		"fishing":
			tip=l+Vector2(23,-22)*scale
			a.draw_line(h,tip,gold,2.5*scale,true)
			a.draw_line(tip,tip+Vector2(5,36)*scale,white,scale,true)
			a.draw_circle(h+Vector2.DOWN*3*scale,4*scale,a.SOFT)
			a.draw_circle(h,2.3*scale,white)
		"hoops":
			if k==&"Hoop_Shoot" and f>=track.marker(k,"release"):return
			c+=Vector2(0,-4)*scale
			a.draw_circle(c,7.6*scale,a.BG)
			a.draw_circle(c,6.6*scale,a.ACCENT)
			a.draw_line(c-Vector2(6,0)*scale,c+Vector2(6,0)*scale,a.BG,scale)
			a.draw_line(c-Vector2(0,6)*scale,c+Vector2(0,6)*scale,a.BG,scale)
		"archery":
			var up=l+Vector2(-7,-22)*scale
			var down=l+Vector2(-7,22)*scale
			var nock=h if k!=&"Bow_Release" else l-Vector2(7,0)*scale
			a.draw_polyline(PackedVector2Array([up,l,down]),gold,2.6*scale,true)
			a.draw_polyline(PackedVector2Array([up,nock,down]),white,scale,true)
			if k!=&"Bow_Release":a.draw_line(h,l+Vector2(6,0)*scale,white,1.5*scale,true)
		"darts":
			if f>=track.marker(k,"release"):return
			a.draw_line(h-Vector2(4,0)*scale,h+Vector2(8,0)*scale,white,2*scale)
			a.draw_circle(h-Vector2(4,0)*scale,2.5*scale,red)
		"bowling":
			if k==&"Bowl_Roll" and f>=track.marker(k,"release"):return
			a.draw_circle(h,6.6*scale,a.COLORS[3])
			for d in [Vector2(-2,-2),Vector2(2,-2),Vector2.DOWN]:a.draw_circle(h+d*scale,scale,a.BG)
		"golf":
			var contact=f-track.marker(k,"impact")
			tip=Vector2(c.x+clampf(contact*.56,-11.,11.)*scale,r.end.y-7*scale)
			a.draw_line(c,tip,white,1.7*scale,true)
			a.draw_line(tip-Vector2(3,0)*scale,tip+Vector2(3,0)*scale,gold,3*scale)
			if contact<0.:a.draw_circle(r.position+Vector2(44,93)*scale,2.2*scale,white)
		"punch":
			for hand in [h,l]:
				a.draw_circle(hand,5.5*scale,a.BG)
				a.draw_circle(hand,4.5*scale,red)
				a.draw_circle(hand-Vector2(1,2)*scale,1.4*scale,white)
		"pool":
			var hit=track.marker(&"Pool_Stroke","impact")
			tip=l+Vector2(5,0)*scale
			if k==&"Pool_Stroke":tip.x+=clampf((f-hit)*.8,-10.,4.)*scale
			a.draw_line(h-h.direction_to(l)*15*scale,tip,gold,2.*scale,true)
			if k!=&"Pool_Stroke" or f<hit:a.draw_circle(l+Vector2(8,0)*scale,3.2*scale,white)
