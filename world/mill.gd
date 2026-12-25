extends Node3D
## River mill. Its static architecture, moving wheel and water spray batch separately.

const DARK := Color("663e36")
const WOOD := Color("925039")
const OAK := Color("c88149")
const GOLD := Color("edb45e")
const CREAM := Color("fff3c9")
const WALL := Color("ffe3b2")
const LIGHT := Color("ffce6a")
const TEAL := Color("31817f")
const IRON := Color("404351")
const TURF := Color("8cc556")
const BLOOMS := [Color("ff6a5d"), Color("ffb22b"), Color("fff6d7"), Color("fc7d99")]
const STONES := [Color("978876"), Color("797478"), Color("baa995"), Color("80756f")]
const AXLE := Vector3(1.1, 1.77, 2.98)
const BUCKETS := 24
const TURN_SPEED := 0.41
const SPRAY_COUNT := 48

var _rand := RandomNumberGenerator.new()
var _body := SurfaceTool.new()
var _glass := SurfaceTool.new()
var _space := Transform3D.IDENTITY
var _wheel := MeshInstance3D.new()
var _spray := MultiMesh.new()
var _time := 0.0


func setup() -> void:
	_rand.seed = 8675309
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.92
	var glow := material.duplicate() as StandardMaterial3D
	glow.emission_enabled = true
	glow.emission = Color("ff9f28")
	glow.emission_energy_multiplier = 0.55
	_body.begin(Mesh.PRIMITIVE_TRIANGLES)
	_body.set_material(material)
	_glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	_glass.set_material(glow)
	_island()
	_granary()
	_loading_bay()
	_dock()
	var building := MeshInstance3D.new()
	building.name = "Mill and island"
	building.mesh = _glass.commit(_body.commit())
	add_child(building)
	_body.clear()
	_glass.clear()
	_body.begin(Mesh.PRIMITIVE_TRIANGLES)
	_body.set_material(material)
	_make_wheel()
	_wheel.name = "Waterwheel"
	_wheel.mesh = _body.commit()
	_wheel.position = AXLE
	add_child(_wheel)
	_body.clear()
	_make_spray()
	_process(0.0)

# Faces use conventional outward cross products. Godot expects clockwise winding.
func _face(a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	var surface := _glass if tint == LIGHT else _body
	surface.set_color(tint)
	surface.set_normal(_space.basis * (b - a).cross(c - a).normalized())
	surface.add_vertex(_space * a)
	surface.add_vertex(_space * c)
	surface.add_vertex(_space * b)


func _skirt(low: PackedVector3Array, high: PackedVector3Array, tint: Color) -> void:
	for i in low.size():
		var j := (i + 1) % low.size()
		_face(low[i], high[i], low[j], tint)
		_face(low[j], high[i], high[j], tint)


func _cap(points: PackedVector3Array, tint: Color, top: bool) -> void:
	for i in range(2, points.size()):
		if top:
			_face(points[0], points[i], points[i - 1], tint)
		else:
			_face(points[0], points[i - 1], points[i], tint)


func _box(p: Vector3, size: Vector3, tint: Color, rot := Basis.IDENTITY) -> void:
	var half := size * 0.5
	var low := PackedVector3Array()
	var high := PackedVector3Array()
	for v in [Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(-1, 0, -1), Vector3(1, 0, -1)]:
		low.append(p + rot * ((v - Vector3.UP) * half))
		high.append(p + rot * ((v + Vector3.UP) * half))
	_skirt(low, high, tint)
	_cap(high, tint, true)
	_cap(low, tint, false)


func _ring(p: Vector3, radius: Vector3, sides: int, rot := Basis.IDENTITY) -> PackedVector3Array:
	var points := PackedVector3Array()
	for i in sides:
		var angle := TAU * i / sides
		points.append(p + rot * (Vector3(cos(angle), 0, sin(angle)) * radius))
	return points


func _pole(a: Vector3, b: Vector3, r: float, tint: Color, end := -1.0, sides := 8) -> void:
	var rot := Basis(Quaternion(Vector3.UP, (b - a).normalized()))
	var low := _ring(a, Vector3.ONE * r, sides, rot)
	var high := _ring(b, Vector3.ONE * (r if end < 0.0 else end), sides, rot)
	_skirt(low, high, tint)
	_cap(low, tint, false)
	_cap(high, tint, true)


func _blob(p: Vector3, size: Vector3, tint: Color, sides := 6) -> void:
	var low := _ring(p - Vector3.UP * size.y * 0.65, size * 0.72, sides)
	var mid := _ring(p, size, sides)
	var high := _ring(p + Vector3.UP * size.y * 0.76, size * 0.65, sides)
	_skirt(low, mid, tint)
	_skirt(mid, high, tint)
	_cap(low, tint, false)
	for i in sides:
		_face(high[i], p + Vector3.UP * size.y, high[(i+1)%sides], tint)


func _pick(colors: Array) -> Color:
	return colors[_rand.randi_range(0, colors.size()-1)]


func _pine(p: Vector3, h: float) -> void:
	_pole(p, p + Vector3.UP * h * 0.55, h * 0.042, DARK, h * 0.024)
	var colors := [Color("2d705c"),Color("3b8768"),Color("58a16d"),Color("80b965")]
	for i in 4:
		var bottom := p + Vector3.UP * h * (0.23 + 0.15 * i)
		var r := h * (0.252 - 0.039 * i)
		var top := bottom + Vector3.UP * h * (0.42 - 0.033 * i)
		_pole(bottom - Vector3.UP * h * 0.045, bottom, r * 0.78, colors[i].darkened(0.15), r, 9)
		_pole(bottom, top, r, colors[i], 0.025, 9)


func _tree(p: Vector3) -> void:
	_pole(p, p + Vector3(0.1,2.95,0),0.22, WOOD,0.1)
	for i in 6:
		var a := TAU * i / 6
		var q := p + Vector3(cos(a)*0.78,2.49 + (i%3)*0.24,sin(a)*0.78)
		_pole(p+Vector3.UP*1.33,q,0.12,WOOD,0.06)
		_blob(q, Vector3(0.93,1.01,0.89), _pick([Color("dc9235"), Color("efb94c"), Color("f29a40")]),8)
	_blob(p+Vector3.UP*3.63,Vector3(1.19,1.2,1.14),Color("f9d85c"),8)


func _roof(peak: Vector3, width: float, run: float, drop: float, cols: int, rows: int) -> void:
	var start := _space
	var slope := atan2(drop,run)
	var length := Vector2(run, drop).length()
	var step := length/rows
	var w := width/cols
	for side in [0, 1]:
		var pitch := Basis(Vector3.UP, PI * side) * Basis(Vector3.RIGHT, slope)
		_space = start * Transform3D(pitch, peak)
		_box(Vector3(0,0,length*0.5),Vector3(width,0.15,length),TEAL.darkened(0.27))
		for i in rows:
			var odd := i%2
			for j in cols + odd:
				var tile_width := w
				var x := (j+(1-odd)*0.5)*w - width*0.5
				if odd and (j == 0 or j == cols):
					tile_width = w*0.5
					x -= signf(x) * w*0.25
				var shade := TEAL.lerp(Color("ffe499"), _rand.randf_range(0.0,0.16))
				var p := Vector3(x,0.12,step*(i+0.5)+_rand.randf_range(-0.016,0.016))
				_box(p,Vector3(tile_width-0.007,0.085,step+0.049),shade,Basis(Vector3.RIGHT,-0.12))
		for x in [-width*0.5,width*0.5]:
			_box(Vector3(x,0.016,length*0.5),Vector3(0.119,0.285,length+0.116), WOOD)
			_box(Vector3(x,0.132,length*0.5),Vector3(0.133,0.106,length+0.12),CREAM)
		_box(Vector3(0,-0.02,length),Vector3(width,0.206,0.112), DARK)
	_space = start
	_pole(peak+Vector3(-width*0.5-0.09,0.12,0),peak+Vector3(width*0.5+0.09,0.12,0),0.147,TEAL.darkened(0.12))



func _island() -> void:
	# A straight retaining wall leaves a clear channel beneath the buckets.
	var base := PackedVector3Array()
	var earth := PackedVector3Array()
	var turf := PackedVector3Array()
	for i in 48:
		var a := TAU * i / 48.0
		var p := Vector3(cos(a), 0, sin(a)) * _rand.randf_range(5.06, 5.34)
		if p.z > 1.79:
			p.z = minf(p.z, 1.79 + maxf(-p.x - 1.53, 0) * 1.22)
		base.append(p * 1.06 - Vector3.UP * 0.48)
		earth.append(p + Vector3.UP * 0.359)
		turf.append(p * 0.968 + Vector3.UP * 0.565)
		if p.z > 1.76 and p.x > -3.2 and p.x < 3.65:
			continue
		var radius := _rand.randf_range(0.29, 0.58)
		_blob(p + Vector3.UP * 0.13, Vector3(1.25, 1.0, 1.21) * radius, _pick(STONES))
		var shrub := p * 0.923 + Vector3.UP * 0.58
		_blob(shrub, Vector3(0.61, _rand.randf_range(0.29, 0.61), 0.6), _pick([TURF, Color("559954"), Color("70ae46")]))
		for j in 4:
			var angle := _rand.randf_range(-1.5, 1.5)
			var offset := Vector3(sin(angle), 0.68, cos(angle)) * 0.46
			_blob(shrub + offset, Vector3.ONE * _rand.randf_range(0.066, 0.121), _pick(BLOOMS), 5)
	_skirt(base, earth, Color("b58c65"))
	_skirt(earth, turf, Color("75a74a"))
	for i in turf.size():
		_face(Vector3.UP * 0.565, turf[i], turf[i-1], TURF)
	_tree(Vector3(4.25, 0.56, -1.05))
	_pine(Vector3(-4.21, 0.56, -1.69), 5.61)
	_pine(Vector3(-4.57, 0.56, -0.35), 3.57)
	_pine(Vector3(-3.36, 0.56, -3.32), 6.05)
	_pine(Vector3(2.64, 0.56, -3.53), 5.66)
	_pine(Vector3(1.04, 0.56, -4.33), 4.51)
	# Cattails tuck into both ends of the river wall.
	for patch: Vector3 in [Vector3(4.21,0,2.17), Vector3(-4.38,0,3.37)]:
		for i in 12:
			var foot := patch + Vector3(_rand.randf_range(-0.39, 0.39), -0.08, _rand.randf_range(-0.22, 0.29))
			var tip := foot + Vector3(_rand.randf_range(-0.27,0.27), _rand.randf_range(0.53,1.15), 0.09)
			_pole(foot, tip, 0.077, _pick([Color("77a344"), Color("a6b846"), Color("5e9347")]), 0.009, 4)
			if i % 3 == 0:
				_pole(tip, tip + (tip-foot)*0.33, 0.055, WOOD, 0.049, 6)


func _granary() -> void:
	var center := Vector3(1.1, 0, -0.4)
	_box(center + Vector3.UP * 1.05, Vector3(4.57, 2.71, 4.58), STONES[3])
	_box(center + Vector3.UP * 3.71, Vector3(4.4, 2.72, 4.4), WALL)
	for y in [2.42, 3.46, 4.99]:
		_box(center + Vector3.UP * y, Vector3(4.72, 0.193, 4.72), DARK)
	for i in 4:
		_space = Transform3D(Basis(Vector3.UP, i * PI * 0.5), center)
		_space.origin += _space.basis * Vector3.BACK * 2.2
		# Short end blocks on alternate courses keep the outside corners flush.
		var span := 4.651 if i % 2 else 4.256
		var pitch := span / 6.0
		for j in 6:
			var odd := j % 2
			for k in (6 + odd):
				var x := pitch * (k - 2.5 - odd*0.5)
				var w := pitch
				if odd and (k == 0 or k == 6):
					x -= signf(x) * pitch * 0.25
					w *= 0.5
				_box(Vector3(x, j*0.433-0.04, 0.054), Vector3(w-0.015, 0.417, 0.175), _pick(STONES))
		for x in [-2.166, -0.72, 0.72, 2.166]:
			_box(Vector3(x, 3.71, 0.034), Vector3(0.172, 2.63, 0.146), WOOD)
		for side in [-1, 1]:
			_box(Vector3(side*1.41, 2.938, 0.058), Vector3(0.158, 1.631, 0.129), WOOD, Basis(Vector3.BACK, side*0.98))
			_box(Vector3(0, 4.21, 0.038), Vector3(0.131, 1.981, 0.137), WOOD, Basis(Vector3.BACK, side*0.796))
			_window(Vector3(side * 1.435, 4.235, 0.11), 0.816, 0.859)
			if i == 1 or i == 2:
				_window(Vector3(side * 1.015, 1.54, 0.142), 0.821, 1.015)
		if i % 2 == 0:
			_gable()
	_space = Transform3D(Basis(Vector3.UP, PI/2), center)
	_roof(Vector3.UP * 7.19, 5.37, 2.77, 2.575, 13, 9)
	_space = Transform3D.IDENTITY
	var chimney := Vector3(-0.47, 5.38, -1.51)
	for i in 12:
		_box(chimney + Vector3.UP * i * 0.192, Vector3(0.655, 0.192, 0.63), _pick([Color("ae5643"), Color("c06b4c"), Color("b85d46")]))
	_box(chimney + Vector3.UP * 2.24, Vector3(0.838, 0.204, 0.804), DARK)
	_box(chimney + Vector3.UP * 2.374, Vector3(0.53, 0.108, 0.49), IRON)
	# Fixed bearing and shaft.
	_box(Vector3(1.1,1.79,2.002), Vector3(1.19, 1.07, 0.199), DARK)
	_pole(Vector3(1.1,1.77,2.05), AXLE, 0.26, IRON, -1.0, 12)


func _gable() -> void:
	_face(Vector3(-2.2, 5.01, 0), Vector3(2.2, 5.01, 0), Vector3(0, 7.201, 0), WALL)
	_box(Vector3(0, 6.103, 0.067), Vector3(0.184, 2.244, 0.136), WOOD)
	for s in [-1, 1]:
		_box(Vector3(s * 0.935, 5.651, 0.057), Vector3(0.134, 1.29, 0.107), WOOD)
		_box(Vector3(s * 1.011, 6.069, 0.101), Vector3(0.145, 2.881, 0.141), DARK, Basis(Vector3.BACK, s * 0.823))
	# Sunburst mullions in the loft window.
	var p := Vector3(0, 5.91, 0.173)
	_pole(p, p + Vector3.BACK * 0.055, 0.707, DARK, -1, 24)
	_pole(p + Vector3.BACK * 0.046, p + Vector3.BACK * 0.112, 0.622, GOLD, -1, 24)
	_pole(p + Vector3.BACK * 0.112, p + Vector3.BACK * 0.134, 0.539, LIGHT, -1, 24)
	for i in 4:
		_box(p + Vector3.BACK * 0.141, Vector3(1.11, 0.068, 0.057), WOOD, Basis(Vector3.BACK, i * PI / 4.0))
	_pole(p + Vector3.BACK * 0.134, p + Vector3.BACK * 0.203, 0.158, OAK, -1, 12)


func _window(p: Vector3, w: float, h: float) -> void:
	_box(p, Vector3(w+0.2, h+0.161, 0.153), DARK)
	_box(p + Vector3.BACK * 0.082, Vector3(w, h, 0.059), LIGHT)
	_box(p + Vector3.BACK * 0.131, Vector3(w, 0.072, 0.054), WOOD)
	_box(p + Vector3.BACK * 0.131, Vector3(0.07, h, 0.054), WOOD)
	var planter := p + Vector3(0, -h/2 - 0.127, 0.192)
	_box(planter, Vector3(w+0.317, 0.172, 0.36), TEAL)
	_box(planter + Vector3.UP * 0.071, Vector3(w+0.393, 0.061, 0.403), TEAL.lightened(0.22))
	for i in 7:
		var leaf := planter + Vector3((i/6.0-0.5)*(w+0.081), 0.12, _rand.randf_range(-0.038,0.044))
		_blob(leaf, Vector3(0.133,0.114,0.118), _pick([Color("579443"),Color("8dbb4b")]), 5)
		_blob(leaf + Vector3(0,_rand.randf_range(0.065,0.162),0.064), Vector3.ONE*0.079, _pick(BLOOMS), 5)


func _loading_bay() -> void:
	_space = Transform3D(Basis.IDENTITY, Vector3(-2.47, 0, 2.14))
	_box(Vector3(0, 1.935, -1.83), Vector3(2.62, 2.87, 3.66), WALL)
	_box(Vector3(0, 0.713, -1.83), Vector3(2.713, 0.41, 3.774), STONES[1])
	for x in [-1.253, 1.253]:
		_box(Vector3(x, 2.083, 0.026), Vector3(0.177, 2.63, 0.209), DARK)
	for y in [0.922,3.277]:
		_box(Vector3(0, y, -1.831), Vector3(2.836, 0.147, 3.836), WOOD)
	for side in [-1, 1]:
		var start := _space
		_space = start * Transform3D(Basis(Vector3.UP, side * PI/2), Vector3(side*1.31, 0, -1.83))
		_face(Vector3(-1.83, 3.344, 0), Vector3(1.83, 3.344, 0), Vector3(0, 4.852, 0), WALL)
		_window(Vector3(-0.862, 2.02, 0.05), 0.882, 1.232)
		_window(Vector3(0.862, 2.02, 0.05), 0.882, 1.232)
		_space = start
	_roof(Vector3(0,4.862,-1.83), 3.493, 2.325, 1.883, 8, 7)
	# Two arched plank doors with diagonal braces and brass handles.
	_pole(Vector3(0,2.034,0),Vector3(0,2.034,0.11),1.013,DARK,-1,24)
	_box(Vector3(0,1.424,0.015),Vector3(2.019,1.246,0.219),DARK)
	for i in 10:
		var x := (i-4.5)*0.169
		var h := 1.199 + sqrt(0.767 - x*x)
		_box(Vector3(x,0.799+h/2,0.161),Vector3(0.16,h,0.109), TEAL.lerp(Color("7ab6a9"), _rand.randf_range(0.08,0.26)))
	for side in [-1,1]:
		var x: float = side * 0.428
		_box(Vector3(x,1.628,0.23), Vector3(0.091,1.435,0.053), DARK, Basis(Vector3.BACK,-side * 0.542))
		for y in [1.02,2.229]:
			_box(Vector3(x,y,0.229),Vector3(0.824,0.103,0.078),WOOD)
		_blob(Vector3(0.151*side,1.605,0.276),Vector3.ONE*0.073,GOLD)
	# Hoist arm, brass pulley and rope hanging over the sack platform.
	_box(Vector3(-0.881,3.119,0.881), Vector3(0.191,0.189,2.219), DARK)
	_box(Vector3(-0.881,2.823,0.591), Vector3(0.132,0.128,1.266), WOOD, Basis(Vector3.RIGHT,-0.552))
	_pole(Vector3(-1.026,3.143,1.854),Vector3(-0.754,3.143,1.854),0.161,GOLD,-1,12)
	_pole(Vector3(-0.881,3.157,1.941),Vector3(-0.881,2.172,1.941),0.028,OAK)
	_pole(Vector3(-0.881,2.179,1.941),Vector3(-0.881,2.032,1.941),0.066,IRON)
	_pole(Vector3(-0.881,2.051,1.941),Vector3(-0.713,2.054,1.941),0.039,IRON)
	_pole(Vector3(-0.713,2.054,1.941),Vector3(-0.713,2.157,1.941),0.033,IRON)
	_space = Transform3D.IDENTITY


func _dock() -> void:
	_space = Transform3D(Basis.IDENTITY, Vector3(-2.55, 0, 2.27))
	for x in [-1.16, 1.16]:
		_box(Vector3(x, 0.624, 1.518), Vector3(0.213,0.213,3.369),DARK)
		for z in [0.55,1.824,3.0]:
			var p := Vector3(x,0,z)
			_pole(p - Vector3.UP*0.33,p + Vector3.UP*1.101,0.125,WOOD)
			_pole(p + Vector3.UP*1.101,p + Vector3.UP*1.14,0.133,GOLD)
			for i in 2:
				_pole(p+Vector3.UP*(0.914+i*0.06),p+Vector3.UP*(0.961+i*0.06),0.138,CREAM)
	for i in 13:
		_box(Vector3(0,0.76,i*0.253),Vector3(_rand.randf_range(2.497,2.604),0.115,0.24),_pick([OAK,Color("b97145"),Color("d79457")]))
	for i in 4:
		var p := Vector3(-0.77 + 0.492 * (i%2), 0.837, 2.03 + 0.51 * floorf(i / 2.0))
		_sack(p, _rand.randf_range(0.78, 1.04))
	_sack(Vector3(0.728,0.837,1.147),1.16)
	_sack(Vector3(0.368,0.837,1.523),0.96)
	# Wheat stalks.
	for i in 13:
		var p := Vector3(0.728,1.462,1.147)
		var stem := Vector3(_rand.randf_range(-0.258,0.271),_rand.randf_range(0.561,0.861),_rand.randf_range(-0.21,0.253))
		_pole(p,p + stem,0.017,GOLD,0.014,4)
		_pole(p + stem * 0.696, p + stem,0.052,Color("f6b837"),0.012,6)
	_space = Transform3D.IDENTITY


func _sack(p: Vector3, scale_factor: float) -> void:
	var canvas := _pick([Color("edce99"),Color("ebc289"),Color("ffe4ae")])
	_blob(p + Vector3.UP * 0.292*scale_factor, Vector3(0.302,0.431,0.298)*scale_factor, canvas, 9)
	for height in [0.265, 0.319]:
		_pole(p + Vector3.UP*height*scale_factor,p + Vector3.UP*(height+0.029)*scale_factor,0.306*scale_factor,TEAL,-1.0,9)
	_pole(p + Vector3.UP*0.55*scale_factor,p + Vector3.UP*0.647*scale_factor,0.207*scale_factor,canvas,0.091*scale_factor)
	_pole(p + Vector3.UP*0.642*scale_factor,p + Vector3.UP*0.752*scale_factor,0.087*scale_factor,canvas,0.169*scale_factor)
	_pole(p + Vector3.UP*0.599*scale_factor,p + Vector3.UP*0.653*scale_factor,0.133*scale_factor,WOOD)


func _make_wheel() -> void:
	# Each bucket spans two timber rims. Oak radial spokes are pinned to iron bands.
	var step := TAU / BUCKETS
	for i in BUCKETS:
		var a := i * step
		var rot := Basis(Vector3.BACK, a)
		var mid := Basis(Vector3.BACK, a + 0.5 * step)
		var plank := _pick([OAK, Color("b66c40"), Color("d58e51")])
		_box(rot * Vector3(1.957,0,0), Vector3(0.347, 0.097, 1.263), plank, rot)
		_box(mid * Vector3(1.817,0,0), Vector3(0.086, 0.487, 1.112), WOOD, mid)
		for side in [-1,1]:
			var z: float = side*0.546
			_box(mid * Vector3(1.853,0,z),Vector3(0.298,0.498,0.181),plank,mid)
			_box(mid * Vector3(1.736,0,z*1.159),Vector3(0.086,0.473,0.038),DARK,mid)
			_box(mid * Vector3(1.976,0,z*1.159),Vector3(0.062,0.534,0.038),IRON,mid)
			if i % 2 == 0:
				_box(rot * Vector3(0.988,0,z), Vector3(1.643,0.146,0.161), OAK, rot)
				_box(rot * Vector3(1.802,0,z*1.198),Vector3(0.216,0.187,0.057), DARK,rot)
				var bolt := rot * Vector3(1.806,0,z*1.234)
				_pole(bolt,bolt + Vector3.BACK * side * 0.061,0.062,GOLD,-1,6)
				_box(mid * Vector3(0.741,0.19,z),Vector3(0.097,0.476,0.114),WOOD,Basis(Vector3.BACK,a + step))
	_pole(Vector3.FORWARD*0.761,Vector3.BACK*0.761,0.364,DARK,-1,16)
	for side in [-1, 1]:
		var out: Vector3 = Vector3.BACK * side
		_pole(out*0.453,out*0.686,0.51,WOOD,-1,12)
		_pole(out*0.684,out*0.738,0.426,IRON,-1,12)
		_pole(out*0.738,out*0.798,0.318,OAK,-1,12)
		_pole(out*0.798,out*0.879,0.195,GOLD,-1,8)
		for i in 8:
			var v := Vector3.RIGHT.rotated(Vector3.BACK, TAU*i/8) * 0.371
			_pole(v + out*0.732, v + out*0.782, 0.037, GOLD,-1,6)


func _make_spray() -> void:
	var drops := MultiMeshInstance3D.new()
	var bead := SphereMesh.new()
	bead.radial_segments = 6
	bead.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("d8fffa")
	bead.material = mat
	_spray.transform_format = MultiMesh.TRANSFORM_3D
	_spray.mesh = bead
	_spray.instance_count = SPRAY_COUNT
	drops.multimesh = _spray
	drops.name = "Whitewater"
	drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(drops)


func _process(delta: float) -> void:
	if not _wheel.is_inside_tree():
		return
	_time = fmod(_time + delta, TAU / TURN_SPEED)
	_wheel.rotation.z = _time * TURN_SPEED
	# The wheel carries the river from left to right. Falling drops and low foam
	# share one batch. Phase tracks each bucket passing through the waterline.
	var phase := _wheel.rotation.z * BUCKETS / TAU
	for i in SPRAY_COUNT:
		var age := fposmod(phase + i*0.618, 1.0)
		var side := 1.0 if i % 3 else -1.0
		var z := AXLE.z + 0.761 * sin(i*7.71)
		var p := Vector3(AXLE.x + side * 0.991, 0.061, z)
		var size := Vector3(0.418,0.109,0.337)
		var lift := 4.0 * age * (1.0 - age)
		if i < 22:
			p.x += side * age * (0.43 + 0.413 * sin(i*4.72))
			p.y += lift * (0.29 + 0.237 * cos(i*2.17))
			p.z += age * 0.352
			size = Vector3(0.101,0.142,0.101)
		else:
			p.x += age*1.197 - 0.41
			p.z += 0.192
		_spray.set_instance_transform(i, Transform3D(Basis.from_scale(size * (0.073+lift)), p))
