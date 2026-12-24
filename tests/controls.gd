extends SceneTree
## Exercise viewport event routing, including transitions that replace the buttons.
var game
var failures := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, where: String):
	if not ok:
		failures += 1
		push_error(
			"Control test failed at " + where + " (panel " + game.panel + " stage " + game.stage + ")"
		)


func click(x: int, y: int):
	var move = InputEventMouseMotion.new()
	move.position = Vector2(x, y)
	root.push_input(move, true)
	for held in [true, false]:
		var input = InputEventMouseButton.new()
		input.button_index = MOUSE_BUTTON_LEFT
		input.position = Vector2(x, y)
		input.pressed = held
		root.push_input(input, true)
	await process_frame


func press(code: Key, held: bool):
	var key := InputEventKey.new()
	key.keycode = code
	key.pressed = held
	Input.parse_input_event(key)
	await process_frame
	await process_frame


func tap(code: Key):
	await press(code, true)
	await press(code, false)


func run():
	game = load("res://main.tscn").instantiate()
	game.tests = true
	root.add_child(game)
	game.set_process(false)
	for i in range(10):
		await process_frame
	await process_frame
	await click(76, 715)
	check(game.panel == "book", "book button")
	await click(1161, 110)
	check(game.panel == "water", "close book")
	await tap(KEY_H)
	check(game.panel == "home", "home shortcut")
	await click(419, 515)
	check(game.d.bait == 3, "pick berries")
	await tap(KEY_ESCAPE)
	await click(735, 737)
	check(game.stage == "casting" and game.d.bait == 2, "cast and use bait")
	for i in range(120):
		if game.stage == "bite":
			break
		game._process(.05)
	check(game.stage == "bite", "bite")
	await tap(KEY_SPACE)
	check(game.stage == "reel", "hook via space")
	for i in range(500):
		if game.stage == "idle":
			break
		if game.stage == "reel" and i % 2 == 0:
			var f = game.fight
			var pull: bool = f.marker + .105 * f.velocity < f.center + .12 * f.fish_speed
			if pull != Input.is_key_pressed(KEY_SPACE):
				await press(KEY_SPACE, pull)
		game._process(.05)
	await press(KEY_SPACE, false)
	check(game.panel == "caught", "manual catch")
	await click(718, 626)
	await click(176, 720)
	check(game.panel == "basket" and game.d.basket.size() == 1, "view basket")
	await click(967, 693)
	check(game.d.basket.size() == 0 and game.d.coins > 0, "sell catch")
	await tap(KEY_ESCAPE)
	await tap(KEY_SPACE)
	check(game.stage == "casting", "space cast")
	await tap(KEY_ESCAPE)
	check(game.stage == "idle", "cancel")
	print("Control checks finished with ", failures, " failure(s).")
	quit(failures)
