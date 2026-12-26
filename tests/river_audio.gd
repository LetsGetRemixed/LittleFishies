extends SceneTree
var failures := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, label: String):
	if not ok:
		failures += 1
		push_error(label)


func check_locations(game):
	var mix = game.river_audio
	var lake = game.lake
	var river = game.river
	for layer in [mix.falls, mix.wheel] + mix.habitats:
		check(layer.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD, "Location loop")
	for zone in [0, 3]:
		lake.set_zone(zone, 0, true)
		var landmark = mix.wheel if zone == 0 else mix.falls
		var location: Vector3 = lake.terrain.wheel_center if zone == 0 else lake.terrain.falls_center
		var site := Vector2(location.x, location.z)
		river.pos = site + Vector2.DOWN * 60.
		mix._process(2.)
		check(not landmark.playing, "Out of earshot")
		river.pos = site + Vector2.DOWN * 23.
		mix._process(2.)
		var distant: float = landmark.volume_db
		check(landmark.playing and landmark.global_position == location, "Spatial landmark")
		river.pos = site + Vector2.DOWN * 6.
		mix._process(2.)
		var near_db: float = landmark.volume_db
		check(near_db > distant + 2., "Closer is louder")
		river.pos = site + Vector2.DOWN * 60.
		mix._process(.1)
		check(landmark.playing and landmark.volume_db < near_db, "Fade on departure")
		mix._process(2.)
		check(not landmark.playing, "Stop distant loop")
	river.pos = river.point(212.)
	lake.set_zone(1, 0, true)
	mix._process(2.)
	check(mix.habitats[0].playing and not mix.habitats[1].playing, "Maples")
	lake.set_zone(2, 0)
	lake._process(lake.ZONE_FADE_SECONDS * .5)
	mix._process(.5)
	check(mix.habitats[0].playing and mix.habitats[1].playing, "Shared boundary")
	lake._process(lake.ZONE_FADE_SECONDS)
	mix._process(2.)
	check(not mix.habitats[0].playing and mix.habitats[1].playing, "Lagoon")
	lake.set_zone(3, 0, true)
	river.pos = river.point(415.)
	mix._process(2.)
	check(mix.habitats[2].playing and mix.falls.playing, "Starfall Deep")
	mix.set_muted(true)
	check(not mix.falls.playing and not mix.habitats[2].playing, "Mute location audio")
	mix.set_muted(false)
	mix._process(.1)


func run():
	var game = load("res://main.tscn").instantiate()
	game.tests = true
	root.add_child(game)
	game.set_process(false)
	game.open("water")
	game.toggle_row()
	var lake = game.lake
	var river = game.river
	var mix = game.river_audio
	lake.set_process(false)
	mix.set_process(false)
	mix.rng.seed = 12
	mix.set_muted(false)
	check(mix.current.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD, "Loop river")
	var dips := [0, 0]
	lake.blade_dipped.connect(
		func(side, point, power):
			dips[side] += 1
			check(point.y < .045 and power > .1, "Blade touches water")
	)
	var step := 1. / 60.
	river.pos = river.point(14)
	for i in 125:
		lake._process(step)
		mix._process(step)
	check(mix.current.playing and mix.blend == 1., "River fade in")
	check(
		(
			mix.duck.stream != null
			and mix.duck.global_position.distance_to(lake.wildlife.ducks[0].global_position) < .1
		),
		"Nearby call follows mallard"
	)
	check(dips == [0, 0], "No strokes while drifting")
	await create_timer(.12).timeout
	river.pos = river.point(42)
	mix.quack_in = 0.
	mix.chirp_in = 0.
	mix.duck.stop()
	mix.duck.stream = null
	for i in 240:
		river.power = Vector2(1., 0.)
		river.phase = fposmod(i / 90., 1.)
		lake._process(step)
		mix._process(step)
	check(mix.duck.stream == null and mix.bird.stream != null, "Quiet away from ducks, songbird calls")
	check(
		dips == [3, 0] and mix.oars[0].stream != null and mix.oars[1].stream == null,
		"Single blade strokes"
	)
	var history: Array[AudioStream] = []
	var pitches := {}
	var levels := {}
	for i in 30:
		var side := i % 2
		mix.stroke(side, Vector3.ZERO, 1.)
		var player: AudioStreamPlayer3D = mix.oars[side]
		check(not history.has(player.stream), "No repeat within five blade entries")
		history.append(player.stream)
		if history.size() > 5:
			history.pop_front()
		pitches[snappedf(player.pitch_scale, .01)] = true
		levels[snappedf(player.volume_db, .5)] = true
	check(pitches.size() > 5 and levels.size() > 3, "Varied sound at constant effort")
	await create_timer(.12).timeout
	game.d.muted = true
	game.apply_audio()
	mix.oars[1].stream = null
	mix.stroke(1, Vector3.ZERO, 1.)
	check(
		(
			not mix.current.playing
			and not mix.bird.playing
			and not mix.oars[0].playing
			and mix.oars[1].stream == null
		),
		"Mute all layers"
	)
	game.anchor()
	await create_timer(.12).timeout
	mix.set_muted(false)
	mix._process(step)
	check(mix.current.playing, "Current continues at anchor")
	check_locations(game)
	await create_timer(.12).timeout
	game.open("home")
	mix._process(2.)
	check(
		(
			not mix.current.playing
			and not mix.falls.playing
			and not mix.habitats[2].playing
			and is_equal_approx(game.ambience.volume_db, -10.)
		),
		"Cottage restores background"
	)
	# Give the mixer a chance to retire its last buffers before shutting down.
	game.queue_free()
	await create_timer(.5).timeout
	print("River audio tests finished with %d failures" % failures)
	quit(int(failures > 0))
