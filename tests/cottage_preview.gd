extends SceneTree
var game


func _initialize():
	run.call_deferred()


func snap(id: String):
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("TEMP").path_join("lil-" + id + ".png"))


func run():
	game = load("res://main.tscn").instantiate()
	game.tests = true
	root.add_child(game)
	var d: Dictionary = game.d
	d.coins = 5420
	for i in range(4):
		d.house = i
		d.nursery = i
		d.dock = i
		if i == 3:
			game.game.unlock_home()
		game.open("home", true)
		await snap("house" + str(i))
		if i == 1:
			game.open("extras")
			game.ui.show_home_view(2)
			game.lake.home_tween.custom_step(1.)
			await snap("pier")
			game.ui.show_home_view(0)
	game.open("extras")
	await snap("decor")
	game.ui.show_home_view(1)
	game.lake.home_tween.custom_step(1.)
	await snap("garden")
	game.ui.show_home_view(2)
	game.lake.home_tween.custom_step(1.)
	await snap("harbor")
	game.ui.show_home_view(0)
	d.casts = 12
	d.palette = 1
	game.open("home", true)
	await snap("dusk")
	d.casts = 0
	d.palette = 2
	game.open("water", true)
	await snap("homelake")
	d.house = 0
	d.palette = 3
	game.open("home", true)
	await snap("housemix")
	quit()
