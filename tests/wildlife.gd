extends SceneTree
const River = preload("res://world/river.gd")
const Wildlife = preload("res://world/wildlife.gd")
var failures := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, label: String):
	if not ok:
		push_error(label)
		failures += 1


func run():
	var game = load("res://main.tscn").instantiate()
	game.tests = true
	root.add_child(game)
	game.set_process(false)
	game.open("water")
	game.d.boat = 3
	game.toggle_row()
	var r: River = game.river
	var lake = game.lake
	lake.set_process(false)
	var life: Wildlife = lake.wildlife
	life.rng.seed = 81
	for site in Wildlife.POOLS:
		r.pos = River.point(site[0])
		var closest := 100.
		for i in 320:
			life.tick(.05)
			for duck in life.ducks:
				if duck.visible:
					closest = minf(closest, r.gap(Vector2(duck.position.x, duck.position.z)))
		check(closest >= 1.3, "Swimming site %s clearance %s" % [site, closest])
	r.pos = River.point(2)
	r.heading = PI / 2
	r.speed = 5.
	var jumps := 0
	var flights := 0
	for i in 1200:
		var before := life.event
		lake._process(.05)
		if life.event != before:
			if life.event == Wildlife.JUMP:
				jumps += 1
				check(r.gap(life.origin) > 2.7 and r.gap(life.origin + life.track) > 2.7, "Clear jump")
			elif life.event == Wildlife.FLIGHT:
				flights += 1
	check(
		jumps >= 2 and flights >= 2 and jumps + flights <= 7,
		"Sparse events: %s jumps, %s flights" % [jumps, flights]
	)
	game.anchor()
	lake._process(.05)
	check(not life.visible and life.event == Wildlife.QUIET, "Quiet while fishing")
	print("Wildlife tests finished with %d failures" % failures)
	quit(int(failures > 0))
