extends Node

const Progress = preload("res://progress.gd")
const Lake = preload("res://world/lake.gd")
const Leap = preload("res://world/leap.gd")
const Fight = preload("res://fish/fight.gd")
const HUD = preload("res://ui/hud.gd")
var lake := Lake.new()
var leap: Leap
var game := Progress.new()
var ui := HUD.new()
var d: Dictionary
var panel := "water"
var stage := "idle"
var timer := 0.0
var fight: Fight
var hook_point: Vector3
var escape_hint := ""
var hooked: Dictionary
var first := false
var last_sale := 0
var basket_from_shop := false
var sound := AudioStreamPlayer.new()
var ambience := AudioStreamPlayer.new()
var tests := false


func _ready():
	tests = tests or OS.get_cmdline_user_args().has("--test")
	game.saving = not tests
	game.load_game()
	d = game.data
	add_child(lake)
	var canvas := CanvasLayer.new()
	add_child(canvas)
	canvas.add_child(ui)
	ui.main = self
	ui.game = game
	ui.d = d
	add_child(sound)
	add_child(ambience)
	ambience.stream = preload("res://art/lake.wav")
	ambience.volume_db = -10
	if not tests:
		ambience.play()
	apply_audio()
	open("home" if d.casts >= Progress.DAY_LENGTH else "water", true)


func apply_audio():
	ambience.stream_paused = d.muted
	if d.muted:
		sound.stop()


func effect(reel := false, pitch := 1.0):
	if d.muted or tests:
		return
	sound.stream = preload("res://art/reel.wav") if reel else preload("res://art/plop.wav")
	sound.volume_db = -5
	sound.pitch_scale = pitch
	sound.play()


func open(which: String, refresh := false):
	if which == "water" and d.casts >= Progress.DAY_LENGTH:
		which = "home"
	if which == "book" and panel != "book":
		ui.book_zone = d.zone
		ui.page = 0
		ui.selected = -1
		if d.latest >= 0 and floori(d.latest / 60.0) == d.zone:
			ui.page = floori((d.latest % 60) / 12.0)
			ui.selected = d.latest
	if which == "basket" and panel != "basket":
		basket_from_shop = panel == "shop"
		ui.page = 0
		last_sale = 0
	if refresh or (which == "home") != lake.home:
		lake.refresh(d, which == "home")
	panel = which
	ui.draw_menu()


func back():
	if stage != "idle":
		cancel_cast()
	elif panel == "water":
		open("menu")
	elif panel == "shop" and ui.shop_view.previewing:
		ui.shop_view.leave_preview()
	elif panel == "basket" and basket_from_shop:
		open("shop")
	elif panel == "home" and d.casts >= Progress.DAY_LENGTH:
		return
	else:
		open("water")


func _unhandled_input(event: InputEvent):
	if not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey:
		if event.keycode == KEY_ESCAPE:
			back()
			return
		if event.keycode == KEY_F11:
			toggle_screen()
			return
		if panel == "water" and stage == "idle":
			match event.keycode:
				KEY_B:
					open("book")
				KEY_I:
					open("basket")
				KEY_M:
					open("map")
				KEY_S:
					open("shop")
				KEY_H:
					open("home")
	if (
		(event is InputEventKey and event.keycode == KEY_SPACE)
		or (
			event is InputEventMouseButton
			and event.button_index == MOUSE_BUTTON_LEFT
			and panel == "water"
		)
	):
		act()


func toggle_screen():
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN
	)


func act():
	if panel == "caught" or panel == "lost":
		open("water")
		return
	if panel != "water":
		return
	match stage:
		"idle":
			hooked = game.new_cast()
			# Keep the bobber visible above the fight meter, including during dives.
			lake.target = Vector3(randf_range(2.4, 3.65), .072, randf_range(-2.3, -1.18))
			stage = "casting"
			timer = 0
			ui.draw_menu()
		"bite":
			lake.bite = false
			lake.splash = 1
			effect(false, 1.45)
			stage = "reel"
			fight = Fight.new(hooked, d.rod, randi(), d.lure)
			hook_point = lake.target
			timer = 0
			ui.draw_menu()


func cancel_cast():
	if stage == "landing":
		return
	stage = "idle"
	lake.bite = false
	lake.cast = 0
	lake.pull = 0
	lake.set_time(d.casts)
	open("water")


func lose(hint: String):
	escape_hint = hint
	cancel_cast()
	open("lost")


func _process(delta: float):
	if stage == "idle":
		return
	if not DisplayServer.window_is_focused() and not tests:
		return
	delta = minf(.06, delta)
	timer += delta
	match stage:
		"casting":
			lake.pull = sin(PI * minf(1, timer / .54))
			lake.cast = smoothstep(.26, .92, timer)
			if timer >= .92:
				lake.splash = 1
				effect()
				stage = "wait"
				timer = -randf_range(1.3, 3.45) + d.rod * .18
				if d.lure == "fly":
					timer *= .6
				ui.draw_menu()
		"wait":
			if timer > 0:
				stage = "bite"
				lake.bite = true
				lake.splash = 1
				effect(false, .76)
				timer = 0
				ui.draw_menu()
		"bite":
			ui.bite_marker.position = (
				(
					lake.camera.unproject_position(lake.bob.position)
					* 1440.0
					/ get_viewport().get_visible_rect().size.x
				)
				+ Vector2(-30, -122 + sin(timer * 9) * 7)
			)
			if d.relaxed and timer > .85:
				act()
			elif timer > 4.0 + .35 * d.rod:
				lose("Click or press Space when the bobber dips.")
		"reel":
			var held := (
				Input.is_key_pressed(KEY_SPACE) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
			)
			fight.advance(delta, held, d.relaxed)
			lake.pull = .16 + fight.marker * .82
			lake.bite = absf(fight.fish_speed) > .38
			lake.target = (
				hook_point
				+ Vector3(
					(fight.center - .5) * 2.0 - .65 * (fight.progress - .30), 0, .20 * sin(timer * 3.0)
				)
			)
			ui.meter(fight)
			if fight.progress >= 1:
				stage = "landing"
				leap = Leap.new()
				lake.add_child(leap)
				leap.setup(lake, hooked)
				timer = 0
				lake.bite = false
				lake.splash = 1
				effect(true)
				ui.draw_menu()
			elif fight.escaped:
				if fight.edge_time >= 1.55:
					lose(
						(
							"Release sooner to avoid a snapped line."
							if held
							else "Pull sooner to keep the line tight."
						)
					)
				else:
					lose("Follow the green band before the bar empties.")
		"landing":
			leap.fly(timer)
			lake.pull = 1.0 - smoothstep(.26, .87, timer)
			lake.cast = 1.0 - smoothstep(.17, .83, timer)
			if timer >= .88:
				leap.queue_free()
				stage = "idle"
				first = game.land(hooked)
				lake.set_time(d.casts)
				open("caught")


func sell(idx: int):
	last_sale = game.sell(idx)
	effect(false, 1.7)
	open("basket")


func improve(kind: String):
	if game.upgrade(kind):
		effect(false, 1.65)
		open(panel, true)


func sail(zone: int):
	if game.travel(zone):
		effect()
		open("water", true)


func harvest():
	if game.harvest() > 0:
		effect(false, 1.53)
		open("home", true)


func paint(index: int):
	d.palette = index
	game.save()
	open("home", true)


func sleep():
	game.sleep()
	effect(false, .85)
	open("home", true)


func toggle(key: String):
	d[key] = not d[key]
	apply_audio()
	game.save()
	open(panel)
