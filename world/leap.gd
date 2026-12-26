extends Node3D
## A brief 3D view of the fish as it breaks the surface.
const Portrait = preload("res://fish/portrait.gd")
const Catalog = preload("res://fish/catalog.gd")
var fish := Node3D.new()
var tail := Node3D.new()
var drops: Array[MeshInstance3D] = []
var origin: Vector3
var span: float


func setup(lake, catch_data: Dictionary):
	origin = lake.target
	var info := Catalog.get_fish(catch_data.id)
	var colors: Array = Portrait.PALETTE[info.palette]
	if catch_data.has("guardian"):
		colors=Portrait.GUARDIAN_COLORS[catch_data.guardian]
	var dark := Color(colors[0])
	var base := Color(colors[1])
	var light := Color(colors[2])
	span = clampf(.65 + sqrt(catch_data.length) * .068, .72, 1.65)
	add_child(fish)
	fish.add_child(tail)
	var h: float = Portrait.SHAPES[info.shape][0] / 257.
	var w := h * .74
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last := PackedVector3Array()
	for i in range(17):
		var u := i / 16.
		var r := pow(sin(PI * u), .62) * (1.32 - .73 * u) + .14 * u
		var row := PackedVector3Array()
		for j in range(12):
			var angle := j * TAU / 12
			row.append(Vector3(u * .8 - .43, h * r * sin(angle), w * r * cos(angle)))
		if i > 0:
			for j in range(12):
				var tint := base
				if j in [3, 4]:
					tint = dark
				if j in [8, 9, 10, 11]:
					tint = base.lerp(Color("fff8d8"), .8)
				if i in [6, 9, 12] and j in [1, 2, 5, 6]:
					tint = light
				s.set_color(tint)
				for point in [row[j - 1], last[j - 1], last[j], last[j], row[j], row[j - 1]]:
					s.add_vertex(point)
		last = row
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	s.set_material(mat)
	s.generate_normals()
	var body := MeshInstance3D.new()
	body.mesh = s.commit()
	fish.add_child(body)
	tail.position.x = .31
	for side in [-1, 1]:
		var fin = lake.blob(tail, Vector3(.12, side * .065, 0), Vector3(.166, .061, .027), light)
		fin.rotation.z = side * .52
		var eye = Vector3(-.265, h * .22, side * w * .86)
		lake.blob(fish, eye, Vector3.ONE * .047, "fff3cb")
		lake.blob(fish, eye + Vector3(-.008, 0, side * .019), Vector3.ONE * .037, "172b39")
		fin = lake.blob(fish, Vector3(-.034, -h * .4, side * w), Vector3(.11, .04, .035), dark)
		fin.rotation.z = -.45
	lake.blob(fish, Vector3(0, h, 0), Vector3(.115, .05, .024), dark)
	for i in range(17):
		var drop = lake.blob(self, origin, Vector3(.026, .051, .026), "ccfafa", true)
		drops.append(drop)
	fly(0.)


func fly(seconds: float):
	var u := clampf((seconds - .07) / .8, 0, 1)
	fish.position = origin.lerp(Vector3(-.57, 1.09, .54), u) + Vector3.UP * (8.45 * u * (1 - u) - .26)
	fish.rotation = Vector3(.17 * sin(20 * u), .26 * sin(14 * u), atan2(8.45 * (2 * u - 1) - 1, 3.2))
	fish.scale = Vector3.ONE * span * (1. - smoothstep(.82, 1., u))
	tail.rotation.y = sin(30 * u) * .68
	for i in range(drops.size()):
		var v := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * (1.48 + .21 * (i % 4))
		v.y = 2.2 + .47 * (i % 7)
		var t := maxf(0, seconds - .093)
		drops[i].position = origin + v * t - Vector3.UP * 7.2 * t * t
		drops[i].visible = drops[i].position.y > .08
		drops[i].rotation.z = t * 7 + i
