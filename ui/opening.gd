extends "res://ui/paper.gd"

# Camera and cast share the live cove. Only the middle dream shot needs a second set.
const Horizon = preload("res://world/horizon.gd")
const Leap = preload("res://world/leap.gd")
const DURATION := 6.0
const INK_BLUE := Color("173541")
const LINES := [
	"Every morning the big boats sail past my window.\nEvery morning I wish I could go with them.",
	"Last night I dreamed I was fishing on the open sea.\nI hooked a fish as long as my boat!",
	"I love my little skiff. But one wave out there\nand I’d be swimming home.",
	"Pip says we can build the Tide Runner for %d coins.\nI’ll sell my catch until I can set sail, too."
]
var main
var lake
var dream := Horizon.new()
var giant := Leap.new()
var shade: Panel
var caption: Label
var advance: Button
var pause_button: Button
var pips: Array[Panel] = []
var shot := -1
var seconds := 0.
var paused := false
var splash_played := false


func start(controller):
	main = controller
	lake = main.lake
	lake.add_child(dream)
	dream.setup_coast(true)
	dream.add_child(giant)
	giant.setup(lake, {"id": 84, "length": 300.})
	# A warm wash hides the change from home waters to the dream.
	shade = box(self, 0, 0, 1440, 810, Color("ffedcc"), 0)
	box(self, 0, 0, 1440, 74, INK_BLUE, 0)
	box(self, 0, 662, 1440, 148, INK_BLUE, 0)
	icon(self, "leaf", 40, 16, 42)
	label(self, "Beyond Willow Cove", 93, 10, 500, 54, 30, CREAM, true, HORIZONTAL_ALIGNMENT_LEFT)
	caption = label(self, "", 160, 671, 1120, 101, 30, PAPER)
	pause_button = button(self, "Pause", 1096, 13, 122, 45, toggle_pause, SEA, 20, 19)
	button(self, "Skip story", 1230, 13, 172, 45, finish, CREAM, 20, 19)
	advance = button(self, "Next", 1237, 706, 157, 55, next, GOLD, 23, 25)
	for i in LINES.size():
		pips.append(box(self, 678 + i * 23, 779, 14, 14, GOLD, 7))
	seek(0.)


func toggle_pause():
	paused = not paused
	pause_button.text = "Resume" if paused else "Pause"
	dream.set_process(not paused)


func next():
	if shot == LINES.size() - 1:
		finish()
	else:
		if paused:
			toggle_pause()
		seek((shot + 1) * DURATION)


func finish():
	if main.panel != "intro":
		return
	lake.rig.show()
	lake.cottage.show()
	lake.land.show()
	dream.hide()
	dream.queue_free()
	lake.sky_mat.set_shader_parameter("dream_sun", 0.)
	lake.set_time(0)
	lake.camera.position = Vector3(0, 3.63, 10)
	lake.camera.rotation = Vector3(deg_to_rad(-8.36), 0, 0)
	lake.camera.fov = lake.FISHING_FOV
	lake.sync_camera()
	main.d.story.pending = false
	main.game.save()
	main.open("water")


func _process(delta):
	if paused or not main or main.panel != "intro":
		return
	if not main.tests and not DisplayServer.window_is_focused():
		return
	seek(seconds + minf(delta, .08))


func seek(at: float):
	seconds = at
	var index := floori(at / DURATION)
	if index >= LINES.size():
		finish()
		return
	if index != shot:
		shot = index
		var sea := shot == 1
		lake.rig.visible = not sea
		lake.cottage.visible = not sea
		lake.land.visible = not sea
		dream.visible = sea
		lake.set_time(11. if sea else 0.)
		lake.sky_mat.set_shader_parameter("dream_sun", 1. if sea else 0.)
		caption.text = LINES[shot] if shot < 3 else LINES[shot] % main.Progress.COSTS.boat[0]
		advance.text = "Let’s fish!" if shot == 3 else "Next"
		for i in pips.size():
			pips[i].modulate = Color.WHITE if i == shot else Color("89b8c078")
	var t := seconds - shot * DURATION
	var u := t / DURATION
	var fade := smoothstep(0., .55, t) * (1. - smoothstep(DURATION - .47, DURATION, t))
	caption.modulate.a = fade
	shade.modulate.a = 1. - fade if shot < 3 or u < .5 else 0.
	var cam: Camera3D = lake.camera
	match shot:
		0:
			cam.position = Vector3(-6.8 + u * 2.8, 4.6 - u * 1.8, 1.6 - u * 2.3)
			cam.look_at(Vector3(-6.9 + u * 3.3, 1.9, -15. - u * 3.))
			cam.fov = 36.
		1:
			cam.position = Vector3(-.65 + u * 1.3, 1.65 + u * .5, 9.5)
			cam.look_at(Vector3(0, 1.94, -6))
			cam.fov = 39. - u * 2.
			breach(t)
		2:
			cam.position = Vector3(-1.05 + u * 2.65, 1.57 + u * .64, 5.45 + u * 1.45)
			cam.look_at(Vector3(-1.42, 1.28 - u * .11, 0))
			cam.fov = 31. + u * 3.
		3:
			var v := smoothstep(0., .93, u)
			cam.position = Vector3(-1.8, 2.72, 7.6).lerp(Vector3(0, 3.63, 10), v)
			cam.rotation = Vector3(deg_to_rad(lerpf(-10., -8.36, v)), 0, 0)
			cam.fov = lerpf(35., lake.FISHING_FOV, v)
	lake.sync_camera()


func breach(t: float):
	var u := (t - 1.48) / 2.68
	giant.fish.visible = u > -.15 and u < 1.15
	giant.fish.position = Vector3(4.4 - 8.8 * u, 13.2 * u * (1. - u), -5.6)
	giant.fish.scale = Vector3.ONE * 5.5
	giant.fish.rotation = Vector3(.13 * sin(t * 5), .12 * sin(t * 4), atan2(13.2 * (2. * u - 1.), 8.8))
	giant.tail.rotation.y = .45 * sin(t * 15)
	if u > 1. and not splash_played:
		main.effect(false, .68)
		splash_played = true
	for i in giant.drops.size():
		var dt := t - (1.48 if u < .74 else 4.16)
		var p := Vector3(4.4 if u < .74 else -4.4, 0, -5.6)
		var v := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * (1.3 + .47 * (i % 5))
		v.y = 2.65 + .54 * (i % 7)
		if u < .74 and i % 2 == 0:
			v.x -= 1.5
			v.y += 4.6
		var drop := giant.drops[i]
		drop.position = p + dt * v - Vector3.UP * 6.3 * dt * dt
		drop.visible = drop.position.y > .025
		drop.scale = Vector3(.053, .124, .053)
		drop.rotation.z = dt * 6 + i
