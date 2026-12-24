extends RefCounted
## One hooked fish. Distances are fractions of the track and times are seconds.
const Catalog = preload("res://fish/catalog.gd")
enum { GLIDE, DART, DIVE, RUN, WEAVE, SURGE }
const STYLES := ["Glider", "Darter", "Diver", "Runner", "Weaver", "Surger"]
const WIDTHS := [.30, .25, .28, .255, .235, .245]
const STEP := 1.0 / 120.0

var style: int
var width: float
var center := .5
var marker := .5
var velocity := 0.0
var progress := .30
var outside := 0.0
var edge_time := 0.0
var tracked := true
var escaped := false
var direction := 0
var fish_speed := 0.0
var _rng := RandomNumberGenerator.new()
var _pace: float
var _gain: float
var _drain: float
var _range: float
var _from := .5
var _goal := .5
var _leg_time := 0.0
var _duration := 0.0
var _pause := 0.0
var _rest_after := .45
var _tracked_ticks := 0
var _ticks := 0
var _leg := 0
var _side := 1
var _remaining := 0.0


static func behavior(shape: int) -> int:
	match shape:
		Catalog.SUNFISH, Catalog.CARP, Catalog.PUFFER, Catalog.VEIL:
			return GLIDE
		Catalog.MINNOW, Catalog.PERCH, Catalog.GOBY, Catalog.WRASSE:
			return DART
		Catalog.CATFISH, Catalog.ANGLER, Catalog.LANTERN, Catalog.LION:
			return DIVE
		Catalog.TROUT, Catalog.TUNA, Catalog.SAIL, Catalog.BILL:
			return RUN
		Catalog.EEL, Catalog.OAR, Catalog.ANGEL, Catalog.BANNER:
			return WEAVE
		_:
			return SURGE


func _init(fish: Dictionary, rod: int, fight_seed: int, lure := "plain"):
	_rng.seed = fight_seed
	var species := Catalog.get_fish(fish.id)
	style = behavior(species.shape)
	var difficulty: float = (species.zone * .20) + (fish.stars - 1) * .075 + (fish.id % 5) * .025
	width = WIDTHS[style] - .102 * difficulty + .015 * rod
	_pace = (.87 + .45 * difficulty) * _rng.randf_range(.96, 1.04)
	_gain = .151 - .045 * difficulty + .008 * rod
	_drain = .17 + .045 * difficulty
	if lure == "pearl":
		_drain *= .8
	elif lure == "storm":
		_pace *= 1.15
	_range = .5 - width * .5 - .025
	_side = 1 if _rng.randf() > .5 else -1
	_plan_leg()


func _plan_leg():
	# Give each family a readable rhythm. Distances and pauses vary per cast.
	var reach := _rng.randf_range(.69, 1.0)
	var speed := .35
	var rest := .2
	match style:
		GLIDE:
			speed = .26
			rest = .25
		DART:
			# Two short bursts in one direction followed by a rest.
			if _leg % 2 == 0:
				reach = _rng.randf_range(.10, .33)
				rest = .12
			else:
				rest = .52
			speed = .57
		DIVE:
			_side = -1 if _leg % 2 == 0 else 1
			speed = .57 if _side == -1 else .27
			rest = .42 if _side == -1 else .13
		RUN:
			speed = .46
			rest = .13
		WEAVE:
			if _leg % 3 == 1:
				reach = _rng.randf_range(.04, .36)
			speed = .43
			rest = .075
		SURGE:
			_side = 1 if _leg % 2 == 0 else -1
			speed = .66 if _side == 1 else .36
			rest = .46 if _side == 1 else .17
	_from = center
	_goal = .5 + _side * _range * reach
	_duration = maxf(.32, absf(_goal - _from) / (speed * _pace))
	_leg_time = 0.0
	_pause = _rest_after
	_rest_after = rest * _rng.randf_range(.82, 1.22) / _pace
	if style != DART or _leg % 2 == 1:
		_side *= -1
	_leg += 1


func advance(delta: float, held: bool, auto_reel: bool):
	# Fixed substeps keep the same steering response at 30, 60 and 144 Hz.
	_remaining += delta
	while _remaining >= STEP and not escaped and progress < 1.0:
		_remaining -= STEP
		_tick(held, auto_reel)


func accuracy() -> int:
	return floori(100.0 * _tracked_ticks / maxi(1, _ticks))


func _tick(held: bool, auto_reel: bool):
	var last := center
	if _pause > 0:
		_pause -= STEP
	else:
		_leg_time += STEP
		center = lerpf(_from, _goal, smoothstep(0.0, _duration, _leg_time))
		if _leg_time >= _duration:
			_plan_leg()
	fish_speed = (center - last) / STEP
	# A small directional cue telegraphs the next movement before it starts.
	direction = int(signf(_goal - _from)) if _pause <= .19 else 0
	if auto_reel:
		marker = center
	else:
		velocity = move_toward(velocity, .82 if held else -.78, STEP * 5.5)
		marker = clampf(marker + velocity * STEP, 0.0, 1.0)
		if marker == 0.0 or marker == 1.0:
			velocity = 0.0
			edge_time += STEP
		else:
			edge_time = 0.0
	tracked = absf(marker - center) <= width * .5
	_ticks += 1
	if tracked:
		_tracked_ticks += 1
		outside = 0.0
		progress = minf(1.0, progress + STEP * _gain)
	else:
		outside += STEP
		if outside > .10:
			progress = maxf(0.0, progress - STEP * _drain)
	escaped = progress <= 0.0 or edge_time >= 1.55
