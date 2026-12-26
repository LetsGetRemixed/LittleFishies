extends "res://ui/paper.gd"

const Progress = preload("res://progress.gd")
const River = preload("res://world/river.gd")
const Stock = preload("res://stock.gd")
const RULES := [
	"Time your pulls. Press Space or Reel when the bobber is inside the green band. The band gets smaller each round.",
	"Counter each surge. If the marlin pulls left, pull right. If it pulls right, pull left. Use the arrows or the buttons.",
	"Remember the pattern of left and right tugs. When the pattern disappears, repeat it with the arrows or buttons.",
	"Three trials. Reel in the green band, counter each surge, then repeat the final pattern in reverse order."
]
var main
var z: int
var active := false
var ended := false
var round_index := 0
var mode := 0
var lives := 3
var elapsed := 0.
var limit := 0.
var target := .5
var radius := .14
var pattern: Array[int] = []
var cursor := 0
var watching := false
var pause := 0.
var meter: Control
var cue: Label
var help: Label
var life_bars: Array[Panel] = []
var left: Button
var right: Button
var reel: Button


func setup(controller):
	main = controller
	z = main.d.zone
	main.lake.stage_guardian(self)
	render()


func reward() -> String:
	if z == 3:
		return "Nova Lens   •   +20% value on future catches"
	return Progress.PARTS[z] + "   •   Required for " + Stock.BOATS[z + 1]


func render():
	clear()
	life_bars.clear()
	var won: bool = main.d.boss_parts.has(z)
	var ready: bool = main.game.boss_ready(z)
	var dark := Color("173d49df")
	label(self, Progress.BOSSES[z], 334, 16, 772, 60, 44, PAPER, true, HORIZONTAL_ALIGNMENT_CENTER, 7)
	var subtitle: String = "Round %d of 3" % (round_index + 1) if active else River.COVES[z]
	label(self, subtitle, 410, 75, 620, 38, 23, GOLD, true, HORIZONTAL_ALIGNMENT_CENTER, 5)
	var exit_button := button(
		self, "Leave" if not active else "Forfeit", 1238, 35, 157, 53, leave, CREAM, 22, 24
	)
	exit_button.tooltip_text = "Esc ends the attempt" if active else "Return to rowing"
	if not active:
		var title: String = reward()
		var text: String = RULES[z]
		var footer := "Three mistakes or leaving ends the fight. One attempt per day."
		if won:
			title = "Guardian caught!   •   " + Progress.PARTS[z]
			text = (
				"Future catches are worth 20% more."
				if z == 3
				else "Take your part to Pip’s shop to build the " + Stock.BOATS[z + 1] + "."
			)
			footer = "Caught on day %d" % main.d.boss_parts[z]
		elif not ready:
			title = "The fish slipped away"
			text = "Sleep at your cottage to try again tomorrow."
			footer = "Today's attempt is over."
		var banner := box(self, 131, 608, 1178, 174, CREAM, 31, 4, INK, 4)
		icon(banner, "star", 25, 17, 38)
		label(banner, title, 75, 11, 810, 46, 28, INK, true, HORIZONTAL_ALIGNMENT_LEFT)
		var note := label(banner, text, 32, 57, 807, 65, 20, TEAL, false, HORIZONTAL_ALIGNMENT_LEFT)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label(banner, footer, 32, 125, 820, 34, 17, MUTED, false, HORIZONTAL_ALIGNMENT_LEFT)
		button(
			banner,
			"Cast   •   Space" if ready else "Back to river",
			862,
			51,
			287,
			74,
			begin if ready else leave,
			GOLD,
			27,
			29
		)
		return
	var strength := box(self, 33, 30, 262, 86, dark, 24)
	label(strength, "Line strength", 0, 5, 262, 40, 22, PAPER, true)
	for i in 3:
		life_bars.append(box(strength, 21 + i * 75, 49, 68, 19, SEA if i < lives else MUTED, 9, 2, INK))
	var strip := box(self, 447, 617, 546, 166, dark, 28, 2, INK, 3)
	cue = label(strip, "", 0, 5, 546, 36, 26, PAPER, true)
	meter = place(strip, Control.new(), 33, 42, 480, 110)
	meter.draw.connect(draw_meter)
	help = label(self, "", 445, 570, 550, 43, 23, PAPER, true, HORIZONTAL_ALIGNMENT_CENTER, 5)
	left = button(self, "Left   A", 175, 668, 235, 76, play.bind(0), SEA, 28, 34)
	right = button(self, "Right   D", 1030, 668, 235, 76, play.bind(1), GOLD, 28, 34)
	reel = button(self, "Reel   •   Space", 1040, 668, 288, 76, play.bind(2), GOLD, 28, 34)


func begin():
	if active or not main.river.at_pool(z) or not main.game.begin_boss(z):
		return
	active = true
	main.lake.duel.leap()
	next_round()


func next_round():
	mode = round_index if z == 3 else z
	cursor = 0
	pattern.clear()
	watching = mode == 2
	elapsed = 0
	pause = 0
	radius = .155 - .029 * round_index
	target = randf_range(.23, .77)
	if mode == 1:
		for i in 2 + round_index:
			pattern.append(randi() % 2)
	elif mode == 2:
		for i in 2 + round_index:
			pattern.append(randi() % 2)
	limit = [5., 1.95 - .26 * round_index, 1.8 + pattern.size() * .63][mode]
	if main.d.relaxed:
		limit *= 1.45
	render()
	cue.text = ["Time your pull", "Counter the surge", "Remember the tugs"][mode]
	help.text = ["Reel inside the green band", "Pull the opposite way", "Watch closely"][mode]
	reel.visible = mode == 0
	left.visible = mode != 0
	right.visible = mode != 0


func marker() -> float:
	return .5 - .48 * cos(elapsed * (2.75 + round_index * .66) * (.76 if main.d.relaxed else 1.))


func draw_meter():
	var remaining := 1. - clampf(elapsed / limit, 0., 1.)
	if mode == 0:
		meter.draw_style_box(style(Color("346779"), 21), Rect2(0, 25, 480, 45))
		meter.draw_style_box(
			style(SEA, 16, 3, TEAL), Rect2((target - radius) * 480, 22, radius * 960, 51)
		)
		meter.draw_texture_rect(
			preload("res://art/bobber.svg"), Rect2(marker() * 480 - 29, 16, 58, 58), false
		)
	else:
		var slots := pattern.size()
		for i in slots:
			var x: float = (i - (slots - 1) * .5) * 105. + 240.
			var visible_cue: bool = watching or (mode == 1 and i == cursor) or i < cursor
			meter.draw_circle(Vector2(x, 43), 38, INK)
			meter.draw_circle(Vector2(x, 43), 35, SEA if i < cursor else GOLD if visible_cue else SAND)
			if visible_cue:
				var value := pattern[i]
				if i < cursor and mode == 2 and z == 3:
					value = pattern[slots - 1 - i]
				var sign_x := 1 if value == 1 else -1
				meter.draw_set_transform(Vector2(x, 43), 0, Vector2(sign_x, 1))
				meter.draw_colored_polygon(
					PackedVector2Array(
						[
							Vector2(-20, -6),
							Vector2(2, -6),
							Vector2(2, -19),
							Vector2(23, 0),
							Vector2(2, 19),
							Vector2(2, 6),
							Vector2(-20, 6)
						]
					),
					INK
				)
				meter.draw_set_transform(Vector2.ZERO)
			else:
				meter.draw_circle(Vector2(x, 43), 6, MUTED)
	meter.draw_style_box(style(SAND, 6), Rect2(0, 98, 480, 11))
	meter.draw_style_box(style(CORAL if remaining < .3 else TEAL, 6), Rect2(0, 98, 480 * remaining, 11))


func play(action: int):
	if not active or watching or pause > 0 or (action == 2) != (mode == 0):
		return
	if mode == 0:
		resolve(absf(marker() - target) <= radius)
		return
	var want := pattern[cursor]
	if mode == 1:
		want = 1 - want
	elif z == 3:
		want = pattern[pattern.size() - 1 - cursor]
	if action != want:
		resolve(false)
		return
	main.lake.duel.response(true, -1. if action == 0 else 1.)
	cursor += 1
	if cursor == pattern.size():
		resolve(true)
	elif mode == 1:
		elapsed = 0.
	main.effect(false, 1.3 + cursor * .1)


func resolve(success: bool):
	if not success or mode == 0:
		main.lake.duel.response(success)
	main.effect(success, 1.2 if success else .72)
	if success:
		round_index += 1
	else:
		lives -= 1
	if lives <= 0 or round_index == 3:
		if lives > 0:
			main.game.claim_part(z)
		active = false
		ended = true
		render()
		return
	pause = .82
	cue.text = "Reeled closer!" if success else "Line strained!"
	help.text = "Next round" if success else "%d strength left   •   Try again" % lives
	if not success:
		life_bars[lives].add_theme_stylebox_override("panel", style(CORAL, 9, 2, INK))


func _process(delta: float):
	if not is_visible_in_tree() or (not main.tests and not DisplayServer.window_is_focused()):
		return
	if not active:
		return
	if pause > 0:
		pause -= delta
		if pause <= 0:
			next_round()
		return
	elapsed += delta
	if watching and elapsed >= limit * .61:
		watching = false
		elapsed = 0.
		cue.text = "Reverse the tugs" if z == 3 else "Repeat the tugs"
		help.text = "Last to first" if z == 3 else "Left to right"
	if elapsed >= limit:
		resolve(false)
	elif active:
		meter.queue_redraw()


func key(code: Key):
	match code:
		KEY_SPACE, KEY_ENTER:
			if active:
				play(2)
			elif ended or not main.game.boss_ready(z):
				leave()
			else:
				begin()
		KEY_A, KEY_LEFT:
			play(0)
		KEY_D, KEY_RIGHT:
			play(1)


func leave():
	if active:
		active = false
		ended = true
		render()
		return
	main.lake.release_guardian()
	main.open("water")
	main.toggle_row()
