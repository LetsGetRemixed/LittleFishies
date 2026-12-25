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
	game.open("water")
	game.open("map")
	await snap("chartstart")
	game.ui.travel.select(2)
	await snap("chartgoal")
	game.ui.travel.select(12)
	await snap("chartlock")
	game.ui.travel.select(2)
	game.ui.travel.activate()
	await snap("chartrow")
	game.anchor()
	game.d.boat = 3
	game.game.unlock_holes()
	game.visit(4)
	game.open("map")
	await snap("chartall")
	game.ui.travel.select(10)
	await snap("charttrip")
	game.ui.travel.zoom_step(1)
	game.ui.travel.zoom_step(1)
	await snap("chartzoom")
	quit()
