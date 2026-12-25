extends Control

var progress := 0.0


func _init():
	size = Vector2(1440, 810)
	mouse_filter = MOUSE_FILTER_IGNORE


func sweep(t: float):
	progress = t
	queue_redraw()


func _draw():
	# Move the whole band together so its foam edges never intersect offscreen.
	var travel := smoothstep(.04, .49, progress) + smoothstep(.51, .96, progress)
	var top := size.y + 80 - (size.y + 215) * travel
	var bottom := top + size.y + 270
	if top > size.y + 44 or bottom < -44:
		return
	var band := PackedVector2Array()
	for edge in 2:
		for i in 81:
			var u := (i if edge == 0 else 80 - i) / 80.0
			var phase := TAU * (u * 2.2 + progress * .85) + edge
			var y := top if edge == 0 else bottom
			y += 33 * sin(phase) + 11 * sin(phase * 2.5)
			band.append(Vector2(u * size.x, y))
	draw_colored_polygon(band, Color("fff9e6"))
	for i in band.size():
		band[i].y += 10 if i < 81 else -10
	draw_colored_polygon(band, Color("a7f2df"))
	var colors := PackedColorArray()
	for i in band.size():
		band[i].y += 25 if i < 81 else -25
		colors.append(Color("4acdc6") if i < 81 else Color("087996"))
	draw_polygon(band, colors)

	# Bubbles drift inside the moving band, never over the revealed game.
	for i in 30:
		var x := fposmod(i * 379.0, size.x) + 16 * sin(i + progress * 5)
		var y := lerpf(top + 90, bottom - 90, fposmod(i * .618, 1.0))
		y += 28 * (.5 - progress)
		var p := Vector2(x, y)
		var r := 5.0 + (i % 5) * 3
		draw_circle(p, r, Color("d8fff32d"))
		draw_arc(p, r, 0, TAU, 32, Color("d8fff382"), 2, true)
		draw_circle(p - Vector2(.32, .4) * r, r * .21, Color("fff9e6cf"))
