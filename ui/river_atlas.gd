extends Control
## The map is turned so upstream runs to the right. Stretch across the river
## to give small islands and the channels between them room on a wide screen.
const River = preload("res://world/river.gd")
const SIZE := Vector2(1296, 464)
const BANK := [Color("99ca78"), Color("efb868"), Color("8ebcae"), Color("9687bb")]
const GRASS := [Color("c5dc7b"), Color("ffdc86"), Color("acdbb2"), Color("b6a3d8")]
const DEEP := [Color("31a59e"), Color("359eb5"), Color("448bbe"), Color("5162ab")]
const TREES := [
	["43875a", "77aa44", "438c73"],
	["c65c35", "e88c36", "bc4942"],
	["dc7094", "f48996", "7789ae"],
	["605095", "455580", "50648d"]
]
const INK := Color("543e38")
const CREAM := Color("fff2ce")
const SHADOW := Color("36394634")
const OAK := Color("bc7443")
const RED := Color("d3523c")
var rng := RandomNumberGenerator.new()


static func project(world: Vector2) -> Vector2:
	return Vector2(65 - world.y * 2.7, 230 + world.x * 4.38)


static func point(s: float, lateral := 0.) -> Vector2:
	return project(River.point(s, lateral))


func mix_at(palette: Array, x: float) -> Color:
	var s := (x - 65) / 2.7
	var area := clampi(floori((s + 22) / River.LENGTH), 0, 3)
	if area == 0:
		return palette[0]
	var border := area * River.LENGTH
	return palette[area - 1].lerp(palette[area], smoothstep(border - 22, border + 22, s))


func line(a: Vector2, b: Vector2, c: Color, w := 2.):
	draw_line(a, b, c, w, true)


func roundel(p: Vector2, r: float, c: Color):
	draw_circle(p, r, c, true, -1, true)


func oval(p: Vector2, rx: float, ry: float, c: Color):
	draw_set_transform(p, 0, Vector2(1, ry / rx))
	roundel(Vector2.ZERO, rx, c)
	draw_set_transform(Vector2.ZERO)


func shape(p: Vector2, vertices: Array, c: Color, outline := INK, w := 1.6):
	var points := PackedVector2Array()
	for v in vertices:
		points.append(p + Vector2(v[0], v[1]))
	draw_colored_polygon(points, c)
	if w > 0:
		points.append(points[0])
		draw_polyline(points, outline, w, true)


func plank(p: Vector2, w: float, h: float, c: Color, border := 1.6):
	draw_rect(Rect2(p, Vector2(w, h)), c)
	if border > 0:
		draw_rect(Rect2(p, Vector2(w, h)), INK, false, border, true)


func _draw():
	rng.seed = 45230
	# Blend the forests together at navigable boundaries.
	for x in range(0, 1296, 4):
		draw_rect(Rect2(x, 0, 4, 464), mix_at(BANK, x))
	for i in 172:
		var p := Vector2(rng.randf_range(-14, 1310), rng.randf_range(0, 464))
		var c := mix_at(GRASS, p.x)
		c.a = rng.randf_range(.14, .46)
		oval(p, rng.randf_range(22, 96), rng.randf_range(12, 44), c)
	for i in 615:
		var p := Vector2(rng.randf_range(0, 1296), rng.randf_range(0, 464))
		for j in 3:
			line(
				p + Vector2(j * 4, 0),
				p + Vector2(j * 5 - 1, -rng.randf_range(1, 5)),
				Color("45573335"),
				1.7
			)
	for i in 39:
		var x := i * 35. - 6
		mountain(Vector2(x, 86 + 16 * sin(i * 1.34)), rng.randf_range(36, 73), mix_at(BANK, x))
		mountain(Vector2(x + 7, 483 + 13 * sin(i * 1.26)), rng.randf_range(51, 95), mix_at(BANK, x))
	for side in [-1, 1]:
		for i in range(66):
			var s := i * 7. - 17
			var depth: float = River.width(s) + rng.randf_range(10, 26)
			var p := point(s, depth * side)
			if p.y > 91 and p.y < 422:
				if i % 4 == 1:
					mountain(p, 41., mix_at(BANK, p.x))
				for j in 3:
					var base := p + Vector2(j * 10 - 10, absf(j - 1) * 7)
					tree(base, rng.randf_range(16, 31), River.zone_at(River.point(s)), j != 1)
	waterway()
	for a in River.ISLANDS:
		var p := point(a[0], a[1])
		var r: float = a[2] * 3.18
		oval(p + Vector2(0, 3), r + 5, r * .98 + 4, Color("b9ffef84"))
		oval(p, r + 2, r * .98 + 2, Color("f9da94"))
		oval(p, r, r * .98, mix_at(GRASS, p.x))
		for j in 3:
			tree(
				p + Vector2(7 * (j - 1), 4),
				17 if j == 1 else 12,
				River.zone_at(River.point(a[0])),
				j == 0
			)
	for s in River.BRIDGES:
		bridge(s)
	landmarks()
	for i in 1850:
		var p := Vector2(rng.randf_range(0, 1296), rng.randf_range(0, 464))
		roundel(p, rng.randf_range(.36, 1.02), Color("ffefd434"))


func edge(s: float, side: int, inset := 0.) -> Vector2:
	return project(Vector2(River.bank(s,side)-side*inset,-s))

func waterway():
	# Each cross section uses the same centerline and banks as the collision model.
	for side in [-1, 1]:
		var bank := PackedVector2Array()
		for s in range(-24, 430):
			bank.append(edge(s,side))
		draw_polyline(bank, Color("69533a50"), 23, true)
		draw_polyline(bank, Color("ffda90"), 18, true)
		draw_polyline(bank, CREAM, 7, true)
	for s in range(-25, 429):
		var a := edge(s,-1)
		var b := edge(s,1)
		var c := edge(s+1,1)
		var d := edge(s+1,-1)
		draw_colored_polygon(PackedVector2Array([a, b, c, d]), mix_at(DEEP, a.x))
	for side in [-1, 1]:
		var bank := PackedVector2Array()
		var lapping := PackedVector2Array()
		for s in range(-25, 430):
			bank.append(edge(s,side,1.))
			lapping.append(edge(s,side,3.+sin(s*.47)*.65))
		draw_polyline(bank, Color("98f3deaf"), 10, true)
		draw_polyline(lapping, Color("acffef78"), 2.5, true)
	for i in 300:
		var s := rng.randf_range(-25, 428)
		var p := point(s, (River.width(s) - 2.) * rng.randf_range(-1, 1))
		var w := rng.randf_range(3, 14)
		line(p, p + Vector2(w, 0), Color("b1fff265"), 1.45)
		if i % 8 == 0:
			line(p + Vector2(w * .4, -3), p + Vector2(w * .4, 3), CREAM, 1.2)
	for s in [River.START, River.LENGTH, 2 * River.LENGTH, 3 * River.LENGTH]:
		var p := point(s)
		var w := River.width(s) * 4.38
		draw_dashed_line(p - Vector2(0, w), p + Vector2(0, w), Color("fffdd7ba"), 2., 5., true, true)


func mountain(p: Vector2, h: float, tint: Color):
	var a := tint.darkened(.24).lerp(Color("697383"), .35)
	shape(p, [[-h * .67, 0], [0, -h], [h * .74, 0]], a, a.darkened(.12))
	shape(
		p,
		[[0, -h], [h * .72, 0], [h * .08, 0], [h * .19, -h * .29], [-h * .05, -h * .49]],
		a.lightened(.23),
		INK,
		0
	)
	shape(
		p,
		[
			[-h * .24, -h * .65],
			[0, -h],
			[h * .28, -h * .63],
			[h * .1, -h * .71],
			[0, -h * .59],
			[-h * .1, -h * .73]
		],
		Color("ffefcf"),
		INK,
		0
	)


func tree(p: Vector2, h: float, area: int, pine: bool):
	var leaf := Color(TREES[area][rng.randi() % 3])
	oval(p, h * .38, h * .112, SHADOW)
	line(p, p - Vector2(0, h * .52), INK, h * .105)
	if pine:
		for i in 2:
			var v := p - Vector2(0, h * (.14 + .31 * i))
			var a := h * (.37 - .092 * i)
			shape(
				v,
				[[-a, 0], [0, -h * .63], [a, 0], [0, h * .034]],
				leaf.lightened(i * .12),
				leaf.darkened(.32),
				1.2
			)
			line(v - Vector2(a * .57, h * .12), v - Vector2(.5, h * .47), Color("fffab650"), 1.45)
	else:
		var center := p - Vector2(0, h * .59)
		roundel(center, h * .445, leaf.darkened(.29))
		roundel(center, h * .397, leaf)
		roundel(center - Vector2(h * .08, h * .106), h * .258, leaf.lightened(.22))
		roundel(center - Vector2(h * .16, h * .185), h * .076, Color("fff7d9a6"))


func bridge(s: float):
	var west := edge(s,-1)
	var east := edge(s,1)
	var p := west.lerp(east,.5)
	var half := west.distance_to(east)*.5 + 6
	plank(p - Vector2(6, half), 12, half * 2, Color("e8ac5e"), 2.)
	for i in range(0, int(half) * 2, 7):
		line(p + Vector2(-6, i - half), p + Vector2(6, i - half), OAK, 1.55)
	for edge in [-1, 1]:
		for side in [-1, 1]:
			var v := p + Vector2(side * 7, edge * half)
			roundel(v, 4.8, INK)
			roundel(v, 2.6, Color("f2cd85"))


func landmarks():
	for j in 3:
		tree(point(84 + j * 4, -24 + j % 2 * 3), 32, 2, false)
		tree(point(192 + j * 5, 23 - j % 2 * 2), 36, 1, false)
		tree(point(304 + j * 3, -26 + j % 2 * 3), 30, 2, false)
	# The cottage, mill and striped beacon sit on their actual islands.
	house(project(River.cottage_point()), false)
	house(point(61, -6), true)
	lighthouse(point(141, -7))
	arch(point(246, -18))
	for j in 3:
		crystals(point(351 + j * 26, -24 + 5 * (j % 2)))
		crystals(point(360 + j * 19, 25 - 3 * (j % 2)))
	falls(point(River.END))
	for j in 3:
		var p := point(274, 16. + j * 4)
		oval(p, 5.3, 6.6, RED)
		oval(p, 3., 6., Color("ffbf46"))
		line(p - Vector2(3, 6), p + Vector2(3, -6), INK, 1.8)


func house(p: Vector2, mill: bool):
	oval(p, 28, 8, SHADOW)
	plank(p + Vector2(-14, -39), 6, 15, OAK)
	plank(p + Vector2(-20, -22), 40, 22, CREAM)
	shape(p, [[-25, -19], [-12, -36], [12, -36], [25, -19]], RED)
	line(p + Vector2(-12, -35), p + Vector2(12, -35), Color("ff9c57"), 2.5)
	shape(p, [[-10, -17], [0, -28], [10, -17]], CREAM)
	plank(p + Vector2(-4, -12), 8, 12, Color("488a82"))
	for x in [-14, 9]:
		plank(p + Vector2(x, -14), 6, 7, Color("ffc759"), 1.1)
	if mill:
		var center := p + Vector2(17, -6)
		roundel(center, 13, INK)
		roundel(center, 10, Color("f6b768"))
		roundel(center, 8, Color("774941"))
		for i in 8:
			line(center, center + Vector2.RIGHT.rotated(i * PI / 4) * 10, Color("f3b968"), 1.65)
		roundel(center, 3, CREAM)


func lighthouse(p: Vector2):
	oval(p, 16, 6, SHADOW)
	shape(p, [[-12, 0], [-7, -39], [7, -39], [12, 0]], CREAM)
	for i in 2:
		var y: float = -i * 18.
		shape(
			p,
			[[-11 + i * 2, y], [11 - i * 2, y], [10 - i * 2, y - 9], [-10 + i * 2, y - 9]],
			RED,
			INK,
			0
		)
	plank(p + Vector2(-11, -42), 22, 5, INK)
	plank(p + Vector2(-7, -54), 14, 12, Color("ffc545"))
	shape(p, [[-11, -53], [0, -63], [11, -53]], RED)
	line(p + Vector2(0, -49), p + Vector2(0, -43), CREAM, 3)


func arch(p: Vector2):
	for i in 11:
		var a := i * PI / 10.
		var q := p + Vector2(28 * cos(a), -28 * sin(a))
		roundel(q, 10, Color("806087"))
		roundel(q - Vector2(0, 2), 8, Color("b994b3"))
		if i > 1 and i < 9:
			roundel(q - Vector2(1, 7), 6, Color("549a76"))
			roundel(q - Vector2(2, 10), 4, Color("ff91a9"))


func crystals(p: Vector2):
	for i in [-1, 1, 0]:
		var v := p + Vector2(i * 9, 0)
		var h := rng.randf_range(20, 31) * (1.37 if i == 0 else 1.)
		shape(
			v,
			[[-8, 0], [-8 + i * 5, -h * .7], [i * 7, -h], [8 + i * 5, -h * .7], [8, 0]],
			Color("849aea") if i else Color("59d3d6"),
			Color("594984")
		)
		shape(v, [[0, 0], [i * 7, -h], [8 + i * 5, -h * .7], [8, 0]], Color("deffff8f"), INK, 0)
		line(v + Vector2(-3 + i * 6, -h * .63), v + Vector2(-1 + i * 7, -h * .84), CREAM, 1.9)


func falls(p: Vector2):
	var w := River.width(River.END) * 4.38
	for j in range(-5, 6):
		var q := p + Vector2(19, w * j / 5.)
		roundel(q, 21, Color("524a75"))
		roundel(q - Vector2(0, 5), 17, Color("887cad"))
	for j in range(-4, 5):
		var q := p + Vector2(0, w * j / 5.)
		line(q, q + Vector2(27, -9), Color("6cd3f2"), w * .23)
		line(q, q + Vector2(22, -8), Color("d1ffff"), 2.3)
		roundel(q, 9, Color("d7fbff"))
		roundel(q - Vector2(7, 3), 5, Color("fffaf1"))
