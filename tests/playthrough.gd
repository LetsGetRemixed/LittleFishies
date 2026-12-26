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


func has_slider(n: Node) -> bool:
	if n is HSlider:
		return true
	for child in n.get_children():
		if has_slider(child):
			return true
	return false


func advance(until: String):
	for i in range(250):
		if fishery.stage == until:
			break
		fishery._process(.05)
	check(fishery.stage == until, "Could not reach " + until)


func check_zone_fades():
	var lake = fishery.lake
	var sky = lake.sky_mat
	var duration: float = lake.ZONE_FADE_SECONDS
	fishery.sail(1)
	lake._process(duration)
	var daylight = sky.get_shader_parameter("upper")
	fishery.sail(3)
	check(lake.area == 3 and sky.get_shader_parameter("upper") == daylight, "Travel keeps current sky")
	lake._process(duration * .5)
	var halfway = sky.get_shader_parameter("upper")
	check(halfway != daylight and is_equal_approx(sky.get_shader_parameter("aurora_strength"), .5), "Aurora fade")
	var sunlight: Color = lake.sun.light_color
	fishery.sail(2)
	check(sky.get_shader_parameter("upper") == halfway and lake.sun.light_color == sunlight, "Retarget without a jump")
	lake._process(duration)
	check(sky.get_shader_parameter("starlight") == 1.0 and sky.get_shader_parameter("aurora_strength") == 0.0, "Reef sky")
	fishery.toggle_row()
	var river = fishery.river
	river.pos = river.point(2 * river.LENGTH - .5)
	fishery.navigate(.01)
	check(lake.area == 1 and sky.get_shader_parameter("starlight") == 1.0, "River boundary keeps sky")
	lake._process(duration * .5)
	check(is_equal_approx(sky.get_shader_parameter("starlight"), .5), "Stars fade while rowing")
	fishery.anchor()
	lake._process(duration)
	check(sky.get_shader_parameter("upper") == daylight, "Anchoring finishes the transition")


func check_save_slots():
	var g: Progress = fishery.game
	var d := g.data
	var snapshot: Dictionary = d.duplicate(true)
	var stem := "user://slots-%s" % Time.get_ticks_usec()
	g.save_stem = stem
	g.saving = true
	g.slot = 0
	g.touch()
	d.played_at = 10
	g.save()
	check(FileAccess.file_exists(g.slot_path(0)), "Slot 1 writes fishing.save")
	g.open_slot(1)
	check(d.book.is_empty() and d.day == 1, "New slot starts fresh")
	check(d.muted == snapshot.muted and d.volume == snapshot.volume, "New slot keeps settings")
	d.day = 9
	d.zone = 3
	d.coins = 42
	g.touch()
	d.played_at = 20
	g.save()
	check(g.last_played() == 1, "Continue follows the last played slot")
	g.open_slot(0)
	check(d.book.size() == snapshot.book.size() and d.day == snapshot.day, "Slot 1 still has the original adventure")
	g.open_slot(2)
	d.day = 3
	g.touch()
	d.played_at = 30
	g.save()
	check(g.last_played() == 2, "A newer slot becomes Continue")
	g.delete_slot(2)
	check(g.last_played() == 1 and g.slot == 1, "Erasing Continue restores the previous slot")
	check(d.day == 9 and d.zone == 3, "Restored slot keeps its progress")
	g.delete_slot(1)
	check(g.last_played() == 0 and g.slot == 0, "Last remaining slot is Continue")
	g.saving = false
	d.clear()
	d.merge(snapshot)
	for i in Progress.SLOT_COUNT:
		g.remove_save("%s%s.save" % [stem, "" if i == 0 else "-%d" % (i + 1)])


func run():
	seed(780)
	fishery = load("res://main.tscn").instantiate()
	fishery.tests = true
	root.add_child(fishery)
	fishery.open("water")
	fishery.set_process(false)
	var g: Progress = fishery.game
	var d := g.data
	check(not g.saving, "Cannot use player save in tests")
	g.grant_coins(40)
	g.grant_bait(2)
	g.max_gear("rod")
	g.fill_book(0, 5)
	g.unlock_items()
	check(d.coins == 40 and d.bait == 2 and d.rod == 3, "Dev grants")
	check(g.found(0) == 60 and d.owned.has("storm"), "Dev book and shop")
	fishery.open("dev")
	check(fishery.panel == "dev", "Dev panel")
	fishery.back()
	check(fishery.panel == "water", "Leave dev panel")
	g.wipe()
	check(d.coins == 0 and d.rod == 0 and d.day == 1 and d.book.is_empty(), "Dev wipe")
	check(d.volume == 100 and d.window_width == 1280, "Default display settings")
	fishery.set_volume(40, false)
	check(d.volume == 40, "Master volume")
	check(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Master")) < -6.0, "Master bus follows volume")
	var width: int = d.window_width
	fishery.cycle_resolution()
	check(d.window_width != width or fishery.resolution_options().size() <= 1, "Resolution cycles")
	d.window_width = Progress.START.window_width
	d.window_height = Progress.START.window_height
	fishery.set_volume(100, false)
	fishery.open("settings")
	check(has_slider(fishery.ui), "Settings shows a volume slider")
	fishery.open("water")
	d.coins = 340
	check(not g.buy_home("beds") and d.home.is_empty(), "Extra bed needs garden cottage")
	d.coins = 180
	check(g.upgrade("nursery") and d.nursery == 1 and d.house == 0, "Greenhouse is its own line")
	d.nursery = 0
	d.coins = 0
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
	d.boss_parts = {0:1, 1:1, 2:1}
	fishery.improve("boat")
	fishery.sail(1)
	check(d.coins == total - 160 and fishery.lake.area == 1, "Boat purchase and travel")
	d.coins = 50000
	for kind in ["rod", "boat", "house", "nursery", "dock"]:
		while g.upgrade(kind):
			pass
		check(d[kind] == Progress.CAPS[kind] and not g.upgrade(kind), "Level cap " + kind)
	fishery.open("home")
	fishery.paint(3)
	check(g.harvest_amount() == 12, "Cottage and greenhouse berries")
	check(g.buy_home("herbs") and g.harvest_amount() == 13, "Herb pots")
	check(g.buy_home("beds") and g.harvest_amount() == 15, "Extra bed")
	fishery.open("extras")
	check(fishery.panel == "extras", "Cottage extras")
	var purse: int = d.coins
	fishery.toggle_decor("herbs")
	check(g.harvest_amount() == 15 and d.hidden_decor == ["herbs"], "Hidden pots keep their yield")
	fishery.toggle_decor("herbs")
	check(d.hidden_decor.is_empty() and d.coins == purse, "Restore pots without repurchasing")
	fishery.toggle_decor("beds")
	check(d.home.has("beds") and g.harvest_amount() == 15, "Hidden bed remains owned")
	fishery.harvest()
	check(d.bait == 15 and d.palette == 3, "House benefits")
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
	check(other.data.hidden_decor == ["beds"], "Hidden extras survive loading")
	for suffix in ["", ".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp + suffix))
	g.saving = false
	check_zone_fades()
	check_save_slots()
	print("Playthrough checks finished with ", errors, " failure(s).")
	quit(errors)
