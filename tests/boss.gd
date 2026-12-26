extends SceneTree
const River = preload("res://world/river.gd")
const Progress = preload("res://progress.gd")
var failures := 0
var game


func _initialize():
	run.call_deferred()


func check(value: bool, msg: String):
	if not value:
		failures += 1
		push_error(msg)


func run():
	game = load("res://main.tscn").instantiate()
	game.tests = true
	root.add_child(game)
	game.set_process(false)
	game.open("water")
	var r: River = game.river
	var d: Dictionary = game.d
	d.coins = 9999
	for z in 4:
		game.sail(z)
		if z < 3:
			check(
				not game.game.upgrade("boat") and not game.game.purchase(0, 3 + z), "gate boat " + str(z)
			)
		game.open("map")
		game.ui.travel.select(16 + z)
		check(not game.ui.travel.route.is_empty(), "route " + str(z))
		game.ui.travel.activate()
		check(r.rowing and r.waypoint == 12 + z, "track")
		for i in 2000:
			var aim := r.bearing_point()
			var diff := angle_difference(-r.heading, (aim - r.pos).angle())
			r.advance(.04, 1. if absf(diff) < .45 else 0., clampf(-diff * 2, -1., 1.), z)
			if r.at_pool(z):
				break
		check(r.at_pool(z), "row to %d at %s" % [z, r.pos])
		if not r.at_pool(z):
			r.pos = River.pool(z)
		game.navigate(.01)
		game.challenge()
		var fight = game.ui.battle
		check(game.game.boss_ready(z), "free preview")
		fight.begin()
		var lake = game.lake
		var model = lake.guardians[z].fish.fish
		var start := r.pos
		var travel := 0.
		for frame in 94:
			lake._process(1. / 60.)
			fight._process(1. / 60.)
			travel = maxf(travel, start.distance_to(r.pos))
			check(r.at_pool(z) and r.gap(r.pos) >= River.CLEARANCE, "safe tow")
			if frame == 34:
				check(model.is_visible_in_tree() and model.global_position.y > 1.9, "breach")
				check(lake.line.visible and lake.pull > .1, "taut line")
		check(travel > .35, "boat displacement")
		check(lake.splash > 0, "landing spray")
		for i in 3:
			if fight.watching:
				fight._process(fight.limit * .7)
			fight._process(15.)
			fight._process(1.)
		check(
			not fight.active and not game.game.boss_ready(z) and not d.boss_parts.has(z), "loss lockout"
		)
		var other := Progress.new()
		other.data.merge(d.duplicate(true), true)
		check(not other.begin_boss(z), "no reattempt on reload")
		fight.leave()
		check(
			lake.duel == null and model.get_parent() == lake.guardians[z].fish and not lake.line.visible,
			"restore patrol and rod"
		)
		game.open("home")
		game.sleep()
		game.back()
		game.toggle_row()
		r.pos = River.pool(z)
		game.navigate(.01)
		game.challenge()
		fight = game.ui.battle
		fight.begin()
		for j in 3:
			match fight.mode:
				0:
					for i in 600:
						if absf(fight.marker() - fight.target) < fight.radius:
							break
						fight._process(.01)
					fight.key(KEY_SPACE)
				1:
					for move in fight.pattern:
						fight.key(KEY_LEFT if move else KEY_RIGHT)
				2:
					fight._process(fight.limit * .7)
					var moves: Array = fight.pattern.duplicate()
					if z == 3:
						moves.reverse()
					for move in moves:
						fight.key(KEY_RIGHT if move else KEY_LEFT)
			fight._process(1.)
		check(d.boss_parts.has(z) and not game.game.boss_ready(z), "earned part %d" % z)
		fight.leave()
		if z < 3:
			check(game.game.purchase(0, 3 + z), "buy boat")
		await process_frame
	print("Guardian tests finished with %d failures" % failures)
	quit(int(failures > 0))
