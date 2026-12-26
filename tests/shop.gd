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


func specimen(id: int, stars: int = 3) -> Dictionary:
	return {"id": id, "stars": stars, "length": 32.0, "weight": .53, "price": 23}


func has_art(shop: Control, key: String) -> bool:
	for picture in shop.find_children("*", "TextureRect", true, false):
		if picture.texture and picture.texture.resource_path == "res://art/shop/" + key + ".svg":
			return true
	return false


func check_goals():
	# Reach each goal in isolation. Catches and discoveries have different rules.
	var cases := {
		"frog": [0, 1, 2],
		"bunny": range(60, 66),
		"cat": range(120, 128),
		"bee": range(5),
		"duck": [0, 0, 0, 0, 0],
		"kitten": range(12),
		"toad": [0, 5, 10, 30, 40, 45],
		"seal": range(10),
		"penguin": range(180, 190)
	}
	for tab in [Stock.OUTFITS, Stock.PALS]:
		for n in range(1, 6):
			var g := Progress.new()
			g.saving = false
			g.data.coins = 20000
			var item := g.shop_item(tab, n)
			var key: String = item.key
			check(item.locked and not g.purchase(tab, n), "starts locked " + key)
			var before: Dictionary
			if key == "berry":
				before = g.milestones()
				g.upgrade("house")
			else:
				var stars := 5 if key == "bee" else (4 if key == "seal" else 3)
				if stars >= 4:
					g.land(specimen(0, stars - 1))
					g.land(specimen(0, stars))
					g.land(specimen(0, stars))
					check(g.shop_item(tab, n).current == 1, "one best per species " + key)
				for id in cases[key]:
					check(not g.purchase(tab, n), "blocked before goal " + key)
					before = g.milestones()
					g.land(specimen(id, stars))
			var notices := g.newly_unlocked(before)
			check(notices.any(func(entry): return entry.key == key), "unlock notice " + key)
			g.sell()
			g.sleep()
			item = g.shop_item(tab, n)
			check(not item.locked and not item.owned and item.cost > 0, "persistent eligibility " + key)
			var coins: int = g.data.coins
			g.data.coins = 0
			check(not g.purchase(tab, n), "still needs coins " + key)
			g.data.coins = coins
			check(g.purchase(tab, n) and g.data.coins == coins - item.price, "paid unlock " + key)
			# Simulate a purchase from before goals were introduced.
			g.data.book.clear()
			g.data.house = 0
			check(
				g.purchase(tab, 0) and g.purchase(tab, n) and g.data.coins == coins - item.price,
				"keep old purchase " + key
			)


func run():
	check_goals()
	var main = load("res://main.tscn").instantiate()
	main.tests = true
	root.add_child(main)
	main.open("water")
	for i in range(8):
		await process_frame
	var g: Progress = main.game
	var d := g.data
	check(not g.saving, "test isolation")
	await click(1261, 714)
	check(main.panel == "shop", "shop button")
	var shop = main.ui.shop_view
	check(
		has_art(shop, "rod1") and not has_art(shop, "rod2") and not has_art(shop, "boat3"),
		"gear artwork"
	)
	await click(720, 92)
	check(d.coins == 12 and d.bait == 1 and g.daily_gift().is_empty(), "one gift per day")
	g.sleep()
	check(not g.daily_gift().is_empty() and d.bait == 3, "next gift")
	check(not g.purchase(0, 0) and not g.purchase(2, 1), "insufficient coins")
	d.coins = 20000
	await click(995, 174)
	await click(889, 569)
	check(has_art(shop, "yellow") and not has_art(shop, "cat"), "locked outfit hidden")
	await click(321, 641)
	shop.preview()
	check(not shop.previewing and main.lake.skiff.look == "yellow", "locked preview blocked")
	await click(320, 696)
	check(d.outfit == "yellow" and d.coins == 20000 and d.owned.is_empty(), "locked store button")
	shop.choose(Stock.PALS, 2)
	shop.preview()
	check(not shop.previewing and not has_art(shop, "kitten"), "locked buddy hidden")
	for id in range(120, 128):
		g.land(specimen(id))
	for id in range(4):
		g.land(specimen(id))
	shop.choose(Stock.OUTFITS, 4)
	check(has_art(shop, "cat") and not has_art(shop, "bunny"), "unlocked art before buying")
	await click(321, 641)
	check(shop.previewing and main.lake.skiff.look == "cat", "unlocked preview before buying")
	await click(1088, 733)
	check(shop.selected == 0 and main.lake.skiff.look == "yellow", "skip locked outfit forwards")
	await click(333, 733)
	check(shop.selected == 4 and main.lake.skiff.look == "cat", "skip locked outfit backwards")
	check(d.outfit == "yellow" and d.coins == 20000, "preview leaves save alone")
	main.back()
	check(main.lake.skiff.look == "yellow" and main.lake.camera.fov == 39, "restore after preview")
	await click(320, 696)
	check(d.outfit == "cat" and d.coins == 19770, "outfit purchase")
	await click(1170, 177)
	await click(1149, 347)
	check(has_art(shop, "kitten") and not has_art(shop, "penguin"), "unlocked buddy before buying")
	await click(321, 641)
	shop.preview(1)
	check(shop.selected == 0 and main.lake.skiff.buddy == null, "skip locked buddies")
	shop.preview(-1)
	await click(888, 728)
	check(d.pal == "kitten" and main.lake.skiff.buddy != null, "buy from preview")
	main.back()
	await click(931, 91)
	check(main.panel == "basket", "open sales")
	main.back()
	check(main.panel == "shop" and main.ui.shop_view.tab == 3, "return from sales")
	main.back()
	check(not g.purchase(0, 1) and not g.purchase(0, 5), "upgrade prerequisites")
	for id in [0, 1, 2, 3, 4, 5, 10, 30, 40, 45, 60, 61, 62, 63, 64, 65]:
		g.land(specimen(id, 5))
	for id in range(180, 190):
		g.land(specimen(id))
	g.upgrade("house")
	d.boss_parts = {0:1, 1:1, 2:1}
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
	check(migrated.shop_item(Stock.PALS, 5).available, "old book unlocks Pebble on load")
	check(migrated.shop_item(Stock.OUTFITS, 2).available, "old cottage unlocks Strawberry on load")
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
