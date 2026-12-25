extends "res://ui/paper.gd"

# Small lessons shown when their controls first become useful, or browsed from the menu.
const PAGES := {
	"cast":
	[
		"bobber",
		"Your first cast",
		"Click Cast line or press Space. When the bobber dips and you see the exclamation mark, click or press Space again to hook the fish."
	],
	"reel":
	[
		"bobber",
		"Follow the fish",
		"Hold Space or the left mouse button to move right. Release to drift left. Keep the gold marker inside the moving green band until the catch meter fills."
	],
	"caught":
	[
		"basket",
		"Your first catch",
		"Your fish is in the Basket. Open it with I to sell your catch. A copy stays in your Book forever, so sell as many as you like."
	],
	"basket":
	[
		"coin",
		"Saving for the sea",
		"Sell one fish or the whole basket. Bigger, heavier fish earn more stars and coins. Save %d coins for the Tide Runner at Pip’s shop."
	],
	"book":
	[
		"book",
		"A book of 240 fish",
		"Pick a habitat and turn the pages. Select any fish you’ve caught to see its best size, stars and catch count. Each habitat has 60 species."
	],
	"shop":
	[
		"shop",
		"Pip’s tackle shop",
		"Claim your daily gift. Gear has rods and boats. Lures give fishing bonuses. Check locked outfits and boat buddies for their discovery goals."
	],
	"row":
	[
		"pin",
		"Explore the river",
		"Row with W/S and steer with A/D or the left mouse button. Right-drag to look around. R anchors. Space casts. Press E at your pier to dock and go home."
	],
	"map":
	[
		"map",
		"Find a fishing hole",
		"Pick a question mark and choose Row to marker. Follow the gold dot to discover a fishing hole. You can return here to travel to any hole you’ve found or choose a harbor."
	],
	"home":
	[
		"home",
		"Back at the cottage",
		"Each cast costs an hour. Pick berry bait for larger fish and better discovery odds. At 7 PM, sleep to start a new day and grow more berries."
	],
	"extras":
	[
		"berry",
		"Make it yours",
		"Change the cottage colors for free. Upgrade the cottage and greenhouse to harvest more berries. Add lights to the harbor or choose extras for the garden."
	],
	"settings":
	[
		"settings",
		"Take your time",
		"Press Esc between casts to change sound, screen size or bait use. Auto-hook and reel lets you enjoy the catch with just one cast. Your adventure saves as you play."
	]
}
var hud
var key := ""
var manual := false


func setup(owner_ui, page_key: String, browsing := false):
	hud = owner_ui
	manual = browsing
	mouse_filter = MOUSE_FILTER_STOP
	show_page(page_key)


func show_page(id: String):
	clear()
	key = id
	var lesson: Array = PAGES[id]
	var index := PAGES.keys().find(key)
	var side := not manual and key in ["cast", "reel", "row", "caught"]
	box(self, 0, 0, 1440, 810, Color("16373e18") if side else Color("16373e83"), 0)
	var w := 518 if side else 640
	var h := 320 if side else 348
	var x := 878 if side else (1440 - w) / 2
	if key == "caught" and side:
		x = 35
	var y := 244 if side else (810 - h) / 2
	if key == "reel" and side:
		y = 150
	if key == "caught" and side:
		w = 392
		h = 370
	var p := box(self, x, y, w, h, CREAM, 31, 4, INK, 6)
	var tag := box(p, 25, -17, 210, 42, SEA, 21, 3, INK)
	var tag_text := "Field guide    %d / %d" % [index + 1, PAGES.size()] if manual else "Fishing lessons"
	label(tag, tag_text, 0, 0, 210, 40, 21, INK, true)
	icon(p, lesson[0], 26, 38, 60)
	label(p, lesson[1], 98, 34, w - 110, 65, 30 if w > 400 else 26, INK, true, HORIZONTAL_ALIGNMENT_LEFT)
	var text: String = lesson[2]
	if key == "basket":
		text = text % hud.Progress.COSTS.boat[0]
	if key == "cast" and hud.d.relaxed and not manual:
		text = "Click Cast line or press Space. Auto-hook and reel is on, so your fisher will do the rest. You can switch to manual fishing in the menu."
	var info := label(
		p, text, 31, 98, w - 62, h - 188, 21 if side else 23, TEAL, false, HORIZONTAL_ALIGNMENT_LEFT
	)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if manual:
		button(p, "Previous", 30, h - 78, 164, 51, step.bind(-1), SAND, 21, 22, index == 0)
		button(p, "Close", 216, h - 78, 202, 51, dismiss, CREAM, 21, 22)
		button(p, "Next", 442, h - 78, 168, 51, step.bind(1), GOLD, 21, 22, index == PAGES.size() - 1)
	else:
		button(p, "Skip tips", 26, h - 77, 136, 51, skip, SAND, 20, 22)
		var text_ok := "Start reeling" if key == "reel" else "Got it"
		button(p, text_ok, w - 202, h - 77, 175, 51, dismiss, GOLD, 23, 22)
	p.pivot_offset = p.size * .5
	p.scale = Vector2.ONE * .94
	p.create_tween().tween_property(p, "scale", Vector2.ONE, .21).set_trans(Tween.TRANS_BACK).set_ease(
		Tween.EASE_OUT
	)


func step(n: int):
	var i := PAGES.keys().find(key) + n
	if i >= 0 and i < PAGES.size():
		show_page(PAGES.keys()[i])


func handle_key(code: Key):
	if manual and code in [KEY_LEFT, KEY_RIGHT]:
		step(1 if code == KEY_RIGHT else -1)
	elif code in [KEY_ESCAPE, KEY_ENTER, KEY_SPACE]:
		dismiss()


func skip():
	hud.d.story.tips = false
	dismiss()


func dismiss():
	if not manual:
		hud.mark_seen(key)
	hud.lesson = null
	get_parent().remove_child(self)
	queue_free()
