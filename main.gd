extends Node

const Progress = preload("res://progress.gd")
const Catalog = preload("res://fish/catalog.gd")
const Lake = preload("res://world/lake.gd")
const River = preload("res://world/river.gd")
const Leap = preload("res://world/leap.gd")
const Fight = preload("res://fish/fight.gd")
const HUD = preload("res://ui/hud.gd")
const Wave = preload("res://ui/wave.gd")
const Outings = preload("res://world/outings.gd")
const Friends = preload("res://world/river_friends.gd")
const Journal = preload("res://ui/river_journal.gd")
const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1440, 810),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
	Vector2i(3840, 2160)
]
var entry: Tween
var lake := Lake.new()
var river := lake.river
var guiding := false
var map_from_row := false
var leap: Leap
var game := Progress.new()
var outings := Outings.new(game, river)
var friends := Friends.new()
var journal: Journal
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
var dev_return := "water"


func _ready():
	tests = tests or OS.get_cmdline_user_args().has("--test")
	game.saving = not tests
	game.boot()
	d = game.data
	add_child(lake)
	lake.add_child(friends)
	friends.populate(outings)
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
	apply_display()
	open("title")


func apply_audio():
	var vol := clampf(float(d.get("volume", 100)) / 100.0, 0.0, 1.0)
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(bus, linear_to_db(vol) if vol > 0.0 else -80.0)
	ambience.stream_paused = d.muted
	if d.muted:
		sound.stop()


func set_volume(value: float, persist := true):
	d.volume = clampi(roundi(value), 0, 100)
	apply_audio()
	if persist:
		game.save()


func resolution_options() -> Array[Vector2i]:
	var screen := DisplayServer.screen_get_size()
	var unlimited := screen.x <= 0 or screen.y <= 0
	var options: Array[Vector2i] = []
	for size in RESOLUTIONS:
		if unlimited or (size.x <= screen.x and size.y <= screen.y):
			options.append(size)
	if options.is_empty():
		options.append(Vector2i(int(d.window_width), int(d.window_height)))
	return options


func cycle_resolution():
	var options := resolution_options()
	var current := Vector2i(int(d.window_width), int(d.window_height))
	var next: Vector2i = options[(options.find(current) + 1) % options.size()]
	d.window_width = next.x
	d.window_height = next.y
	game.save()
	apply_display()
	open(panel)


func chosen_size() -> Vector2i:
	return Vector2i(maxi(int(d.window_width), 640), maxi(int(d.window_height), 360))


func apply_display():
	if tests:
		return
	var size := chosen_size()
	# The editor Game workspace owns the window; moving it errors.
	if Engine.is_embedded_in_editor():
		_apply_render_scale(size)
		return
	var win := get_window()
	if win == null:
		return
	# Size is ignored while maximized or fullscreen; leave those modes first.
	if win.mode != Window.MODE_WINDOWED:
		win.mode = Window.MODE_WINDOWED
		_apply_window_size.call_deferred(size)
		return
	_apply_window_size(size)


func _apply_window_size(size: Vector2i):
	if tests or Engine.is_embedded_in_editor():
		return
	var win := get_window()
	if win == null:
		return
	if win.mode != Window.MODE_WINDOWED:
		win.mode = Window.MODE_WINDOWED
	win.size = size
	var screen := DisplayServer.screen_get_usable_rect(win.current_screen)
	var pos := screen.position + (screen.size - size) / 2
	pos.x = clampi(pos.x, screen.position.x, screen.position.x + maxi(0, screen.size.x - size.x))
	pos.y = clampi(pos.y, screen.position.y, screen.position.y + maxi(0, screen.size.y - size.y))
	win.position = pos
	_apply_render_scale(size)


func _apply_render_scale(size: Vector2i):
	var win := get_window()
	if win == null or win.size.x < 1 or win.size.y < 1:
		return
	var scale := minf(float(size.x) / float(win.size.x), float(size.y) / float(win.size.y))
	get_viewport().scaling_3d_scale = clampf(scale, 0.25, 2.0)


func effect(reel := false, pitch := 1.0):
	if d.muted or tests:
		return
	sound.stream = preload("res://art/reel.wav") if reel else preload("res://art/plop.wav")
	sound.volume_db = -5
	sound.pitch_scale = pitch
	sound.play()


func enter_game():
	if panel not in ["title", "saves"] or entry:
		return
	if not game.begun():
		d.story = {"pending": true, "tips": true, "seen": [], "voyage": false}
		ui.last_card = -1
	game.touch()
	var wave: Wave
	if d.zone != 0 or not d.mooring.is_empty() or d.casts >= Progress.DAY_LENGTH:
		wave = Wave.new()
		ui.add_sibling(wave)
	effect(false, 1.15)
	entry = create_tween()
	entry.tween_method(entry_frame.bind(wave), 0.0, 1.0, 1.05)
	if wave:
		entry.tween_callback(wave.queue_free)
	entry.tween_callback(func(): entry = null)


func play_slot(i: int):
	if panel not in ["title", "saves"] or entry:
		return
	game.open_slot(i)
	apply_audio()
	lake.title_view(d)
	enter_game()


func erase_slot(i: int):
	if panel != "saves" or entry:
		return
	game.delete_slot(i)
	apply_audio()
	lake.title_view(d)
	ui.erase_armed = -1
	open("saves")


func entry_frame(t: float, wave: Wave):
	if wave:
		wave.sweep(t)
	elif panel != "intro":
		lake.glide_from_title(smoothstep(0.0, 1.0, t), d.casts)
	if t < .5:
		var out := smoothstep(0.0, .32, t)
		ui.modulate.a = 1.0 - out
		ui.position.y = -32.0 * out
		return
	if panel in ["title", "saves"]:
		if d.story.get("pending", false):
			panel = "intro"
			ui.draw_menu()
		elif wave:
			# The wave covers the entire viewport while the destination is built.
			open("home" if d.mooring.get("docked", false) else "water")
		else:
			# The boat, scenery and reflections are already live at Willow Cove.
			panel = "water"
			ui.draw_menu()
	var reveal := smoothstep(.60, 1.0, t)
	ui.modulate.a = reveal
	ui.position.y = 18.0 * (1.0 - reveal)


func _input(event: InputEvent):
	# Block both GUI and gameplay input until the new controls are in place.
	if entry and not (event is InputEventKey and event.keycode == KEY_F11):
		get_viewport().set_input_as_handled()
	elif ui.lesson and event is InputEventKey and event.keycode != KEY_F11:
		get_viewport().set_input_as_handled()
		if event.pressed and not event.echo:
			ui.lesson.handle_key(event.keycode)


func open(which: String, refresh := false):
	if which == "home" and can_dock():
		dock_home()
		return
	if which == "map" and panel != "map":
		map_from_row = river.rowing
	if which == "title":
		river.waypoint = -1
	if river.rowing and which != "water":
		anchor()
	if which == "dev" and panel != "dev":
		dev_return = "water" if panel in ["caught", "lost", "dev"] else panel
		ui.dev_note = ""
		ui.wipe_armed = false
	if which == "water" and d.casts >= Progress.DAY_LENGTH:
		which = "home"
	var departing: bool = which == "water" and lake.home and d.mooring.get("docked", false)
	if departing:
		d.mooring.erase("docked")
		game.save()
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
	if which == "saves" and panel != "saves":
		ui.erase_armed = -1
	var at_home := which in ["home", "extras"]
	var on_title := panel in ["title", "settings", "saves"]
	if which in ["title", "settings", "saves"]:
		if not on_title:
			lake.title_view(d)
	elif which != "dev" and (on_title or refresh or at_home != lake.home):
		# The title wave already conceals the switch to the saved location.
		lake.refresh(d, at_home, on_title)
	if departing:
		lake.push_off()
	panel = which
	ui.draw_menu()


func debug_ok() -> bool:
	return OS.is_debug_build() and not tests


func back():
	if panel == "title":
		return
	elif panel == "map" and map_from_row:
		open("water")
		toggle_row()
	elif panel == "settings" or panel == "saves":
		open("title")
	elif stage != "idle":
		cancel_cast()
	elif panel == "water":
		open("menu")
	elif panel == "shop" and ui.shop_view.previewing:
		ui.shop_view.leave_preview()
	elif panel == "basket" and basket_from_shop:
		open("shop")
	elif panel == "dev":
		open(dev_return if dev_return != "dev" else "water")
	elif panel == "extras":
		open("home")
	elif panel == "home" and d.casts >= Progress.DAY_LENGTH:
		return
	else:
		open("water")


func toggle_dev():
	if not debug_ok() or panel in ["title", "settings", "saves"]:
		return
	if panel == "dev":
		open(dev_return if dev_return != "dev" else "water")
		return
	if panel == "shop" and ui.shop_view and ui.shop_view.previewing:
		ui.shop_view.leave_preview()
	dev_return = "water" if panel in ["caught", "lost"] else panel
	ui.dev_note = ""
	ui.wipe_armed = false
	open("dev")


func _unhandled_input(event: InputEvent):
	if journal:
		if event is InputEventKey and event.pressed and not event.echo:
			journal.key(event.keycode)
		return
	if panel == "intro":
		if event is InputEventKey and event.is_pressed() and not event.is_echo():
			if event.keycode == KEY_F11:
				toggle_screen()
			elif event.keycode == KEY_ESCAPE:
				ui.opening.finish()
			elif event.keycode in [KEY_SPACE, KEY_ENTER, KEY_RIGHT]:
				ui.opening.next()
			elif event.keycode == KEY_P:
				ui.opening.toggle_pause()
		return
	if ui.lesson:
		return
	if river.rowing and event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		river.orbit = clampf(river.orbit - event.relative.x * .007,-PI,PI)
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		guiding = river.rowing and event.pressed
		if guiding:
			return
	if not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey:
		if event.keycode == KEY_J:
			show_journal()
			return
		if event.keycode == KEY_ESCAPE:
			back()
			return
		if event.keycode == KEY_F11:
			toggle_screen()
			return
		if panel == "map":
			ui.travel.key(event.keycode)
			return
		if event.keycode in [KEY_F1, KEY_QUOTELEFT, KEY_ASCIITILDE]:
			toggle_dev()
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
					if not river.rowing:
						open("shop")
				KEY_R:
					toggle_row()
				KEY_UP, KEY_W, KEY_DOWN, KEY_A, KEY_D, KEY_LEFT, KEY_RIGHT:
					if not river.rowing:
						toggle_row()
				KEY_H:
					open("home")
				KEY_E:
					dock_home()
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
	if Engine.is_embedded_in_editor():
		return
	var win := get_window()
	if win.mode == Window.MODE_WINDOWED:
		win.mode = Window.MODE_FULLSCREEN
	else:
		win.mode = Window.MODE_WINDOWED
		apply_display()


func act():
	if panel == "caught" or panel == "lost":
		open("water")
		return
	if panel != "water":
		return
	match stage:
		"idle":
			if river.rowing:
				anchor()
			hooked = game.new_cast(river.spot if lake.afloat else -1)
			# Keep the bobber visible above the fight meter, including during dives.
			lake.target = Vector3(randf_range(2.4, 3.65), .072, randf_range(-2.3, -1.18))
			stage = "casting"
			timer = 0
			ui.draw_menu()
		"bite":
			if ui.needs_lesson("reel") and d.relaxed:
				ui.mark_seen("reel")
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


func show_journal():
	if journal or entry or ui.lesson or stage != "idle" or panel not in ["water","home"]:
		return
	guiding = false
	if river.rowing:
		river.stop()
	journal = Journal.new()
	ui.hide()
	ui.add_sibling(journal)
	journal.setup(self)


func close_journal():
	journal.queue_free()
	journal = null
	ui.show()
	ui.draw_menu()


func start_outing(zone: int, bottle: bool):
	if d.casts >= Progress.DAY_LENGTH or zone > d.boat:
		return
	close_journal()
	if panel == "home":
		open("water")
	if not river.rowing:
		toggle_row()
	outings.track(zone, bottle)
	ui.update_river()


func can_dock() -> bool:
	return (
		panel == "water" and stage == "idle" and lake.afloat and not entry
		and not ui.lesson and not d.mooring.get("docked", false) and river.can_dock()
	)


func dock_home():
	if not can_dock():
		return
	guiding = false
	river.stop()
	effect(false, .9)
	var wave := Wave.new()
	ui.add_sibling(wave)
	entry = create_tween()
	# Ease in while the wave covers the switch to the island camera.
	var start := river.pos
	var target := River.pier_point(River.BERTH_OFFSET)
	entry.tween_method(func(t: float):
		river.pos = start.lerp(target, smoothstep(0., .5, t))
		wave.sweep(t)
	, 0., .5, .68)
	entry.tween_callback(func():
		river.tie_up(d)
		game.save()
		open("home")
	)
	entry.tween_method(wave.sweep, .5, 1., .42)
	entry.tween_callback(wave.queue_free)
	entry.tween_callback(func(): entry = null)


func toggle_row():
	if stage != "idle" or panel != "water":
		return
	if river.rowing:
		anchor()
	else:
		if not lake.afloat:
			river.launch(d)
			river.record(d)
			lake.refresh(d,false)
		river.rowing = true
		river.phase = .74
	ui.draw_menu()


func anchor():
	guiding = false
	river.rowing = false
	lake.framing = river.fishing_heading()
	river.record(d)
	river.stop()
	game.save()


func visit(i:int):
	if i < 0 or i >= River.HOLES.size() or not d.explored.has(i) or d.casts >= Progress.DAY_LENGTH:
		return
	if River.zone_at(River.location(i)) > d.boat:
		return
	river.waypoint = -1
	river.pos = River.location(i)
	river.heading = PI/2
	river.record(d)
	game.save()
	open("water",true)


func navigate(dt:float):
	var throttle := float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) - float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
	var steer := float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)) - float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))
	if guiding and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var mouse := get_viewport().get_mouse_position()/get_viewport().get_visible_rect().size
		throttle = clampf((.66-mouse.y)*3.,-1.,1.)
		steer = clampf((.5-mouse.x)*3.,-1.,1.)
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		river.orbit = lerpf(river.orbit,0.,1.-exp(-dt*4.))
	river.advance(dt,throttle,steer,d.boat)
	lake.terrain.stream(-river.pos.y)
	d.zone = River.zone_at(river.pos)
	if lake.area != d.zone:
		lake.set_zone(d.zone, d.casts)
		ui.check_voyage()
	if river.waypoint >= 0 and river.waypoint == river.spot:
		river.waypoint = -1
	if river.spot >= 0 and not d.explored.has(river.spot):
		d.explored.append(river.spot)
		ui.discover(river.spot)
		river.record(d)
		game.save()
	elif river.dirty and river.autosave >= 4.:
		river.record(d)
		game.save()
	var notice := outings.approach()
	if not notice.is_empty():
		effect(false, 1.58)
		ui.outing_notice(notice)
	ui.update_river()


func _notification(what:int):
	if what == NOTIFICATION_WM_CLOSE_REQUEST and river.rowing:
		anchor()


func _process(delta: float):
	if journal or ui.lesson or (not DisplayServer.window_is_focused() and not tests):
		return
	delta = minf(.06, delta)
	if stage == "idle":
		if river.rowing and not entry:
			navigate(delta)
		friends.update(delta)
		lake.has_ducklings = river.rowing and outings.kids(d.zone) > 0
		return
	friends.hide()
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
					lake.camera.unproject_position(lake.bob.global_position)
					* 1440.0
					/ get_viewport().get_visible_rect().size.x
				)
				+ Vector2(-30, -122 + sin(timer * 9) * 7)
			)
			if d.relaxed and timer > .85:
				act()
			elif timer > 4.0 + .35 * d.rod and not ui.needs_lesson("reel"):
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
				lake.rig.add_child(leap)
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
				var before := game.milestones()
				first = game.land(hooked)
				lake.set_time(d.casts)
				open("caught")
				ui.show_unlocks(game.newly_unlocked(before))


func sell(idx: int):
	last_sale = game.sell(idx)
	effect(false, 1.7)
	open("basket")


func improve(kind: String):
	var before := game.milestones()
	if game.upgrade(kind):
		effect(false, 1.65)
		open(panel, true)
		ui.show_unlocks(game.newly_unlocked(before))


func sail(zone: int):
	if game.travel(zone):
		river.waypoint = -1
		effect()
		open("water", true)


func harvest():
	if game.harvest() > 0:
		effect(false, 1.53)
		open("home", true)


func buy_home(key: String):
	if game.buy_home(key):
		effect(false, 1.63)
		open("extras", true)


func toggle_decor(key: String):
	game.toggle_decor(key)
	open("extras", true)


func paint(index: int):
	d.palette = index
	game.save()
	open("home", true)


func sleep():
	river.waypoint = -1
	game.sleep()
	effect(false, .85)
	open("home", true)


func toggle(key: String):
	d[key] = not d[key]
	apply_audio()
	game.save()
	open(panel)


func dev_do(what: String, n := 0):
	if not debug_ok():
		return
	var world := false
	match what:
		"coins":
			game.grant_coins(n)
			ui.dev_note = "Emptied your purse" if n < 0 else "Added %d coins" % n
		"bait":
			game.grant_bait(n)
			ui.dev_note = "Added %d berries" % n
		"hour":
			game.skip_casts(1)
			world = true
			ui.dev_note = "It's " + game.time_text()
		"dusk":
			d.casts = Progress.DAY_LENGTH
			game.save()
			world = true
			ui.dev_note = "Dusk. Time to head home."
		"sleep":
			game.sleep()
			world = true
			dev_return = "home"
			ui.dev_note = "Day %d morning at Willow Cove" % d.day
		"gear":
			game.max_gear(["", "rod", "boat", "house"][n] if n >= 0 and n <= 3 else "")
			world = true
			ui.dev_note = "Upgrades maxed" if n == 0 else "Maxed your " + ["", "rod", "boat", "house"][n]
		"shop":
			game.unlock_items()
			world = true
			ui.dev_note = "All lures, outfits and buddies owned"
		"holes":
			game.unlock_holes()
			ui.dev_note = "All 12 fishing holes on the travel map"
		"book":
			game.fill_book(n, 5)
			ui.dev_note = (
				"All 240 species discovered"
				if n < 0
				else "Discovered %s" % Progress.ZONES[n]
			)
		"complete":
			game.max_gear()
			game.unlock_items()
			game.unlock_home()
			game.unlock_holes()
			game.fill_book(-1, 5)
			game.grant_coins(maxi(0, 9999 - d.coins))
			world = true
			ui.dev_note = "Full book, upgrades, holes, extras and 9,999 coins"
		"home":
			game.unlock_home()
			world = true
			ui.dev_note = "All cottage extras owned"
		"catch":
			var fish := game.grant_catch(-1, 5)
			ui.dev_note = "Landed a 5★ %s" % Catalog.get_fish(fish.id).name
		"basket":
			game.empty_basket()
			ui.dev_note = "Basket cleared"
		"gift":
			game.restock_gift()
			ui.dev_note = "Pip has a gift waiting at the shop"
		"garden":
			game.restock_garden()
			world = true
			ui.dev_note = "Garden ready to pick"
		"warp":
			game.warp(n)
			dev_return = "water"
			world = true
			ui.dev_note = "Docked at " + Progress.ZONES[n]
		"relaxed":
			d.relaxed = not d.relaxed
			game.save()
			ui.dev_note = "Auto-reel " + ("on" if d.relaxed else "off")
		"bite":
			dev_bite()
			return
		"land":
			dev_land()
			return
		"wipe":
			stage = "idle"
			lake.bite = false
			lake.cast = 0
			lake.pull = 0
			hooked = {}
			fight = null
			if leap and is_instance_valid(leap):
				leap.queue_free()
				leap = null
			game.wipe()
			dev_return = "water"
			world = true
			ui.dev_note = "Save wiped. Fresh day at Willow Cove."
		_:
			return
	if world:
		lake.refresh(d, what == "sleep" or (lake.home and what not in ["warp", "wipe"]))
	ui.draw_menu()


func dev_bite():
	if d.casts >= Progress.DAY_LENGTH and stage == "idle":
		ui.dev_note = "Too late to fish. Sleep first."
		ui.draw_menu()
		return
	if river.rowing:
		anchor()
	if lake.home:
		lake.refresh(d, false)
	if stage == "idle":
		hooked = game.new_cast(river.spot if lake.afloat else -1)
		lake.target = Vector3(randf_range(2.4, 3.65), .072, randf_range(-2.3, -1.18))
	hook_point = lake.target
	lake.cast = 1.0
	lake.pull = 0.0
	stage = "bite"
	timer = 0
	lake.bite = true
	lake.splash = 1
	effect(false, .76)
	open("water")


func dev_land():
	if stage == "idle" or hooked.is_empty():
		ui.dev_note = "Hook a fish first, or add a catch."
		ui.draw_menu()
		return
	if river.rowing:
		anchor()
	if lake.home:
		lake.refresh(d, false)
	hook_point = lake.target
	if stage != "reel":
		fight = Fight.new(hooked, d.rod, randi(), d.lure)
		lake.cast = 1.0
		stage = "reel"
		timer = 0
	fight.progress = 1
	fight.escaped = false
	open("water")
