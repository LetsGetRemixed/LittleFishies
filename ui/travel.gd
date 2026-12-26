extends "res://ui/paper.gd"

const River = preload("res://world/river.gd")
const Atlas = preload("res://ui/river_atlas.gd")
const Progress = preload("res://progress.gd")
const Stock = preload("res://stock.gd")
const REGION := [Color("407c51"), Color("ab532e"), Color("39698a"), Color("584579")]
const LOCK := preload("res://art/lock.svg")
const MAX_ZOOM := 2.8
var main
var d: Dictionary
var river: River
var atlas := Atlas.new()
var overlay := Control.new()
var detail: Control
var board: Panel
var tabs: Array[Button] = []
var bigger: Button
var smaller: Button
var zoom := 1.
var offset := Vector2.ZERO
var selected := -1
var hovered := -1
var drag_origin := Vector2.ZERO
var drag_offset := Vector2.ZERO
var held := false
var dragging := false
var hits: Dictionary = {}
var markers: Array[Vector2] = []
var route := PackedVector2Array()
var cancel: Button


# Every group of four contains the launch followed by the three local fishing holes.
static func hole(id: int) -> int:
	return id - 1 - floori(id / 4.) if id % 4 != 0 else -1


static func marker_for(i: int) -> int:
	return i + 1 + floori(i / 3.)


func location(id: int) -> Vector2:
	if id >= 16:
		return River.pool(id - 16)
	if id % 4 == 0:
		return River.launch_point(floori(id / 4.))
	return River.location(hole(id))


func current() -> int:
	if not main.lake.afloat:
		return d.zone * 4
	if river.spot >= 0:
		return marker_for(river.spot)
	return -1


func nearby() -> int:
	if current() >= 0:
		return current()
	if river.pos.distance_to(River.launch_point(d.zone)) < River.RADIUS:
		return d.zone * 4
	return marker_for(river.nearest)


func setup(controller):
	main = controller
	d = main.d
	river = main.river
	for id in 20:
		markers.append(Atlas.project(location(id)))
	board = window("River map", "map", 1350, 754, main.back)
	var vessel := label(
		board, Stock.BOATS[d.boat], 391, 24, 259, 48, 23, TEAL, true, HORIZONTAL_ALIGNMENT_RIGHT
	)
	cancel = button(board, "Clear marker", 424, 24, 213, 48, clear_marker, CREAM, 21, 22)
	cancel.visible = river.waypoint >= 0
	vessel.visible = not cancel.visible
	cancel.pressed.connect(vessel.show)
	icon(board, "pin", 679, 27, 41)
	label(
		board,
		"%d / 12 holes found" % d.explored.size(),
		727,
		24,
		236,
		48,
		21,
		INK,
		false,
		HORIZONTAL_ALIGNMENT_LEFT
	)
	button(board, "Find my boat", 1004, 24, 224, 48, locate, SEA, 23, 22)
	box(board, 24, 89, 1302, 470, INK, 5)
	var frame: Control = place(board, Control.new(), 27, 92, 1296, 464)
	frame.clip_contents = true
	place(frame, atlas, 0, 0, 1296, 464)
	place(frame, overlay, 0, 0, 1296, 464)
	overlay.mouse_filter = MOUSE_FILTER_STOP
	overlay.draw.connect(draw_points)
	overlay.gui_input.connect(handle_pointer)
	overlay.mouse_exited.connect(func(): hover(-1))
	for z in 4:
		var x := int(Atlas.point(z * River.LENGTH + 51).x - 123)
		var tab := button(frame, "", x, 18, 246, 50, select.bind(z * 4, true), CREAM, 19, 22)
		tabs.append(tab)
		label(tab, Progress.ZONES[z], 14 if z > d.boat else 0, 0, 244, 49, 24, INK, true)
		if z > d.boat:
			icon(tab, "lock", 12, 10, 29)
	smaller = button(frame, "−", 1172, 395, 49, 49, zoom_step.bind(-1), CREAM, 32, 20)
	bigger = button(frame, "+", 1231, 395, 49, 49, zoom_step.bind(1), CREAM, 32, 20)
	smaller.tooltip_text = "Zoom out"
	bigger.tooltip_text = "Zoom in"
	var legend := box(frame, 19, 397, 536, 48, CREAM, 21, 2, INK)
	for i in 4:
		var x: int = [39, 160, 282, 406][i]
		label(
			legend,
			["Your boat", "Harbor", "Found", "Uncharted"][i],
			x,
			0,
			125,
			47,
			18,
			INK,
			false,
			HORIZONTAL_ALIGNMENT_LEFT
		)
	legend.draw.connect(
		func():
			for i in 4:
				var p := Vector2([22, 141, 262, 386][i], 24)
				legend.draw_circle(p, 13, INK, true, -1, true)
				legend.draw_circle(p, 11, [CORAL, TEAL, GOLD, PAPER][i], true, -1, true)
				if i == 0:
					boat(legend, p, .58)
				elif i == 1:
					anchor(legend, p, .68)
				elif i == 2:
					fish(legend, p, .68)
				else:
					centered(legend, p, "?", 17, INK)
	)
	var north := box(frame, 976, 401, 179, 38, CREAM, 18, 2, INK)
	label(north, "Upriver", 11, 0, 95, 37, 19, INK, true)
	north.draw.connect(
		func():
			north.draw_line(Vector2(100, 19), Vector2(160, 19), TEAL, 3., true)
			north.draw_colored_polygon(
				PackedVector2Array(
					[Vector2(164, 19), Vector2(144, 10), Vector2(149, 19), Vector2(144, 28)]
				),
				TEAL
			)
	)
	detail = place(board, Control.new(), 27, 570, 1296, 154)
	select(
		(
			16 + river.waypoint - 12
			if river.waypoint >= 12
			else (marker_for(river.waypoint) if river.waypoint >= 0 else nearby())
		)
	)
	transform_map()


func select(id: int, recenter := false):
	selected = clampi(id, 0, 19)
	if recenter and zoom > 1.:
		offset = Atlas.SIZE * .5 - markers[selected] * zoom
		transform_map()
	var zone := selected - 16 if selected >= 16 else floori(selected / 4.)
	route.clear()
	if zone <= d.boat and selected != current():
		route = river.route.plot(river, location(selected))
	for z in 4:
		var color := GOLD if z == zone else CREAM
		tabs[z].add_theme_stylebox_override("normal", style(color, 22, 3, INK, 3))
	update_detail()
	overlay.queue_redraw()


func update_detail():
	for node in detail.get_children():
		detail.remove_child(node)
		node.queue_free()
	if selected >= 16:
		boss_card(selected - 16)
		return
	var z := floori(selected / 4.)
	var i := hole(selected)
	var locked: bool = z > d.boat
	var known: bool = i < 0 or d.explored.has(i)
	var here := selected == current()
	var name_text: String = Progress.ZONES[z] if i < 0 else River.HOLES[i][0]
	var count := 0
	for k in 3:
		count += int(d.explored.has(z * 3 + k))
	var bg: Color = [Color("d8edbd"), Color("ffe1ac"), Color("cbe8eb"), Color("e6d9f4")][z]
	var emblem := box(detail, 0, 6, 160, 116, bg, 37, 2, REGION[z])
	portrait(emblem, [7, 89, 133, 239][z], 5, 1, 150, 109, locked)
	var tag: String = (
		Progress.ZONES[z] + "   •   Fishing hole"
		if i >= 0
		else ["Shallows", "Open sea", "Coral shelf", "Abyss"][z] + "   •   Harbor"
	)
	if here:
		tag += "   •   You’re here"
	label(detail, tag, 183, 3, 555, 31, 18, REGION[z], false, HORIZONTAL_ALIGNMENT_LEFT)
	label(detail, name_text, 182, 31, 535, 50, 36, INK, true, HORIZONTAL_ALIGNMENT_LEFT)
	var action := "Set sail"
	var note := "Travel to the harbor or explore by oar."
	if locked:
		action = "View boats"
		note = "Requires the %s at Pip’s shop." % Stock.BOATS[z]
	elif here:
		action = "Start rowing" if i < 0 else "Fish here"
		note = "Choose a marker to plan your trip." if i < 0 else "Fish here for 20% more coins."
	elif not known:
		action = "Row to marker"
		note = "Row within %.1f m to discover this spot and earn 20%% more." % River.RADIUS
	elif i >= 0:
		action = "Travel here"
		note = "Charted fishing hole   •   +20% catch value"
	label(detail, note, 184, 85, 645, 36, 18, TEAL, false, HORIZONTAL_ALIGNMENT_LEFT)
	var found: int = main.game.found(z)
	label(detail, "%d / 60 species" % found, 766, 10, 223, 34, 21, INK, true, HORIZONTAL_ALIGNMENT_LEFT)
	box(detail, 766, 50, 207, 12, Color("e3d5b5"), 6)
	if found > 0:
		box(detail, 766, 50, maxf(6., 207. * found / 60.), 12, REGION[z], 6)
	label(
		detail,
		"%d / 3 holes found" % count,
		766,
		71,
		223,
		33,
		18,
		MUTED,
		false,
		HORIZONTAL_ALIGNMENT_LEFT
	)
	var dest := location(selected)
	var distance := (
		roundi(River.Route.distance(route))
		if not route.is_empty()
		else roundi(river.pos.distance_to(dest))
	)
	var hint := (
		"Your location"
		if here
		else "%d m %s" % [distance, "upriver" if dest.y < river.pos.y else "downriver"]
	)
	if i < 0 and not here and distance < 2:
		hint = "At the harbor"
	if locked:
		hint = "Boat upgrade needed"
	label(detail, hint, 1010, 1, 286, 36, 19, MUTED)
	if known and i >= 0 and not locked and not here:
		button(detail, "Row", 1020, 43, 89, 67, guide, SEA, 24, 30)
		button(detail, action, 1119, 43, 175, 67, activate, GOLD, 25, 30)
	else:
		button(detail, action, 1020, 43, 274, 67, activate, SEA if locked else GOLD, 28, 30)
	label(
		detail,
		"Select a marker or habitat     •     Scroll to zoom     •     Drag to pan     •     M to close",
		0,
		123,
		1296,
		30,
		16,
		MUTED
	)


func boss_card(z: int):
	var locked: bool = z > d.boat
	var won: bool = d.boss_parts.has(z)
	var ready: bool = main.game.boss_ready(z)
	var here := river.at_pool(z)
	portrait(detail, Progress.PORTRAITS[z], 0, 4, 155, 108, locked).guardian = z
	label(
		detail,
		River.COVES[z] + "   •   Guardian",
		180,
		4,
		520,
		32,
		20,
		REGION[z],
		true,
		HORIZONTAL_ALIGNMENT_LEFT
	)
	label(detail, Progress.BOSSES[z], 180, 34, 500, 46, 36, INK, true, HORIZONTAL_ALIGNMENT_LEFT)
	var status: String = "Earn the " + Progress.PARTS[z]
	if locked:
		status = "Requires the " + Stock.BOATS[z]
	elif won:
		status = Progress.PARTS[z] + " earned on day %d" % d.boss_parts[z]
	elif not ready:
		status = "Escaped today. Sleep to try again."
	label(detail, status, 180, 83, 560, 36, 20, TEAL, false, HORIZONTAL_ALIGNMENT_LEFT)
	label(detail, "One attempt per day", 677, 28, 321, 37, 22, INK, true)
	if not locked:
		label(
			detail,
			"At the cove" if here else "%d m by boat" % roundi(River.Route.distance(route)),
			677,
			68,
			321,
			37,
			19,
			MUTED
		)
	button(
		detail,
		"View boats" if locked else ("View guardian" if here else "Row to cove"),
		1020,
		37,
		274,
		67,
		activate,
		GOLD,
		26,
		28
	)
	label(
		detail,
		"Stars mark guardian coves    •    Press E at the pool to meet the guardian",
		0,
		123,
		1296,
		30,
		17,
		MUTED
	)


func activate():
	if main.panel != "map" or main.ui.lesson:
		return
	var z := selected - 16 if selected >= 16 else floori(selected / 4.)
	var i := hole(selected)
	if z > d.boat:
		main.ui.last_tab = Stock.GEAR
		main.ui.last_card = 2 + z
		main.open("shop")
	elif selected >= 16:
		main.open("water")
		if river.at_pool(z):
			main.challenge()
		else:
			river.waypoint = 12 + z
			main.toggle_row()
	elif current() == selected:
		river.waypoint = -1
		main.open("water")
		if i < 0:
			main.toggle_row()
	elif i < 0:
		main.sail(z)
	elif d.explored.has(i):
		main.visit(i)
	else:
		guide()


func guide():
	if selected >= 16:
		activate()
		return
	if main.panel != "map" or main.ui.lesson or hole(selected) < 0 or floori(selected / 4.) > d.boat:
		return
	river.waypoint = hole(selected)
	main.open("water")
	main.toggle_row()


func clear_marker():
	river.waypoint = -1
	cancel.hide()
	select(nearby())


func locate():
	zoom = 1.65
	offset = Atlas.SIZE * .5 - Atlas.project(river.pos) * zoom
	transform_map()
	select(nearby())


func key(code: Key):
	match code:
		KEY_M:
			main.back()
		KEY_LEFT, KEY_UP:
			select(posmod(selected - 1, 20), true)
		KEY_RIGHT, KEY_DOWN:
			select((selected + 1) % 20, true)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			activate()
		KEY_R:
			if selected != current():
				guide()
		KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
			zoom_step(1)
		KEY_MINUS, KEY_KP_SUBTRACT:
			zoom_step(-1)
		KEY_HOME:
			locate()


func transform_map():
	offset = offset.clamp(Atlas.SIZE * (1. - zoom), Vector2.ZERO)
	atlas.position = offset
	atlas.scale = Vector2.ONE * zoom
	smaller.disabled = zoom <= 1.001
	bigger.disabled = zoom >= MAX_ZOOM - .001
	overlay.queue_redraw()


func zoom_step(direction: int):
	var pivot := offset + markers[selected] * zoom
	zoom_at(direction, pivot if Rect2(25, 95, 1246, 275).has_point(pivot) else Atlas.SIZE * .5)


func zoom_at(direction: int, pivot: Vector2):
	var old := zoom
	zoom = clampf(zoom + direction * .45, 1., MAX_ZOOM)
	offset = pivot - (pivot - offset) * zoom / old
	transform_map()


func pick(p: Vector2) -> int:
	var nearest := -1
	var best := 25.
	for i in markers.size():
		var distance := p.distance_to(markers[i] * zoom + offset)
		if distance < best:
			nearest = i
			best = distance
	if nearest >= 0:
		return nearest
	for id in hits:
		if hits[id].has_point(p):
			return id
	var local := (p - offset) / zoom
	if local.distance_to(Atlas.project(River.cottage_point()) - Vector2(0, 14)) < 23:
		return 0
	if local.distance_to(Atlas.point(61, -6) - Vector2(0, 14)) < 23:
		return 2
	if local.distance_to(Atlas.point(141, -7) - Vector2(0, 28)) < 22:
		return 5
	if local.distance_to(Atlas.point(246, -18) - Vector2(0, 13)) < 32:
		return 9
	if absf(local.x - Atlas.point(River.END).x) < 30 and absf(local.y - Atlas.point(River.END).y) < 80:
		return 15
	return -1


func hover(id: int):
	if hovered != id:
		hovered = id
		overlay.queue_redraw()
	overlay.mouse_default_cursor_shape = (
		CURSOR_POINTING_HAND if id >= 0 else CURSOR_DRAG if zoom > 1. else CURSOR_ARROW
	)


func handle_pointer(event: InputEvent):
	if event is InputEventMouseButton:
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			zoom_at(1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1, event.position)
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				held = true
				dragging = false
				drag_origin = event.position
				drag_offset = offset
			elif held:
				held = false
				if not dragging:
					var id := pick(event.position)
					if id >= 0:
						select(id)
				dragging = false
		overlay.accept_event()
	if event is InputEventMouseMotion:
		if held and (dragging or drag_origin.distance_to(event.position) > 5):
			dragging = true
			offset = drag_offset + event.position - drag_origin
			transform_map()
		hover(-1 if dragging else pick(event.position))


func centered(canvas: Control, p: Vector2, text: String, px: int, color: Color):
	var width := Title.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	canvas.draw_string(
		Title, p + Vector2(-width * .5, px * .349), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color
	)


func anchor(c: Control, p: Vector2, s: float):
	c.draw_arc(p + Vector2(0, -7) * s, 3.4 * s, 0., TAU, 14, PAPER, s * 2.4, true)
	c.draw_line(p + Vector2(0, -4) * s, p + Vector2(0, 10) * s, PAPER, 2.8 * s, true)
	c.draw_line(p + Vector2(-6, -1) * s, p + Vector2(6, -1) * s, PAPER, 2.7 * s, true)
	c.draw_arc(p, 10 * s, .25, PI - .25, 18, PAPER, 2.9 * s, true)


func fish(c: Control, p: Vector2, s: float):
	c.draw_set_transform(p, 0., Vector2(1.24, .83) * s)
	c.draw_circle(Vector2(-2, 0), 7.6, INK, true, -1, true)
	c.draw_colored_polygon(PackedVector2Array([Vector2(2, 0), Vector2(9, -7), Vector2(9, 7)]), INK)
	c.draw_circle(Vector2(-5, -1), 1.72, PAPER)
	c.draw_set_transform(Vector2.ZERO)


func boat(c: Control, p: Vector2, s: float):
	c.draw_set_transform(p, 0., Vector2.ONE * s)
	c.draw_colored_polygon(
		PackedVector2Array([Vector2(-14, 2), Vector2(14, 2), Vector2(8, 10), Vector2(-8, 10)]), INK
	)
	c.draw_colored_polygon(
		PackedVector2Array([Vector2(-2, -13), Vector2(-2, -1), Vector2(-12, -1)]), PAPER
	)
	c.draw_colored_polygon(PackedVector2Array([Vector2(1, -10), Vector2(10, -1), Vector2(1, -1)]), PAPER)
	c.draw_set_transform(Vector2.ZERO)


func draw_route():
	if route.size() < 2:
		return
	var dots := PackedVector2Array()
	for v in route:
		dots.append(Atlas.project(v) * zoom + offset)
	overlay.draw_polyline(dots, Color("26435a74"), 5, true)
	var spacing := 12.
	var remaining := spacing
	for j in range(1, dots.size()):
		var start := dots[j - 1]
		var span := start.distance_to(dots[j])
		while remaining <= span:
			overlay.draw_circle(
				start + start.direction_to(dots[j]) * remaining, 2.85, PAPER, true, -1, true
			)
			remaining += spacing
		remaining -= span


func draw_points():
	hits.clear()
	var player := Atlas.project(river.pos) * zoom + offset
	draw_route()
	var named: Array[int] = []
	var occupied: Array[Rect2] = [Rect2(player - Vector2.ONE * 21, Vector2.ONE * 42)]
	for z in 4:
		var p := markers[16 + z] * zoom + offset
		occupied.append(Rect2(p - Vector2.ONE * 23, Vector2.ONE * 46))
		var focus := selected == 16 + z or hovered == 16 + z
		overlay.draw_circle(p, 27 if focus else 22, INK, true, -1, true)
		overlay.draw_circle(
			p, 24 if focus else 19, SEA if d.boss_parts.has(z) else CORAL, true, -1, true
		)
		overlay.draw_texture_rect(
			preload("res://art/star.svg"), Rect2(p - Vector2.ONE * 16, Vector2.ONE * 32), false
		)
	for id in 16:
		var p := markers[id] * zoom + offset
		occupied.append(Rect2(p - Vector2.ONE * 18, Vector2.ONE * 36))
		var locked: bool = floori(id / 4.) > d.boat
		var i := hole(id)
		var known: bool = i < 0 or d.explored.has(i)
		var focus := id == selected or id == hovered
		if id == selected:
			overlay.draw_circle(p, 26, Color("ffffe4b0"), true, -1, true)
			overlay.draw_arc(p, 26, 0., TAU, 48, INK, 2., true)
		if i >= 0 and (focus or (known and not locked)):
			named.append(id)
		if current() == id and p.distance_to(player) < 15.:
			continue
		var r := 20. if focus else 17. if i < 0 else 15.
		var color := TEAL if i < 0 else GOLD if known else PAPER
		if locked:
			color = Color("675976")
		overlay.draw_circle(p + Vector2(0, 3), r + 2, Color("30374754"), true, -1, true)
		overlay.draw_circle(p, r + 1., INK, true, -1, true)
		overlay.draw_circle(p, r - 1.5, color, true, -1, true)
		if locked and i >= 0:
			centered(overlay, p, "?", 21, CREAM)
		elif locked:
			overlay.draw_texture_rect(LOCK, Rect2(p - Vector2.ONE * 12, Vector2.ONE * 24), false)
		elif i < 0:
			anchor(overlay, p, 1.)
		elif known:
			fish(overlay, p, 1.)
		else:
			centered(overlay, p, "?", 23, INK)
	# Place the selected label first. At the edges try the other bank
	# or hide a secondary label instead of obscuring a marker.
	for priority in [hovered, selected]:
		if priority in named:
			named.erase(priority)
			named.push_front(priority)
	for id in named:
		var p := markers[id] * zoom + offset
		if not Rect2(0, 69, 1296, 326).has_point(p):
			continue
		var text: String = River.HOLES[hole(id)][0]
		var focus := id == selected or id == hovered
		var width := Title.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 22
		var side := 1 if id % 2 == 1 else -1
		if p.y < 146:
			side = 1
		if p.y > 318:
			side = -1
		for lift in [side * 76, -side * 76, side * 106, -side * 106, side * 51, -side * 51]:
			var y := clampf(p.y + lift, 95, 373)
			var at := Vector2(clampf(p.x, 12 + width * .5, 1284 - width * .5), y)
			var box_rect := Rect2(at - Vector2(width * .5, 15), Vector2(width, 30))
			if occupied.any(func(rect: Rect2): return rect.intersects(box_rect.grow(3))):
				continue
			hits[id] = box_rect
			occupied.append(box_rect)
			overlay.draw_line(p + p.direction_to(at) * 19, at, INK, 2., true)
			overlay.draw_style_box(style(GOLD if focus else PAPER, 13, 2, INK, 2), box_rect)
			centered(overlay, at, text, 18, INK)
			break
	overlay.draw_circle(player, 21., INK, true, -1, true)
	overlay.draw_circle(player, 18.5, PAPER, true, -1, true)
	overlay.draw_circle(player, 16., Color("f17d55"), true, -1, true)
	boat(overlay, player, 1.)
