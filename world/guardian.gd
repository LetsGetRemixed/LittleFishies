extends Node3D
const River = preload("res://world/river.gd")
const Progress = preload("res://progress.gd")
const Leap = preload("res://world/leap.gd")
const TINT := ["baff82", "ff964b", "71edff", "d699ff"]
var fish: Leap
var z: int
var sparks: Array[Node3D] = []


func setup(lake, index: int):
	z = index
	var p := River.pool(z)
	position = Vector3(p.x, 0, p.y)
	fish = Leap.new()
	add_child(fish)
	fish.setup(lake, {"id": Progress.PORTRAITS[z], "length": 250., "guardian": z})
	for drop in fish.drops:
		drop.hide()
	fish.fish.scale = Vector3.ONE * (4.4 + .36 * z)
	# Crest, sail, trailing ribbons and luminous spines.
	for i in 5:
		var x: float = -.19 + .081 * i
		var h: float = [.18, .31, .135, .24][z] * (1. - .095 * i)
		var fin = lake.blob(fish.fish, Vector3(x, .12, 0), Vector3(.043, h, .04), Color(TINT[z]))
		fin.rotation.z = -.28 - i * .11
		if z == 2:
			for side in [-1, 1]:
				var ribbon = lake.blob(
					fish.tail,
					Vector3(.24, .02 * i, .05 * side),
					Vector3(.32, .024, .036),
					Color(TINT[z])
				)
				ribbon.rotation.z = (i - 2) * .29
	for i in 24:
		sparks.append(lake.blob(self, Vector3.ZERO, Vector3.ONE * .07, Color(TINT[z]), true))
	for i in 3:
		var top = lake.blob(
			self, Vector3((i - 1) * .38, 2.92, 0), Vector3(.13, .35, .13), "ffc241", true
		)
		top.rotation.z = (1 - i) * .48
		lake.blob(self, Vector3((i - 1) * .51, 3.26, 0), Vector3.ONE * .115, "fff6ad", true)
	lake.blob(self, Vector3(0, 2.64, 0), Vector3(.56, .137, .17), "ffbc37", true)
	tick(0.)


func tick(t: float):
	var a := t * (.58 + .08 * z)
	fish.fish.position = Vector3(
		3.45 * cos(a), .13 + .28 * sin(2 * a) + 1.1 * pow(maxf(0, sin(2 * a)), 8), 3.45 * sin(a)
	)
	fish.fish.rotation = Vector3(.06 * sin(5 * a), PI / 2 - a, -.26 * cos(2 * a))
	fish.tail.rotation.y = .55 * sin(6 * t)
	for i in sparks.size():
		var phase := t * .17 + i * TAU / sparks.size()
		sparks[i].position = Vector3(cos(phase) * 5., .18 + .16 * sin(i * 14 + t * 2.), sin(phase) * 5.)
