extends SceneTree
var game

func _initialize():
	run.call_deferred()

func snap(title:String):
	for i in range(4): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("TEMP").path_join("lil-"+title+".png"))

func run():
	game = load("res://main.tscn").instantiate()
	game.tests = true
	root.add_child(game)
	game.open("water")
	game.set_process(false)
	await snap("dock")
	game.d.boat = 3
	game.d.outfit = "frog"
	game.d.pal = "kitten"
	var t := Time.get_ticks_msec()
	game.toggle_row()
	print("Start river ",Time.get_ticks_msec()-t)
	game.lake.set_process(false)
	for s in [2,13,40,52,72,128,233,264,337,407]:
		var r = game.river
		r.pos = r.point(float(s))
		r.heading = PI/2
		r.find_spot()
		game.navigate(.01)
		r.power = Vector2.ONE
		r.speed = 5.
		r.phase = .16 if s%2 == 0 else .68
		for j in 35: game.lake._process(.04)
		await snap("river"+str(s))
		if s == 52:
			game.toggle_row()
			for j in 35: game.lake._process(.04)
			await snap("millfish")
			game.toggle_row()
	game.open("map")
	await snap("chart")
	quit()

