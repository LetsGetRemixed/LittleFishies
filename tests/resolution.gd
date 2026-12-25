extends SceneTree
## Check that choosing a resolution actually resizes the game window.


func _initialize():
	run.call_deferred()


func run():
	var game = load("res://main.tscn").instantiate()
	game.tests = true
	root.add_child(game)
	game.tests = false
	game.game.saving = false
	await process_frame
	await process_frame
	var before: Vector2i = root.size
	game.d.window_width = 1600
	game.d.window_height = 900
	game.apply_display()
	await process_frame
	await process_frame
	var after: Vector2i = root.size
	print("Window before ", before, " after ", after)
	var ok := after == Vector2i(1600, 900)
	if not ok:
		push_error("Resolution did not apply")
	quit(0 if ok else 1)
