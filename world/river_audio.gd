extends Node
## River ambience follows the world, with individual blade and animal positions
## supplied by the same scene that handles the water and wildlife animations.
const CURRENT = preload("res://art/river/current.wav")
const WHEEL = preload("res://art/river/wheel.wav")
const FALLS = preload("res://art/river/cascade.wav")
# Willow Cove keeps the original water and songbirds. The other three
# habitats add their own stereo texture as the lighting changes.
const HABITATS = [
	preload("res://art/river/maples.wav"),
	preload("res://art/river/lagoon.wav"),
	preload("res://art/river/crystals.wav"),
]
const HABITAT_DB := [-21., -24., -25.]
const CALLS = [preload("res://art/river/robin.wav"), preload("res://art/river/trill.wav")]
const QUACKS = [preload("res://art/river/mallard.wav"), preload("res://art/river/quack.wav")]
const STROKES = [
	preload("res://art/river/dip.wav"),
	preload("res://art/river/swish.wav"),
	preload("res://art/river/eddy.wav"),
	preload("res://art/river/wash.wav"),
	preload("res://art/river/drift.wav"),
	preload("res://art/river/ripple.wav"),
	preload("res://art/river/glide.wav"),
	preload("res://art/river/lap.wav"),
	preload("res://art/river/skim.wav"),
	preload("res://art/river/curl.wav"),
]

var lake
var background: AudioStreamPlayer
var current := AudioStreamPlayer.new()
var wheel: AudioStreamPlayer3D
var falls: AudioStreamPlayer3D
var habitats: Array[AudioStreamPlayer] = []
var bird: AudioStreamPlayer3D
var duck: AudioStreamPlayer3D
var oars: Array[AudioStreamPlayer3D] = []
var rng := RandomNumberGenerator.new()
var muted := false
var blend := 0.
var chirp_in := 5.5
var quack_in := .85
var last_call := -1
var stroke_pool := STROKES.duplicate()
var recent := 0
var envelopes: Array[Tween] = [null, null]


func setup(world, ambience: AudioStreamPlayer):
	lake = world
	background = ambience
	add_child(current)
	current.stream = CURRENT
	current.volume_db = -80.
	for clip in HABITATS:
		var layer := AudioStreamPlayer.new()
		layer.stream = clip
		layer.volume_db = -80.
		add_child(layer)
		habitats.append(layer)
	wheel = emitter()
	wheel.stream = WHEEL
	falls = emitter()
	falls.stream = FALLS
	falls.panning_strength = .55
	bird = emitter()
	duck = emitter()
	for side in 2:
		oars.append(emitter())
	lake.blade_dipped.connect(stroke)


func emitter() -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	# Distance is mixed from the skiff, independent of camera orbit or zoom.
	player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	player.panning_strength = .85
	add_child(player)
	return player


func set_muted(value: bool):
	muted = value
	if muted:
		current.stop()
		for layer in habitats:
			layer.stop()
		for envelope in envelopes:
			if envelope and envelope.is_valid():
				envelope.kill()
		for player in [duck, bird, wheel, falls, oars[0], oars[1]]:
			player.stop()


func play_at(player: AudioStreamPlayer3D, clip: AudioStream, point: Vector3, db: float, pitch: float):
	player.global_position = point
	player.stream = clip
	player.volume_db = db
	player.pitch_scale = pitch
	player.play()


func stroke(side: int, point: Vector3, effort: float):
	if muted or not lake.afloat or not lake.river.rowing or effort < .14:
		return
	# Both blades share a history. The last five takes stay at the back of the pool.
	var pick := rng.randi_range(0, stroke_pool.size() - recent - 1)
	var clip: AudioStream = stroke_pool.pop_at(pick)
	stroke_pool.append(clip)
	recent = mini(5, recent + 1)

	# Keep the contact tied to the blade. Vary how much water the pull catches
	# and which part of the recording we hear, even at a steady rowing speed.
	var velocity := clampf(effort * rng.randf_range(.78, 1.12), 0., 1.)
	var db := lerpf(-32., -24., velocity) + rng.randf_range(-1.8, 1.)
	var pitch := rng.randf_range(.86, 1.06)
	var start := rng.randf_range(.004, .115)
	var end_trim := rng.randf_range(.04, .19)
	var duration := (clip.get_length() - start - end_trim) / pitch
	var attack := rng.randf_range(.035, .085)
	var release := rng.randf_range(.18, .34)
	var player := oars[side]
	if envelopes[side] and envelopes[side].is_valid():
		envelopes[side].kill()
	player.global_position = point
	player.stream = clip
	player.pitch_scale = pitch
	player.volume_db = db - 24.
	player.play(start)
	var envelope := player.create_tween()
	envelopes[side] = envelope
	envelope.tween_property(player, "volume_db", db, attack).set_trans(Tween.TRANS_QUAD).set_ease(
		Tween.EASE_OUT
	)
	envelope.tween_interval(duration - attack - release)
	envelope.tween_property(player, "volume_db", -80., release).set_trans(Tween.TRANS_QUAD).set_ease(
		Tween.EASE_IN
	)
	envelope.tween_callback(player.stop)


# Smooth in linear amplitude even when fast travel jumps across the map.
# Inactive loops stop entirely and restart at a random point on the next visit.
func fade_layer(player, weight: float, level: float, delta: float):
	var gain := db_to_linear(player.volume_db - level) if player.playing else 0.
	gain = lerpf(gain, weight, 1. - exp(-delta * 4.))
	if gain < .001 and weight <= 0.:
		if player.playing:
			player.stop()
		return
	player.volume_db = level + linear_to_db(maxf(gain, .0001))
	if not player.playing:
		player.play(rng.randf() * player.stream.get_length())


func surroundings(delta: float, on_river: bool):
	var nearby_wheel := 0.
	var nearby_falls := 0.
	if on_river:
		var pos: Vector2 = lake.river.pos
		var listener := Vector3(pos.x, 0., pos.y)
		wheel.global_position = lake.terrain.wheel_center
		falls.global_position = lake.terrain.falls_center
		nearby_wheel = 1. - smoothstep(5., 32., listener.distance_to(wheel.global_position))
		nearby_falls = 1. - smoothstep(6., 55., listener.distance_to(falls.global_position))
	var focus := .66 if lake.duel != null else (1. if lake.river.rowing else .81)
	fade_layer(wheel, nearby_wheel * blend * focus, -12., delta)
	fade_layer(falls, nearby_falls * blend * focus, -10., delta)
	# Leave room for the falls and for bite cues when the boat is anchored.
	var bed := focus * (1. - .48 * nearby_falls) if not lake.home and (on_river or lake.area > 0) else 0.
	for i in habitats.size():
		fade_layer(habitats[i], sqrt(lake.zone_mix[i + 1]) * bed, HABITAT_DB[i], delta)


func _process(delta: float):
	if muted:
		return
	var on_river: bool = lake.afloat and not lake.home
	blend = move_toward(blend, 1. if on_river else 0., delta * .86)
	surroundings(delta, on_river)
	background.volume_db = -10. + linear_to_db(maxf(.0003, 1. - blend))
	if blend <= 0.:
		if current.playing:
			current.stop()
		return
	if not current.playing:
		current.play()
	var busy: bool = lake.duel != null or not lake.river.rowing
	current.volume_db = (-21. if busy else -18.) + linear_to_db(blend)
	if not on_river or busy or blend < .35:
		return

	var animals = lake.wildlife
	var boat: Vector3 = lake.skiff.global_position
	var distance := INF
	if animals.visible and animals.family >= 0:
		duck.global_position = animals.ducks[0].global_position
		distance = boat.distance_to(duck.global_position)
		duck.volume_db = lerpf(-13., -30., smoothstep(4., 17., distance))
	if distance < 14.:
		quack_in -= delta
		if quack_in <= 0. and not bird.playing:
			play_at(
				duck,
				QUACKS[rng.randi_range(0, 1)],
				duck.global_position,
				duck.volume_db,
				rng.randf_range(.93, 1.08)
			)
			quack_in = rng.randf_range(11., 19.)
			chirp_in = maxf(chirp_in, 3.)
	elif distance > 20.:
		quack_in = minf(quack_in, 1.2)
	chirp_in -= delta
	# Leave the nighttime regions to their own wildlife and echoes.
	var daylight: float = lake.zone_mix.x + .63 * lake.zone_mix.y
	if chirp_in <= 0. and not duck.playing and daylight > .2:
		last_call = 1 - last_call if last_call >= 0 else rng.randi_range(0, 1)
		var side := 1 if rng.randf() > .5 else -1
		var s: float = -boat.z + rng.randf_range(-6., 11.)
		var perch := Vector3(lake.river.bank(s, side) + side * 2., 4.6, -s)
		play_at(
			bird,
			CALLS[last_call],
			perch,
			rng.randf_range(-19., -16.) + linear_to_db(daylight),
			rng.randf_range(.86, 1.05)
		)
		chirp_in = rng.randf_range(9., 17.)
		quack_in = maxf(quack_in, 3.)
