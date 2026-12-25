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
	check(game.panel == "title" and root.gui_get_focus_owner().text == "Play", "fresh title")
	await tap(KEY_ESCAPE)
	await tap(KEY_B)
	await click(76, 715)
	check(game.panel == "title" and game.d.casts == 0, "title blocks gameplay")
	await tap(KEY_DOWN)
	await tap(KEY_ENTER)
	check(game.panel == "saves" and game.game.summaries().size() == 3, "save files by keyboard")
	check(not game.game.summaries()[0].used, "empty slots")
	await tap(KEY_ESCAPE)
	check(game.panel == "title" and root.gui_get_focus_owner().text == "Play", "saves return")
	await tap(KEY_DOWN)
	await tap(KEY_DOWN)
	await tap(KEY_ENTER)
	check(game.panel == "settings", "title settings by keyboard")
	await tap(KEY_DOWN)
	await tap(KEY_SPACE)
	check(not game.d.auto_bait, "toggle bait from title")
	await tap(KEY_SPACE)
	check(game.d.auto_bait and not game.d.relaxed, "toggle retains focus")
	await tap(KEY_ESCAPE)
	check(game.panel == "title" and root.gui_get_focus_owner().text == "Play", "settings return")
	var boat = game.lake.skiff
	await tap(KEY_ENTER)
	game.entry.pause()
	game.entry.custom_step(.35)
	check(game.lake.camera.position.x > 0 and game.lake.camera.position.x < .70, "camera glides")
	await click(1042, 558)
	await tap(KEY_ESCAPE)
	check(game.panel == "title", "ignore departing menu input")
	game.entry.custom_step(.4)
	await click(735, 737)
	await tap(KEY_SPACE)
	check(game.stage == "idle" and game.d.casts == 0, "block casting during reveal")
	game.entry.custom_step(1.0)
	check(game.panel == "intro" and game.stage == "idle", "new game story")
	await tap(KEY_P)
	check(game.ui.opening.paused, "pause story")
	await tap(KEY_SPACE)
	check(game.ui.opening.shot == 1 and game.d.casts == 0, "advance to sea without casting")
	await tap(KEY_ESCAPE)
	check(game.ui.lesson.key == "cast" and not game.d.story.pending, "skip to first lesson")
	await click(735,737)
	check(game.d.casts == 0, "lesson blocks gameplay clicks")
	await tap(KEY_ENTER)
	check(game.lake.skiff == boat and game.lake.camera.position.x == 0, "reuse cove and settle camera")
	check(game.ui.modulate.a == 1 and game.ui.position == Vector2.ZERO, "restore HUD")
	check(game.panel == "water" and game.stage == "idle", "enter without casting")
	await click(76, 715)
	check(game.panel == "book", "book button")
	await tap(KEY_ENTER)
	await click(1161, 110)
	check(game.panel == "water", "close book")
	await tap(KEY_H)
	check(game.panel == "home", "home shortcut")
	await tap(KEY_ENTER)
	await click(419, 515)
	check(game.d.bait == 3, "pick berries")
	await click(313,745)
	check(game.lake.home_view == 1, "garden close-up")
	await click(264,582)
	check(game.panel == "extras", "extras panel")
	await tap(KEY_ENTER)
	await click(448,745)
	check(game.lake.home_view == 2, "harbor close-up")
	await tap(KEY_ESCAPE)
	check(game.panel == "home", "return from extras")
	await tap(KEY_ESCAPE)
	check(game.lake.home_view == 0, "restore fishing camera")
	await click(735, 737)
	check(game.stage == "casting" and game.d.bait == 2, "cast and use bait")
	for i in range(120):
		if game.stage == "bite":
			break
		game._process(.05)
	check(game.stage == "bite", "bite")
	game._process(.05)
	for i in 150:
		game._process(.05)
	check(game.stage == "bite", "first bite waits for input")
	await tap(KEY_SPACE)
	check(game.stage == "reel", "hook via space")
	check(game.ui.lesson.key == "reel","reel tutorial")
	var frozen:float = game.fight.progress
	for i in 20:
		game._process(.05)
	check(game.fight.progress == frozen, "reel pauses during lesson")
	await tap(KEY_SPACE)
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
	await tap(KEY_ENTER)
	await click(718, 626)
	await click(176, 720)
	check(game.panel == "basket" and game.d.basket.size() == 1, "view basket")
	await tap(KEY_ENTER)
	await click(967, 693)
	check(game.d.basket.size() == 0 and game.d.coins > 0, "sell catch")
	await tap(KEY_ESCAPE)
	await tap(KEY_SPACE)
	check(game.stage == "casting", "space cast")
	await tap(KEY_ESCAPE)
	check(game.stage == "idle", "cancel")
	await tap(KEY_R)
	check(game.river.rowing, "row before returning to title")
	await tap(KEY_ENTER)
	await tap(KEY_ESCAPE)
	var before: Dictionary = game.d.duplicate(true)
	await click(566, 697)
	check(game.panel == "title" and root.gui_get_focus_owner().text == "Continue", "return to title")
	await tap(KEY_DOWN)
	await tap(KEY_ENTER)
	check(game.panel == "saves" and game.game.summaries()[0].used, "occupied slot")
	check(game.game.summaries()[0].recent, "last played badge")
	await tap(KEY_ESCAPE)
	await click(1042, 433)
	await game.entry.finished
	check(game.entry == null, "release input after the wave")
	var after: Dictionary = game.d.duplicate(true)
	before.erase("played_at")
	after.erase("played_at")
	check(game.panel == "water" and after == before, "resume without spending time or bait")
	check(game.lake.afloat and game.river.pos == before.mooring.position, "restore river mooring")
	game.d.casts = game.Progress.DAY_LENGTH
	game.open("title")
	await tap(KEY_SPACE)
	game.entry.custom_step(1.1)
	check(game.panel == "home" and game.lake.home, "resume at home after dusk")
	game.d.casts = 10
	game.d.mooring = {}
	game.open("title")
	await click(1042, 452)
	game.entry.custom_step(1.1)
	check(game.panel == "water" and game.lake.cast_count == 10, "restore evening light at the cove")
	print("Control checks finished with ", failures, " failure(s).")
	quit(failures)
