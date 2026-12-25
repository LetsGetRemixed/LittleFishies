extends Control

const River = preload("res://world/river.gd")
const HOME = preload("res://art/home.svg")
const INK := Color("503932")
const LAND := Color("acc878")
const SCALE := 3.0
var river:River
var outings
var d:Dictionary

func project(pos:Vector2) -> Vector2:
	return (pos-river.pos)*SCALE+size*.5

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),LAND)
	var s := floori(-river.pos.y)
	var poly := PackedVector2Array()
	var banks := []
	for side in [-1,1]:
		var bank := PackedVector2Array()
		for j in range(-44,45,2):
			# Water continues past the harbor floats behind the cottage.
			var along := clampf(s+j*side,-27.,River.END)
			bank.append(project(River.point(along,side*River.width(along))))
		poly.append_array(bank)
		banks.append(bank)
	draw_colored_polygon(poly,Color("60b9c0"))
	for bank in banks:
		draw_polyline(bank,Color("f6df98"),5,true)
		draw_polyline(bank,Color("649859"),1.5,true)
	var mouth := project(River.point(River.START))
	var span := Vector2.RIGHT * River.width(River.START) * SCALE
	draw_dashed_line(mouth-span,mouth+span,Color("fff3bd"),2.5,5.)
	for a in River.ISLANDS:
		var p := project(River.point(a[0],a[1]))
		draw_circle(p,a[2]*SCALE+1.,Color("f6df98"),true,-1,true)
		draw_circle(p,a[2]*SCALE-1.5,LAND,true,-1,true)
		if a == River.COTTAGE_ISLAND:
			draw_texture_rect(HOME, Rect2(p-Vector2(12,12),Vector2(24,24)), false)
		else:
			draw_circle(p,a[2]*SCALE*.53,Color("63965a"))
	for along in River.BRIDGES:
		var p := project(River.point(along))
		var v := Vector2.RIGHT*River.width(along)*SCALE
		draw_line(p-v,p+v,Color("ac7550"),5)
		draw_dashed_line(p-v,p+v,Color("ffdca3"),3,3.)
	if d.boat < 3:
		var gate := project(River.point((d.boat+1)*River.LENGTH))
		draw_dashed_line(gate-Vector2(60,0),gate+Vector2(60,0),Color("eb6148"),4,5)
	for i in River.HOLES.size():
		var at := project(River.location(i))
		draw_circle(at,7,INK)
		draw_circle(at,5,Color("ffca4d") if d.explored.has(i) else Color("fff9e6"))
		draw_circle(at,2,INK)
	if outings:
		for i in 5:
			if not outings.available(d.zone,i): continue
			var p := project(outings.location(d.zone,i))
			draw_circle(p,8,INK)
			draw_circle(p,6,Color("57ecd8" if i==4 else "fff6cc" if i==3 else "ffda48"))
			if i==4:
				draw_rect(Rect2(p-Vector2(2,4), Vector2(4,8)),INK)
			else:
				draw_circle(p+Vector2(2,-1),1.7,INK)
				draw_circle(p+Vector2(6,2),2.5,Color("ff822d"))
	if river.waypoint>=0 or river.objective!=Vector2.INF:
		var flag:=size*.5
		var trail:=PackedVector2Array([flag])
		for point in river.course:
			var delta := project(point)-size*.5
			flag = size*.5+delta.limit_length(size.x*.43)
			trail.append(flag)
			if delta.length()>=size.x*.43: break
		if trail.size()>1: draw_polyline(trail,Color("fff9d8"),2.5,true)
		draw_circle(flag,10,INK)
		draw_circle(flag,8,Color("ffcd4a"))
		draw_circle(flag,4,INK)
	var arrow := PackedVector2Array()
	for v in [Vector2(13,0),Vector2(-9,9),Vector2(-5,0),Vector2(-9,-9),Vector2(13,0)]:
		arrow.append(size*.5+v.rotated(-river.heading))
	draw_polyline(arrow,INK,5,true)
	draw_colored_polygon(arrow,Color("ff714a"))

