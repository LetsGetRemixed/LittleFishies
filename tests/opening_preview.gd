extends SceneTree

var game


func _initialize():
	run.call_deferred()


func shot(id: String):
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("TEMP").path_join("lil-" + id + ".png"))


func run():
	game = load("res://main.tscn").instantiate()
	game.tests = true
	root.add_child(game)
	game.set_process(false)
	await shot("new-title")
	game.enter_game()
	game.entry.custom_step(1.2)
	if "--film" in OS.get_cmdline_user_args():
		game.ambience.play()
		while game.panel == "intro":
			await process_frame
		game.ambience.stop()
		await process_frame
		await process_frame
		quit()
		return
	var opening = game.ui.opening
	opening.set_process(false)
	for i in 4:
		opening.seek(i * 6. + 2.87)
		await shot("story" + str(i))
	opening.finish()
	await shot("lesson")
	game.ui.lesson.dismiss()
	await shot("shore")
	game.act()
	for i in 150:
		game._process(.05)
	await shot("hook-tip")
	game.act()
	await shot("reel-tip")
	game.ui.lesson.dismiss()
	game.cancel_cast()
	game.toggle_row()
	game.ui.lesson.dismiss()
	game.river.heading = -PI / 2
	for i in 60:
		game.lake._process(.04)
	await shot("backshore")
	game.toggle_row()
	for i in 60:
		game.lake._process(.04)
	await shot("cove-anchor")
	game.d.house = 3
	game.d.dock = 3
	game.d.nursery = 3
	game.game.unlock_home()
	game.open("water", true)
	game.toggle_row()
	for i in 60:
		game.lake._process(.04)
	await shot("cove-upgrades")
	game.river.pos = game.River.pier_point(4.75)
	game.river.heading = game.River.COTTAGE_YAW + PI / 2
	game.navigate(.01)
	for i in 40:
		game.lake._process(.04)
	await shot("dock-approach")
	game.dock_home()
	game.entry.custom_step(1.2)
	if game.ui.lesson:
		game.ui.lesson.dismiss()
	await shot("dock-home")
	game.ui.show_home_view(2)
	game.lake.home_tween.custom_step(1.)
	await shot("dock-close")
	game.back()
	await shot("dock-depart")
	quit()
