extends Node3D

# The scenery is baked to one static mesh per region.
var surface: SurfaceTool
var rng := RandomNumberGenerator.new()
var zone := 0
var clouds := false


func setup(area: int, home: bool):
	zone = area
	rng.seed = 399 + area
	surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(0 if area == 0 else 3):
		var dist := 104.0 - row * 25
		for i in range(-7, 8):
			var h := rng.randf_range(6.5, 14.0) - row * 1.6
			var p := Vector3(i * dist * 0.17, -3, -dist + rng.randf_range(-7, 7))
			var c := ["88b4c9", "72abb5", "5a989e"][row] as String
			if area == 3:
				c = ["9e9ac6", "767fab", "536390"][row]
			mound(p, Vector3(rng.randf_range(14, 25), h, 12), c, 9, 0.24)
			if row == 2:
				for a in range(9):
					var v := p + Vector3(a * 1.8 - 8, 3.0, 10 + rng.randf_range(0, 3))
					pine(v - Vector3.UP * .61, rng.randf_range(2.1, 4.7), true)
	clouds = true
	for i in range([0, 8, 5, 0][area]):
		var p := Vector3(rng.randf_range(-64, 64), rng.randf_range(6.3, 12.6), -71)
		for j in range(6):
			var a := rng.randf_range(0.95, 2.5)
			mound(p + Vector3(j * 1.96, a * 0.31, j * 0.4), Vector3(a * 1.45, a, a), "ffefd9", 9)
	clouds = false
	# Near wooded headlands framing open water
	if zone != 3:
		isle(Vector3(17 if home else 11.6, 0, -10.6), 4.5, 8)
		isle(Vector3(9, 0, -21), 5.7, 11)
	isle(Vector3(-17.4, 0, -12), 6.5, 13)
	isle(Vector3(-10, 0, -25), 5.5, 9)
	if area != 0:
		isle(Vector3(4.5, 0, -32), 4.1, 5)
	if area != 0 and not home:
		if zone == 1:
			isle(Vector3(-8.5, 0, -9.8), 4.7, 9)
		landmark()
	if not home and area < 3:
		for side in [-1, 1]:
			var anchor := Vector3(side * 5.75, 0, 2.15)
			for i in range(34):
				var p := anchor + Vector3(rng.randf_range(-1.15, 1.15), 0, rng.randf_range(-1.55, 1.55))
				var h := rng.randf_range(0.34, 1.24)
				tuft(p, h, i % 4 == 0)
			for i in range(29):
				var p := Vector3(side * rng.randf_range(3.2, 5.7), 0.026, rng.randf_range(1.85, 3.61))
				if i % 3 == 0:
					p += Vector3(side * 1.4, 0, -4.35)
				lily(p, rng.randf_range(0.12, 0.31), i % 6 == 0)
	bake()


func bake():
	var mesh := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 1
	surface.set_material(mat)
	mesh.mesh = surface.commit()
	add_child(mesh)
	surface = null


func tri(a: Vector3, b: Vector3, c: Vector3, tint: Color):
	var normal := (c - a).cross(b - a).normalized()
	if clouds:
		normal = Vector3(0, 0.42 + normal.y * .25, 1).normalized()
	surface.set_normal(normal)
	surface.set_color(tint)
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)


func band(p: Vector3, base: float, top: float, h: float, tint: Color, sides := 8, lean := Vector3.ZERO):
	for i in range(sides):
		var a := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / sides)
		var b := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / sides)
		var q := p + Vector3.UP * h + lean
		tri(p + b * base, p + a * base, q + a * top, tint)
		if top > 0:
			tri(q + a * top, q + b * top, p + b * base, tint)
			tri(q, q + b * top, q + a * top, tint)


func mound(p: Vector3, scale3: Vector3, tint: Color, sides := 7, rough := 0.08):
	var last := PackedVector3Array()
	for j in range(5):
		var lat := -PI / 2 + j * PI / 4
		var row := PackedVector3Array()
		for i in range(sides):
			var angle := (i + j * 0.41) * TAU / sides
			var dir := Vector3(cos(lat) * cos(angle), sin(lat), -cos(lat) * sin(angle))
			row.append(
				p + dir * scale3 * (1 + rng.randf_range(-rough, rough) if j > 0 and j < 4 else 1.0)
			)
		if j > 0:
			for i in range(sides):
				if j > 1:
					tri(last[i], last[i - 1], row[i], tint)
				if j < 4:
					tri(row[i], last[i - 1], row[i - 1], tint)
		last = row


func pine(p: Vector3, h: float, far_away := false):
	var c := Color(["327864", "20746b", "397857", "276358"][rng.randi() % 4])
	if zone == 3:
		c = Color("365780")
	if far_away:
		c = Color("488788") if zone != 3 else Color("485577")
	band(p, h * 0.04, h * 0.023, h * 0.6, Color("73513f"), 6)
	for i in range(3):
		band(
			p + Vector3.UP * h * (0.20 + i * 0.19),
			h * (0.245 - i * 0.038),
			0,
			h * 0.49,
			c.lightened(0.055 * i),
			8
		)


func isle(p: Vector3, r: float, count: int):
	mound(p - Vector3.UP * 0.38, Vector3(r, 1.09, r * 0.72), "a49a82", 11)
	mound(p, Vector3(r * 0.95, 0.91, r * 0.64), ["99bd54", "dda753", "82bc75", "7866a0"][zone], 12)
	for j in range(count):
		var a := (
			p + Vector3(rng.randf_range(-r * 0.78, r * 0.78), 0.54, rng.randf_range(-0.25, 0.18) * r)
		)
		var h := rng.randf_range(2.1, 4.55)
		if p.x > 10 and j == 0:
			a = p + Vector3(-2.4, 0.48, -0.4)
			h = 4.8
		elif p.x > 10:
			a.x = maxf(a.x, p.x - .7)
		if p.x > 10 and j == 1:
			a = p + Vector3(-3.09, .49, .05)
			h = 2.26
		if j % 3 == 0 or zone == 1:
			band(a, 0.14, 0.09, h * 0.48, "795442", 6)
			var c := Color(["83b540", "e58946", "e99c9d", "a880be"][zone]).lightened(
				rng.randf_range(0, 0.14)
			)
			mound(a + Vector3.UP * h * 0.61, Vector3(0.31, 0.34, 0.31) * h, c, 8)
			for side in [-1, 1]:
				mound(a + Vector3(side * .2, .51, .09) * h, Vector3.ONE * .197 * h, c.darkened(.075), 8)
		else:
			pine(a, h)
	for j in range(19):
		var a := p + Vector3(cos(j * 2.4) * r, 0.04, sin(j * 2.4) * r * 0.71)
		mound(
			a, Vector3(1, 0.72, 1) * rng.randf_range(0.26, 0.94), ["808585", "a39a8b", "7c8482"][j % 3]
		)
		mound(
			a.lerp(p, 0.24) + Vector3.UP * 0.47,
			Vector3(1, 0.84, 1) * rng.randf_range(0.34, 0.84),
			["679842", "b9813b", "63a783", "6c74ac"][zone]
		)
		if p.z > -16:
			for petal in range(5):
				var b := (
					a.lerp(p, .36) + Vector3(rng.randf_range(-.4, .4), .76, rng.randf_range(-.36, .36))
				)
				mound(b, Vector3.ONE * .081, ["fff4be", "ff7952", "ffba35"][petal % 3], 5)


func tuft(p: Vector3, h: float, reed: bool):
	for j in range(5):
		var delta := Vector3(rng.randf_range(-0.46, 0.46), 0, rng.randf_range(-0.46, 0.46)) * h
		band(p, 0.064, 0, h * rng.randf_range(0.5, 1.1), ["709b42", "94ba47", "478453"][j % 3], 4, delta)
	if reed:
		band(p, 0.022, 0.019, 1.5 * h, "6b853b", 5)
		band(p + Vector3.UP * h * 1.21, 0.064, 0.058, h * 0.32, "98542b", 7)


func lily(p: Vector3, r: float, bloom: bool):
	var c := Color(["519954", "75b547", "96c14e"][rng.randi() % 3])
	var start := rng.randf_range(0, TAU)
	for i in range(11):
		var v := Vector3.RIGHT.rotated(Vector3.UP, start + TAU * i / 12) * r
		tri(p, p + v.rotated(Vector3.UP, PI / 6), p + v, c)
	if bloom:
		for i in range(7):
			var v := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 7)
			band(p, 0.039, 0.003, 0.11, "ffbac5", 5, v * 0.124)
		mound(p + Vector3.UP * 0.096, Vector3.ONE * 0.053, "ffbd3a")


func landmark(p := Vector3(-6.4, 0.58, -9.1)):
	if zone == 1:
		for i in range(5):
			band(
				p + Vector3.UP * 0.95 * i,
				1.09 - i * 0.11,
				0.98 - i * 0.11,
				0.95,
				["fff4db", "e05238"][i % 2],
				12
			)
		band(p + Vector3.UP * 4.75, 0.92, 0.92, 0.21, "4c5565", 12)
		band(p + Vector3.UP * 4.96, 0.58, 0.58, 0.76, "ffcf5c", 8)
		band(p + Vector3.UP * 5.72, 0.88, 0, 0.76, "c54a39", 12)
		for i in range(8):
			var side := Vector3.RIGHT.rotated(Vector3.UP, i * PI / 4)
			band(p + Vector3.UP * 4.96 + side * .58, .045, .045, .78, "4c5565", 5)
		for i in range(3):
			mound(p + Vector3(0, .79 + 1.28 * i, 1 - i * .135), Vector3(.19, .29, .087), "3b535b")
	elif zone == 2:
		# A natural sea arch with a crown of pink flowers.
		var at := Vector3(-6.9, 0, -11)
		for i in range(19):
			var angle := i * PI / 18
			var a := at + Vector3(3.85 * cos(angle), 4.67 * sin(angle), .32 * cos(angle))
			mound(a, Vector3(1.1, 1.23, 1.37), ["9788ac", "877c98", "786e98"][i % 3], 8)
			if i > 2 and i < 16:
				var crest := a + Vector3.UP * .98
				mound(crest, Vector3(1, .42, 1.26), "5ba690", 8)
				for j in range(4):
					mound(
						crest + Vector3(rng.randf_range(-.5, .5), .33, rng.randf_range(.4, 1.12)),
						Vector3.ONE * .21,
						["ff8ba4", "ffdfd5"][j % 2]
					)
		for i in range(9):
			var a := at + Vector3(rng.randf_range(-5, -3.3), 0, 1.24 + i * .39)
			mound(a, Vector3(.9, .7, .86), "6a6986")
			var lean := Vector3(rng.randf_range(-.51, .51), 0, 0)
			band(a, .18, .11, 1.5, "fb7878", 6, lean)
			band(a + Vector3.UP * .65 + lean * .4, .12, .063, .6, "ff9094", 6, Vector3(.4, 0, 0))
	else:
		for cluster in [Vector3(-8.6, 0, -9.2), Vector3(11, 0, -13), Vector3(6.7, 0, -24)]:
			for i in range(17):
				var a: Vector3 = (
					cluster + Vector3(rng.randf_range(-2.8, 2.8), 0, rng.randf_range(0, 2.1))
				)
				var h := rng.randf_range(.64, 5.5) * (1 - .19 * absf(a.x - cluster.x))
				var lean := Vector3((a.x - cluster.x) * .4, 0, 0)
				var c := Color(["6aafc8", "966dd2", "7478bd", "6accc9"][i % 4])
				var r := rng.randf_range(.32, .86)
				mound(a, Vector3(r * 1.5, .58, r * 1.7), "444570")
				band(a, r, r, h, c, 5, lean)
				band(a + Vector3.UP * h + lean, r, 0, r * 1.6, c.lightened(.31), 5, lean * .23)
