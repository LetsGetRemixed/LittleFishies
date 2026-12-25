extends SceneTree

var game


func _initialize():
	run.call_deferred()


func shot(title: String):
	for i in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		OS.get_environment("TEMP").path_join("lil-" + title + ".png")
	)


func run():
	game = load("res://main.tscn").instantiate()
	game.tests = true
	root.add_child(game)
	await shot("title")
	game.open("settings")
	await shot("settings")
	game.back()
	game.open("water")
	await shot("preview")
	game.d.coins = 1489
	game.d.bait = 6
	game.d.boat = 2
	for i in range(7):
		game.hooked = game.game.new_cast()
		game.first = game.game.land(game.hooked)
	while game.hooked.id != 11:
		game.hooked = game.game.Catalog.roll(0, 2, true, {})
	game.game.land(game.hooked)
	game.d.casts = 4
	game.open("title")
	await shot("continue")
	game.open("saves")
	await shot("saves")
	game.back()
	game.enter_game()
	game.entry.pause()
	game.entry.custom_step(.5)
	await shot("glide")
	game.entry.custom_step(.6)
	for page in ["caught", "basket", "book", "menu", "map", "shop", "home"]:
		game.open(page)
		if page == "book":
			game.ui.choose(11)
		await shot(page)
	game.d.casts = 12
	game.d.house = 3
	game.d.palette = 1
	game.open("title")
	game.enter_game()
	game.entry.pause()
	game.entry.custom_step(.26)
	await shot("wave")
	game.entry.custom_step(.55)
	await shot("arrival")
	game.entry.custom_step(.3)
	await shot("evening")
	game.d.casts = 6
	game.d.boat = 3
	game.d.rod = 3
	game.lake.set_process(false)
	for zone in range(1, 4):
		game.sail(zone)
		game.lake._process(game.lake.ZONE_FADE_SECONDS * .5)
		await shot("fade" + str(zone))
		game.lake._process(game.lake.ZONE_FADE_SECONDS * .5)
		await shot("area" + str(zone))
	game.lake.set_process(true)
	game.hooked = game.game.Catalog.roll(3, 3, false, {})
	game.lake.target = Vector3(3.2, .072, -1.7)
	game.lake.cast = 1
	game.stage = "bite"
	game.ui.draw_menu()
	await shot("bite")
	game.act()
	game.set_process(false)
	for i in range(50):
		var f = game.fight
		f.advance(.05, f.marker + .105 * f.velocity < f.center + .12 * f.fish_speed, false)
	game._process(.001)
	await shot("reel")
	game.fight.progress = 1.0
	game._process(.03)
	game.leap.fly(.44)
	await shot("leap")
	game.timer = .87
	game._process(.03)
	await shot("tracked")
	quit()
