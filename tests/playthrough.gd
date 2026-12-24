extends SceneTree
## Run with --headless --script res://tests/playthrough.gd
const Progress = preload("res://progress.gd")
const Catalog = preload("res://fish/catalog.gd")
var fishery
var errors := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, description: String):
	if not ok:
		push_error(description)
		errors += 1


func advance(until: String):
	for i in range(250):
		if fishery.stage == until:
			break
		fishery._process(.05)
	check(fishery.stage == until, "Could not reach " + until)


func run():
	seed(780)
	fishery = load("res://main.tscn").instantiate()
	fishery.tests = true
	root.add_child(fishery)
	fishery.set_process(false)
	var g: Progress = fishery.game
	var d := g.data
	check(not g.saving, "Cannot use player save in tests")
	check(not g.upgrade("rod") and not g.travel(1), "Shop and travel gates")
	fishery.act()
	advance("bite")
	advance("idle")
	check(d.basket.is_empty() and fishery.panel == "lost", "A missed bite must not award a fish")
	fishery.back()
	fishery.act()
	advance("bite")
	fishery.act()
	advance("idle")
	check(fishery.panel == "lost", "Slack line escape")
	fishery.back()
	fishery.toggle("relaxed")
	fishery.open("home")
	fishery.harvest()
	check(d.bait == 3 and g.harvest() == 0, "One harvest per day")
	fishery.back()
	for i in range(10):
		fishery.act()
		advance("idle")
		check(fishery.panel == "caught", "Auto-reel should land a catch")
		fishery.back()
		await process_frame
	check(d.bait == 0 and d.basket.size() == 10 and fishery.panel == "home", "End of day")
	check(not g.travel(0), "No travel at night")
	fishery.sleep()
	check(d.day == 2 and d.casts == 0 and d.garden, "Morning")
	fishery.back()
	var total := g.value()
	var count: int = d.book.size()
	fishery.open("basket")
	fishery.sell(0)
	check(d.basket.size() == 9, "Individual sale")
	fishery.sell(-1)
	check(d.coins == total and d.basket.is_empty() and d.book.size() == count, "Basket sale & book")
	fishery.open("shop")
	fishery.improve("boat")
	fishery.sail(1)
	check(d.coins == total - 160 and fishery.lake.area == 1, "Boat purchase and travel")
	d.coins = 50000
	for kind in ["rod", "boat", "house"]:
		while g.upgrade(kind):
			pass
		check(d[kind] == 3 and not g.upgrade(kind), "Level cap " + kind)
	fishery.open("home")
	fishery.paint(3)
	fishery.harvest()
	check(d.bait == 9 and d.palette == 3, "House benefits")
	fishery.back()
	for zone in range(4):
		fishery.sail(zone)
		await process_frame
		for i in range(600):
			var f := Catalog.roll(zone, 3, true, d.book)
			check(
				(
					f.id >= zone * 60
					and f.id < (zone + 1) * 60
					and f.length > 0
					and f.weight > 0
					and f.stars in range(1, 6)
				),
				"Fish ranges"
			)
			g.land(f)
			if g.found(zone) == 60:
				break
		check(g.found(zone) == 60, "Complete habitat " + str(zone))
	check(d.book.size() == 240, "Complete book")
	var temp := "user://playthrough-%s.save" % Time.get_ticks_usec()
	g.save_path = temp
	g.saving = true
	for i in range(3):
		d.coins += 1
		g.save()
		check(not g.save_failed, "Autosave and backup")
	var other := Progress.new()
	other.save_path = temp
	other.load_game()
	check(other.data == d, "Full progress round trip")
	for suffix in ["", ".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp + suffix))
	g.saving = false
	print("Playthrough checks finished with ", errors, " failure(s).")
	quit(errors)
