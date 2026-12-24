extends SceneTree
## Exercise all four shelves, a legacy save and the actual shopping controls.
const Stock = preload("res://stock.gd")
const Progress = preload("res://progress.gd")
const Fight = preload("res://fish/fight.gd")
const Catalog = preload("res://fish/catalog.gd")
var errors := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, where: String):
	if not ok:
		errors += 1
		push_error("Shop test failed at " + where)


func click(x: int, y: int):
	var move := InputEventMouseMotion.new()
	move.position = Vector2(x, y)
	root.push_input(move, true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = move.position
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)
	await process_frame


func run():
	var main = load("res://main.tscn").instantiate()
	main.tests = true
	root.add_child(main)
	for i in range(8):
		await process_frame
	var g: Progress = main.game
	var d := g.data
	check(not g.saving, "test isolation")
	await click(1261, 714)
	check(main.panel == "shop", "shop button")
	await click(720, 92)
	check(d.coins == 12 and d.bait == 1 and g.daily_gift().is_empty(), "one gift per day")
	g.sleep()
	check(not g.daily_gift().is_empty() and d.bait == 3, "next gift")
	check(not g.purchase(0, 0) and not g.purchase(2, 1), "insufficient coins")
	d.coins = 20000
	await click(995, 174)
	await click(889, 569)
	await click(321, 641)
	check(main.ui.shop_view.previewing and main.lake.skiff.look == "cat", "preview before buying")
	check(d.outfit == "yellow" and d.coins == 20000, "preview leaves save alone")
	main.back()
	check(main.lake.skiff.look == "yellow" and main.lake.camera.fov == 39, "restore after preview")
	await click(320, 696)
	check(d.outfit == "cat" and d.coins == 19770, "outfit purchase")
	await click(1170, 177)
	await click(1149, 347)
	await click(321, 641)
	await click(888, 728)
	check(d.pal == "kitten" and main.lake.skiff.buddy != null, "buy from preview")
	main.back()
	await click(931, 91)
	check(main.panel == "basket", "open sales")
	main.back()
	check(main.panel == "shop" and main.ui.shop_view.tab == 3, "return from sales")
	main.back()
	check(not g.purchase(0, 1) and not g.purchase(0, 5), "upgrade prerequisites")
	for tab in range(4):
		for i in range(6):
			var item := g.shop_item(tab, i)
			var before: int = d.coins
			if not item.equipped:
				check(g.purchase(tab, i), "purchase " + item.name)
			check(before - d.coins == item.cost, "cost " + item.name)
			check(
				not g.purchase(tab, i) and before - d.coins == item.cost, "duplicate charge " + item.name
			)
			if tab > 0:
				check(d[Stock.SLOTS[tab]] == item.key, "equip " + item.name)
		if tab > 0:
			var before: int = d.coins
			check(g.purchase(tab, 0) and g.purchase(tab, 5) and before == d.coins, "free switching")
	check(d.owned.size() == 15 and d.boat == 3 and d.rod == 3, "all new items")
	var file_name := "user://shop-test-%s.save" % Time.get_ticks_usec()
	g.save_path = file_name
	g.saving = true
	g.save()
	var reload_game := Progress.new()
	reload_game.save_path = file_name
	reload_game.load_game()
	check(
		reload_game.data == d and reload_game.daily_gift().is_empty(), "shop save and gift persistence"
	)
	g.saving = false
	var old_save := d.duplicate(true)
	for key in ["lure", "outfit", "pal", "owned", "gift_day"]:
		old_save.erase(key)
	var file := FileAccess.open(file_name, FileAccess.WRITE)
	file.store_var(old_save)
	file.close()
	var migrated := Progress.new()
	migrated.save_path = file_name
	migrated.load_game()
	check(
		(
			migrated.data.coins == d.coins
			and migrated.data.rod == 3
			and migrated.data.pal == "solo"
			and migrated.data.owned.is_empty()
		),
		"legacy save"
	)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file_name))
	for key in ["gold", "storm"]:
		seed(221)
		var ordinary := Catalog.roll(0, 0, false, {})
		seed(221)
		var bonus := Catalog.roll(0, 0, false, {}, key)
		check(bonus.price == roundi(ordinary.price * (1.15 if key == "gold" else 1.35)), "price bonus")
	var fish := {"id": 19, "stars": 4}
	var plain := Fight.new(fish, 1, 43)
	var storm := Fight.new(fish, 1, 43, "storm")
	var pearl := Fight.new(fish, 1, 43, "pearl")
	check(
		(
			is_equal_approx(plain._drain * .8, pearl._drain)
			and is_equal_approx(plain._pace * 1.15, storm._pace)
		),
		"fight effects"
	)
	var seen := {}
	for n in 59:
		seen[str(n)] = true
	var found := 0
	seed(12345)
	for i in 2000:
		if Catalog.roll(0, 0, false, seen, "clover").id == 59:
			found += 1
	check(found > 950 and found < 1200, "clover rerolls")
	print("Shop tests finished with ", errors, " failure(s).")
	quit(errors)
