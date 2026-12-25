extends Node3D
## Batch the island by material. Moving ornaments use local pivots.
const River = preload("res://world/river.gd")

const DARK := Color("70463d")
const WOOD := Color("9d6249")
const OAK := Color("c98658")
const GOLD := Color("ecc078")
const CREAM := Color("fff1ca")
const WALL := Color("ffe4ae")
const LIGHT := Color("ffcb65")
const JADE := Color("267773")
const COPPER := Color("b46940")
const IRON := Color("364957")
const BRASS := Color("f8b744")
const PANE := Color("70d8df")
const LEAVES := [Color("377e56"), Color("64aa50"), Color("a5ca54")]
const ROOFS := [Color("cc5741"), Color("459588"), Color("566eb1"), Color("cc6383")]
const SHUTTERS := [Color("398982"), Color("bd6343"), Color("4f9188"), Color("538297")]
const BLOOMS := [Color("ff7666"), Color("ffba31"), Color("ffffdd"), Color("fb93b6")]
const STONES := [Color("a69888"), Color("958e81"), Color("c4af96"), Color("857c74")]

var _rand := RandomNumberGenerator.new()
var _body := SurfaceTool.new()
var _glass := SurfaceTool.new()
var _panes := SurfaceTool.new()
var _mat: StandardMaterial3D
var _moving: MeshInstance3D
var _windbell: MeshInstance3D
var _bird: MeshInstance3D
var _fish: MeshInstance3D
var _dinghy: MeshInstance3D
var _space := Transform3D.IDENTITY
var _roof_color: Color
var _paint: Color
var _extras: Array = []
var _nursery := 0
var _dock := 0
var _time := 0.0
var _smoke: Array[MeshInstance3D] = []


func setup(level: int, palette: int, garden: bool, extras: Array = [], nursery := 0, dock := 0) -> void:
	_rand.seed = 174125
	_roof_color = ROOFS[palette]
	_paint = SHUTTERS[palette]
	_extras = extras
	_nursery = nursery
	_dock = dock
	for surface in [_body, _glass, _panes]:
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.roughness = 0.96
		if surface == _body:
			_mat = material
		if surface == _glass:
			material.emission_enabled = true
			material.emission = Color("ff9f28")
			material.emission_energy_multiplier = 0.66
		if surface == _panes:
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			material.albedo_color.a = .34
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
			material.roughness = .18
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		surface.set_material(material)
	_island()
	_pier()
	_shoreline()
	_cottage()
	_garden(level, garden)
	if level >= 2:
		_porch()
	if level >= 3:
		_lookout()
	if _nursery > 0:
		_nursery_wing()
	if _dock >= 2:
		_boathouse()
	if _extras.has("herbs"):
		_herb_pots()
	if _extras.has("lamps"):
		_path_lanterns()
	if _extras.has("chimes"):
		_chimes()
	if _extras.has("bath"):
		_birdbath()
	if _extras.has("vane"):
		_vane(level)
	var house := MeshInstance3D.new()
	house.name = "Cottage island"
	house.mesh = _glass.commit(_body.commit())
	add_child(house)
	if _nursery > 0:
		var panes := MeshInstance3D.new()
		panes.name = "Sea glass"
		panes.mesh = _panes.commit()
		panes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(panes)
	_panes.clear()
	_body.clear()
	_glass.clear()
	_make_smoke()


# Faces use conventional outward cross products. Godot expects clockwise winding.
func _face(a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	var surface := _glass if tint == LIGHT else (_panes if tint == PANE else _body)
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
		_face(high[i], p + Vector3.UP * size.y, high[(i + 1) % sides], tint)


func _pick(colors: Array) -> Color:
	return colors[_rand.randi_range(0, colors.size() - 1)]


func _island() -> void:
	var base := PackedVector3Array()
	var shore := PackedVector3Array()
	var turf := PackedVector3Array()
	var grass := PackedVector3Array()
	for i in 32:
		var a := TAU * i / 32
		var d := Vector3(cos(a), 0, sin(a) * 0.96)
		var r := 4.96 + 0.19 * sin(a * 6) + _rand.randf_range(-0.13, 0.13)
		base.append(d * (r + 0.25) + Vector3.DOWN * 0.45)
		shore.append(d * r + Vector3.UP * 0.24)
		turf.append(d * (r + 0.045) + Vector3.UP * 0.34)
		grass.append(d * (r - 0.23) + Vector3.UP * 0.5)
	_skirt(base, shore, Color("bd9168"))
	_skirt(shore, turf, Color("769447"))
	_skirt(turf, grass, Color("a3bf57"))
	for i in grass.size():
		_face(Vector3.UP * 0.5, grass[i], grass[i - 1], Color("a2c85e"))
	# Short grass in the shade of the cottage and under the trees.
	_cap(_ring(Vector3(-0.2, 0.502, -0.79), Vector3(3.35, 0, 2.32), 14), Color("8ab450"), true)
	_cap(_ring(Vector3(3.23, 0.504, -1.58), Vector3(1.18, 0, 1.86), 11), Color("80af50"), true)
	_cap(_ring(Vector3(-3.19, 0.504, -0.72), Vector3(1.23, 0, 1.85), 11), Color("80af50"), true)
	for i in 62:
		var a := TAU * i / 62
		var d := Vector3(cos(a), 0, sin(a) * 0.96)
		var r := 5.0 + 0.19 * sin(a * 6) + _rand.randf_range(0, 0.31)
		if _dock >= 2 and d.x > .73 and d.z > .36:
			continue
		if d.z > 0 and absf(d.x * r + 0.85) < 1.05:
			continue
		var scale_factor := _rand.randf_range(0.21, 0.58)
		var elevation := 0.044 + 0.11 * sin(i * 1.41)
		_blob(d * r + Vector3.UP * elevation, Vector3(1.2, 0.79, 1) * scale_factor, _pick(STONES))
	for i in 7:
		var p := Vector3(-0.85 + sin(i * 2.9) * 0.087, 0.5, 1.66 + i * 0.43)
		_blob(p, Vector3(0.55, 0.047, 0.234), _pick([Color("d5b489"), Color("dfd1a6")]), 8)
	_rand.seed = 68733
	_pine(Vector3(-3.38, 0.5, -1.39), 4.9)
	if _nursery < 2:
		_pine(Vector3(-3.87, 0.5, -0.33), 3.6)
	_pine(Vector3(-2.25, 0.5, -3.26), 5.6)
	_pine(Vector3(0.64, 0.5, -3.96), 4.0)
	_pine(Vector3(2.6, 0.5, -3.04), 5.0)
	_tree(Vector3(3.42, 0.5, -2.15))
	for i in 39:
		var a := TAU * i / 39
		var p := Vector3(cos(a), 0, sin(a)) * 4.23
		if _nursery and p.x < -2.4 and p.z > -.55:
			continue
		if _dock >= 2 and p.x > 3.0 and p.z > 1.:
			continue
		if p.z > 0 and (absf(p.x + 0.85) < 1.04 or p.x > 1.35 and p.x < 3.7):
			continue
		var leaves := _pick([Color("4b9560"), Color("75b653"), Color("88bd57")])
		var bush_height := _rand.randf_range(0.26, 0.68)
		if p.z > 3.6 and p.x > 0.:
			bush_height = .221
		_blob(p + Vector3.UP * 0.57, Vector3(0.57, bush_height, 0.54), leaves, 7)
		for f in 4:
			var angle := _rand.randf_range(-0.88, 0.88)
			var ratio := _rand.randf_range(0.44, 0.81)
			var petal := p + Vector3(sin(angle) * 0.47, 0.57 + ratio * bush_height, cos(angle) * 0.46)
			_blob(petal, Vector3.ONE * 0.083, _pick(BLOOMS), 5)
	for i in 80:
		var p := Vector3(_rand.randf_range(-4, 4), 0.5, _rand.randf_range(1.3, 4.4))
		if p.length() > 4.42 or absf(p.x + 0.85) < 0.73 or (p.x > 1.1 and p.z < 3.2):
			continue
		_blades(p)


func _blades(p: Vector3) -> void:
	for i in [-1, 0, 1]:
		var tip := p + Vector3(i * 0.13, _rand.randf_range(0.13, 0.26), 0)
		var a := p + Vector3(i * 0.05 - 0.06, 0, 0)
		var b := p + Vector3(i * 0.05 + 0.06, 0, 0)
		var leaf := _pick([Color("81b445"), Color("599654")])
		_face(a, b, tip, leaf)
		_face(b, a, tip, leaf)


func _pine(p: Vector3, h: float) -> void:
	_pole(p, p + Vector3.UP * h * 0.55, h * 0.042, DARK, h * 0.024)
	var colors := [Color("2d705c"), Color("3b8768"), Color("58a16d"), Color("80b965")]
	for i in 4:
		var bottom := p + Vector3.UP * h * (0.23 + 0.15 * i)
		var r := h * (0.252 - 0.039 * i)
		var top := bottom + Vector3.UP * h * (0.42 - 0.033 * i)
		_pole(bottom - Vector3.UP * h * 0.045, bottom, r * 0.78, colors[i].darkened(0.15), r, 9)
		_pole(bottom, top, r, colors[i], 0.025, 9)


func _tree(p: Vector3) -> void:
	_pole(p, p + Vector3(0.1, 2.95, 0), 0.22, WOOD, 0.1)
	for i in 6:
		var a := TAU * i / 6
		var q := p + Vector3(cos(a) * 0.78, 2.49 + (i % 3) * 0.24, sin(a) * 0.78)
		_pole(p + Vector3.UP * 1.33, q, 0.12, WOOD, 0.06)
		_blob(
			q, Vector3(0.93, 1.01, 0.89), _pick([Color("dc9235"), Color("efb94c"), Color("f29a40")]), 8
		)
	_blob(p + Vector3.UP * 3.63, Vector3(1.19, 1.2, 1.14), Color("f9d85c"), 8)


func _cottage() -> void:
	_rand.seed = 671
	_box(Vector3(-0.3, 0.7, -0.95), Vector3(4.54, 0.44, 3.34), STONES[3])
	for i in 10:
		_box(Vector3(-2.34 + i * 0.452, 0.648, 0.704), Vector3(0.444, 0.309, 0.19), _pick(STONES))
	_box(Vector3(-0.3, 1.94, -0.95), Vector3(4.4, 2.2, 3.2), WALL)
	for x in [-2.46, -1.51, -0.19, 1.86]:
		_box(Vector3(x, 1.96, 0.65), Vector3(0.17, 2.2, 0.19), WOOD)
	for z in [0.59, -2.49]:
		_box(Vector3(1.9, 1.96, z), Vector3(0.14, 2.2, 0.17), WOOD)
	for y in [0.93, 2.9]:
		_box(Vector3(-0.3, y, -0.95), Vector3(4.62, 0.17, 3.4), DARK)
	# Side gables. Windows are built in the local frame of each facade.
	for side in [-1, 1]:
		_space = Transform3D(Basis(Vector3.UP, side * PI / 2), Vector3(-0.3 + 2.2 * side, 0, -0.95))
		_face(Vector3(-1.6, 3, 0), Vector3(1.6, 3, 0), Vector3(0, 4.56, 0), WALL)
		_box(Vector3(0, 3.76, 0.015), Vector3(0.105, 1.45, 0.09), WOOD)
		_porthole(Vector3(0, 3.58, 0.095), 0.381)
		for x in [-0.68, 0.68]:
			_window(Vector3(x, 1.91, 0), 0.79, 0.94, false)
	_space = Transform3D.IDENTITY
	_roof(Vector3(-0.3, 4.55, -0.95), 5.23, 2.035, 1.81, 14, 7)
	_window(Vector3(0.825, 1.92, 0.65), 1.085, 1.07, true)
	_window(Vector3(-2.0, 1.9, 0.65), 0.54, 0.87, false)
	_entrance()
	# Rain barrel under the left eaves.
	var c := Vector3(-2.03, 0.515, 1.135)
	_pole(c, c + Vector3.UP * 0.369, 0.289, OAK, 0.342, 12)
	_pole(c + Vector3.UP * 0.369, c + Vector3.UP * 0.727, 0.342, OAK, 0.29, 12)
	for y in [0.085, 0.566, 0.718]:
		_pole(c + Vector3.UP * y, c + Vector3.UP * (y + 0.054), 0.338, DARK, -1, 12)
	_pole(c + Vector3.UP * 0.77, c + Vector3.UP * 0.778, 0.27, Color("70b5b3"), -1, 12)
	# Brick chimney, including a dark flue and a corbelled cap.
	for i in 10:
		var y := 3.82 + i * 0.172
		var brick := _pick([Color("b9654c"), Color("c67453"), Color("ae614c")])
		_box(Vector3(-1.95, y, -1.44), Vector3(0.52, 0.172, 0.55), brick)
	_box(Vector3(-1.95, 5.5, -1.44), Vector3(0.7, 0.17, 0.71), DARK)
	_box(Vector3(-1.95, 5.6, -1.44), Vector3(0.42, 0.05, 0.42), Color("433a3c"))


func _roof(peak: Vector3, width: float, run: float, drop: float, cols: int, rows: int) -> void:
	var start := _space
	var slope := atan2(drop, run)
	var length := Vector2(run, drop).length()
	var step := length / rows
	var w := width / cols
	for side in [0, 1]:
		var pitch := Basis(Vector3.UP, PI * side) * Basis(Vector3.RIGHT, slope)
		_space = start * Transform3D(pitch, peak)
		_box(Vector3(0, 0, length * 0.5), Vector3(width, 0.15, length), _roof_color.darkened(0.27))
		for i in rows:
			var odd := i % 2
			for j in cols + odd:
				var tile_width := w
				var x := (j + (1 - odd) * 0.5) * w - width * 0.5
				if odd and (j == 0 or j == cols):
					tile_width = w * 0.5
					x -= signf(x) * w * 0.25
				var shade := _roof_color.lerp(Color("ffe499"), _rand.randf_range(0.0, 0.16))
				var p := Vector3(x, 0.12, step * (i + 0.5) + _rand.randf_range(-0.016, 0.016))
				_box(
					p,
					Vector3(tile_width - 0.007, 0.085, step + 0.049),
					shade,
					Basis(Vector3.RIGHT, -0.12)
				)
		for x in [-width * 0.5, width * 0.5]:
			_box(Vector3(x, 0.016, length * 0.5), Vector3(0.119, 0.285, length + 0.116), WOOD)
			_box(Vector3(x, 0.132, length * 0.5), Vector3(0.133, 0.106, length + 0.12), CREAM)
		_box(Vector3(0, -0.02, length), Vector3(width, 0.206, 0.112), DARK)
	_space = start
	_pole(
		peak + Vector3(-width * 0.5 - 0.09, 0.12, 0),
		peak + Vector3(width * 0.5 + 0.09, 0.12, 0),
		0.147,
		_roof_color.darkened(0.12)
	)


func _porthole(p: Vector3, r: float) -> void:
	var out := Vector3.BACK
	_pole(p - out * 0.09, p + out * 0.02, r, DARK, r, 16)
	_pole(p + out * 0.02, p + out * 0.06, r * 0.88, CREAM, -1, 16)
	_pole(p + out * 0.06, p + out * 0.081, r * 0.74, LIGHT, -1, 16)
	_box(p + out * 0.09, Vector3(r * 1.56, 0.046, 0.049), WOOD)
	_box(p + out * 0.09, Vector3(0.046, r * 1.56, 0.049), WOOD)


func _window(p: Vector3, w: float, h: float, shutters: bool) -> void:
	_box(p, Vector3(w + 0.18, h + 0.2, 0.167), WOOD)
	_box(p + Vector3.BACK * 0.083, Vector3(w + 0.063, h + 0.065, 0.039), CREAM)
	_box(p + Vector3.BACK * 0.11, Vector3(w - 0.056, h - 0.056, 0.03), LIGHT)
	_box(p + Vector3.BACK * 0.131, Vector3(0.056, h, 0.04), WOOD)
	_box(p + Vector3.BACK * 0.131, Vector3(w, 0.056, 0.04), WOOD)
	_box(p + Vector3(0, h / 2 + 0.102, 0.1), Vector3(w + 0.32, 0.101, 0.26), DARK)
	if shutters:
		for s in [-1, 1]:
			var q := p + Vector3(s * (w / 2 + 0.267), 0, 0.07)
			_box(q, Vector3(0.305, h + 0.08, 0.119), _paint)
			for i in 6:
				_box(
					q + Vector3(0, 0.395 - 0.154 * i, 0.062),
					Vector3(0.243, 0.099, 0.06),
					_paint.lightened(0.12)
				)
	var planter := p + Vector3(0, -h / 2 - 0.101, 0.194)
	_box(planter, Vector3(w + 0.27, 0.22, 0.37), _paint.darkened(0.15))
	_box(planter + Vector3.UP * 0.085, Vector3(w + 0.34, 0.08, 0.41), _paint)
	for i in 7:
		var leaf := (
			planter + Vector3((i / 6.0 - 0.5) * (w + 0.12), 0.155, _rand.randf_range(-0.05, 0.05))
		)
		_blob(leaf, Vector3(0.128, 0.115, 0.12), _pick([Color("49804d"), Color("81ac4d")]), 5)
		_blob(
			leaf + Vector3(0, _rand.randf_range(0.067, 0.163), 0.066),
			Vector3.ONE * 0.083,
			_pick(BLOOMS),
			5
		)


func _entrance() -> void:
	_space = Transform3D(Basis.IDENTITY, Vector3(-0.85, 0, 1.235))
	_box(Vector3(0, 1.55, -0.322), Vector3(1.45, 2.08, 0.66), WALL)
	_face(Vector3(-0.725, 2.56, 0.01), Vector3(0.725, 2.56, 0.01), Vector3(0, 3.51, 0.01), WALL)
	_box(Vector3(0, 2.59, 0.067), Vector3(1.58, 0.114, 0.17), WOOD)
	_porthole(Vector3(0, 2.91, 0.057), 0.231)
	_space = _space * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, 0, -0.42))
	_roof(Vector3(0, 3.59, 0), 1.47, 0.97, 1.16, 5, 4)
	_space = Transform3D(Basis.IDENTITY, Vector3(-0.85, 0, 1.235))
	for side in [-1, 1]:
		_box(Vector3(side * 0.662, 1.58, 0.028), Vector3(0.159, 2.05, 0.16), WOOD)
	_box(Vector3(0, 1.51, 0.033), Vector3(1.154, 1.84, 0.083), DARK)
	for i in 6:
		_box(Vector3((i - 2.5) * 0.158, 1.53, 0.105), Vector3(0.154, 1.612, 0.098), _paint)
	_porthole(Vector3(0, 1.975, 0.178), 0.263)
	for y in [0.879, 1.513]:
		_box(Vector3(0, y, 0.175), Vector3(0.977, 0.087, 0.062), _paint.darkened(0.11))
	_blob(Vector3(0.309, 1.363, 0.225), Vector3.ONE * 0.066, GOLD, 8)
	for i in 2:
		_box(Vector3(0, 0.56 + 0.106 * i, 0.41 - i * 0.219), Vector3(1.38 - i * 0.12, 0.125, 0.406), OAK)
	_space = Transform3D.IDENTITY


func _pier() -> void:
	_space = Transform3D(Basis.IDENTITY, River.PIER_BASE)
	for x in [-0.66, 0.66]:
		_box(Vector3(x, 0.314, 1.104), Vector3(0.16, 0.182, 2.42), DARK)
		for z in [0.31, 1.2, 2.107]:
			var p := Vector3(x * 1.24, 0, z)
			_pole(p - Vector3.UP * 0.3, p + Vector3.UP * 0.892, 0.109, WOOD)
			_pole(p + Vector3.UP * 0.89, p + Vector3.UP * 0.92, 0.111, GOLD)
			for i in 2:
				_pole(
					p + Vector3.UP * (0.709 + 0.059 * i),
					p + Vector3.UP * (0.76 + 0.059 * i),
					0.125,
					CREAM
				)
	for i in 10:
		var wood := _pick([OAK, Color("be835c"), Color("dd9f67")])
		_box(Vector3(0, 0.46, i * 0.236), Vector3(_rand.randf_range(1.57, 1.67), 0.103, 0.22), wood)
		for x in [-0.632, 0.632]:
			_pole(Vector3(x, 0.51, i * 0.236), Vector3(x, 0.516, i * 0.236), 0.023, DARK, -1, 5)
	if _dock >= 1:
		_lantern_pier()
		_space = Transform3D.IDENTITY
		return
	# A little beacon marks the dock at dusk.
	var p := Vector3(-0.821, 0.915, 1.2)
	_pole(p, p + Vector3.UP * 0.71, 0.073, WOOD)
	_pole(p + Vector3.UP * 0.698, p + Vector3.UP * 0.803, 0.168, DARK, 0.214, 6)
	_pole(p + Vector3.UP * 0.801, p + Vector3.UP * 1.173, 0.156, LIGHT, 0.192, 6)
	for i in 6:
		var arm := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 6)
		_pole(
			p + Vector3.UP * 0.792 + arm * 0.156,
			p + Vector3.UP * 1.183 + arm * 0.192,
			0.018,
			DARK,
			-1,
			4
		)
	_pole(p + Vector3.UP * 1.172, p + Vector3.UP * 1.38, 0.281, _paint, 0.067, 6)
	_blob(p + Vector3.UP * 1.38, Vector3.ONE * 0.057, GOLD)
	_space = Transform3D.IDENTITY


func _shoreline() -> void:
	_rand.seed = 338
	for angle in [0.63, 1.302, 2.225, -0.314, -2.77]:
		if _dock >= 2 and angle == .63:
			continue
		var p := Vector3(cos(angle), 0, sin(angle)) * 5.22
		for i in 7:
			var foot := (
				p + Vector3(_rand.randf_range(-0.21, 0.21), -0.04, _rand.randf_range(-0.24, 0.24))
			)
			var tip := (
				foot
				+ Vector3(
					_rand.randf_range(-0.26, 0.24),
					_rand.randf_range(0.49, 1.011),
					_rand.randf_range(-0.18, 0.144)
				)
			)
			_pole(foot, tip, 0.064, _pick([Color("6e9841"), Color("9fb345"), Color("78ad43")]), 0.009, 4)
			if i % 3 == 0:
				_pole(tip, tip + (tip - foot) * 0.24, 0.047, Color("a85d38"), 0.044, 5)
		for i in 4:
			var here := p.rotated(Vector3.UP, 0.066 * i) * _rand.randf_range(1.081, 1.153)
			_blob(here + Vector3.UP * 0.026, Vector3(0.279, 0.04, 0.23), Color("58994b"), 7)
			if i == 2:
				for j in 5:
					var petal := Vector3.RIGHT.rotated(Vector3.UP, TAU * j / 5) * 0.098
					_pole(
						here + Vector3.UP * 0.072,
						here + petal + Vector3.UP * 0.167,
						0.059,
						Color("ffafc5"),
						0.031,
						5
					)
				_blob(here + Vector3.UP * 0.133, Vector3.ONE * 0.06, GOLD)


func _garden(level: int, ripe: bool):
	_rand.seed = 513
	var rows := (1 if level == 0 else 2) + int(_extras.has("beds"))
	for row in rows:
		var p := Vector3(2.071, .5, 2.93 - row * .8)
		var h := .224 + .124 * row
		_box(p + Vector3.UP * h * .5, Vector3(2.06, h, .714), WOOD)
		_box(p + Vector3.UP * h, Vector3(2.125, .067, .752), OAK)
		_box(p + Vector3.UP * (h + .034), Vector3(1.98, .03, .592), DARK)
		for k in 7:
			_box(
				p + Vector3((k - 3) * .286, h * .5, .358),
				Vector3(.275, h - .012, .04),
				OAK.darkened(.074 * (k % 3))
			)
		for side in [-1, 1]:
			for z in [-.318, .318]:
				var post := p + Vector3(.97 * side, 0, z)
				_box(post + Vector3.UP * h * .5, Vector3(.116, h + .109, .127), _paint)
				_box(post + Vector3.UP * (h + .054), Vector3(.145, .047, .155), GOLD)
		for i in 5:
			var q := p + Vector3((i - 2) * .373, h + .14, .041 * (i % 2))
			_blob(q, Vector3(.246, .143, .221), LEAVES[0], 7)
			for j in 4:
				var a := j * 1.57 + i
				var leaf := q + Vector3(cos(a) * .155, .082, sin(a) * .142)
				_blob(leaf, Vector3(.122, .087, .129), LEAVES[1 + (i + j) % 2], 5)
			if i % 2 == 0:
				_flower(q + Vector3(-.114, .123, .153), .072, CREAM)
			if ripe:
				var tint := Color("eb3951") if (row + i) % 3 != 1 else Color("ff9031")
				for j in 2:
					var berry := q + Vector3(.142 * j - .048, .215 - j * .064, .014 + j * .14)
					_blob(berry, Vector3.ONE * (.105 - .015 * j), tint, 8)
					_blob(berry + Vector3(.036, .053, .063), Vector3.ONE * .022, CREAM, 5)
					_blob(berry + Vector3.UP * .095, Vector3(.063, .029, .061), LEAVES[0], 5)
		if row == 2:
			_box(p + Vector3(0, h + .17, -.281), Vector3(2.09, .091, .084), _paint)
			for k in 4:
				_rod(
					p + Vector3((k - 1.5) * .607, h, -.281),
					p + Vector3((k - 1.5) * .607, h + .24, -.281),
					.042,
					WOOD
				)
	if level < 1:
		return
	# Leave the path to the side landing open.
	for i in 7:
		var p := Vector3(3.36, .5, -.035 + i * .321)
		_box(p + Vector3.UP * .303, Vector3(.123, .61, .194), CREAM)
		_box(p + Vector3.UP * .61, Vector3(.126, .136, .136), CREAM, Basis(Vector3.RIGHT, PI / 4))
	for y in [.673, .942]:
		_box(Vector3(3.364, y, .927), Vector3(.148, .079, 2.16), OAK)


func _porch() -> void:
	_space = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(1.91, 0.5, -0.82))
	for i in 7:
		_box(Vector3(0, 0.105, i * 0.213 + 0.107), Vector3(2.779, 0.194, 0.2), OAK)
	for x in [-1.253, 1.253]:
		_box(Vector3(x, 1.043, 1.294), Vector3(0.112, 2.08, 0.112), WOOD)
		_box(Vector3(x, 0.308, 1.294), Vector3(0.19, 0.529, 0.19), DARK)
	for i in 11:
		var cloth := CREAM if i % 2 == 0 else _paint
		_box(
			Vector3((i - 5) * 0.27, 2.16, 0.768),
			Vector3(0.27, 0.074, 1.588),
			cloth,
			Basis(Vector3.RIGHT, 0.222)
		)
		_box(Vector3((i - 5) * 0.27, 1.896, 1.525), Vector3(0.27, 0.216, 0.058), cloth)
	_pole(Vector3(0, 0.2, 0.89), Vector3(0, 0.735, 0.89), 0.096, WOOD)
	_pole(Vector3(0, 0.72, 0.89), Vector3(0, 0.805, 0.89), 0.412, GOLD)
	for x in [-0.768, 0.768]:
		_pole(Vector3(x, 0.2, 0.89), Vector3(x, 0.536, 0.89), 0.128, DARK)
		_pole(Vector3(x, 0.455, 0.89), Vector3(x, 0.558, 0.89), 0.229, _paint)
	_space = Transform3D.IDENTITY
	# Porch tea and a scalloped strand of lights, clear of the greenhouse roof.
	_pole(Vector3(2.768, 1.292, -.74), Vector3(2.768, 1.502, -.74), .097, CREAM, .11)
	_pole(Vector3(2.768, 1.502, -.74), Vector3(2.768, 1.514, -.74), .098, DARK)
	for i in 7:
		var p := Vector3(1.89 + i * .24, 2.548 - i * .051, .584)
		_box(p, Vector3(.235, .13, .064), CREAM if i % 2 == 0 else _paint)
		_blob(p + Vector3.DOWN * .044, Vector3(.118, .098, .043), CREAM if i % 2 == 0 else _paint, 8)
	var last := Vector3(.054, 2.77, 1.345)
	for i in range(1, 25):
		var u := i / 24.
		var point := Vector3(
			.054 + u * 3.22, 2.77 - .337 * u - .247 * absf(sin(PI * u * 2)), 1.345 - .72 * u
		)
		_rod(last, point, .014, DARK)
		if i % 3 == 1:
			_rod(point, point + Vector3.DOWN * .079, .022, IRON)
			_blob(point + Vector3.DOWN * .109, Vector3(.066, .089, .066), LIGHT, 7)
		last = point


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color):
	_face(a, b, c, tint)
	_face(a, c, d, tint)


func _rod(a: Vector3, b: Vector3, r: float, c: Color):
	_pole(a, b, r, c, -1, 6)


func _part(p: Vector3, label: String) -> SurfaceTool:
	var static_surface := _body
	_body = SurfaceTool.new()
	_body.begin(Mesh.PRIMITIVE_TRIANGLES)
	_moving = MeshInstance3D.new()
	_moving.name = label
	_moving.position = p
	add_child(_moving)
	return static_surface


func _finish(static_surface: SurfaceTool) -> MeshInstance3D:
	_moving.mesh = _body.commit()
	_moving.material_override = _mat
	_body = static_surface
	return _moving


func _flower(p: Vector3, r: float, tint: Color):
	for i in 5:
		var a := TAU * i / 5
		var d := Vector3(cos(a), sin(a) * .78, -sin(a) * .52)
		_blob(p + d * r * .59, Vector3.ONE * r * .49, tint, 5)
	_blob(p + Vector3(0, .28, .4) * r, Vector3.ONE * r * .41, BRASS, 6)


func _pot(p: Vector3, r: float, color: Color, height: float, bloom: Color):
	var stem := p + Vector3.UP * r * 1.33
	_pole(p, stem, r * .7, color, r, 10)
	_pole(stem - Vector3.UP * r * .32, stem, r * 1.1, color.lightened(.18), -1, 10)
	_pole(stem - Vector3.UP * r * .65, stem - Vector3.UP * r * .52, r * .93, CREAM, -1, 10)
	_pole(stem, stem + Vector3.UP * .012, r * .89, DARK)
	_rod(stem, stem + Vector3.UP * height, r * .11, LEAVES[0])
	for i in 8:
		var base := stem + Vector3.UP * height * (.03 + i * .085)
		var reach := Vector3(cos(i * 2.4) * 1.36, .86, sin(i * 2.4) * 1.36) * r
		_pole(base, base + reach * .58, r * .13, LEAVES[i % 3], r * .53, 5)
		_pole(base + reach * .58, base + reach, r * .53, LEAVES[i % 3], .006, 5)
	_flower(stem + Vector3.UP * height, r * .77, bloom)


func _nursery_wing():
	# One foundation for all three stages so the expanding glasshouse never stacks with the old beds.
	_rand.seed = 1249
	var tall := _nursery == 3
	_space = Transform3D(Basis(Vector3.UP, .16), Vector3(-3.57, .5, 1.26))
	var w := 1.08 if tall else .92
	var z := 1.2 if tall else .98
	_box(Vector3(0, -.27, 0), Vector3(w * 2 + .21, .53, z * 2 + .17), STONES[3])
	for i in 7:
		_box(
			Vector3((i - 3) * (2 * w + .18) / 7, -.125, z + .09),
			Vector3((2 * w + .13) / 7, .24, .14),
			_pick(STONES)
		)
	_box(Vector3(0, .035, 0), Vector3(w * 2 + .27, .12, z * 2 + .27), Color("d6b289"))
	if _nursery == 1:
		for side in [-1, 1]:
			_cold_frame(Vector3(.49 * side, .1, .28), .68 if side == 1 else .19)
		for i in 4:
			_pot(Vector3((i - 1.5) * .42, .096, -.68), .18, COPPER, .44 + .24 * (i % 2), BLOOMS[i])
	else:
		_greenhouse(w, z, tall)
	_space = Transform3D.IDENTITY


func _cold_frame(p: Vector3, angle: float):
	_box(p + Vector3.UP * .165, Vector3(.9, .33, 1.26), OAK)
	_box(p + Vector3.UP * .345, Vector3(.93, .08, 1.31), JADE)
	_box(p + Vector3.UP * .39, Vector3(.78, .03, 1.18), DARK)
	for j in 3:
		for side in [-1, 1]:
			var center := p + Vector3(.17 * side, .455, (j - 1) * .35)
			_blob(center, Vector3(.21, .16, .19), LEAVES[(side + j + 1) % 3])
			_flower(center + Vector3(0, .117, .067), .105, BLOOMS[j])
	var frame := _space
	_space = frame * Transform3D(Basis(Vector3.RIGHT, -angle), p + Vector3(0, .55, -.66))
	_quad(
		Vector3(-.435, 0, 0), Vector3(.435, 0, 0), Vector3(.435, 0, 1.34), Vector3(-.435, 0, 1.34), PANE
	)
	for side in [-1, 1]:
		_box(Vector3(side * .428, 0, .67), Vector3(.067, .06, 1.39), CREAM)
	for j in 3:
		_box(Vector3(0, 0, j * .67), Vector3(.86, .062, .057), CREAM)
	_space = frame
	for side in [-1, 1]:
		_rod(
			p + Vector3(side * .426, .32, .51),
			p + Vector3(side * .426, .55 + sin(angle) * 1.18, cos(angle) * 1.18 - .66),
			.022,
			BRASS
		)


func _greenhouse(w: float, z: float, ornate: bool):
	var eaves := 1.75 if ornate else 1.44
	var peak := eaves + (.85 if ornate else .63)
	var trim := Color("fcedc2")
	_box(Vector3(0, .22, 0), Vector3(2 * w, .28, 2 * z), JADE.darkened(.17))
	_box(Vector3(0, .365, 0), Vector3(2 * w + .1, .082, 2 * z + .1), JADE)
	# Wooden staging and a layered garden visible through the panes.
	for row in 2:
		var h := .43 + .51 * row
		var depth := z * (-.14 - .53 * row)
		_box(Vector3(0, h, depth), Vector3(w * 1.8, .079, .51), WOOD)
		for x in [-1, 1]:
			_box(Vector3(x * w * .7, h * .5, depth), Vector3(.07, h, .08), DARK)
		for i in 4:
			_pot(
				Vector3(w * (i - 1.5) * .42, h + .04, depth),
				.164,
				[COPPER, JADE, BRASS][(i + row) % 3],
				_rand.randf_range(.29, .61),
				BLOOMS[(i + row) % 4]
			)
	for side in [-1, 1]:
		var x: float = side * w
		var back := Vector3(x, eaves, -z)
		var front := Vector3(x, eaves, z)
		var ridge := Vector3(0, peak, z)
		_quad(Vector3(x, .36, -z), Vector3(x, .36, z), front, back, PANE)
		_quad(back, front, ridge, Vector3(0, peak, -z), PANE)
		_box(Vector3(x, .87, 0), Vector3(.045, .046, 2 * z), trim)
		_box(Vector3(x, eaves, 0), Vector3(.145, .117, 2 * z + .22), JADE)
		_box(Vector3(x, eaves + .049, 0), Vector3(.151, .034, 2 * z + .24), BRASS)
		for i in 5:
			var section := z * (i * .5 - 1.)
			var thickness := .097 if i % 4 == 0 else .051
			_box(Vector3(x, eaves * .5, section), Vector3(thickness, eaves, thickness), trim)
			_rod(
				Vector3(.018 * side, peak, section),
				Vector3(x * 1.05, eaves - .035, section),
				thickness * .68,
				JADE if i % 4 == 0 else trim
			)
		# Long catches of sky on the two pitched roof panels.
		for j in [1, 3]:
			var d: float = z * (j * .5 - 1.)
			var a := Vector3(x * .17, lerpf(peak, eaves, .17) + .014, d - .29)
			var b := Vector3(x * .71, lerpf(peak, eaves, .71) + .014, d + .01)
			_quad(a, b, b + Vector3.BACK * .09, a + Vector3.BACK * .09, PANE)
		var face_z: float = z * side
		_quad(
			Vector3(-w, .36, face_z),
			Vector3(w, .36, face_z),
			Vector3(w, eaves, face_z),
			Vector3(-w, eaves, face_z),
			PANE
		)
		_face(Vector3(-w, eaves, face_z), Vector3(w, eaves, face_z), Vector3(0, peak, face_z), PANE)
		_box(Vector3(0, eaves, face_z), Vector3(2 * w, .087, .086), trim)
		for i in [-1, 1]:
			_box(Vector3(.37 * i, eaves * .5, face_z), Vector3(.086, eaves, .087), JADE)
			_box(Vector3(i * (w + .37) * .5, .92, face_z), Vector3(w - .37, .055, .065), trim)
		_pot(
			Vector3(x * .65, .41, z - .25),
			.165,
			COPPER,
			.48 if side < 0 else .78,
			BLOOMS[1 if side < 0 else 3]
		)
	_box(Vector3(0, peak, 0), Vector3(.11, .13, 2 * z + .23), JADE)
	for k in [-1, 1]:
		_blob(Vector3(0, peak + .081, k * z), Vector3.ONE * .086, BRASS, 8)
	_box(Vector3(0, .35, z + .059), Vector3(.66, .6, .093), JADE)
	for y in [.63, 1.02]:
		_box(Vector3(0, y, z + .069), Vector3(.71, .064, .083), JADE)
	_box(Vector3(0, (eaves + .61) * .5, z + .069), Vector3(.056, eaves - .61, .05), JADE)
	_blob(Vector3(.246, .72, z + .17), Vector3.ONE * .064, BRASS)
	for i in 2:
		_box(Vector3(0, .027 + i * .06, z + .39 - i * .18), Vector3(1. - i * .1, .094, .25), STONES[2])
	if not ornate:
		return
	# The final conservatory has a vented crown and a fanlight framed in brass.
	for side in [-1, 1]:
		for i in 5:
			var a := i / 4.
			_rod(
				Vector3(.38 * side, eaves + .01, z + .035),
				Vector3(w * side * a, lerpf(peak, eaves, a), z + .035),
				.022,
				trim
			)
		for i in 8:
			var at := Vector3(side * (w - .08 * sin(i * 1.9)), eaves + .12 - i * .18, z + .1)
			_blob(at, Vector3(.15, .21, .13), LEAVES[i % 3])
			if i % 2 == 0:
				_flower(at + Vector3(0, .01, .1), .137, BLOOMS[(i / 2 + 1) % 4])
		for i in 5:
			var at := Vector3(side * (w - i * .133), eaves + .12 + i * .082, z + .13)
			_blob(at, Vector3(.165, .171, .135), LEAVES[(i + 1) % 3])
			if i % 2:
				_flower(at + Vector3.BACK * .09, .12, BLOOMS[i])
	_porthole(Vector3(0, eaves + .295, z + .07), .214)
	var apex := Vector3.UP * peak
	_pole(apex - Vector3.UP * .24, apex + Vector3.UP * .096, .32, JADE)
	_pole(apex + Vector3.UP * .096, apex + Vector3.UP * .282, .275, LIGHT)
	for i in 8:
		var post := apex + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 8) * .273
		_rod(post, post + Vector3.UP * .302, .032, JADE)
	_pole(apex + Vector3.UP * .28, apex + Vector3.UP * .55, .423, JADE, .047)
	_blob(apex + Vector3.UP * .565, Vector3.ONE * .076, BRASS)


func _lamp(p: Vector3, r: float):
	_pole(p, p + Vector3.UP * r * .46, r * 1.17, IRON, r * 1.28)
	_pole(p + Vector3.UP * r * .46, p + Vector3.UP * r * 2.19, r * .91, LIGHT, r)
	for i in 6:
		var a := p + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 6) * r
		_rod(a + Vector3.UP * r * .42, a + Vector3.UP * r * 2.22, r * .101, IRON)
	_pole(p + Vector3.UP * r * 2.18, p + Vector3.UP * r * 2.43, r * 1.32, BRASS)
	_pole(p + Vector3.UP * r * 2.41, p + Vector3.UP * r * 3.39, r * 1.47, JADE, r * .21)
	_blob(p + Vector3.UP * r * 3.39, Vector3.ONE * r * .35, BRASS)


func _rope(a: Vector3, b: Vector3, drop: float, radius: float):
	var prev := a
	for i in range(1, 11):
		var t := i / 10.
		var point := a.lerp(b, t) - Vector3.UP * drop * sin(t * PI)
		_rod(prev, point, radius, Color("eed29e"))
		prev = point


func tie_boat():
	var surface := _part(Vector3.ZERO, "Mooring lines")
	_space = Transform3D.IDENTITY
	for side in [-1, 1]:
		var post := River.PIER_END + Vector3(.816 * side, .78, 0)
		var rail := River.BERTH + Vector3(1.53 * side, .56 + .06 * side, -.68 + .14 * side)
		_rope(post, rail, .12, .033)
	_finish(surface)


func _lantern_pier():
	for side in [-1, 1]:
		var x: float = .816 * side
		for i in 2:
			_rope(Vector3(x, .81, .31 + .895 * i), Vector3(x, .81, 1.2 + .9 * i), .18, .029)
		var post := Vector3(x, .91, 2.107)
		_rod(post, post + Vector3.UP * .31, .085, DARK)
		_lamp(post + Vector3.UP * .31, .162)
		_lamp(Vector3(x, .92, .31), .107)
	# White boarding ladder, with curved rails down the end of the dock.
	for x in [-.29, .29]:
		_rod(Vector3(x, .53, 2.035), Vector3(x, .7, 2.035), .032, CREAM)
		_rod(Vector3(x, .7, 2.035), Vector3(x, .74, 2.28), .032, CREAM)
		_rod(Vector3(x, .74, 2.28), Vector3(x, .56, 2.42), .032, CREAM)
		_rod(Vector3(x, .56, 2.42), Vector3(x, -.22, 2.42), .032, CREAM)
	for y in [.11, .31, .51]:
		_rod(Vector3(-.29, y, 2.42), Vector3(.29, y, 2.42), .033, WOOD)


func has_boathouse() -> bool:
	return _dock >= 2


func _boathouse():
	# Open-front timber shelter on the east bank, with a water lane down its center.
	_rand.seed = 91
	var origin := Vector3(4.48, 0, 3.49)
	_space = Transform3D(Basis.IDENTITY, origin)
	var eave := 1.61
	for side in [-1, 1]:
		var x: float = side * .88
		for i in 11:
			_box(
				Vector3(x, .452, i * .23 - 1.15),
				Vector3(.486, .112, .213),
				_pick([WOOD, OAK, Color("d89055")])
			)
		_box(Vector3(x, .307, 0), Vector3(.27, .18, 2.47), DARK)
		for j in [-1, 0, 1]:
			var p := Vector3(x, 0, j * 1.1)
			_pole(p + Vector3.DOWN * .37, p + Vector3.UP * .703, .114, DARK)
			for h in [.54, .61]:
				_rod(p + Vector3.UP * h, p + Vector3.UP * (h + .05), .127, GOLD)
			_box(p + Vector3.UP * 1.14, Vector3(.14, 1.26, .14), WOOD)
			_rod(p + Vector3.UP * 1.32, p + Vector3.UP * 1.67 - Vector3.RIGHT * x * .39, .063, WOOD)
		_box(Vector3(x, eave, 0), Vector3(.19, .17, 2.67), DARK)
		for i in 10:
			var y := .78 + i * .081
			_box(Vector3(x, y, -.27), Vector3(.081, .073, 1.62), JADE.lightened(.05 * (i % 2)))
		_box(Vector3(0, eave, side * 1.1), Vector3(1.89, .145, .143), WOOD)
		var face: float = 1.1 * side
		var a := Vector3(-.93, eave, face)
		var b := Vector3(.93, eave, face)
		var apex := Vector3(0, 2.435, face)
		_face(a, b, apex, JADE)
		_face(b, a, apex, JADE)
		_rod(a, apex, .07, CREAM)
		_rod(b, apex, .07, CREAM)
	# Planked access from the picket gate.
	for j in 6:
		_box(Vector3(-1.97 + j * .184, .493, -1.08), Vector3(.174, .11, .66), OAK)
	_box(Vector3(0, .94, -1.118), Vector3(1.7, 1.29, .124), JADE.darkened(.36))
	_porthole(Vector3(0, 1.927, 1.296), .218)
	_pole(Vector3(0, 1.927, 1.071), Vector3(0, 1.927, 1.235), .224, WOOD)
	var frame := _space
	_space = frame * Transform3D(Basis(Vector3.UP, PI / 2), Vector3.ZERO)
	var roof := _roof_color
	_roof_color = JADE.lerp(_roof_color, .106)
	_roof(Vector3(0, 2.412, 0), 2.69, 1.18, .936, 8, 4)
	_roof_color = roof
	_space = frame
	# Life ring and a small brass name plate at the entrance.
	var ring := Vector3(-.89, 1.137, 1.226)
	for i in 24:
		var a := TAU * i / 24.
		var b := TAU * (i + 1) / 24.
		_rod(
			ring + Vector3(cos(a), sin(a), 0) * .202,
			ring + Vector3(cos(b), sin(b), 0) * .202,
			.061,
			CREAM if i % 6 < 2 else Color("ec583c")
		)
	_box(Vector3(.89, 1.124, 1.19), Vector3(.24, .129, .036), GOLD)
	_lamp(Vector3(.89, 1.26, 1.22), .085)
	if _dock == 3:
		_beacon()
	_space = Transform3D.IDENTITY
	_make_dinghy(origin + Vector3(0, .075, .62))


func _beacon():
	var p := Vector3(.89, 0, -.764)
	_pole(p - Vector3.UP * .23, p + Vector3.UP * .306, .697, STONES[1], .63, 12)
	for i in 5:
		var r := .595 - i * .052
		_pole(
			p + Vector3.UP * (i * .607 - .074),
			p + Vector3.UP * ((i + 1) * .607 - .074),
			r,
			CREAM if i % 2 == 0 else Color("db523a"),
			r - .052,
			12
		)
	_pole(p + Vector3.UP * 2.807, p + Vector3.UP * 2.979, .342, IRON, .543, 12)
	_pole(p + Vector3.UP * 2.979, p + Vector3.UP * 3.061, .566, GOLD, -1, 12)
	_pole(p + Vector3.UP * 3.06, p + Vector3.UP * 3.613, .273, LIGHT, -1, 12)
	for i in 10:
		var v := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 10)
		var top := p + Vector3.UP * 3.262
		_rod(top + v * .516, top + v.rotated(Vector3.UP, TAU / 10) * .516, .022, IRON)
		_rod(p + Vector3.UP * 3.04 + v * .516, top + v * .516, .023, IRON)
		_rod(p + Vector3.UP * 3.04 + v * .285, p + Vector3.UP * 3.62 + v * .285, .026, IRON)
	_pole(p + Vector3.UP * 3.612, p + Vector3.UP * 3.691, .438, IRON)
	_pole(p + Vector3.UP * 3.691, p + Vector3.UP * 4.032, .469, Color("e85839"), .053, 10)
	_blob(p + Vector3.UP * 4.064, Vector3.ONE * .092, BRASS)
	for i in range(1, 6):
		_blob(
			p + Vector3(cos(i * .5) * .714, .015, sin(i * .5) * .713),
			Vector3(.263, .215, .284),
			_pick(STONES)
		)


func _make_dinghy(p: Vector3):
	var static_surface := _part(p, "Moored dinghy")
	var keel := _ring(Vector3.DOWN * .198, Vector3(.31, 0, .88), 12)
	var rim := _ring(Vector3.UP * .31, Vector3(.563, 0, 1.237), 12)
	var inside := _ring(Vector3.UP * .31, Vector3(.48, 0, 1.119), 12)
	var floor_ring := _ring(Vector3.UP * .037, Vector3(.336, 0, .805), 12)
	_skirt(keel, rim, Color("cf5436"))
	_skirt(rim, inside, CREAM)
	_skirt(inside, floor_ring, WOOD)
	_cap(floor_ring, DARK, true)
	for i in 12:
		_rod(rim[i], rim[i - 1], .043, CREAM)
	for z in [-.41, .28]:
		_box(Vector3(0, .254, z), Vector3(.924, .077, .205), GOLD)
	_rod(Vector3(-.33, .33, -.6), Vector3(.34, .33, .77), .032, DARK)
	_dinghy = _finish(static_surface)


func _herb_pots():
	# Group three glazed planters on the sunny side of the stoop.
	_pot(Vector3(.207, .51, 1.205), .206, Color("347e95"), .521, Color("ac87de"))
	_pot(Vector3(.624, .51, 1.362), .157, COPPER, .37, Color("ffa537"))
	_pot(Vector3(.256, .51, 1.625), .171, Color("e29936"), .283, CREAM)


func _path_lanterns():
	for side in [-1, 1]:
		for i in 2:
			var p := Vector3(-.85 + side * (.88 + .096 * i), .5, 2.13 + i * 1.14)
			_pole(p, p + Vector3.UP * .108, .188, STONES[1], .153)
			_pole(p + Vector3.UP * .1, p + Vector3.UP * .374, .122, STONES[2], .078)
			_pole(p + Vector3.UP * .367, p + Vector3.UP * .418, .165, IRON)
			_blob(p + Vector3.UP * .548, Vector3(.152, .179, .152), LIGHT, 8)
			_pole(p + Vector3.UP * .666, p + Vector3.UP * .809, .219, COPPER, .075)
			_blob(p + Vector3.UP * .832, Vector3.ONE * .055, BRASS)
			for k in 3:
				_blob(
					p + Vector3(side * .21, .066, (k - 1) * .112),
					Vector3(.112, .136, .144),
					LEAVES[(k + i) % 3]
				)


func _chimes():
	var p := Vector3(-.172, 2.646, 1.641)
	_rod(p + Vector3.FORWARD * .19, p, .036, DARK)
	var batch := _part(p, "Sea glass wind chimes")
	_rod(Vector3.ZERO, Vector3.DOWN * .148, .012, BRASS)
	_pole(Vector3.DOWN * .188, Vector3.DOWN * .102, .192, JADE, .051)
	_pole(Vector3.DOWN * .216, Vector3.DOWN * .18, .207, BRASS)
	for i in 5:
		var x := (i - 2) * .078
		var y := -.386 - .071 * (i % 3)
		_rod(Vector3(x, -.211, 0), Vector3(x, y, 0), .009, DARK)
		_rod(Vector3(x, -.26, 0), Vector3(x, y - .061, 0), .021, BRASS)
		_blob(
			Vector3(x, y - .074, 0),
			Vector3(.035, .054, .035),
			[Color("56d1ce"), Color("ff8057"), GOLD][i % 3]
		)
	_rod(Vector3.DOWN * .214, Vector3.DOWN * .665, .011, DARK)
	_box(Vector3(0, -.729, 0), Vector3(.112, .163, .025), JADE, Basis(Vector3.BACK, .23))
	_windbell = _finish(batch)


func _birdbath():
	var p := Vector3(.692, .5, 3.529)
	var stone := Color("b0b3a3")
	_pole(p, p + Vector3.UP * .099, .322, STONES[3], .258, 10)
	_pole(p + Vector3.UP * .092, p + Vector3.UP * .216, .252, stone, .121, 10)
	_pole(p + Vector3.UP * .212, p + Vector3.UP * .566, .116, stone, .147, 10)
	_pole(p + Vector3.UP * .52, p + Vector3.UP * .65, .18, STONES[1], .397, 12)
	_pole(p + Vector3.UP * .645, p + Vector3.UP * .723, .403, CREAM, .423, 12)
	_pole(p + Vector3.UP * .718, p + Vector3.UP * .732, .37, Color("5fbed0"), -1, 12)
	_blob(p + Vector3(-.1, .741, .14), Vector3(.126, .01, .028), Color("c8ffff"))
	var batch := _part(p + Vector3(.293, .752, -.18), "Bluebird")
	var blue := Color("4085ad")
	_blob(Vector3(0, .122, 0), Vector3(.172, .139, .123), blue, 9)
	_blob(Vector3(-.108, .214, .018), Vector3.ONE * .123, blue, 9)
	_blob(Vector3(-.08, .094, .039), Vector3(.104, .094, .102), Color("ffa659"))
	_blob(Vector3(.022, .145, .091), Vector3(.129, .086, .067), Color("305488"))
	_pole(Vector3(-.211, .196, .048), Vector3(-.31, .188, .088), .05, BRASS, .005, 5)
	_pole(Vector3(.095, .14, .014), Vector3(.296, .232, 0), .043, blue, .069, 5)
	_blob(Vector3(-.156, .243, .124), Vector3.ONE * .027, IRON)
	_bird = _finish(batch)


func _vane(level: int):
	# Replace the lookout flag with the fish when both upgrades are owned.
	var base := Vector3(.845, 6.195, -.95) if level == 3 else Vector3(1.246, 4.693, -.95)
	_pole(base, base + Vector3.UP * .68, .043, IRON)
	_pole(base, base + Vector3.UP * .16, .137, COPPER, .061)
	_blob(base + Vector3.UP * .304, Vector3.ONE * .08, BRASS)
	var batch := _part(base + Vector3.UP * .693, "Gilt fish weathervane")
	_rod(Vector3(-.624, -.218, 0), Vector3(.572, -.218, 0), .027, IRON)
	_pole(Vector3(.521, -.218, 0), Vector3(.741, -.218, 0), .092, BRASS, .008, 4)
	_box(Vector3(-.549, -.218, 0), Vector3(.208, .148, .041), COPPER)
	_blob(Vector3(.079, .05, 0), Vector3(.355, .188, .105), BRASS, 10)
	_pole(Vector3(-.209, .046, 0), Vector3(-.502, .052, 0), .044, Color("ea7935"), .206, 4)
	_blob(Vector3(.241, .099, .099), Vector3.ONE * .039, IRON)
	_blob(Vector3(.238, .112, .124), Vector3.ONE * .014, CREAM)
	_pole(Vector3(.013, .166, 0), Vector3(-.109, .309, 0), .096, Color("ef8c33"), .012, 5)
	_blob(Vector3(-.034, .026, .1), Vector3(.113, .061, .029), CREAM)
	_fish = _finish(batch)


func _lookout() -> void:
	_space = Transform3D(Basis.IDENTITY, Vector3(0.845, 4.47, -0.95))
	_box(Vector3(0, 0.17, 0), Vector3(1.182, 1.36, 1.182), WOOD)
	_box(Vector3(0, 0.224, 0), Vector3(1.36, 0.154, 1.36), CREAM)
	_box(Vector3(0, 0.604, 0), Vector3(1.197, 0.496, 1.197), LIGHT)
	for i in 4:
		_space.basis = Basis(Vector3.UP, i * PI / 2)
		for x in [-0.529, 0.0, 0.529]:
			_box(Vector3(x, 0.621, 0.6), Vector3(0.088, 0.699, 0.102), WOOD)
	_space.basis = Basis(Vector3.UP, PI / 4)
	_pole(Vector3.UP * 0.86, Vector3.UP * 1.018, 1.117, DARK, -1, 4)
	_pole(Vector3.UP * 1.018, Vector3.UP * 1.791, 1.151, _roof_color, 0.094, 4)
	_space.basis = Basis.IDENTITY
	if _extras.has("vane"):
		_space = Transform3D.IDENTITY
		return
	_pole(Vector3.UP * 1.735, Vector3.UP * 2.657, 0.042, WOOD)
	_blob(Vector3.UP * 2.688, Vector3.ONE * 0.078, GOLD)
	var a := Vector3.UP * 2.572
	var b := Vector3.UP * 2.192
	var c := Vector3(0.84, 2.436, 0.129)
	_face(a, b, c, _paint)
	_face(c, b, a, _paint)
	_space = Transform3D.IDENTITY


func light_windows(evening: float):
	if evening <= .015:
		return
	var pool := [Vector3(-.72, 1.67, 2.15), Vector3(-.91, 1.42, 5.45)]
	if _nursery >= 2:
		pool.append(Vector3(-3.43, 1.74, 1.43))
	if _dock >= 2:
		pool.append(Vector3(4.53, 1.17, 4.61))
	if _extras.has("lamps"):
		pool.append(Vector3(-.71, 1.21, 3.61))
	for p in pool:
		var glow := OmniLight3D.new()
		glow.position = p
		glow.light_color = Color("ffb54f")
		glow.light_energy = .53 * evening
		glow.omni_range = 2.4
		glow.omni_attenuation = .64
		add_child(glow)


func _make_smoke() -> void:
	var puff := SphereMesh.new()
	puff.rings = 4
	puff.radial_segments = 8
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.953, 0.837, 0.37)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff.material = mat
	for i in 5:
		var wisp := MeshInstance3D.new()
		wisp.mesh = puff
		wisp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_smoke.append(wisp)
		add_child(wisp)
	_process(0.0)


func _process(delta: float) -> void:
	_time = fmod(_time + delta, 6.0)
	var t := _time * TAU / 6.
	if _windbell:
		_windbell.rotation.z = .167 * sin(3. * t) + .046 * sin(7. * t)
		_windbell.rotation.y = .32 * sin(2. * t)
	if _bird:
		_bird.rotation.z = .474 * pow(maxf(0, sin(3. * t)), 8.)
		_bird.rotation.y = .28 * sin(2. * t)
	if _fish:
		_fish.rotation.y = .41 * sin(2. * t) + .26 * sin(t) + .091 * sin(6. * t)
	if _dinghy:
		_dinghy.position.y = .075 + .038 * sin(2. * t)
		_dinghy.rotation.z = .072 * sin(2. * t + .87)
		_dinghy.rotation.x = .038 * sin(3. * t)
	for i in _smoke.size():
		var age := fmod(_time / 6.0 + i * 0.2, 1.0)
		var p := Vector3(-1.95 - age * age * 2.32, 5.592 + age * 2.24, -1.44 - age * 0.52)
		var diameter := 0.018 + 0.581 * sin(PI * age)
		_smoke[i].position = p
		_smoke[i].scale = Vector3(1.3, 0.93, 1) * diameter
