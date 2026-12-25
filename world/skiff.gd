extends Node3D
## Painted clinker skiff, crew and tackle.
const Stock = preload("res://stock.gd")

const TEAL := Color("1e6863")
const INK := Color("233a42")
const DARK := Color("593431")
const WOOD := Color("a14e2d")
const HONEY := Color("dc8642")
const BIRCH := Color("ffc378")
const BRASS := Color("f2ad4b")
const LINEN := Color("fff0c7")
const CORAL := Color("e74c35")
var coat := Color("ffba1a")
var band := TEAL
var look := "yellow"
var buddy: Node3D
const SKIN := Color("ffbd8b")
const HAIR := Color("532a24")
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const SHOULDER := Vector3(-.42, 1.21, .04)
const GRIP := Vector3(.652, -.134, .039)
const HANDLE := .763
const BLADE := 2.035
const ROD_AXIS := Vector3(.7, .451, -.6)
const FACING := -.83

var _brush: SurfaceTool
var _space := Transform3D.IDENTITY
var _legs := Node3D.new()
var _chest := Node3D.new()
var _head := Node3D.new()
var _rod := Node3D.new()
var _net := Node3D.new()
var _flag: Node3D
var _oars: Array[Node3D] = []
var _upper: Array[Node3D] = []
var _fore: Array[Node3D] = []
var _hands: Array[Node3D] = []
var _lift := 0.
var _blend := -1.
var _end: Vector3


func setup(boat: int, rod: int, outfit := "yellow", pal := "solo") -> void:
	look = outfit
	var index := Stock.index_of(Stock.OUTFITS, outfit)
	coat = Color(Stock.COATS[index])
	band = Color(Stock.BANDS[index])
	_brush = SurfaceTool.new()
	_brush.begin(Mesh.PRIMITIVE_TRIANGLES)
	_hull(boat)
	_outfit(boat, pal != "solo")
	_finish(self, "Skiff")
	_begin(_net, "Net")
	_dip_net()
	_finish(_net, "Weave")
	if boat >= 2:
		_flag = Node3D.new()
		_begin(_flag, "Pennant")
		_flag.position = Vector3(-1.95, .51, .22)
		_pennant()
		_finish(_flag, "Canvas")
	_begin(_legs, "Legs")
	_boots()
	_finish(_legs, "Boots")
	_begin(_chest, "Torso")
	_raincoat()
	_finish(_chest, "Coat")
	_begin(_head, "Head")
	_fisher()
	_finish(_head, "Hat")
	_begin(_rod, "Cast")
	_pole(rod)
	_finish(_rod, "Pole")
	_build_oars()
	row(0., 0., 0., 0.)
	if pal != "solo":
		buddy = Node3D.new()
		add_child(buddy)
		buddy.name = "Buddy"
		_space = Transform3D.IDENTITY
		_brush.begin(Mesh.PRIMITIVE_TRIANGLES)
		_companion(pal)
		_finish(buddy, "Companion")
		animate_pal(0.0, false)
	_brush = null


func moor() -> void:
	# Leave the player's own hull, gear and buddy at the pier.
	for part in [_legs, _chest, _head, _rod] + _upper + _fore + _hands + _oars:
		part.hide()


func pose(pull: float) -> void:
	_lift = .56 * pull
	if _blend == 0.:
		_cast_pose(0.)


func tip() -> Vector3:
	return _rod.to_global(_end)


func blade(side: int) -> Vector3:
	return _oars[side].to_global(Z * BLADE)


## The drive takes the first 43% of the cycle. Reverse strokes mirror the
## horizontal sweep, so the blades still clear the water on the return.
func row(phase: float, left: float, right: float, blend: float) -> void:
	var mix := clampf(blend, 0., 1.)
	if mix == 0. and _blend == 0.:
		return
	_blend = mix
	var p := fposmod(phase, 1.)
	var progress := p / .43 if p <= .43 else 1. - (p - .43) / .57
	var sweep := cos(PI * progress)
	var reach := (left + right) * .5 * mix
	var lean := -.244 * reach * sweep - .035 * absf(reach) * sin(PI * progress)
	var turn := (left - right) * .185 * mix * sweep
	var facing := Basis(U, lerpf(FACING, -PI, mix))
	var seat := SHOULDER - Z * .04 * mix
	_legs.transform = Transform3D(facing, seat)
	var spine := facing * Basis(U, turn) * Basis(Z, lean)
	var shoulder := seat + (spine.y - U) * .516
	_chest.transform = Transform3D(spine, shoulder)
	# Eyes stay close to level while the body rocks from the hips.
	var neck := facing * Basis(U, turn * .56) * Basis(Z, lean * .37)
	_head.transform = Transform3D(neck, shoulder + (spine.y - neck.y) * .16)
	# Lay the net to port to keep the aft sightline clear.
	var hinge := Vector3(-1.34, .32, -.24)
	var tilt := Basis(X, -.88 * mix)
	_net.transform = Transform3D(tilt, hinge - tilt * hinge)
	if _flag:
		_flag.basis = Basis(X, .55 * mix) * Basis(U, .93 * mix)
	_cast_pose(mix)
	if mix == 0.:
		for oar in _oars:
			oar.hide()
		return
	# Lift early, roll the blade flat, then square it before the next catch.
	var recovery := smoothstep(.365, .525, p) - smoothstep(.84, 1.05, p)
	recovery += 1. - smoothstep(-.16, .05, p)
	var feather := smoothstep(.409, .57, p) - smoothstep(.79, .97, p)
	var spread := smoothstep(.35, .83, mix)
	for side in 2:
		var power := left if side == 0 else right
		var sign_z := -1. if side == 0 else 1.
		var active := smoothstep(0., .52, absf(power)) * spread
		var angle := -.13 * (1. - active) + (.455 * sweep + .045) * power * spread
		var height := lerpf(.29, lerpf(-.135, .44, recovery), active)
		var roll := lerpf(1.36, 1.51 * feather, active)
		var oar := _oars[side]
		var dip := asin((oar.position.y - height) / BLADE)
		var axis := Vector3(sin(angle), 0., sign_z * cos(angle)) * cos(dip) - U * sin(dip)
		var lateral := U.cross(axis).normalized()
		var basis := Basis(lateral, axis.cross(lateral), axis)
		oar.visible = spread > .001
		oar.basis = basis * Basis(Z, sign_z * roll) * maxf(.001, spread)
		var target := oar.position - axis * HANDLE
		_reach(side, -sign_z, target, basis, mix)


func _cast_pose(mix: float) -> void:
	var size := maxf(.001, 1. - smoothstep(.12, .48, mix))
	var casting := Basis(Z, _lift) * _legs.basis
	_rod.visible = size > .001
	_rod.transform = Transform3D(casting * size, _legs.position + casting * GRIP * (1. - size))
	if mix == 0.:
		for side in 2:
			_reach(side, 1. if side == 0 else -1., Vector3.ZERO, Basis.IDENTITY, 0.)


func _reach(side: int, sign_arm: float, target: Vector3, basis: Basis, mix: float) -> void:
	var pin := _chest.transform * Vector3(.048, -.031, .286 * sign_arm)
	var axis := ROD_AXIS.normalized()
	var casting := Basis(Z, _lift) * _legs.basis
	var glove := GRIP - axis * sign_arm * .138 + Z * sign_arm * .059
	var transfer := smoothstep(.41, .96, mix)
	var palm := (_legs.position + casting * glove).lerp(target, transfer)
	# Resolve the elbow on the circle where two equal-length bones meet.
	# Project the preferred bend away from the wrist line to avoid any twist.
	var span := palm - pin
	var guide := _chest.basis * Vector3(-.14, -.49, sign_arm * .77)
	var bend := guide.slide(span.normalized()).normalized()
	var height := sqrt(maxf(.0004, .386 * .386 - .25 * span.length_squared()))
	var elbow := pin + span * .5 + bend * height
	var cast_elbow := _legs.position + casting * Vector3(.311, -.226, .343 * sign_arm)
	elbow = cast_elbow.lerp(elbow, transfer)
	_bone(_upper[side], pin, elbow)
	_bone(_fore[side], elbow, palm)
	var wrist := casting * Basis(Quaternion(Z, axis * sign_arm))
	_hands[side].transform = Transform3D(wrist.slerp(basis, transfer), palm)


func _bone(part: Node3D, start: Vector3, end: Vector3) -> void:
	var span := end - start
	var rot := Basis(Quaternion(Z, span.normalized()))
	rot.z *= span.length() / .38
	part.transform = Transform3D(rot, start)


func _begin(part: Node3D, label: String) -> void:
	add_child(part)
	part.name = label
	_space = Transform3D.IDENTITY
	_brush.begin(Mesh.PRIMITIVE_TRIANGLES)


func _finish(parent: Node3D, label: String) -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = .84
	_brush.set_material(mat)
	_brush.index()
	var model := MeshInstance3D.new()
	model.name = label
	model.mesh = _brush.commit()
	parent.add_child(model)


func _v(p: Vector3, n: Vector3) -> void:
	_brush.set_normal(_space.basis * n)
	_brush.add_vertex(_space * p)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	_brush.set_color(color)
	var n := (c - a).cross(b - a).normalized()
	_v(a, n)
	_v(b, n)
	_v(c, n)
	_v(c, n)
	_v(d, n)
	_v(a, n)


func _block(p: Vector3, size: Vector3, color: Color, basis := Basis.IDENTITY) -> void:
	for axis in 3:
		var i := (axis + 1) % 3
		var j := (axis + 2) % 3
		var a := basis[i] * size[i] * .5
		var b := basis[j] * size[j] * .5
		for dir in [-1., 1.]:
			var q: Vector3 = p + basis[axis] * size[axis] * .5 * dir
			var x: Vector3 = a * dir
			_quad(q - x - b, q - x + b, q + x + b, q + x - b, color)


func _tube(a: Vector3, b: Vector3, r: float, color: Color, end_r := -1., sides := 8) -> void:
	if end_r < 0.:
		end_r = r
	var axis := (b - a).normalized()
	var x := axis.cross(X if absf(axis.y) > .9 else U).normalized()
	var y := axis.cross(x)
	_brush.set_color(color)
	var last := x
	for i in range(1, sides + 1):
		var t := TAU * i / sides
		var next := x * cos(t) + y * sin(t)
		_quad(a + r * last, b + end_r * last, b + end_r * next, a + r * next, color)
		_v(a, -axis)
		_v(a + r * last, -axis)
		_v(a + r * next, -axis)
		_v(b, axis)
		_v(b + end_r * next, axis)
		_v(b + end_r * last, axis)
		last = next


func _oval(p: Vector3, radius: Vector3, color: Color, sides := 12, basis := Basis.IDENTITY) -> void:
	_brush.set_color(color)
	var rows := sides / 2
	for i in rows:
		var t := PI * i / rows
		var s := PI * (i + 1) / rows
		var a := Vector3(sin(t), cos(t), 0)
		var b := Vector3(sin(s), cos(s), 0)
		for j in range(1, sides + 1):
			var angle := TAU * j / sides
			var c := Vector3(cos(angle) * sin(s), cos(s), sin(angle) * sin(s))
			var d := Vector3(cos(angle) * sin(t), cos(t), sin(angle) * sin(t))
			var corners := [a, b, d, b, c, d]
			for index in range(3 if i == 0 else 0, 3 if i == rows - 1 else 6):
				var v: Vector3 = corners[index]
				_v(p + basis * (radius * v), basis * (v / radius).normalized())
			a = d
			b = c


func _ball(p: Vector3, r: float, color: Color, sides := 10) -> void:
	_oval(p, Vector3.ONE * r, color, sides)


func _ring(
	center: Vector3, a: Vector3, b: Vector3, width: float, color: Color, bands := false, count := 24
) -> void:
	var normal := a.cross(b).normalized()
	var sides := 12 if bands else 6
	for i in count:
		var t := TAU * i / count
		var s := TAU * (i + 1) / count
		var p := center + a * cos(t) + b * sin(t)
		var q := center + a * cos(s) + b * sin(s)
		var r := (b * cos(t) - a * sin(t)).cross(normal).normalized()
		var v := (b * cos(s) - a * sin(s)).cross(normal).normalized()
		_brush.set_color(LINEN if bands and (i + 1) % 6 < 3 else color)
		for j in sides:
			var m := TAU * j / sides
			var n := TAU * (j + 1) / sides
			var k := r * cos(m) + normal * sin(m)
			var l := r * cos(n) + normal * sin(n)
			var u := v * cos(m) + normal * sin(m)
			var w := v * cos(n) + normal * sin(n)
			_v(p + k * width, k)
			_v(p + l * width, l)
			_v(q + w * width, w)
			_v(q + w * width, w)
			_v(q + u * width, u)
			_v(p + k * width, k)


# The side planks follow the same set of stations from transom to stem.
func _station(t: float, h: float, side: float, extra := 0.) -> Vector3:
	var beam := .985 - .215 * t - .555 * t * t - .19 * pow(t, 4)
	var rise := .475 + .18 * t * t + .094 * t
	return Vector3(
		t * (1.84 + .36 * h), lerpf(-.34, rise, h), side * (beam * (.55 + .45 * sqrt(h)) + extra)
	)


func _hull(level: int) -> void:
	var paint: Color = [TEAL, Color("147771"), Color("34668d"), Color("424571")][level]
	var planks := [
		[0., .38, paint, .015],
		[.38, .495, paint, .029],
		[.495, .575, LINEN, .03],
		[.575, .62, WOOD, .025],
		[.62, .787, HONEY, .034],
		[.787, .812, WOOD, .038],
		[.812, .955, Color("c67037"), .046],
		[.955, 1., DARK, .055]
	]
	for sign_z: float in [-1., 1.]:
		for i in 20:
			var t := i * .1 - 1.
			var s := t + .1
			if sign_z < 0.:
				t = s
				s -= .1
			for row in planks:
				var a := _station(t, row[0], sign_z, row[3])
				var b := _station(s, row[0], sign_z, row[3])
				var c := _station(s, row[1], sign_z, row[3])
				var d := _station(t, row[1], sign_z, row[3])
				_quad(a, d, c, b, row[2])
				_quad(a, b, b - Z * sign_z * .06, a - Z * sign_z * .06, WOOD)
			var a := _station(t, 1., sign_z, .055)
			var b := _station(s, 1., sign_z, .055)
			var c := _station(t, 1., sign_z, -.094)
			var d := _station(s, 1., sign_z, -.094)
			_quad(a, c, d, b, BIRCH)
			_quad(c, _station(t, .31, sign_z, -.093), _station(s, .31, sign_z, -.093), d, WOOD)
			_tube(a, b, .032, HONEY)
			_tube(c, d, .023, HONEY)
			if i % 3 == 1:
				_tube(_station(t, .35, sign_z, -.12), c, .048, HONEY)
				_ball(_station(t, .89, sign_z, .047), .022, BRASS)
		var head := _station(1., 1., sign_z, .046)
		_tube(head, _station(1., 0., sign_z, .022), .045, DARK)
		for row in planks:
			var a := _station(sign_z, row[0], 1., row[3])
			var b := _station(sign_z, row[1], 1., row[3])
			var c := _station(sign_z, row[1], -1., row[3])
			var d := _station(sign_z, row[0], -1., row[3])
			if sign_z > 0.:
				_quad(a, b, c, d, row[2])
			else:
				_quad(d, c, b, a, row[2])
		_tube(_station(sign_z, 1., 1., .055), _station(sign_z, 1., -1., .055), .058, BIRCH)
		if sign_z < 0.:
			_quad(
				_station(-1., 0., 1.),
				_station(-1., 1., 1.),
				_station(-1., 1., -1.),
				_station(-1., 0., -1.),
				WOOD
			)
	# Planked floor, thwarts and a tiny foredeck.
	for i in range(-4, 5):
		_block(
			Vector3(-.22, .036, .144 * i),
			Vector3(3.35 - .037 * i * i, .048, .139),
			HONEY if i % 2 else Color("b76935")
		)
	for i in 3:
		var x: float = [-1.67, -.45, 1.05][i]
		var y: float = [.48, .535, .45][i]
		var w: float = [1.35, 1.91, 1.29][i]
		_block(Vector3(x, y - .054, 0), Vector3(.36, .098, w), WOOD)
		for s in [-.11, .11]:
			_block(Vector3(x + s, y, 0), Vector3(.208, .052, w), BIRCH)
			for z in [-1., 1.]:
				_ball(Vector3(x + s, y + .022, z * (w * .5 - .09)), .017, DARK)
	for i in range(14, 20):
		var a := _station(i * .05, 1., 1., -.012)
		var b := _station((i + 1) * .05, 1., 1., -.012)
		_quad(a, a * Vector3(1, 1, -1), b * Vector3(1, 1, -1), b, HONEY if i % 2 else BIRCH)
	var bollard := Vector3(1.77, .55, 0)
	_tube(bollard, bollard + U * .36, .059, WOOD)
	_tube(bollard + U * .335, bollard + U * .39, .085, BRASS)
	for h in [.161, .207, .253]:
		_ring(bollard + U * h, X * .08, Z * .08, .025, LINEN, false, 12)
	var rope := [
		bollard + U * .24,
		Vector3(1.59, .694, .533),
		Vector3(1.51, .47, .643),
		Vector3(1.374, .277, .726),
		Vector3(1.17, .184, .811),
		Vector3(.883, .198, .912),
		Vector3(.654, .29, .986),
		Vector3(.572, .58, 1.),
		Vector3(.568, .565, .852)
	]
	for i in range(1, rope.size()):
		_tube(rope[i - 1], rope[i], .03, LINEN)
		_ball(rope[i], .03, LINEN, 8)


func _outfit(level: int, has_pal: bool) -> void:
	# A canvas buoy with lashings hooked over the gunwale.
	var buoy := Vector3(-1.28, .377, 1.04)
	var horizontal := X * .97 + Z * .25
	_ring(buoy, horizontal * .26, U * .26, .084, CORAL, true)
	for s in [-1., 1.]:
		var tie: Vector3 = buoy + horizontal * .189 * s + U * .194
		_tube(tie - Z * .21, tie, .024, LINEN)
		_ball(tie, .033, LINEN)
	# Enamel camping lantern.
	var lamp := Vector3(-1.68, .52, .32)
	_tube(lamp, lamp + U * .064, .137, INK)
	_tube(lamp + U * .066, lamp + U * .33, .106, Color("ffde72"))
	for z in [-.112, .112]:
		_tube(lamp + Z * z, lamp + Z * z + U * .36, .018, TEAL)
	_tube(lamp + U * .32, lamp + U * .428, .159, TEAL, .056)
	_ring(lamp + U * .435, U * .084, X * .065, .012, INK, false, 12)
	# Cooler with clasps.
	var cooler := Vector3(1.05, .49, -.147)
	_block(cooler + U * .139, Vector3(.415, .28, .551), TEAL)
	_block(cooler + U * .312, Vector3(.45, .079, .576), LINEN)
	_block(cooler + U * .233 + Z * .283, Vector3(.122, .112, .018), INK)
	_block(cooler + U * .238 + Z * .299, Vector3(.087, .046, .018), BRASS)
	if not has_pal:
		_block(cooler + U * .393, Vector3(.048, .084, .197), TEAL)
	if level >= 1:
		# Outboard motor and tiller.
		_block(Vector3(-2.27, .36, -.21), Vector3(.18, .97, .168), INK)
		_block(Vector3(-2.293, .769, -.21), Vector3(.394, .331, .335), CORAL)
		_block(Vector3(-2.293, .688, -.21), Vector3(.401, .061, .344), LINEN)
		_tube(Vector3(-2.29, .76, -.21), Vector3(-1.97, .71, .18), .034, INK)
	if level >= 3:
		for i in 5:
			var ornament := _station(-.245 + .125 * i, .69, 1., .051)
			_block(ornament, Vector3(.089, .089, .025), BRASS, Basis(Z, PI * .25))


func _pennant() -> void:
	_tube(Vector3.ZERO, U * 1.5, .028, WOOD)
	_ball(U * 1.52, .06, BRASS)
	var p := U * 1.45
	_quad(p, p - X * .53 - U * .12, p - U * .292, p - U * .291, CORAL)
	_quad(p, p - U * .292, p - X * .53 - U * .12, p - X * .53 - U * .12, CORAL)
	_block(p - U * .124 - X * .097, Vector3(.053, .211, .022), LINEN)


func _build_oars() -> void:
	for side in 2:
		var sign_z := -1. if side == 0 else 1.
		var pin := Vector3(-.91, .835, 1.08 * sign_z)
		var foot := _station(-.91 / 2.2, 1., sign_z)
		_brush.begin(Mesh.PRIMITIVE_TRIANGLES)
		_block(foot + U * .025, Vector3(.207, .066, .164), BRASS)
		_tube(foot, pin - U * .15, .082, WOOD, .071)
		_tube(pin - U * .168, pin - U * .067, .065, BRASS)
		_ring(pin, X * .091, U * .091, .027, BRASS, false, 14)
		_finish(self, "Oarlock%d" % side)

		var oar := Node3D.new()
		_oars.append(oar)
		_begin(oar, "Oar%d" % side)
		oar.position = pin
		_tube(-Z * .92, -Z * .605, .049, WOOD, .055, 12)
		_ball(-Z * .917, .058, BIRCH)
		_tube(-Z * .626, Z * 1.745, .059, HONEY, .046, 12)
		_tube(-Z * .624, -Z * .58, .062, BRASS)
		_tube(-Z * .16, Z * .16, .069, DARK)
		_tube(-Z * .193, -Z * .155, .078, BRASS)
		_tube(Z * .155, Z * .193, .078, BRASS)
		_tube(Z * 1.27, Z * 1.38, .056, TEAL)
		_tube(Z * 1.36, Z * 1.4, .056, LINEN)
		_paddle()
		_finish(oar, "Ash")

		var upper := Node3D.new()
		_upper.append(upper)
		_begin(upper, "Upper%d" % side)
		_ball(Vector3.ZERO, .165, coat, 14)
		_tube(Vector3.ZERO, Z * .38, .162, coat, .17, 14)
		_ball(Z * .38, .171, coat, 14)
		_finish(upper, "Sleeve")
		var fore := Node3D.new()
		_fore.append(fore)
		_begin(fore, "Lower%d" % side)
		_tube(Vector3.ZERO, Z * .292, .168, coat, .139, 14)
		_tube(Z * .29, Z * .38, .112, TEAL)
		_tube(Z * .292, Z * .32, .143, BRASS, .137, 14)
		_finish(fore, "Cuff")
		var hand := Node3D.new()
		_hands.append(hand)
		_begin(hand, "Hand%d" % side)
		_ball(Vector3.ZERO, .124, SKIN, 14)
		_ball(U * .087 - Z * .06, .059, SKIN)
		_finish(hand, "Grip")


func _paddle() -> void:
	# Oval cross sections flatten into the blade. The painted bands follow
	# the same surface so the accents remain flush as the oar feathers.
	var sections := [
		Vector3(.047, .047, 1.44), Vector3(.05, .087, 1.594),
		Vector3(.042, .147, 1.78), Vector3(.035, .176, 2.099),
		Vector3(.034, .178, 2.15), Vector3(.033, .18, 2.248),
		Vector3(.032, .181, 2.28), Vector3(.029, .178, 2.345),
		Vector3(.025, .151, 2.403), Vector3(.016, .092, 2.442),
		Vector3(.001, .001, 2.46)
	]
	var paint := [HONEY, HONEY, BIRCH, LINEN, TEAL, LINEN, CORAL, CORAL, CORAL, CORAL]
	for i in paint.size():
		var a: Vector3 = sections[i]
		var b: Vector3 = sections[i + 1]
		for j in 12:
			var t := TAU * j / 12.
			var s := TAU * (j + 1) / 12.
			var p := Vector3(cos(t), sin(t), 1.)
			var q := Vector3(cos(s), sin(s), 1.)
			_quad(a * p, b * p, b * q, a * q, paint[i])


func _dip_net() -> void:
	# An angled dip net with woven twine.
	var pivot := Vector3(-2.05, 1.15, -.24)
	var stem := Vector3(-.66, .75, 0)
	var normal := Vector3(.75, .66, 0)
	_tube(pivot + stem * -.4, pivot - stem * 1.34, .032, WOOD)
	_tube(pivot + stem * -.4, pivot - stem * .61, .044, BRASS)
	for i in range(-3, 4):
		var f := i * .24
		var w := sqrt(1. - f * f)
		for a in [-1., 1.]:
			var dir: Vector3 = normal * .326 * f + stem * .401 * w * a
			_tube(pivot + dir, pivot + normal * .19 * f - Z * .18, .008, LINEN)
			dir = stem * .401 * f + normal * .326 * w * a
			_tube(pivot + dir, pivot + stem * .23 * f - Z * .18, .008, LINEN)
	_ring(pivot, normal * .326, stem * .401, .025, HONEY)


func _boots() -> void:
	# Coordinates here are relative to the shoulders, facing down local X.
	for side: float in [-1., 1.]:
		var hip := Vector3(.03, -.516, .176 * side)
		var knee := hip + X * .406
		_tube(hip, knee, .155, INK)
		_ball(knee, .157, INK)
		_tube(knee, knee - U * .353, .124, INK)
		_tube(knee - U * .188, knee - U * .216, .146, LINEN)
		_tube(knee - U * .217, knee - U * .462, .159, TEAL, .14)
		_tube(knee - U * .217, knee - U * .273, .166, Color("36887a"))
		_oval(knee - U * .454 + X * .07, Vector3(.244, .134, .15), TEAL)
		_oval(knee - U * .539 + X * .07, Vector3(.251, .057, .156), INK)


func _raincoat() -> void:
	# Oilskin coat, hem, front placket and hood.
	_tube(-U * .518, -U * .475, .435, BRASS, .439, 20)
	_tube(-U * .486, -U * .037, .441, coat, .341, 20)
	_oval(-U * .047, Vector3(.346, .225, .357), coat, 16)
	_tube(X * .435 - U * .482, X * .328, .026, BRASS)
	for i in 3:
		_ball(Vector3(.433 - .028 * i, -.403 + .13 * i, .038), .028, DARK)
	_oval(Vector3(-.313, -.02, 0), Vector3(.211, .253, .389), BRASS, 16)
	_ring(-U * .057, X * .297, Z * .321, .083, CORAL, false, 16)
	_oval(Vector3(.268, -.157, .139), Vector3(.071, .145, .083), CORAL, 12, Basis(Z, .39))


func _fisher() -> void:
	# Rounded cheeks and hair, long fringe parted to one side.
	var face := Vector3(.031, .493, 0)
	_oval(face - X * .121, Vector3(.535, .524, .566), HAIR, 24)
	_oval(face, Vector3(.513, .487, .541), SKIN, 32)
	for side: float in [-1., 1.]:
		_oval(face + Vector3(.048, -.037, .514 * side), Vector3(.113, .131, .092), SKIN, 14)
		_oval(face + Vector3(.08, -.045, .566 * side), Vector3(.062, .064, .044), Color("ed8768"))
		var cheek := face + Vector3(.396, -.133, side * .296)
		var rot := Basis(U, -side * .615)
		_oval(cheek, Vector3(.031, .061, .097), Color("ff896d"), 16, rot)
		for f in [-1., 1.]:
			_ball(cheek + rot * Vector3(.029, .015, .031 * f), .011, Color("ffe3a5"), 8)
		var eye := face + Vector3(.472, -.022, side * .194)
		_oval(eye, Vector3(.028, .085, .051), Color("321e21"), 16, Basis(U, -side * .38))
		_ball(eye + Vector3(.021, .033, .015), .017, Color.WHITE)
		_oval(
			face + Vector3(.452, .112, side * .201),
			Vector3(.019, .016, .062),
			DARK,
			12,
			Basis(U, -side * .41)
		)
		_oval(
			face + Vector3(.182, .113, .448 * side), Vector3(.144, .20, .103), HAIR, 14, Basis(Z, -.18)
		)
		_oval(face + Vector3(-.174, -.091, .459 * side), Vector3(.171, .202, .104), HAIR, 14)
	for i in range(-2, 3):
		var f := i * .174
		var fringe := face + Vector3(.397 - .86 * f * f, .238 + .028 * sin(i * 1.27), f)
		_oval(fringe, Vector3(.12, .134, .13), HAIR, 16, Basis(U, -f * 1.42) * Basis(X, .51))
	var mouth := face + Vector3(.493, -.15, 0)
	for side: float in [-1., 1.]:
		_tube(mouth, mouth + Vector3(.005, .032, .055 * side), .011, DARK)
	# Soft bell-shaped brim, band and a daisy pin.
	_space = _space * Transform3D(Basis(Z, .112), face + U * .313 - X * .018)
	_tube(-U * .084, U * .014, .722, coat.darkened(.22), .537, 28)
	_tube(-U * .068, U * .065, .724, coat, .532, 28)
	_tube(U * .06, U * .339, .546, coat, .469, 28)
	_oval(U * .323, Vector3(.472, .092, .472), coat, 28)
	_tube(U * .059, U * .168, .555, band, .523, 28)
	_tube(U * .053, U * .069, .558, LINEN, .555, 28)
	_tube(U * .156, U * .171, .531, band.lightened(.16), .526, 28)
	_oval(U * .418, Vector3(.059, .029, .059), BRASS)
	if look != "yellow":
		_hat_details()
		return
	var flower := Vector3(.111, .125, .544)
	for i in 6:
		var rot := Basis(Z, i * TAU / 6.)
		_oval(flower + rot * U * .067, Vector3(.035, .058, .023), LINEN, 10, rot)
	_ball(flower + Z * .014, .049, Color("ff8e22"))


func _pole(level: int) -> void:
	var axis := ROD_AXIS.normalized()
	var hand := GRIP
	var reel := hand + axis * .329 - U * .094
	var transverse := Vector3(-axis.z, 0, axis.x).normalized()
	_tube(reel + U * .151, reel, .018, INK)
	_tube(reel - transverse * .077, reel + transverse * .077, .12, TEAL, .12, 16)
	_tube(reel + transverse * .077, reel + transverse * .094, .093, BRASS, .093, 16)
	_tube(reel + transverse * .097, reel + transverse * .104 - U * .1, .017, INK)
	_tube(reel + transverse * .1 - U * .1, reel + transverse * .184 - U * .1, .033, WOOD)
	_tube(hand - axis * .4, hand + axis * .426, .047, WOOD, .041)
	_tube(hand - axis * .423, hand - axis * .362, .058, BRASS)
	_tube(hand + axis * .39, hand + axis * .498, .052, INK)
	var paint: Color = [HONEY, Color("36887a"), CORAL, Color("565290")][level]
	var prev := hand + axis * .49
	for i in range(1, 13):
		var f := i / 12.
		var next := hand + axis * (.49 + f * 2.097) + U * (.245 * sin(f * 2.965))
		var r := lerpf(.039, .012, f)
		_tube(prev, next, r + .0025, paint, r)
		if i % 3 == 0:
			_tube(next - axis * .071, next, r + .007, INK)
			_tube(next - axis * .047, next - axis * .027, r + .009, BRASS)
			_ring(next - U * (r + .019), transverse * .034, U * .032, .008, INK, false, 8)
		if level > 0 and i <= level * 3 and i % 3 == 1:
			_tube(next - axis * .078, next + axis * .014, r + .004, LINEN)
		prev = next
	_end = _space * (prev - U * .038)


func _hat_details() -> void:
	var front := Vector3(.81, 0, .586)
	var across := Vector3(-.586, 0, .81)
	for sign_side: float in [-1., 1.]:
		var side := across * sign_side
		var base := U * .35 + side * .28
		match look:
			"frog":
				var eye := base + front * .236 + U * .075
				_ball(eye, .16, coat, 18)
				_ball(eye + .065 * front, .124, LINEN, 16)
				_ball(eye + .134 * front, .076, INK, 16)
				_ball(eye + .198 * front + U * .026, .022, Color.WHITE)
			"berry":
				for i in 4:
					var axis := side.rotated(U, i * PI * .25)
					_oval(
						axis * .168 + U * .412,
						Vector3(.095, .042, .207),
						band,
						10,
						Basis.looking_at(axis, U)
					)
					_oval(axis * .514 + U * .238, Vector3(.024, .047, .024), LINEN)
				if sign_side > 0:
					_tube(U * .41, U * .573 + X * .036, .048, band, .029)
			"bunny":
				var upright := (U + side * .32).normalized()
				var rot := Basis(Quaternion(U, upright))
				_oval(base + upright * .212, Vector3(.126, .362, .136), coat, 16, rot)
				_oval(
					base + upright * .241 + front * .072,
					Vector3(.083, .255, .078),
					Color("ffadbd"),
					16,
					rot
				)
			"cat":
				_tube(base - U * .05, base + side * .105 + U * .307, .192, coat, .024, 9)
				_tube(
					base + front * .116 + U * .015,
					base + side * .087 + front * .065 + U * .232,
					.062,
					band,
					.009
				)
			"bee":
				_tube(base, base + side * .124 + U * .28, .024, INK)
				_ball(base + side * .124 + U * .28, .09, BRASS)
	if look == "bee":
		_tube(U * .236, U * .3, .503, band, .484, 28)


func animate_pal(t: float, excited: bool):
	if not buddy:
		return
	var bounce := absf(sin(t * 9.)) * .16 if excited else 0.0
	buddy.position = Vector3(1.05, .841 + bounce, -.147)
	buddy.rotation.y = .12 + sin(t * 1.32) * .23
	buddy.rotation.z = sin(t * 2.2) * .035 + sin(t * 11) * bounce
	buddy.scale.y = 1. + .024 * sin(t * 3.1)


func _companion(pal: String):
	var fur := Color(
		{"duck": "ffbc26", "kitten": "f2943a", "toad": "82c746", "seal": "fff3df", "penguin": "304461"}[pal]
	)
	var cream := Color("fff0ca")
	var bird := pal == "duck" or pal == "penguin"
	var peach := Color("f78333")
	var head := U * .43
	_oval(U * .217, Vector3(.234, .229, .212), fur, 16)
	_oval(U * .195 + Z * .09, Vector3(.174, .186, .152), cream, 16)
	_oval(head, Vector3(.285, .221, .231), fur, 20)
	for side: float in [-1., 1.]:
		var dir := X * side
		_oval(dir * .217 + U * .196, Vector3(.072, .152, .087), fur, 14, Basis(Z, side * .5))
		_oval(dir * .129 + U * .055 + Z * .122, Vector3(.097, .058, .124), peach if bird else fur, 14)
		var eye := head + dir * .115 + Z * .208 + U * .012
		match pal:
			"kitten":
				_tube(head + dir * .17 + U * .086, head + dir * .222 + U * .303, .114, fur, .014, 10)
				_tube(
					head + dir * .17 + U * .127 + Z * .081,
					head + dir * .211 + U * .257 + Z * .039,
					.059,
					Color("e87d65"),
					.01,
					8
				)
				_oval(
					head + U * .173 + dir * .059 + Z * .113, Vector3(.017, .042, .046), Color("af5227")
				)
			"toad":
				eye += U * .135 + Z * .012
				_ball(eye - Z * .116, .124, fur, 14)
			"penguin":
				_oval(head + dir * .076 + Z * .117, Vector3(.145, .164, .131), cream, 16)
				eye += Z * .032
		_oval(eye, Vector3(.032, .045, .029), Color("3e2828"), 14)
		_ball(eye + Z * .021 + U * .016, .011, Color.WHITE)
		_oval(eye - U * .075 + dir * .043 - Z * .015, Vector3(.043, .02, .022), Color("ff9376"))
		if pal == "kitten" or pal == "seal":
			_oval(head + dir * .038 + Z * .213 - U * .052, Vector3(.065, .052, .04), cream)
			for i in range(2):
				var start := head + dir * .116 + Z * .227 - U * (.046 + .033 * i)
				_tube(start, start + dir * .147 - U * .014 * i, .005, DARK)
	if bird:
		_oval(head + Z * .239 - U * .047, Vector3(.103, .041, .089), peach)
		_oval(head + Z * .24 - U * .083, Vector3(.072, .023, .066), Color("df6225"))
		_oval(head + U * .214, Vector3(.037, .081, .039), fur, 10, Basis(Z, -.7))
	elif pal == "toad":
		_tube(head - X * .066 + Z * .225, head - U * .031 + Z * .235, .009, INK)
		_tube(head + X * .066 + Z * .225, head - U * .031 + Z * .235, .009, INK)
	else:
		_oval(head + Z * .257 - U * .026, Vector3(.038, .023, .022), DARK)
