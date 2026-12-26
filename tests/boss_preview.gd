extends SceneTree
var game


func _initialize():
	run.call_deferred()


func snap(id: String):
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("TEMP").path_join("lil-" + id + ".png"))


func breach(id: String):
	game.ui.battle.begin()
	game.lake.set_process(false)
	game.ui.battle.set_process(false)
	for i in 34:
		game.lake._process(1. / 60.)
		game.ui.battle._process(1. / 60.)
	await snap(id)
	game.lake.set_process(true)
	game.ui.battle.set_process(true)


func run():
	game = load("res://main.tscn").instantiate()
	game.tests = true
	root.add_child(game)
	game.open("water")
	game.open("map")
	game.ui.travel.select(16)
	await snap("boss-map")
	game.ui.travel.activate()
	game.river.pos = game.River.pool(0) + Vector2(6, 0)
	game.river.heading = PI
	for j in 45:
		game.lake._process(.04)
	await snap("boss-pool")
	game.challenge()
	await snap("boss-info")
	await breach("boss-fight")
	game.d.boat = 3
	for z in range(1, 4):
		game.ui.battle.leave()
		game.ui.battle.leave()
		game.anchor()
		game.sail(z)
		game.toggle_row()
		game.river.pos = game.River.pool(z) - Vector2(6, 0)
		game.river.heading = 0
		for j in 70:
			game.lake._process(.04)
		await snap("boss-pool" + str(z))
		game.challenge()
		await breach("boss-fight" + str(z))
	quit()
