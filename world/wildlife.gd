extends "res://world/land.gd"
## World-space wildlife. One family is reused between distant backwaters,
## and only one passing event can be active at a time.
const River = preload("res://world/river.gd")
const Leap = preload("res://world/leap.gd")
const POOLS := [[14, 5.], [79, 5.], [151, -5.], [224, 5.], [293, -6.], [367, 5.]]
const SPECIES := [11, 72, 127, 192]
enum { QUIET, JUMP, FLIGHT }

var ducks: Array[Node3D] = []
var heads: Array[Node3D] = []
var birds: Array[Node3D] = []
var wings: Array[MeshInstance3D] = []
var fish: Array[Leap] = []
var scene
var family := -1
var time := 0.
var event := QUIET
var elapsed := 0.
var cooldown := 4.6
var fly_next := false
var origin := Vector2.ZERO
var track := Vector2.ZERO
var jumper: Leap
var peak := 1.4
var direction := 1.


func populate(lake):
	scene = lake
	rng.seed = 473
	for i in 3:
		make_duck(i)
	for i in 2:
		make_bird()
	for id in SPECIES:
		var leap := Leap.new()
		add_child(leap)
		leap.setup(lake, {"id": id, "length": 65.})
		leap.hide()
		fish.append(leap)
	rng.randomize()
	rest()


func start_mesh():
	surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)


func finish_mesh(parent: Node3D) -> MeshInstance3D:
	bake()
	var item := get_child(-1) as MeshInstance3D
	item.reparent(parent, false)
	return item


# Model forward is -Z. Two meshes let the bill dip independently of the body.
func make_duck(i: int):
	var duck := Node3D.new()
	add_child(duck)
	ducks.append(duck)
	var baby := i != 0
	var down := Color("ffcf52" if baby else "e3d7b5")
	var cap := Color("ffdf69" if baby else "136358")
	var wing := Color("ef9d39" if baby else "826350")
	start_mesh()
	mound(Vector3(0, .15, 0), Vector3(.36, .31, .56), down, 10, .025)
	mound(Vector3(0, .23, -.27), Vector3(.32, .32, .32), "ffda67" if baby else "a35332", 9, .025)
	mound(Vector3(0, .34, .42), Vector3(.17, .105, .25), "ffca45" if baby else "30404c")
	for side in [-1, 1]:
		mound(Vector3(.275 * side, .235, .07), Vector3(.129, .17, .38), wing, 8, .03)
		if not baby:
			mound(Vector3(.35 * side, .23, .19), Vector3(.065, .078, .19), "364c78")
			mound(Vector3(.35 * side, .24, .045), Vector3(.065, .076, .063), "fff6db")
	if not baby:
		band(Vector3(0, .43, -.33), .204, .199, .112, "fff7da")
	finish_mesh(duck)
	var pivot := Node3D.new()
	duck.add_child(pivot)
	pivot.position = Vector3(0, .38, -.31)
	heads.append(pivot)
	start_mesh()
	var head := Vector3(0, .235, -.084)
	mound(head, Vector3(.284, .279, .287) * (1.12 if baby else 1.), cap, 11, .015)
	mound(
		head + Vector3(0, -.08, -.318), Vector3(.17, .065, .192), "ff9027" if baby else "ffb027", 9, .015
	)
	for side in [-1, 1]:
		var eye := head + Vector3(side * .21, .034, -.161) * (1.12 if baby else 1.)
		mound(eye, Vector3.ONE * .055, "221d28", 8)
		mound(eye + Vector3(side * .032, .021, -.027), Vector3.ONE * .018, "fffdf5", 5)
	finish_mesh(pivot)
	duck.scale = Vector3.ONE * [1.14, .69, .59][i]


func make_bird():
	var bird := Node3D.new()
	add_child(bird)
	birds.append(bird)
	start_mesh()
	mound(Vector3.ZERO, Vector3(.15, .16, .43), "fff6e1", 8)
	mound(Vector3(0, .105, -.345), Vector3.ONE * .152, "fffaf0", 8)
	mound(Vector3(0, .079, -.52), Vector3(.054, .054, .143), "ffad3e", 6)
	for side in [-1, 1]:
		mound(Vector3(side * .115, .136, -.409), Vector3.ONE * .033, "202539", 5)
		tri(Vector3(0, 0, .17), Vector3(.24 * side, .075, .7), Vector3(0, .05, .58), "e3e5e6")
	finish_mesh(bird)
	for side in [-1, 1]:
		start_mesh()
		var front := Vector3(0, 0, -.18)
		var back := Vector3(0, 0, .21)
		var bend := Vector3(side * .6, .19, -.17)
		var edge := Vector3(side * .69, .13, .21)
		var tip := Vector3(side * 1.03, .04, -.03)
		tri(front, bend, back, "fff9ee")
		tri(back, bend, edge, "eceaf1")
		tri(bend, tip, edge, "d4dce4")
		for k in 3:
			var end := Vector3(side * (1.36 - .081 * k), -.089, .13 + .115 * k)
			tri(tip.lerp(edge, k / 3.), end, tip.lerp(edge, (k + 1) / 3.), "34475d")
		wings.append(finish_mesh(bird))


func rest():
	hide()
	family = -1
	event = QUIET
	for bird in birds:
		bird.hide()
	for leap in fish:
		leap.hide()
	scene.water.set_shader_parameter("duck_count", 0)
	scene.water.set_shader_parameter("jump_ring", Vector3.ZERO)


func paddle(dt: float, river: River):
	var pool := -1
	var center := Vector2.ZERO
	for i in POOLS.size():
		var site := River.point(POOLS[i][0], POOLS[i][1])
		if site.distance_to(river.pos) < 31.:
			center = site
			pool = i
			break
	var count := 0 if pool < 0 else (3 if pool % 2 == 0 else 2)
	scene.water.set_shader_parameter("duck_count", count)
	var wakes := PackedVector4Array()
	for i in ducks.size():
		var duck := ducks[i]
		duck.visible = i < count
		if i >= count:
			wakes.append(Vector4.ZERO)
			continue
		var phase := time * .44 + pool * 1.2 - i * .62
		var goal := center + Vector2(-2.25 * sin(phase), 1.86 * cos(phase))
		var p := Vector2(duck.position.x, duck.position.z) if pool == family else goal
		var away := p - river.pos
		var flee := 1. - smoothstep(2.5, 6.4, away.length())
		if flee > 0.:
			var course := Vector2.from_angle(-river.heading)
			var side := Vector2(-course.y, course.x)
			var steer := side * (1. if away.dot(side) >= 0. else -1.)
			goal = goal.lerp(p + (away.normalized() + steer) * 3., flee)
		var next := p.move_toward(goal, dt * (1.45 + 4.7 * flee))
		if river.gap(next) < 1.35:
			next = p.move_toward(center, dt * 1.2)
		var motion := next - p
		if motion.length_squared() < .0000001:
			motion = Vector2(-2.25 * cos(phase), -1.86 * sin(phase))
		var yaw := atan2(-motion.x, -motion.y)
		duck.rotation.y = lerp_angle(duck.rotation.y, yaw, 1. - exp(-dt * 8.)) if pool == family else yaw
		duck.position = Vector3(next.x, .024 * sin(time * 4. + i), next.y)
		duck.rotation.z = .055 * sin(time * 6. + i)
		heads[i].rotation.x = (
			-.16 + .105 * sin(time * 5. + i) - .86 * pow(maxf(0, sin(time * .91 + i * 1.4)), 22.)
		)
		heads[i].rotation.y = .32 * sin(time * 1.33 + i)
		wakes.append(Vector4(next.x, next.y, duck.rotation.y, duck.scale.x))
	family = pool
	if count:
		scene.water.set_shader_parameter("duck_wakes", wakes)


func start_event(river: River):
	var view: Vector3 = -scene.camera.global_basis.z
	var forward := Vector2(view.x, view.z).normalized()
	direction = 1. if rng.randf() > .5 else -1.
	var side := Vector2(-forward.y, forward.x) * direction
	elapsed = 0.
	if fly_next:
		track = side * 42. - forward * 5.
		var ahead := maxf(0., river.speed) * 1.42
		var found := false
		for offset in [6., 10., 3., 14.]:
			origin = river.pos + forward * (offset + ahead) - side * 21.
			if clear_flight(river):
				found = true
				break
		if not found:
			cooldown = 1.8
			return
		birds[0].show()
		birds[1].visible = rng.randf() < .48
		event = FLIGHT
	else:
		# Try both sides of the channel and defer the jump in narrow passages.
		for lateral in [4., -4., 2., -2.]:
			var middle: Vector2 = river.pos + forward * (8. + absf(river.speed) * .61) + side * lateral
			track = side * 3.35 + forward * .63
			origin = middle - track * .5
			if minf(river.gap(middle), minf(river.gap(origin), river.gap(origin + track))) < 2.8:
				continue
			if family >= 0 and ducks[0].position.distance_to(Vector3(middle.x, 0, middle.y)) < 4.:
				continue
			jumper = fish[River.zone_at(middle)]
			jumper.show()
			peak = rng.randf_range(1.14, 1.61)
			event = JUMP
			break
	if event == QUIET:
		cooldown = 1.8
		return
	fly_next = not fly_next
	cooldown = rng.randf_range(6.5, 10.)


func clear_flight(river: River) -> bool:
	# Leave the low part of the arc clear of island trees and bridge rails.
	for i in range(6, 16):
		var p := origin + track * (i / 20.)
		if river.gap(p) < 1.65:
			return false
		for bridge in River.BRIDGES:
			if absf(p.y + bridge) < 2.7:
				return false
		if absf(p.y + 246.) < 3.:
			return false
	return true


func soar():
	for i in birds.size():
		var bird := birds[i]
		var u := (elapsed - i * .28) / 3.65
		var p := origin + track * u + track.orthogonal().normalized() * i * direction * 1.8
		var t := elapsed * 8.1 + i * 2.2
		var flap := sin(t) * smoothstep(-.7, .46, cos(elapsed * 3.7 + i))
		var bank := u - .45
		bird.position = Vector3(p.x, 3.46 + bank * bank * 24. + i * .42 - .09 * flap, p.y)
		bird.rotation = Vector3(
			atan2(48. * bank, track.length()), atan2(-track.x, -track.y), direction * .19 * sin(u * TAU)
		)
		for k in 2:
			wings[i * 2 + k].rotation.z = (k * 2 - 1) * (.18 + .64 * flap)
	if elapsed >= 4.2:
		for bird in birds:
			bird.hide()
		event = QUIET


func breach():
	var u := clampf(elapsed / .99, 0., 1.)
	var p := origin + track * u
	var height := peak + .48
	jumper.fish.position = Vector3(p.x, 4. * height * u * (1. - u) - .48, p.y)
	jumper.fish.scale = Vector3.ONE * 1.35
	jumper.fish.rotation = Vector3(
		.21 * sin(u * 13.), atan2(track.y, -track.x), atan2(4. * height * (2. * u - 1.), track.length())
	)
	jumper.tail.rotation.y = .71 * sin(u * 28.)
	var landing := elapsed > .91
	var t := elapsed - (.91 if landing else .055)
	var splash := origin + track * (.93 if landing else .07)
	for i in jumper.drops.size():
		var drop := jumper.drops[i]
		var v := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * (1.17 + i % 4 * .4)
		v.y = 2.13 + i % 6 * .55
		drop.position = Vector3(splash.x, 0, splash.y) + v * t - Vector3.UP * 7.5 * t * t
		drop.visible = drop.position.y > 0
		drop.rotation.z = i + t * 5.
	var ring := Vector3(splash.x, splash.y, clampf(t / .85, 0., 1.))
	if elapsed >= 1.76:
		jumper.hide()
		event = QUIET
		ring = Vector3.ZERO
	scene.water.set_shader_parameter("jump_ring", ring)


func tick(dt: float):
	var river: River = scene.river
	if not river.rowing:
		if visible:
			rest()
		return
	show()
	time += dt
	paddle(dt, river)
	if event == QUIET:
		if absf(river.speed) < .8 or scene.blend < .9:
			return
		cooldown -= dt
		if cooldown <= 0.:
			start_event(river)
	elapsed += dt
	if event == JUMP:
		breach()
	elif event == FLIGHT:
		soar()
