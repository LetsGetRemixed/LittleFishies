extends RefCounted
## A local frame in the open water of the cove. X runs across the shot,
## negative Z points toward the far bank. The skiff still moves in river space.
const River = preload("res://world/river.gd")
var lake
var fight
var guardian
var fish: Node3D
var z: int
var clock := 0.
var boat := Vector2(-3.3, 1.75)
var velocity := Vector2.ZERO
var lean := 0.
var strain := 0.
var kick := 0.
var strike := 0.
var swing := 0.
var reeled := 0.
var jump := 0.
var jump_duration := 1.2
var rest := 0.
var surge := 0.
var time_since_splash := 5.
var spray_origin := Vector3.ZERO
var drops: Array[MeshInstance3D] = []
var original: Transform3D
var origin: Vector2
var arm := 0.
var result_time := 0.


func _init(scene, battle):
	lake = scene
	fight = battle
	z = fight.z
	guardian = lake.guardians[z]
	var center := River.pool(z)
	origin = lake.river.pos
	lake.rig.transform = Transform3D(
		Basis(Vector3.UP, -River.SIDES[z] * PI / 2), Vector3(center.x, 0, center.y)
	)
	lake.blend = 0.
	guardian.hide()
	fish = guardian.fish.fish
	original = fish.transform
	fish.reparent(lake.rig, false)
	for i in 38:
		var size := .034 + .017 * (i % 4)
		var drop = lake.blob(
			lake.rig,
			Vector3.ZERO,
			Vector3(size, size * 1.6, size),
			"dcffff" if i % 3 else "80eeff",
			true
		)
		drop.hide()
		drops.append(drop)
	lake.skiff.row(0, 0, 0, 0)
	lake.camera.position = Vector3(0, 4.45, 11.6)
	lake.camera.rotation = Vector3(-.265, 0, 0)
	lake.camera.fov = 43.
	lake.line_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	tick(0.)


func close():
	for drop in drops:
		drop.queue_free()
	fish.reparent(guardian.fish, false)
	fish.transform = original
	lake.skiff.position = lake.SEAT
	lake.skiff.rotation = Vector3(0, River.SEAT_YAW, 0)
	lake.camera.position = Vector3(0, 3.63, 10)
	lake.camera.rotation = Vector3(deg_to_rad(-8.36), 0, 0)
	lake.camera.fov = lake.FISHING_FOV
	lake.cast = 0.
	lake.pull = 0.
	lake.bite = false
	lake.line.hide()
	lake.splash = 0.
	if fight.ended:
		lake.river.record(fight.main.d)
		fight.main.game.save()
	else:
		lake.river.pos = origin
	lake.view_yaw = lake.river.heading
	lake.follow(0.)
	lake.sync_camera()


func burst(p: Vector3):
	spray_origin = Vector3(p.x, .04, p.z)
	time_since_splash = 0
	lake.splash = 1.
	kick = .075
	if fight.active:
		fight.main.effect(false, .85 + randf() * .25)


func leap():
	jump_duration = [1.32, 1.07, 1.48, 1.28][z]
	jump = jump_duration
	rest = [.77, .51, .72, .39][z]
	burst(fish.position)


func response(good: bool, side := 0.):
	strike = 1. if good else -.65
	surge = 1. if not good else .28
	velocity += Vector2(side * 1.7 if side != 0. else -1.4, 1.) if good else Vector2(2.9, -1.1)
	kick = .095 if good else .155
	if jump <= 0.:
		rest = 0.


func tick(dt: float):
	dt = minf(dt, .05)
	clock += dt
	var live: bool = fight.active
	var won: bool = fight.ended and fight.lives > 0
	if fight.ended:
		result_time += dt
	arm = move_toward(arm, 1. if live or won else 0., dt * 3.8)
	strike = move_toward(strike, 0., dt * 1.9)
	kick *= exp(-dt * 6.)
	surge *= exp(-dt * 2.4)
	# The fish's run corresponds to the actual pull or memory cue.
	var direction := sin(clock * 2.2)
	if live and fight.pause <= 0:
		if fight.mode == 0:
			direction = fight.marker() * 2. - 1.
		elif (fight.mode == 1 or fight.watching) and fight.cursor < fight.pattern.size():
			var idx: int = fight.cursor
			if fight.watching:
				idx = clampi(
					int(fight.elapsed * fight.pattern.size() / (fight.limit * .61)),
					0,
					fight.pattern.size() - 1
				)
			direction = 1. if fight.pattern[idx] == 1 else -1.
	swing = lerpf(swing, direction, 1. - exp(-dt * 5.))
	var old_jump := jump
	if live and jump <= 0:
		rest -= dt
		if rest <= 0:
			leap()
	jump = maxf(0., jump - dt)
	var u := 1. - jump / jump_duration
	var height: float = [2.6, 3.1, 2.45, 3.28][z]
	# Ballistic breach, with a diving arc and a second spray on entry.
	var y := .02 + sin(clock * 5.) * .15 + 4. * height * u * (1. - u)
	reeled = move_toward(reeled, float(fight.round_index), dt * 2.)
	var distance: float = 3.2 - .51 * reeled
	var path := Vector2(distance + 1.68 * swing + surge, -2.6 + 1.27 * cos(clock * 2.35) + .56 * swing)
	if won:
		path = path.lerp(boat + Vector2(3.7, -1.45), smoothstep(0., 1.25, result_time))
		y += smoothstep(0., .8, result_time) * .65
	elif fight.ended:
		y -= smoothstep(.12, 1.1, result_time) * 3.4
	fish.position = Vector3(path.x, y, path.y)
	var pitch := (
		clampf(1. - 2. * u, -.76, .76)
		* smoothstep(0., .13, jump)
		* smoothstep(0., .12, jump_duration - jump)
	)
	fish.rotation = Vector3(.18 * sin(clock * 5.), .46 + .44 * swing, -pitch + .095 * sin(clock * 4.5))
	guardian.fish.tail.rotation.y = sin(clock * (10. + 2 * z)) * .68
	if old_jump > 0. and jump <= 0.:
		burst(fish.position)
	var mouth := fish.transform * Vector3(-.422, 0, 0)
	# A one-sided spring pulls the hull toward the hook. Drag and the
	# fisher's bracing force keep the skiff inside the sheltered pool.
	var tether := Vector2(mouth.x, mouth.z) - boat
	var tension := maxf(0., tether.length() - 3.55 + reeled * .48 + y * .45)
	strain = lerpf(strain, clampf(.22 + tension * .24 + surge, 0., 1.) * arm, 1. - exp(-dt * 7.))
	var force := tether.normalized() * minf(20., tension * 4.6) * arm
	force += Vector2(swing * 4., cos(clock * 2.35) * 2.5) * arm
	force += (Vector2(-3.35, 1.85) - boat) * 3.3
	velocity = (velocity + force * dt) * exp(-dt * 2.08)
	boat += velocity * dt
	boat = boat.clamp(Vector2(-4.7, -.65), Vector2(-.65, 2.65))
	var hull = lake.skiff
	lean = lerpf(lean, clampf(velocity.x * .074 + swing * .082 * arm, -.23, .23), 1. - exp(-dt * 6.))
	hull.position = Vector3(boat.x, .064 * sin(clock * 3.5) + .084 * strain, boat.y)
	hull.rotation = Vector3(
		lean,
		.14 + .18 * swing * arm + .055 * velocity.x,
		.026 * sin(clock * 4.) - .065 * strain + .095 * strike
	)
	var world: Vector3 = hull.global_position
	lake.river.pos = Vector2(world.x, world.z)
	lake.pull = clampf(.12 + .55 * strain + .31 * strike + .12 * sin(clock * 5.) * arm, 0., 1.)
	hull.pose(lake.pull)
	hull.animate_pal(clock, live)
	lake.cast = arm
	lake.bob.hide()
	lake.line.visible = arm > .03
	if lake.line.visible:
		var tip: Vector3 = lake.rig.to_local(hull.tip())
		var end := tip.lerp(mouth, arm) + Vector3.UP * sin(PI * arm) * 1.15
		lake.draw_line_to(tip, end, .024 + .17 * (1. - strain), .016)
	time_since_splash += dt
	for i in drops.size():
		var drop := drops[i]
		var a := time_since_splash - i % 3 * .018
		var out := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var v := out * (1.3 + i % 7 * .56) + Vector3.UP * (2.6 + i % 6 * .84)
		drop.position = spray_origin + v * a - Vector3.UP * 8.5 * a * a
		drop.visible = a > 0 and drop.position.y > 0
		drop.rotation.z = i + a * 4.
	lake.splash = maxf(0., 1. - time_since_splash * 1.36)
	lake.water.set_shader_parameter("splash", lake.splash)
	var ripple: Vector3 = lake.rig.to_global(spray_origin if lake.splash > 0 else fish.position)
	lake.water.set_shader_parameter("bob", Vector2(ripple.x, ripple.z))
	lake.water.set_shader_parameter("cruising", .65 * arm)
	lake.water.set_shader_parameter("speed", velocity.length() * .25)
	lake.water.set_shader_parameter("yaw", lake.rig.rotation.y + hull.rotation.y)
	lake.water.set_shader_parameter("hull", lake.river.pos)
	var cam: Camera3D = lake.camera
	cam.position = cam.position.lerp(
		Vector3(boat.x * .3 + .9, 4.65 + strain * .42, 12.1 - .35 * arm), 1. - exp(-dt * 3.)
	)
	cam.rotation = Vector3(-.346 + .015 * maxf(0., y) + kick * sin(clock * 38.) * .09, -.039 * swing, 0.)
	cam.fov = 43. + strain * 2.4
	lake.sync_camera()
