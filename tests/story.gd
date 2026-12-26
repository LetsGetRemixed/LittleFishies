extends SceneTree
## Isolate all slots. Cover an interrupted opening and the boat milestone.
const Progress = preload("res://progress.gd")
var failures := 0
var stem := "user://story-%d" % Time.get_ticks_usec()


func _initialize():
	run.call_deferred()


func check(ok: bool, msg: String):
	if not ok:
		push_error(msg)
		failures += 1


func start():
	var game = load("res://main.tscn").instantiate()
	game.tests = true
	root.add_child(game)
	game.set_process(false)
	game.game.save_stem = stem
	game.game.saving = true
	game.game.boot()
	game.lake.title_view(game.d)
	return game


func run():
	var g = start()
	g.play_slot(1)
	g.entry.custom_step(1.2)
	check(g.panel == "intro" and g.d.story.pending, "fresh slot opens story")
	g.ui.opening.seek(8.8)
	check(not g.lake.land.visible and g.ui.opening.giant.fish.visible, "dream shot")
	g.queue_free()
	await process_frame
	g = start()
	g.enter_game()
	g.entry.custom_step(1.2)
	check(g.game.slot == 1 and g.panel == "intro", "unfinished story survives restart")
	g.ui.opening.seek(24.)
	check(g.panel == "water" and g.ui.lesson.key == "cast", "story ends at first lesson")
	check(g.lake.rig.visible and g.lake.land.visible and g.d.casts == 0, "restore cove")
	g.ui.lesson.skip()
	g.open("menu")
	g.ui.teach("cast", true)
	for i in g.ui.lesson.PAGES.size():
		check(g.ui.lesson.key == g.ui.lesson.PAGES.keys()[i], "browse guide")
		g.ui.lesson.step(1)
	g.ui.lesson.dismiss()
	g.open("water")
	g.ui.open_goal()
	check(g.panel == "shop" and g.ui.shop_view.selected == 3 and not g.ui.lesson, "boat goal opens shop")
	g.ui.shop_view.purchase()
	check(g.d.boat == 0, "boat still costs coins")
	g.game.grant_coins(160)
	g.ui.shop_view.purchase()
	check(g.d.boat == 0 and g.d.coins == 160, "coins alone cannot build a boat")
	g.game.begin_boss(0)
	g.game.claim_part(0)
	g.ui.shop_view.purchase()
	check(g.d.boat == 1 and g.d.coins == 0, "build Tide Runner")
	g.back()
	g.toggle_row()
	g.river.pos = Vector2(0, 8)
	g.river.heading = -PI / 2
	g.navigate(.05)
	check(g.ui.harbor_action.visible, "harbor exit appears")
	g.ui.leave_harbor()
	check(g.d.zone == 1 and g.d.story.voyage and not g.river.rowing, "reach open sea")
	g.queue_free()
	await process_frame
	g = start()
	g.enter_game()
	g.entry.custom_step(1.2)
	check(g.panel == "water" and g.d.story.voyage and not g.d.story.tips, "resume skips story")
	g.sail(0)
	g.toggle_row()
	g.river.pos = g.River.pier_point(4.)
	g.dock_home()
	g.entry.custom_step(1.2)
	g.queue_free()
	await process_frame
	g = start()
	g.enter_game()
	g.entry.custom_step(1.2)
	check(g.panel == "home" and g.lake.skiff.visible, "continue at the cottage with the boat docked")
	g.back()
	check(g.river.rowing and g.d.mooring.position == g.river.pos, "cast off after reloading")
	g.open("title")
	g.play_slot(2)
	g.entry.custom_step(1.2)
	check(
		g.panel == "intro" and g.d.story.tips and g.d.story.seen.is_empty(),
		"fresh slot has its own tips"
	)
	g.ui.opening.finish()
	for i in Progress.SLOT_COUNT:
		g.game.remove_save(g.game.slot_path(i))
	g.game.reset()
	g.d.day = 2
	g.open("title")
	g.enter_game()
	g.entry.custom_step(1.2)
	check(
		g.panel == "water" and not g.ui.lesson and g.d.story.is_empty(), "legacy adventure skips intro"
	)
	g.game.remove_save(g.game.slot_path())
	print("Story checks finished with ", failures, " failure(s).")
	quit(failures)
