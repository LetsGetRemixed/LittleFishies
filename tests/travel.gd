extends SceneTree

const River = preload("res://world/river.gd")
const Travel = preload("res://ui/travel.gd")
var game
var failures := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, what: String):
	if not ok:
		push_error("Map test failed at " + what)
		failures += 1


func motion(at: Vector2):
	var event := InputEventMouseMotion.new()
	event.position = at
	root.push_input(event, true)


func pointer(at: Vector2, down: bool, button := MOUSE_BUTTON_LEFT):
	var event := InputEventMouseButton.new()
	event.position = at
	event.pressed = down
	event.button_index = button
	root.push_input(event, true)


func click(at: Vector2, button := MOUSE_BUTTON_LEFT):
	motion(at)
	pointer(at, true, button)
	pointer(at, false, button)
	await process_frame


func tap(code: Key):
	for down in [true, false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.pressed = down
		Input.parse_input_event(key)
		await process_frame
		await process_frame


func test_routes():
	var river := River.new()
	for dock in [0, 3]:
		for old_pos in [Vector2(8, 9), Vector2(2, 8)]:
			var old_mooring := {"position": old_pos, "heading": -PI / 2}
			river.launch({"zone": 0, "mooring": old_mooring, "dock": dock})
			check(river.gap(river.pos) >= River.CLEARANCE, "safe mooring at the cottage")
			check(not river.route.plot(river, River.launch_point(0)).is_empty(), "free path to launch")
	check(river.gap(River.point(9, -11)) >= River.CLEARANCE, "old cottage site is open water")
	for dock in [0, 3]:
		for start in [0, 3]:
			river.launch({"zone": start, "mooring": {}, "dock": dock})
			for id in 16:
				var spot := Travel.hole(id)
				var dest := River.launch_point(floori(id / 4.)) if spot < 0 else River.location(spot)
				var path := river.route.plot(river, dest)
				check(
					not path.is_empty() and path[0] == river.pos and path[-1] == dest,
					"route %d to %d" % [start, id]
				)
				for j in range(1, path.size() - 1):
					check(river.gap(path[j]) >= River.CLEARANCE, "boat clearance at %s" % path[j])
				if spot >= 0:
					check(Travel.marker_for(spot) == id, "hole index")
	# Follow the same bearings shown to a player through all four zones.
	river.launch({"zone": 0, "mooring": {}, "dock": 3})
	for goal in [11, 0]:
		river.waypoint = goal
		for i in 3600:
			var aim := river.bearing_point()
			var diff := angle_difference(-river.heading, (aim - river.pos).angle())
			river.advance(.05, 1. if absf(diff) < .6 else 0., clampf(-diff * 2, -1., 1.), 3)
			if river.spot == goal:
				break
		check(river.spot == goal, "steering toward %d at %s" % [goal, river.pos])


func test_docking():
	var river: River = game.river
	for level in [0, 3]:
		game.d.dock = level
		game.d.boat = level
		game.sail(0)
		game.toggle_row()
		await tap(KEY_E)
		check(game.panel == "water" and not game.entry and not game.ui.dock_action.visible, "no remote docking")
		river.pos = Vector2(0, 8)
		river.heading = -PI / 2
		game.navigate(.02)
		check(game.ui.harbor_action.visible and not game.ui.dock_action.visible, "sea exit remains accessible")
		if level == 0:
			river.pos = River.pier_point(7.)
			river.heading = River.COTTAGE_YAW + PI / 2
			for i in 80:
				river.advance(.05, 1., 0., level)
				if river.can_dock(): break
		else:
			river.pos = river.slip + Vector2(0, -5.5)
		game.navigate(.02)
		check(game.ui.dock_action.visible and not game.ui.harbor_action.visible, "dock prompt overrides sea exit")
		river.waypoint = 0
		if level == 0:
			await tap(KEY_E)
		else:
			await click(Vector2(720, 721))
		if game.entry:
			game.entry.custom_step(1.2)
		check(game.panel == "home" and game.d.mooring.get("docked", false), "dock at level %d" % level)
		check(not river.rowing and not river.dirty and river.waypoint == -1, "finish rowing and route")
		check(game.lake.skiff.visible and not game.lake.skiff.get_node("Head").visible, "unoccupied skiff")
		check(game.d.casts == 0 and game.d.bait == 3, "no hour or bait spent")
		if level == 0:
			game.sleep()
			check(game.d.mooring.get("docked", false) and game.lake.skiff.visible, "stay tied overnight")
			await click(Vector2(283, 695))
		else:
			await tap(KEY_ESCAPE)
		check(game.panel == "water" and river.rowing and game.lake.afloat, "push off from dock")
		check(not game.d.mooring.has("docked") and river.gap(river.pos) >= River.CLEARANCE, "clear departure")
		for i in 65:
			game.navigate(.04)
		check(not game.ui.dock_action.visible, "coast away from pier")
		game.anchor()


func run():
	test_routes()
	game = load("res://main.tscn").instantiate()
	game.tests = true
	root.add_child(game)
	game.set_process(false)
	var title_house: Transform3D = game.lake.cottage.transform
	game.open("water")
	game.d.bait = 3
	var river: River = game.river
	var action := Vector2(1224, 674)
	await tap(KEY_M)
	check(game.panel == "map" and game.ui.travel.selected == 0, "initial harbor")
	var chart: Travel = game.ui.travel
	var origin := chart.overlay.global_position
	await click(origin + chart.markers[1])
	check(chart.selected == 1 and not chart.route.is_empty(), "select unknown hole")
	await click(origin + Travel.Atlas.project(River.cottage_point()) - Vector2(0, 14))
	check(chart.selected == 0, "cottage selects Willow Cove")
	await click(origin + chart.markers[1])
	game.visit(0)
	check(game.panel == "map", "no undiscovered travel")
	# Capture the launch before the camera swings upriver to follow the oars.
	game.lake.set_process(false)
	await click(action)
	var in_game_house: Transform3D = game.lake.rig.transform.inverse() * game.lake.cottage.transform
	check(in_game_house.is_equal_approx(title_house), "same cottage location and angle at launch")
	game.lake.set_process(true)
	check(
		(
			river.rowing
			and river.waypoint == 0
			and not river.course.is_empty()
			and game.d.explored.is_empty()
		),
		"start guided rowing"
	)
	await tap(KEY_M)
	check(game.map_from_row and game.ui.travel.selected == 1, "reopen marker")
	await tap(KEY_ESCAPE)
	check(river.rowing and river.waypoint == 0, "resume rowing")
	await tap(KEY_M)
	await click(Vector2(565, 75))
	check(river.waypoint == -1, "cancel route")
	await click(origin + game.ui.travel.markers[1])
	await click(action)
	river.pos = River.location(0)
	game.navigate(.02)
	check(game.d.explored.has(0) and river.waypoint == -1, "discover and clear")
	await tap(KEY_M)
	await click(Vector2(855, 162))
	check(game.ui.travel.selected == 8, "locked habitat")
	await click(action)
	check(game.panel == "shop" and game.ui.shop_view.selected == 4 and game.d.zone == 0, "view boat")
	game.sail(0)
	await tap(KEY_M)
	await tap(KEY_RIGHT)
	await tap(KEY_ENTER)
	check(game.panel == "water" and river.spot == 0 and not river.rowing, "keyboard revisit")
	game.game.unlock_holes()
	game.visit(11)
	check(river.spot == 0, "boat gate on charted holes")
	game.d.boat = 3
	await tap(KEY_M)
	chart = game.ui.travel
	var center := origin + Travel.Atlas.SIZE * .5
	await click(center, MOUSE_BUTTON_WHEEL_UP)
	check(chart.zoom > 1., "wheel zoom")
	var before := chart.offset
	pointer(center, true)
	motion(center + Vector2(64, 0))
	pointer(center + Vector2(64, 0), false)
	await process_frame
	check(chart.offset.x > before.x and chart.selected == 1, "pan without selecting")
	await click(Vector2(1140, 75))
	check(chart.selected == 1 and chart.zoom == 1.65, "locate boat")
	await click(Vector2(1140, 162))
	check(chart.selected == 12, "distant harbor")
	await click(action)
	check(game.d.zone == 3 and not game.lake.afloat, "sail to harbor")
	await tap(KEY_M)
	await click(origin + game.ui.travel.markers[15])
	await click(action)
	check(game.lake.afloat and river.spot == 11, "revisit Aurora Falls")
	await tap(KEY_M)
	await click(origin + game.ui.travel.markers[9])
	await click(Vector2(1136, 674))
	check(river.rowing and river.waypoint == 6 and river.spot == 11, "row to a charted hole")
	await tap(KEY_M)
	await tap(KEY_M)
	check(river.rowing and river.waypoint == 6, "close chart with M")
	check(game.d.casts == 0 and game.d.bait == 3, "travel uses no cast or bait")
	await test_docking()
	print("Travel tests finished with %d failures" % failures)
	quit(int(failures > 0))
