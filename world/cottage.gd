extends Node3D
## Cottage, garden and island share two static mesh surfaces. Only the smoke moves.

const DARK := Color("70463d")
const WOOD := Color("9d6249")
const OAK := Color("c98658")
const GOLD := Color("ecc078")
const CREAM := Color("fff1ca")
const WALL := Color("ffe4ae")
const LIGHT := Color("ffcb65")
const ROOFS := [Color("cc5741"), Color("459588"), Color("566eb1"), Color("cc6383")]
const SHUTTERS := [Color("398982"), Color("bd6343"), Color("4f9188"), Color("538297")]
const BLOOMS := [Color("ff7666"), Color("ffba31"), Color("ffffdd"), Color("fb93b6")]
const STONES := [Color("a69888"), Color("958e81"), Color("c4af96"), Color("857c74")]

var _rand := RandomNumberGenerator.new()
var _body := SurfaceTool.new()
var _glass := SurfaceTool.new()
var _space := Transform3D.IDENTITY
var _roof_color: Color
var _paint: Color
var _time := 0.0
var _smoke: Array[MeshInstance3D] = []


func setup(level: int, palette: int, garden: bool) -> void:
	_rand.seed = 174125
	_roof_color = ROOFS[palette]
	_paint = SHUTTERS[palette]
	for surface in [_body, _glass]:
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.roughness = 0.96
		if surface == _glass:
			material.emission_enabled = true
			material.emission = Color("ff9f28")
			material.emission_energy_multiplier = 0.66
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
	var house := MeshInstance3D.new()
	house.name = "Cottage island"
	house.mesh = _glass.commit(_body.commit())
	add_child(house)
	_body.clear()
	_glass.clear()
	_make_smoke()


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
		_face(Vector3.UP * 0.5, grass[i], grass[i-1], Color("a2c85e"))
	# Short grass in the shade of the cottage and under the trees.
	_cap(_ring(Vector3(-0.2,0.502,-0.79),Vector3(3.35,0,2.32),14),Color("8ab450"),true)
	_cap(_ring(Vector3(3.23,0.504,-1.58),Vector3(1.18,0,1.86),11),Color("80af50"),true)
	_cap(_ring(Vector3(-3.19,0.504,-0.72),Vector3(1.23,0,1.85),11),Color("80af50"),true)
	for i in 62:
		var a := TAU * i / 62
		var d := Vector3(cos(a), 0, sin(a) * 0.96)
		var r := 5.0 + 0.19 * sin(a * 6) + _rand.randf_range(0, 0.31)
		if d.z > 0 and absf(d.x * r + 0.85) < 1.05:
			continue
		var scale_factor := _rand.randf_range(0.21, 0.58)
		var elevation := 0.044 + 0.11 * sin(i*1.41)
		_blob(d * r + Vector3.UP * elevation, Vector3(1.2, 0.79, 1) * scale_factor, _pick(STONES))
	for i in 7:
		var p := Vector3(-0.85 + sin(i * 2.9) * 0.087, 0.5, 1.66 + i * 0.43)
		_blob(p, Vector3(0.55, 0.047, 0.234), _pick([Color("d5b489"),Color("dfd1a6")]), 8)
	_pine(Vector3(-3.38,0.5,-1.39), 4.9)
	_pine(Vector3(-3.87,0.5,-0.33), 3.6)
	_pine(Vector3(-2.25,0.5,-3.26), 5.6)
	_pine(Vector3(0.64,0.5,-3.96), 4.0)
	_pine(Vector3(2.6,0.5,-3.04), 5.0)
	_tree(Vector3(3.34,0.5,-1.58))
	for i in 39:
		var a := TAU * i / 39
		var p := Vector3(cos(a), 0, sin(a)) * 4.23
		if p.z > 0 and (absf(p.x + 0.85) < 1.04 or p.x > 1.35 and p.x < 3.7):
			continue
		var leaves := _pick([Color("4b9560"), Color("75b653"), Color("88bd57")])
		var bush_height := _rand.randf_range(0.26,0.68)
		_blob(p + Vector3.UP * 0.57, Vector3(0.57, bush_height, 0.54), leaves, 7)
		for f in 4:
			var angle := _rand.randf_range(-0.88,0.88)
			var ratio := _rand.randf_range(0.44,0.81)
			var petal := p + Vector3(sin(angle)*0.47,0.57 + ratio * bush_height,cos(angle)*0.46)
			_blob(petal, Vector3.ONE * 0.083, _pick(BLOOMS), 5)
	for i in 80:
		var p := Vector3(_rand.randf_range(-4,4),0.5,_rand.randf_range(1.3,4.4))
		if p.length() > 4.42 or absf(p.x+0.85)<0.73 or (p.x>1.1 and p.z<3.2):
			continue
		_blades(p)


func _blades(p: Vector3) -> void:
	for i in [-1, 0, 1]:
		var tip := p + Vector3(i * 0.13, _rand.randf_range(0.13,0.26),0)
		var a := p + Vector3(i*0.05 - 0.06,0,0)
		var b := p + Vector3(i*0.05 + 0.06,0,0)
		var leaf := _pick([Color("81b445"),Color("599654")])
		_face(a,b,tip,leaf)
		_face(b,a,tip,leaf)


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


func _cottage() -> void:
	_rand.seed = 671
	_box(Vector3(-0.3,0.7,-0.95),Vector3(4.54,0.44,3.34),STONES[3])
	for i in 10:
		_box(Vector3(-2.34 + i*0.452,0.648,0.704),Vector3(0.444,0.309,0.19),_pick(STONES))
	_box(Vector3(-0.3,1.94,-0.95),Vector3(4.4,2.2,3.2),WALL)
	for x in [-2.46, -1.51, -0.19, 1.86]:
		_box(Vector3(x,1.96,0.65),Vector3(0.17,2.2,0.19),WOOD)
	for z in [0.59, -2.49]:
		_box(Vector3(1.9,1.96,z),Vector3(0.14,2.2,0.17),WOOD)
	for y in [0.93, 2.9]:
		_box(Vector3(-0.3,y,-0.95),Vector3(4.62,0.17,3.4),DARK)
	# Side gables. Windows are built in the local frame of each facade.
	for side in [-1, 1]:
		_space = Transform3D(Basis(Vector3.UP,side * PI/2), Vector3(-0.3+2.2*side,0,-0.95))
		_face(Vector3(-1.6,3,0),Vector3(1.6,3,0),Vector3(0,4.56,0),WALL)
		_box(Vector3(0,3.76,0.015),Vector3(0.105,1.45,0.09),WOOD)
		_porthole(Vector3(0,3.58,0.095),0.381)
		for x in [-0.68,0.68]:
			_window(Vector3(x,1.91,0),0.79,0.94,false)
	_space = Transform3D.IDENTITY
	_roof(Vector3(-0.3,4.55,-0.95), 5.23, 2.035, 1.81, 14, 7)
	_window(Vector3(0.825,1.92,0.65),1.085,1.07,true)
	_window(Vector3(-2.0,1.9,0.65),0.54,0.87,false)
	_entrance()
	# Rain barrel under the left eaves.
	var c := Vector3(-2.245,0.515,1.255)
	_pole(c,c+Vector3.UP*0.369,0.289,OAK,0.342,12)
	_pole(c+Vector3.UP*0.369,c+Vector3.UP*0.727,0.342,OAK,0.29,12)
	for y in [0.085,0.566,0.718]:
		_pole(c+Vector3.UP*y,c+Vector3.UP*(y+0.054),0.338,DARK,-1,12)
	_pole(c+Vector3.UP*0.77,c+Vector3.UP*0.778,0.27,Color("70b5b3"),-1,12)
	# Brick chimney, including a dark flue and a corbelled cap.
	for i in 10:
		var y := 3.82 + i * 0.172
		var brick := _pick([Color("b9654c"), Color("c67453"), Color("ae614c")])
		_box(Vector3(-1.95,y,-1.44), Vector3(0.52,0.172,0.55),brick)
	_box(Vector3(-1.95,5.5,-1.44),Vector3(0.7,0.17,0.71),DARK)
	_box(Vector3(-1.95,5.6,-1.44),Vector3(0.42,0.05,0.42),Color("433a3c"))


func _roof(peak: Vector3, width: float, run: float, drop: float, cols: int, rows: int) -> void:
	var start := _space
	var slope := atan2(drop,run)
	var length := Vector2(run, drop).length()
	var step := length/rows
	var w := width/cols
	for side in [0, 1]:
		var pitch := Basis(Vector3.UP, PI * side) * Basis(Vector3.RIGHT, slope)
		_space = start * Transform3D(pitch, peak)
		_box(Vector3(0,0,length*0.5),Vector3(width,0.15,length),_roof_color.darkened(0.27))
		for i in rows:
			var odd := i%2
			for j in cols + odd:
				var tile_width := w
				var x := (j+(1-odd)*0.5)*w - width*0.5
				if odd and (j == 0 or j == cols):
					tile_width = w*0.5
					x -= signf(x) * w*0.25
				var shade := _roof_color.lerp(Color("ffe499"), _rand.randf_range(0.0,0.16))
				var p := Vector3(x,0.12,step*(i+0.5)+_rand.randf_range(-0.016,0.016))
				_box(p,Vector3(tile_width-0.007,0.085,step+0.049),shade,Basis(Vector3.RIGHT,-0.12))
		for x in [-width*0.5,width*0.5]:
			_box(Vector3(x,0.016,length*0.5),Vector3(0.119,0.285,length+0.116), WOOD)
			_box(Vector3(x,0.132,length*0.5),Vector3(0.133,0.106,length+0.12),CREAM)
		_box(Vector3(0,-0.02,length),Vector3(width,0.206,0.112), DARK)
	_space = start
	_pole(peak+Vector3(-width*0.5-0.09,0.12,0),peak+Vector3(width*0.5+0.09,0.12,0),0.147,_roof_color.darkened(0.12))


func _porthole(p: Vector3, r: float) -> void:
	var out := Vector3.BACK
	_pole(p-out*0.09,p+out*0.02,r,DARK,r,16)
	_pole(p+out*0.02,p+out*0.06,r*0.88,CREAM,-1,16)
	_pole(p+out*0.06,p+out*0.081,r*0.74,LIGHT,-1,16)
	_box(p+out*0.09,Vector3(r*1.56,0.046,0.049),WOOD)
	_box(p+out*0.09,Vector3(0.046,r*1.56,0.049),WOOD)


func _window(p: Vector3, w: float, h: float, shutters: bool) -> void:
	_box(p,Vector3(w+0.18,h+0.2,0.167),WOOD)
	_box(p+Vector3.BACK*0.083,Vector3(w+0.063,h+0.065,0.039),CREAM)
	_box(p+Vector3.BACK*0.11,Vector3(w-0.056,h-0.056,0.03),LIGHT)
	_box(p+Vector3.BACK*0.131,Vector3(0.056,h,0.04),WOOD)
	_box(p+Vector3.BACK*0.131,Vector3(w,0.056,0.04),WOOD)
	_box(p+Vector3(0,h/2+0.102,0.1),Vector3(w+0.32,0.101,0.26),DARK)
	if shutters:
		for s in [-1,1]:
			var q := p+Vector3(s*(w/2+0.267),0,0.07)
			_box(q,Vector3(0.305,h+0.08,0.119),_paint)
			for i in 6:
				_box(q+Vector3(0,0.395-0.154*i,0.062),Vector3(0.243,0.099,0.06),_paint.lightened(0.12))
	var planter := p+Vector3(0,-h/2-0.101,0.194)
	_box(planter,Vector3(w+0.27,0.22,0.37),_paint.darkened(0.15))
	_box(planter+Vector3.UP*0.085,Vector3(w+0.34,0.08,0.41),_paint)
	for i in 7:
		var leaf := planter+Vector3((i/6.0-0.5)*(w+0.12),0.155,_rand.randf_range(-0.05,0.05))
		_blob(leaf,Vector3(0.128,0.115,0.12),_pick([Color("49804d"),Color("81ac4d")]),5)
		_blob(leaf+Vector3(0,_rand.randf_range(0.067,0.163),0.066),Vector3.ONE*0.083,_pick(BLOOMS),5)


func _entrance() -> void:
	_space = Transform3D(Basis.IDENTITY, Vector3(-0.85,0,1.235))
	_box(Vector3(0,1.55,-0.322),Vector3(1.45,2.08,0.66),WALL)
	_face(Vector3(-0.725,2.56,0.01), Vector3(0.725,2.56,0.01), Vector3(0,3.51,0.01),WALL)
	_box(Vector3(0,2.59,0.067),Vector3(1.58,0.114,0.17),WOOD)
	_porthole(Vector3(0,2.91,0.057),0.231)
	_space = _space * Transform3D(Basis(Vector3.UP,PI/2), Vector3(0,0,-0.42))
	_roof(Vector3(0,3.59,0),1.47,0.97,1.16,5,4)
	_space = Transform3D(Basis.IDENTITY, Vector3(-0.85,0,1.235))
	for side in [-1,1]:
		_box(Vector3(side*0.662,1.58,0.028),Vector3(0.159,2.05,0.16),WOOD)
	_box(Vector3(0,1.51,0.033),Vector3(1.154,1.84,0.083), DARK)
	for i in 6:
		_box(Vector3((i-2.5)*0.158,1.53,0.105),Vector3(0.154,1.612,0.098),_paint)
	_porthole(Vector3(0,1.975,0.178),0.263)
	for y in [0.879,1.513]:
		_box(Vector3(0,y,0.175),Vector3(0.977,0.087,0.062),_paint.darkened(0.11))
	_blob(Vector3(0.309,1.363,0.225), Vector3.ONE*0.066,GOLD,8)
	for i in 2:
		_box(Vector3(0,0.56+0.106*i,0.41-i*0.219),Vector3(1.38-i*0.12,0.125,0.406),OAK)
	_space = Transform3D.IDENTITY


func _pier() -> void:
	_space = Transform3D(Basis.IDENTITY,Vector3(-0.85,0,4.0))
	for x in [-0.66,0.66]:
		_box(Vector3(x,0.314,1.104),Vector3(0.16,0.182,2.42),DARK)
		for z in [0.31,1.2,2.107]:
			var p := Vector3(x*1.24,0,z)
			_pole(p-Vector3.UP*0.3,p+Vector3.UP*0.892,0.109,WOOD)
			_pole(p+Vector3.UP*0.89,p+Vector3.UP*0.92,0.111,GOLD)
			for i in 2:
				_pole(p+Vector3.UP*(0.709+0.059*i),p+Vector3.UP*(0.76+0.059*i),0.125,CREAM)
	for i in 10:
		var wood := _pick([OAK,Color("be835c"),Color("dd9f67")])
		_box(Vector3(0,0.46,i*0.236), Vector3(_rand.randf_range(1.57,1.67),0.103,0.22), wood)
		for x in [-0.632,0.632]:
			_pole(Vector3(x,0.51,i*0.236),Vector3(x,0.516,i*0.236),0.023,DARK,-1,5)
	# A little beacon marks the dock at dusk.
	var p := Vector3(-0.821,0.915,1.2)
	_pole(p,p+Vector3.UP*0.71,0.073,WOOD)
	_pole(p+Vector3.UP*0.698,p+Vector3.UP*0.803,0.168,DARK,0.214,6)
	_pole(p+Vector3.UP*0.801,p+Vector3.UP*1.173,0.156,LIGHT,0.192,6)
	for i in 6:
		var arm := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/6)
		_pole(p+Vector3.UP*0.792+arm*0.156,p+Vector3.UP*1.183+arm*0.192,0.018,DARK,-1,4)
	_pole(p+Vector3.UP*1.172,p+Vector3.UP*1.38,0.281,_paint,0.067,6)
	_blob(p+Vector3.UP*1.38,Vector3.ONE*0.057,GOLD)
	_space = Transform3D.IDENTITY


func _shoreline() -> void:
	_rand.seed = 338
	for angle in [0.63,1.302,2.225,-0.314,-2.77]:
		var p := Vector3(cos(angle),0,sin(angle))*5.22
		for i in 7:
			var foot := p+Vector3(_rand.randf_range(-0.21,0.21),-0.04,_rand.randf_range(-0.24,0.24))
			var tip := foot+Vector3(_rand.randf_range(-0.26,0.24),_rand.randf_range(0.49,1.011),_rand.randf_range(-0.18,0.144))
			_pole(foot,tip,0.064,_pick([Color("6e9841"),Color("9fb345"),Color("78ad43")]),0.009,4)
			if i % 3 == 0:
				_pole(tip,tip+(tip-foot)*0.24,0.047,Color("a85d38"),0.044,5)
		for i in 4:
			var here := p.rotated(Vector3.UP,0.066*i)*_rand.randf_range(1.081,1.153)
			_blob(here + Vector3.UP * 0.026,Vector3(0.279,0.04,0.23),Color("58994b"),7)
			if i == 2:
				for j in 5:
					var petal := Vector3.RIGHT.rotated(Vector3.UP,TAU*j/5) * 0.098
					_pole(here+Vector3.UP*0.072,here+petal+Vector3.UP*0.167,0.059,Color("ffafc5"),0.031,5)
				_blob(here+Vector3.UP*0.133,Vector3.ONE*0.06,GOLD)


func _garden(level: int, ripe: bool) -> void:
	_rand.seed = 513
	for row in (1 if level == 0 else 2):
		var center := Vector3(2.05,0.6,2.69 - row * 0.88)
		_box(center,Vector3(2.05,0.2,0.69),WOOD)
		_box(center+Vector3.UP*0.115,Vector3(1.937,0.047,0.584),DARK)
		for x in [-0.98,0.98]:
			for z in [-0.316,0.316]:
				_box(center+Vector3(x,0.04,z),Vector3(0.111,0.291,0.096),OAK)
		for i in 5:
			var p := center+Vector3((i-2)*0.372,0.182,0)
			_blades(p+Vector3.UP*0.06)
			_blob(p,Vector3(0.223,0.183,0.21),Color("64a354"),7)
			if ripe:
				for j in 3:
					var q := p+Vector3(0.097*(j-1),0.124+0.065*(j%2),0.136-0.083*(j%2))
					_blob(q,Vector3.ONE * 0.098, _pick([Color("ec404f"),Color("ffa53f")]),7)
					_blob(q+Vector3(0.033,0.046,0.067),Vector3.ONE*0.022,CREAM,4)
	if level < 1:
		return
	_space = Transform3D(Basis(Vector3.UP,PI/2),Vector3(3.38,0.5,1.12))
	for y in [0.161,0.482]:
		_box(Vector3(0,y,0),Vector3(3.3,0.089,0.133),OAK)
	for i in 10:
		var x := (i-4.5)*0.349
		_box(Vector3(x,0.333,0.027),Vector3(0.202,0.666,0.139),CREAM)
		_box(Vector3(x,0.66,0.027),Vector3(0.145,0.145,0.137),CREAM, Basis(Vector3.BACK, PI/4))
	_space = Transform3D.IDENTITY


func _porch() -> void:
	_space = Transform3D(Basis(Vector3.UP,PI/2),Vector3(1.91,0.5,-0.82))
	for i in 7:
		_box(Vector3(0,0.105,i*0.213+0.107),Vector3(2.779,0.194,0.2),OAK)
	for x in [-1.253,1.253]:
		_box(Vector3(x,1.043,1.294),Vector3(0.112,2.08,0.112),WOOD)
		_box(Vector3(x,0.308,1.294),Vector3(0.19,0.529,0.19),DARK)
	for i in 11:
		var cloth := CREAM if i%2==0 else _paint
		_box(Vector3((i-5)*0.27,2.16,0.768),Vector3(0.27,0.074,1.588),cloth,Basis(Vector3.RIGHT,0.222))
		_box(Vector3((i-5)*0.27,1.896,1.525),Vector3(0.27,0.216,0.058),cloth)
	_pole(Vector3(0,0.2,0.89),Vector3(0,0.735,0.89),0.096, WOOD)
	_pole(Vector3(0,0.72,0.89),Vector3(0,0.805,0.89),0.412, GOLD)
	for x in [-0.768,0.768]:
		_pole(Vector3(x,0.2,0.89),Vector3(x,0.536,0.89),0.128,DARK)
		_pole(Vector3(x,0.455,0.89),Vector3(x,0.558,0.89),0.229,_paint)
	_space = Transform3D.IDENTITY
	var prev := Vector3(-3.87,2.61,0.04)
	for i in range(1,22):
		var f := i/21.0
		var next := Vector3(-3.87+2.86*f,2.61+0.399*f-0.629*sin(f*PI),0.04+1.527*f)
		_pole(prev,next,0.016,DARK,-1,4)
		if i % 3 == 1:
			_blob(next+Vector3.DOWN*0.082,Vector3(0.071,0.111,0.071),LIGHT,7)
		prev = next


func _lookout() -> void:
	_space = Transform3D(Basis.IDENTITY,Vector3(0.845,4.47,-0.95))
	_box(Vector3(0,0.17,0),Vector3(1.182,1.36,1.182),WOOD)
	_box(Vector3(0,0.224,0),Vector3(1.36,0.154,1.36),CREAM)
	_box(Vector3(0,0.604,0),Vector3(1.197,0.496,1.197),LIGHT)
	for i in 4:
		_space.basis = Basis(Vector3.UP, i*PI/2)
		for x in [-0.529,0.0,0.529]:
			_box(Vector3(x,0.621,0.6),Vector3(0.088,0.699,0.102),WOOD)
	_space.basis = Basis(Vector3.UP, PI/4)
	_pole(Vector3.UP*0.86,Vector3.UP*1.018,1.117,DARK,-1,4)
	_pole(Vector3.UP*1.018,Vector3.UP*1.791,1.151,_roof_color,0.094,4)
	_space.basis = Basis.IDENTITY
	_pole(Vector3.UP*1.735, Vector3.UP*2.657, 0.042,WOOD)
	_blob(Vector3.UP*2.688,Vector3.ONE*0.078,GOLD)
	var a := Vector3.UP*2.572
	var b := Vector3.UP*2.192
	var c := Vector3(0.84,2.436,0.129)
	_face(a,b,c,_paint)
	_face(c,b,a,_paint)
	_space = Transform3D.IDENTITY


func _make_smoke() -> void:
	var puff := SphereMesh.new()
	puff.rings = 4
	puff.radial_segments = 8
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0,0.953,0.837,0.37)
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
	for i in _smoke.size():
		var age := fmod(_time / 6.0 + i * 0.2, 1.0)
		var p := Vector3(-1.95 - age*age*2.32, 5.592 + age*2.24, -1.44 - age*0.52)
		var diameter := 0.018 + 0.581 * sin(PI*age)
		_smoke[i].position = p
		_smoke[i].scale = Vector3(1.3,0.93,1) * diameter
