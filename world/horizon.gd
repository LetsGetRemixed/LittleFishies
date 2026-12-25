extends "res://world/land.gd"

var boat: MeshInstance3D
var flock: Array[Node3D] = []
var elapsed := 0.
var at_sea := false


func start_mesh():
	surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)


func setup_coast(dream := false, lighthouse := true):
	at_sea = dream
	rng.seed = 612
	start_mesh()
	for side in [-1, 1]:
		# Step the headlands back from a clear channel to the horizon.
		for i in range(7):
			var p := Vector3(side * (26 + i * 10), -1.2, -93 + rng.randf_range(-9, 9))
			mound(p, Vector3(16, 4.3 + i * 1.5, 12), "74aaba", 10, .1)
		if not dream:
			for i in range(5):
				var p := Vector3(side * (17 + i * 5), -.6, -53 + rng.randf_range(-9., 3.))
				mound(p, Vector3(10, 3 + i * 1.4, 7), "569693", 10)
				for j in 7:
					pine(p + Vector3(j - 3, 1 + i, 3), rng.randf_range(2.1, 5.8), true)
	clouds = true
	for i in range(8):
		var p := Vector3(-78 + i * 22, rng.randf_range(7, 16), -94)
		for j in 6:
			var a := rng.randf_range(1.3, 3.1)
			mound(
				p + Vector3(j * 2.25, a * .6, j * .23),
				Vector3(a * 1.9, a * .69, a),
				"ffe5cb" if dream else "fff0dd",
				9
			)
	clouds = false
	if not dream and lighthouse:
		var point := Vector3(5.9, 0, -39)
		isle(point, 5.8, 0)
		zone = 1
		landmark(point + Vector3.UP * .86)
		for i in range(6):
			pine(point + Vector3(1.6 + i * .55, .37, -1), rng.randf_range(2.6, 4.0))
	bake()
	start_mesh()
	# Planked hull, raised bow, two curved canvas sails and a pennant.
	for j in 3:
		mound(
			Vector3(0, .12 + j * .19, 0),
			Vector3(2.15 + .29 * j, .25, .89),
			["285468", "fff2c7", "b65b39"][j],
			12,
			.018
		)
	band(Vector3.UP * .5, .073, .045, 5.35, "664538")
	band(Vector3(-.64, .48, 0), .72, .59, .57, "ffcc7c")
	band(Vector3(-.64, 1.05, 0), .8, .8, .12, "834435")
	for side in [-1, 1]:
		for k in 10:
			var a := k / 10.
			var b := (k + 1) / 10.
			var tip := Vector3(side * .1, 5.43, 0)
			var edge := Vector3(side * 2.17, -4.15, 0)
			var low := Vector3.DOWN * 4.15
			var wind := Vector3.BACK * .44
			var tint := Color("fff5ce" if side == 1 or k < 7 else "f56d44")
			var start := tip + low * a + wind * sin(PI * a)
			var end := tip + low * b + wind * sin(PI * b)
			tri(start, end, end + edge * b, tint)
			if k > 0:
				tri(start, end + edge * b, start + edge * a, tint)
	tri(Vector3(0, 5.89, 0), Vector3(0, 5.36, 0), Vector3(-1.24, 5.72, 0), "eb4635")
	bake()
	boat = get_child(-1)
	for i in 5:
		var gull := Node3D.new()
		add_child(gull)
		flock.append(gull)
		for side in [-1, 1]:
			start_mesh()
			var elbow := Vector3(.53 * side, .22, 0)
			tri(Vector3(0, 0, -.18), elbow, Vector3(0, 0, .27), "fff4cf")
			tri(elbow, Vector3(side * .99, .05, .13), Vector3(0, 0, .27), "fff4cf")
			tri(elbow, Vector3(side * 1.27, -.06, .16), Vector3(side * .99, .05, .13), "405966")
			bake()
			get_child(-1).reparent(gull, false)
	_process(0.)


func _process(delta):
	if not boat or not is_visible_in_tree():
		return
	elapsed += delta
	boat.position = (
		Vector3(-11 + elapsed * .56, 0, -26)
		if at_sea
		else Vector3(-1.5 + sin(elapsed * .088) * 4.7, 0, -51)
	)
	boat.rotation.z = .045 * sin(elapsed * 1.6)
	boat.position.y = .08 * sin(elapsed * 1.4)
	for i in flock.size():
		var t := elapsed * .23 + i * .18
		var bird := flock[i]
		bird.position = Vector3(
			sin(t - .79) * 11, 5.2 + sin(t * 2 + i) * .65 + i * .38, -31. - i * 1.6 + cos(t) * 3
		)
		bird.rotation.z = sin(t) * .19
		for side in 2:
			bird.get_child(side).rotation.z = (1. - side * 2) * (.08 + .35 * sin(elapsed * 4.5 + i))
