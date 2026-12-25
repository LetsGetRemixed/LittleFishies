extends "res://ui/paper.gd"

const River = preload("res://world/river.gd")
const RiverMap = preload("res://ui/river_map.gd")
const Travel = preload("res://ui/travel.gd")
const Keepsake = preload("res://ui/keepsake.gd")
var outing_coins: Label
var travel: Travel
var compass:RiverMap
var river_title:Label
var directions:Label
var tally:Label
var harbor_action:Button
var dock_action: Button
const Progress = preload("res://progress.gd")
const Fight = preload("res://fish/fight.gd")
const ZONES = Progress.ZONES
const Shop = preload("res://ui/shop.gd")
const TitleLogo = preload("res://ui/title_logo.gd")
const Opening = preload("res://ui/opening.gd")
const Guide = preload("res://ui/guide.gd")
var opening: Opening
var lesson: Guide
const Stock = preload("res://stock.gd")
const BOATS = Stock.BOATS

const HOUSES = ["Little Cottage", "Garden Cottage", "Porch Cottage", "Lookout Cottage"]
const BRANCHES = [
	["house", "Cottage", ["Berry beds & fence", "Porch & lights", "Rooftop lookout", "Cottage complete"], "+2 berries per harvest"],
	["nursery", "Greenhouse", ["Cold frames", "Glass greenhouse", "Conservatory", "Greenhouse complete"], "+1 berry per harvest"],
	["dock", "Harbor", ["Lantern pier", "Boathouse", "Harbor beacon", "Harbor complete"], "Lights on the water"]
]
var main
var game: Progress
var d: Dictionary
var page := 0
var selected := -1
var book_zone := 0
var shop_view: Shop
var last_tab := 0
var last_card := -1
var dev_note := ""
var wipe_armed := false
var erase_armed := -1
var bite_marker: Control
var pointer: Panel
var fill: Panel
var prompt: Label
var band: Panel
var fish_mark: Control
var arrow: Label
var percent: Label
var fill_style: StyleBoxFlat
var band_style: StyleBoxFlat
const TRACK := 638.0


func go(where: String) -> Callable:
	return main.open.bind(where)


func measures(f: Dictionary) -> String:
	var weight: float = f.weight
	var weight_label := "%.1f g" % (weight * 1000) if weight < 1.0 else "%.2f kg" % weight
	return "%.1f cm   •   " % f.length + weight_label


func draw_menu():
	var focused := get_viewport().gui_get_focus_owner()
	var previous := focused.name if focused else &""
	lesson = null
	travel = null
	opening = null
	clear()
	match main.panel:
		"intro":
			opening = Opening.new()
			add_child(opening)
			opening.start(main)
		"title":
			title_screen()
		"saves":
			saves()
		"settings":
			menu(true, previous)
		"water":
			fishing()
		"book":
			book()
		"basket":
			basket()
		"map":
			chart()
		"shop":
			shop()
		"home":
			home()
		"extras":
			extras()
		"menu":
			menu()
		"dev":
			dev()
		"caught":
			caught()
		"lost":
			var p = window("It slipped away!", "bobber", 610, 256, main.back)
			label(p, main.escape_hint, 30, 92, 550, 48, 22)
			button(p, "Got it", 185, 161, 240, 56, main.back, GOLD)
	if main.panel == "water" and main.stage == "idle":
		check_voyage()
	var topic: String = main.panel
	if main.panel == "water":
		topic = "row" if main.river.rowing else ("cast" if main.stage=="idle" else main.stage)
	if topic != "settings" and needs_lesson(topic):
		teach(topic)
	if game.save_failed:
		label(
			self,
			"Unable to save progress",
			460,
			95,
			520,
			44,
			24,
			CORAL,
			true,
			HORIZONTAL_ALIGNMENT_CENTER,
			6
		)


func needs_lesson(id:String) -> bool:
	return Guide.PAGES.has(id) and d.story.get("tips",false) and not d.story.seen.has(id)


func mark_seen(id:String):
	if not d.story.seen.has(id):
		d.story.seen.append(id)
	game.save()


func teach(id:String, manual:=false):
	lesson = Guide.new()
	add_child(lesson)
	lesson.setup(self,id,manual)


func check_voyage():
	if d.zone == 0 or d.story.get("voyage",true):
		return
	d.story.voyage = true
	game.save()
	var p := box(self,437,135,566,106,CREAM,27,3,INK,4)
	icon(p,"map",18,17,72)
	label(p,"My first voyage",95,8,450,44,32,INK,true)
	label(p,"The open sea! Now for that big fish.",90,54,455,38,21,TEAL)
	var tween := p.create_tween()
	tween.tween_interval(4.)
	tween.tween_property(p,"modulate:a",0.,.45)
	tween.tween_callback(p.queue_free)


func boat_goal():
	if d.story.get("voyage",true) or d.zone != 0:
		return
	var cost:int = Progress.COSTS.boat[0]
	var ready:bool = d.coins >= cost
	var headline := "Build the Tide Runner" if d.boat==0 else "Set sail for the open sea"
	var note := "%d / %d coins" % [d.coins,cost]
	if ready: note = "Ready at Pip’s shop"
	if d.boat>0: note = "Travel to Sunset Shoals"
	var b := button(self,"",1034,112,293,82,open_goal,CREAM,18,23)
	icon(b,"map" if d.boat>0 else "coin",12,16,49)
	label(b,headline,60,8,221,32,21,INK,true)
	label(b,note,60,38,221,27,16,TEAL)
	box(b,78,66,182,7,SAND,4)
	box(b,78,66,182*(1. if d.boat>0 else clampf(float(d.coins)/cost,0.,1.)),7,SEA,4)


func open_goal():
	if d.boat>0:
		main.open("map")
	else:
		last_tab = Stock.GEAR
		last_card = 3
		main.open("shop")


func show_unlocks(items: Array[Dictionary]):
	for i in range(items.size()):
		var item := items[i]
		var card := box(self, 1042, 128 + i * 112, 352, 98, CREAM, 25, 3, INK, 4)
		box(card, 12, 12, 94, 74, SEA, 18)
		icon(card, "shop/" + item.key, 13, 17, 92).size.y = 64
		label(card, "Unlocked at Pip's!", 116, 9, 226, 34, 20, TEAL, true)
		label(card, item.name, 111, 40, 229, 43, 28, INK, true)
		card.pivot_offset = card.size * .5
		card.scale = Vector2.ONE * .8
		(
			card
			. create_tween()
			. tween_property(card, "scale", Vector2.ONE, .28)
			. set_trans(Tween.TRANS_BACK)
			. set_ease(Tween.EASE_OUT)
		)


func day():
	box(self, 32, 28, 203, 76, CREAM, 38, 3, INK, 3)
	icon(self, "sun", 44, 36, 58)
	label(self, "Day %d" % d.day, 111, 35, 118, 34, 29, INK, true, HORIZONTAL_ALIGNMENT_LEFT)
	label(self, game.time_text(), 111, 67, 118, 27, 19, MUTED, false, HORIZONTAL_ALIGNMENT_LEFT)


func nav(symbol: String, title: String, x: int, key: String):
	var b = button(self, "", x, 678, 80, 78, go(symbol), CREAM, 20, 28)
	icon(b, symbol, 10, 8, 60)
	label(b, title, -20, 79, 120, 32, 24, CREAM, true, HORIZONTAL_ALIGNMENT_CENTER, 6)
	b.tooltip_text = title + "  [" + key + "]"
	if symbol == "shop" and d.gift_day < d.day:
		box(b, 53, -12, 40, 40, GOLD, 20, 2, INK)
		icon(b, "shop/gift", 51, -8, 44).size.y = 31
		b.tooltip_text = "Shop  [S]   •   Pip has a gift for you!"
	if symbol == "basket" and not d.basket.is_empty():
		var num := str(d.basket.size())
		var w := maxf(32, 13 + num.length() * 12)
		box(b, 78 - w * .5, -8, w, 32, CORAL, 16, 2, INK)
		label(b, num, 78 - w * .5, -9, w, 32, 19, INK, true)


func journal_button(x: int, y: int):
	var b := button(self, "", x, y, 187, 56, main.show_journal, CREAM, 21, 25)
	var pic := Keepsake.new()
	pic.kind = 12
	place(b, pic, 6, 1, 53, 53)
	label(b, "Journal", 60, 1, 84, 53, 23, INK, true)
	box(b, 146, 12, 30, 31, SAND, 9, 2, INK)
	label(b, "J", 146, 12, 30, 31, 17, INK, true)
	b.tooltip_text = "Rescue ducklings and hunt for treasure"
	for z in 4:
		if main.outings.record(z).bottle:
			box(b, 165, -4, 23, 23, CORAL, 12, 2, INK)
			break


func outing_notice(text: String):
	var card := box(self, 495, 133, 450, 55, CREAM, 26, 3, INK, 4)
	label(card, text, 4, 0, 442, 55, 23, TEAL, true)
	outing_coins.text = str(d.coins)
	var fx := card.create_tween()
	fx.tween_interval(2.4)
	fx.tween_property(card, "modulate:a", 0., .4)
	fx.tween_callback(card.queue_free)


func rowing():
	var frame = box(self,32,28,212,248,CREAM,20,3,INK,4)
	var clip = box(frame,11,11,190,190,TEAL,2)
	clip.clip_contents = true
	compass = RiverMap.new()
	compass.river = main.river
	compass.outings = main.outings
	compass.d = d
	place(clip,compass,2,2,186,186)
	box(frame,17,17,27,27,CREAM,14,2,INK)
	label(frame,"N",17,16,27,27,18,INK,true)
	tally = label(frame,"",5,202,202,39,20,TEAL,true)
	river_title = label(self,"",420,20,600,60,43,PAPER,true,HORIZONTAL_ALIGNMENT_CENTER,8)
	directions = label(self,"",320,78,800,39,23,CREAM,true,HORIZONTAL_ALIGNMENT_CENTER,6)
	coin(self,d.coins,1193,32)
	outing_coins = get_child(-1)
	journal_button(45, 291)
	var settings = button(self,"",1350,32,58,57,go("menu"),CREAM,20,27)
	icon(settings,"menu",12,11,34)
	dev_chip(1350, 98)
	nav("map","Travel",36,"M")
	var hints = box(self,139,687,381,73,Color("21454dce"),20)
	label(hints,"W / S   Row      A / D   Steer",0,3,381,34,21,PAPER,true)
	label(hints,"Hold left to steer   •   Right-drag to look",0,35,381,29,16,CREAM)
	button(self,"Anchor   R",950,695,180,62,main.toggle_row,CREAM,24,29)
	var cast = button(self,"",1146,687,257,78,main.act,GOLD,24,38)
	icon(cast,"bobber",11,10,55)
	label(cast,"Fish here",60,0,121,77,28,INK,true)
	box(cast,183,22,61,33,Color("ffeba6"),10,2,INK)
	label(cast,"SPACE",183,22,61,33,14)
	harbor_action = button(self, "Sail to Sunset Shoals" if d.boat > 0 else "Visit Pip’s shop",
		568,690,304,66,leave_harbor,GOLD,24,28)
	dock_action = button(self, "", 553, 686, 334, 74, main.dock_home, SEA, 24, 32)
	icon(dock_action, "home", 14, 11, 52)
	label(dock_action, "Dock & go home", 67, 0, 206, 74, 26, INK, true)
	box(dock_action, 276, 18, 39, 38, CREAM, 11, 2, INK)
	label(dock_action, "E", 276, 18, 39, 38, 21, INK, true)
	update_river()

func leave_harbor():
	if d.boat > 0:
		main.anchor()
		main.sail(1)
	else:
		open_goal()

func update_river():
	var r:River = main.river
	compass.queue_redraw()
	tally.text = "%d / 12 fishing holes" % d.explored.size()
	river_title.text = River.HOLES[r.spot][0] if r.spot >= 0 else ZONES[d.zone]
	dock_action.visible = main.can_dock()
	harbor_action.visible = not dock_action.visible and r.pos.y > 3.5 and sin(r.heading)<-.3
	if dock_action.visible:
		river_title.text = "Cottage pier"
		directions.text = "Welcome home!" if sin(r.heading) < 0 else "Willow Cove"
	elif r.waypoint >= 0 or r.objective != Vector2.INF:
		var delta := r.bearing_point() - r.pos
		var angle := angle_difference(-r.heading, delta.angle())
		var turn := "Straight ahead" if absf(angle) < .19 else ("Steer left" if angle < 0 else "Steer right")
		var meters := roundi(River.Route.distance(r.course))
		var goal: String = River.HOLES[r.waypoint][0] if r.waypoint >= 0 else r.objective_name
		directions.text = "%s   •   %d m   •   %s" % [goal, meters, turn]
	elif harbor_action.visible:
		directions.text = "The open sea   •   Sunset Shoals" if d.boat>0 else "Build the Tide Runner to sail out to sea"
	elif r.blocked and d.boat < 3:
		directions.text = "Upgrade to %s at Pip’s to pass the buoys" % BOATS[d.boat+1]
	elif r.spot >= 0:
		directions.text = ZONES[d.zone] + "   •   Fish here for +20% value"
	else:
		var along := -r.pos.y
		var next := r.nearest
		if River.HOLES[next][1] < along and next+1 < River.HOLES.size() and River.HOLES[next+1][1] < (d.boat+1)*River.LENGTH:
			next += 1
		directions.text = "%s   •   %d m %s" % [River.HOLES[next][0],roundi(r.pos.distance_to(River.location(next))),"upriver" if River.HOLES[next][1]>along else "downriver"]

func discover(i:int):
	var card := box(self,1088,123,318,83,CREAM,23,3,INK,4)
	icon(card,"pin",12,14,54)
	label(card,"Added to Travel",70,9,230,26,17,TEAL)
	label(card,River.HOLES[i][0],60,35,250,37,24,INK,true)
	var tween := card.create_tween()
	card.position.x = 1450
	tween.tween_property(card,"position:x",1088.,.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(2.)
	tween.tween_property(card,"modulate:a",0.,.4)
	tween.tween_callback(card.queue_free)

func fishing():
	if main.river.rowing:
		rowing()
		return
	day()
	coin(self, d.coins, 1193, 32)
	var settings = button(self, "", 1350, 32, 58, 57, go("menu"), CREAM, 20, 27)
	icon(settings, "menu", 12, 11, 34)
	settings.visible = main.stage == "idle"
	if main.stage == "idle":
		dev_chip(1350, 98)
	var title:String = ZONES[d.zone]
	if main.lake.afloat and main.river.spot >= 0:
		title = River.HOLES[main.river.spot][0]
		label(self,ZONES[d.zone]+"   •   +20% catch value",420,78,600,39,22,CREAM,true,HORIZONTAL_ALIGNMENT_CENTER,6)
	label(self, title, 480, 23, 480, 59, 43, PAPER, true, HORIZONTAL_ALIGNMENT_CENTER, 8)
	var spacing := Title.get_string_size(title, HORIZONTAL_ALIGNMENT_CENTER, -1, 43).x * .5 + 7
	var left = icon(self, "leaf", 670 - spacing, 26, 50)
	left.flip_h = true
	icon(self, "leaf", 720 + spacing, 26, 50)
	if d.bait:
		var bait = button(
			self,
			"",
			40,
			115,
			118,
			46,
			main.toggle.bind("auto_bait"),
			SEA if d.auto_bait else CREAM,
			20,
			22,
			main.stage != "idle"
		)
		icon(bait, "berry", 8, 6, 34)
		label(bait, str(d.bait) + ("  On" if d.auto_bait else "  Off"), 40, 0, 69, 44, 17, INK, true)
		bait.tooltip_text = "Use one berry per cast for bigger fish and better discovery odds."
	match main.stage:
		"idle":
			boat_goal()
			if d.lure != "plain":
				var lure := Stock.item(Stock.LURES, Stock.index_of(Stock.LURES, d.lure))
				var equipped = button(
					self, "", 170 if d.bait else 40, 115, 192, 46, lure_shop, CREAM, 20, 22
				)
				icon(equipped, "shop/" + d.lure, 2, 3, 57).size.y = 40
				label(equipped, lure.name, 54, 0, 128, 44, 19, TEAL, true)
				equipped.tooltip_text = lure.description
			nav("book", "Book", 36, "B")
			nav("basket", "Basket", 138, "I")
			journal_button(245, 689)
			nav("map", "Travel", 1119, "M")
			nav("shop", "Shop", 1221, "S")
			nav("home", "Home", 1323, "H")
			action("Cast line")
			var row = button(self,"Row   R",911,701,164,65,main.toggle_row,SEA,27,32)
			row.tooltip_text = "Explore the river with WASD, arrow keys or the mouse"
		"casting", "wait", "landing":
			var words = {"casting": "Casting…", "wait": "Watching the bobber…", "landing": "Got one!"}
			label(
				self,
				words[main.stage],
				430,
				685,
				580,
				74,
				35,
				CREAM,
				true,
				HORIZONTAL_ALIGNMENT_CENTER,
				8
			)
		"bite":
			if needs_lesson("reel") and not d.relaxed:
				label(self,"Click or press Space to hook your fish!",350,599,740,50,29,CREAM,true,HORIZONTAL_ALIGNMENT_CENTER,6)
			bite_marker = box(self, 0, 0, 60, 67, GOLD, 30, 3, INK, 4)
			label(bite_marker, "!", 0, -2, 60, 68, 50, INK, true)
			action("Hook it!")
		"reel":
			reel_panel(main.fight)
	if main.stage != "idle" and main.stage != "landing":
		button(self, "Cancel", 1258, 714, 147, 54, main.cancel_cast, CREAM, 21, 25)


func reel_panel(f: Fight):
	var card = box(self, 370, 609, 700, 176, CREAM, 30, 3, INK, 4)
	box(card, 27, 14, 123, 35, SEA, 18)
	label(card, Fight.STYLES[f.style], 27, 13, 123, 35, 22, TEAL, true)
	prompt = label(card, "", 160, 10, 510, 42, 24, INK, true)
	var track = box(card, 27, 64, TRACK + 8, 48, Color("285561"), 21, 3, INK)
	for i in range(1, 20):
		var h := 17 if i % 5 == 0 else 8
		box(track, 3 + TRACK * i / 20.0, 24 - h * .5, 2, h, Color("b6e6d880"), 1)
	band = box(track, 0, 4, TRACK * f.width, 40, SEA, 16, 2, Color("eaffb6"))
	band_style = band.get_theme_stylebox("panel")
	fish_mark = portrait(band, main.hooked.id, band.size.x * .5 - 26, 3, 52, 34, true)
	fish_mark.pivot_offset = fish_mark.size * .5
	fish_mark.modulate = Color("507a83")
	arrow = label(band, "", 0, -2, 26, 40, 28, TEAL, true)
	pointer = box(track, 0, -7, 14, 62, PAPER, 7, 3, INK)
	box(pointer, -3, -3, 20, 16, GOLD, 7, 3, INK)
	label(card, "Catch", 26, 122, 63, 36, 21, INK, true)
	box(card, 98, 131, 501, 19, Color("d7c8ac"), 9)
	fill = box(card, 98, 131, 1, 19, TEAL, 9)
	fill_style = fill.get_theme_stylebox("panel")
	percent = label(card, "", 604, 122, 69, 36, 22, INK, true)
	meter(f)


func meter(f: Fight):
	band.position.x = 4 + TRACK * (f.center - f.width * .5)
	pointer.position.x = 4 + TRACK * f.marker - 7
	band_style.bg_color = Color("9cec77") if f.tracked else Color("64cd86")
	if f.direction != 0:
		fish_mark.scale.x = -f.direction
	arrow.visible = f.direction != 0
	arrow.text = ">" if f.direction > 0 else "<"
	arrow.position.x = band.size.x - 28 if f.direction > 0 else 2
	fill.size.x = maxf(1, 501 * f.progress)
	fill_style.bg_color = Color("d95a3f") if f.outside > .1 else TEAL
	percent.text = "%d%%" % floori(f.progress * 100.0)
	if d.relaxed:
		prompt.text = "Reeling in…"
	elif f.edge_time > .5:
		prompt.text = "Release! The line is too tight" if f.marker > .5 else "Pull! The line is slack"
	elif f.outside > .16:
		prompt.text = "Hold to move right" if f.marker < f.center else "Release to move left"
	else:
		prompt.text = "Hold to move right   •   Release to move left"
	prompt.add_theme_color_override("font_color", Color("b23726") if f.edge_time > .5 else INK)


func action(title: String):
	var b = button(self, "", 556, 692, 328, 82, main.act, GOLD, 25, 40)
	icon(b, "bobber", 15, 11, 60)
	label(b, title, 74, 0, 140, 80, 34, INK, true)
	box(b, 227, 22, 80, 38, Color("ffeba6"), 11, 2, Color("9c692e"))
	label(b, "SPACE", 227, 21, 80, 38, 17, INK)


func caught():
	var f: Dictionary = main.hooked
	var species := Catalog.get_fish(f.id)
	box(self, 0, 0, 1440, 810, Color("14374272"), 0)
	var p = box(self, 450, 90, 540, 630, CREAM, 40, 4, INK, 7)
	box(p, 14, 14, 512, 602, Color.TRANSPARENT, 29, 2, Color("e0bd82"))
	box(p, 112, -18, 316, 60, GOLD if main.first else SEA, 28, 3, INK, 3)
	var header := "New discovery!" if main.first else "Nice catch!"
	if main.first and game.found(d.zone) == 60:
		header = "Habitat complete!"
	if main.first and d.book.size() == 240:
		header = "All 240 found!"
	label(p, header, 112, -19, 316, 60, 33, INK, true)
	label(p, species.name, 20, 62, 500, 60, 43, INK, true)
	box(p, 48, 132, 444, 220, Color("d9f0db"), 100)
	var art = portrait(p, f.id, 73, 125, 394, 234)
	art.pivot_offset = art.size * .5
	art.scale = Vector2.ONE * .55
	(
		art
		. create_tween()
		. tween_property(art, "scale", Vector2.ONE, .4)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)
	stars(p, f.stars, 270, 335, 48)
	label(p, measures(f), 30, 391, 480, 48, 30, TEAL, true)
	if main.fight and not d.relaxed:
		label(p, "%d%% on target" % main.fight.accuracy(), 67, 447, 217, 40, 23, TEAL, true)
		amount(p, f.price, 325, 447)
	else:
		label(p, "Basket value", 146, 447, 155, 40, 22, MUTED)
		amount(p, f.price, 311, 447)
	button(p, "Continue", 109, 512, 322, 62, main.back, GOLD, 29, 28)
	label(p, "Saved in your book and basket", 20, 580, 500, 28, 17, MUTED)


func tabs(p: Control):
	for z in range(4):
		var a = button(
			p,
			ZONES[z],
			38 + z * 234,
			99,
			222,
			51,
			change_zone.bind(z),
			SEA if book_zone == z else SAND,
			22,
			18
		)
		a.tooltip_text = "%d / 60 collected" % game.found(z)


func change_zone(z: int):
	book_zone = z
	page = 0
	selected = -1
	draw_menu()


func turn(n: int):
	page += n
	selected = -1
	draw_menu()


func choose(id: int):
	selected = id
	draw_menu()


func paging(p: Control, x: int, y: int, pages: int):
	button(p, "<", x, y, 50, 44, turn.bind(-1), SAND, 25, 18, page == 0)
	label(p, "%d  /  %d" % [page + 1, pages], x + 52, y, 102, 44, 22, MUTED)
	button(p, ">", x + 157, y, 50, 44, turn.bind(1), SAND, 25, 18, page + 1 >= pages)


func book():
	var p = window(
		"Book complete!" if d.book.size() == 240 else "Fish book", "book", 1000, 696, main.back
	)
	label(
		p,
		"%d / 240 discovered" % d.book.size(),
		535,
		33,
		355,
		42,
		23,
		TEAL,
		false,
		HORIZONTAL_ALIGNMENT_RIGHT
	)
	tabs(p)
	var start := book_zone * 60 + page * 12
	if selected == -1:
		selected = start
		for i in range(start, start + 12):
			if d.book.has(str(i)):
				selected = i
				break
	for i in range(12):
		var id := start + i
		var known: bool = d.book.has(str(id))
		var b = button(
			p,
			"",
			38 + (i % 4) * 135,
			176 + floori(i / 4.) * 137,
			124,
			125,
			choose.bind(id),
			GOLD if selected == id else (PAPER if known else SAND),
			18,
			21
		)
		portrait(b, id, 6, 15, 112, 74, not known)
		label(b, "#%03d" % (id + 1), 5, 88, 114, 29, 18, TEAL if known else MUTED)
	paging(p, 199, 604, 5)
	box(p, 591, 175, 370, 479, PAPER, 24, 2, Color("e7d6ac"))
	var known: bool = d.book.has(str(selected))
	var info := Catalog.get_fish(selected)
	label(
		p,
		"#%03d    •    %d / 60 found" % [selected + 1, game.found(book_zone)],
		600,
		186,
		352,
		38,
		19,
		TEAL
	)
	portrait(p, selected, 625, 228, 302, 169, not known)
	label(p, info.name if known else "Undiscovered", 595, 396, 362, 44, 32, INK, true)
	if known:
		var record: Dictionary = d.book[str(selected)]
		var best: Dictionary = record.best
		stars(p, best.stars, 776, 445, 29)
		label(p, "Best   " + measures(best), 593, 482, 366, 33, 20, TEAL)
		var style_name: String = Fight.STYLES[Fight.behavior(info.shape)]
		label(
			p,
			"Day %d   •   Caught %d   •   %s" % [record.day, record.count, style_name],
			593,
			516,
			366,
			32,
			18,
			MUTED
		)
		var lore = label(p, info.hint, 618, 552, 316, 85, 19, MUTED)
		lore.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		label(p, "Fish in " + ZONES[book_zone] + "\nto fill this page.", 595, 467, 362, 93, 22, MUTED)


func basket():
	var p = window("Fish basket", "basket", 835, 663, main.back)
	coin(p, d.coins, 580, 25)
	var size: int = d.basket.size()
	var pages := maxi(1, ceili(size / 5.0))
	page = mini(pages - 1, page)
	var msg := "Selling keeps your discoveries in the book."
	if main.last_sale:
		msg = "Sold for %d coins. Your book keeps the records." % main.last_sale
	label(p, msg, 39, 85, 755, 48, 20, TEAL, false, HORIZONTAL_ALIGNMENT_LEFT)
	for i in range(mini(size - page * 5, 5)):
		var idx := i + page * 5
		var f: Dictionary = d.basket[idx]
		var row = box(p, 38, 146 + i * 79, 759, 71, PAPER, 19)
		portrait(row, f.id, 9, 4, 103, 64)
		label(
			row, Catalog.get_fish(f.id).name, 125, 3, 255, 34, 24, INK, true, HORIZONTAL_ALIGNMENT_LEFT
		)
		label(row, measures(f), 125, 35, 263, 28, 18, MUTED, false, HORIZONTAL_ALIGNMENT_LEFT)
		stars(row, f.stars, 447, 22, 26)
		amount(row, f.price, 530, 15)
		button(row, "Sell", 645, 11, 102, 48, main.sell.bind(idx), SEA, 21, 19)
	if size == 0:
		icon(p, "basket", 348, 204, 139)
		label(p, "Your basket is empty", 50, 360, 735, 42, 30, MUTED, true)
	paging(p, 43, 570, pages)
	button(
		p,
		"Sell all   •   %d coins" % game.value(),
		476,
		560,
		315,
		62,
		main.sell.bind(-1),
		GOLD,
		25,
		25,
		size == 0
	)


func chart():
	travel = Travel.new()
	add_child(travel)
	travel.setup(main)


func lure_shop():
	last_tab = Stock.LURES
	last_card = Stock.index_of(Stock.LURES, d.lure)
	main.open("shop")


func shop():
	shop_view = Shop.new()
	add_child(shop_view)
	shop_view.setup(main)


func home():
	day()
	journal_button(260, 37)
	coin(self, d.coins, 1261, 30)
	var p = box(self, 37, 118, 495, 662, CREAM, 35, 4, INK, 6)
	icon(p, "home", 26, 16, 52)
	label(p, HOUSES[d.house], 88, 18, 380, 48, 32, INK, true, HORIZONTAL_ALIGNMENT_LEFT)
	for i in range(4):
		var b = button(
			p,
			"",
			30 + i * 112,
			72,
			98,
			40,
			main.paint.bind(i),
			[Color("de6e52"), Color("63b6a0"), Color("6f8fc9"), Color("ef8c9e")][i],
			18,
			16
		)
		if d.palette == i:
			box(b, 9, 6, 80, 28, Color.TRANSPARENT, 12, 3, PAPER)
	for i in BRANCHES.size():
		branch_card(p, 118 + i * 86, BRANCHES[i])
	icon(p, "berry", 27, 384, 48)
	label(p, "%d berry bait" % d.bait, 82, 386, 200, 42, 22, TEAL, true, HORIZONTAL_ALIGNMENT_LEFT)
	button(
		p,
		("Pick  +%d" % game.harvest_amount()) if d.garden else "Picked",
		300,
		380,
		163,
		50,
		main.harvest,
		SEA,
		22,
		20,
		not d.garden
	)
	button(p, "Cottage extras", 32, 442, 431, 46, go("extras"), SEA, 21, 20)
	var night: bool = d.casts >= Progress.DAY_LENGTH
	button(p, "Sleep until morning", 32, 500, 431, 50, main.sleep, GOLD, 22, 22)
	if night:
		label(p, "Dusk has fallen. Time to rest.", 25, 556, 445, 36, 20, TEAL)
	else:
		var leave := "Push off from dock" if d.mooring.get("docked", false) else "Go fishing"
		button(p, leave, 32, 558, 431, 44, go("water"), SEA, 21, 20)
	view_controls(p)


func branch_card(p: Control, y: float, branch: Array):
	var kind: String = branch[0]
	var titles: Array = branch[2]
	var level: int = d.get(kind, 0)
	var price := game.cost(kind)
	var row = box(p, 27, y, 441, 78, PAPER, 18)
	label(row, branch[1], 12, 4, 250, 22, 15, TEAL, false, HORIZONTAL_ALIGNMENT_LEFT)
	label(row, titles[mini(level,2)], 12, 22, 250, 28, 20, INK, true, HORIZONTAL_ALIGNMENT_LEFT)
	label(
		row,
		branch[3] if price >= 0 else "Fully upgraded",
		12,
		48,
		250,
		24,
		15,
		MUTED,
		false,
		HORIZONTAL_ALIGNMENT_LEFT
	)
	if price >= 0:
		amount(row, price, 275, 4)
		button(row, "Buy", 275, 32, 148, 38, main.improve.bind(kind), GOLD, 20, 16, d.coins < price)


func extras():
	day()
	coin(self,d.coins,1261,30)
	var p := box(self,37,118,495,662,CREAM,35,4,INK,6)
	icon(p,"home",26,14,53)
	label(p,"Cottage extras",88,15,316,51,32,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
	var close := button(p,"",417,18,47,46,main.back,CORAL,22,22)
	icon(close,"close",8,7,31)
	label(p,"Hidden decorations keep their berry bonuses.",24,64,447,34,17,TEAL)
	for i in Stock.HOME.size():
		var key: String = Stock.HOME[i][0]
		var item := game.extra(key)
		var row := box(p,24,110+i*81,447,74,PAPER,18)
		label(row,item.name,14,6,296,32,23,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
		var detail:String = item.requirement if item.locked else item.description
		label(row,detail,14,36,303,32,16,MUTED,false,HORIZONTAL_ALIGNMENT_LEFT)
		if item.owned:
			var hidden:bool = d.hidden_decor.has(key)
			button(row,"Show" if hidden else "Hide",323,14,108,45,main.toggle_decor.bind(key),SEA if hidden else SAND,21,19)
		else:
			var b := button(row,"",316,13,116,47,main.buy_home.bind(key),GOLD,20,19,not item.available)
			icon(b,"coin",10,8,31)
			label(b,str(item.price),43,0,62,47,23,MUTED if not item.available else INK,true)
			b.tooltip_text = "Buy " + item.name if item.available else item.requirement if item.locked else "Need %d more coins" % (item.price-d.coins)
	view_controls(p)

func view_controls(p:Control):
	label(p,"View",30,605,60,39,18,MUTED,true)
	for i in range(3):
		button(p,["Island","Garden","Harbor"][i],97+i*124,605,117,39,show_home_view.bind(i),SEA if i==main.lake.home_view else SAND,19,17)

func show_home_view(i:int):
	main.lake.frame_home(i)
	draw_menu()


func focusable(b: Control):
	b.focus_mode = FOCUS_ALL
	var ring := style(Color.TRANSPARENT, int(b.size.y / 2) + 7, 4, TEAL if main.panel in ["settings", "saves"] else PAPER)
	ring.set_expand_margin_all(7)
	b.add_theme_stylebox_override("focus", ring)
	b.add_theme_color_override("font_focus_color", INK)


func title_screen():
	var logo := place(self, TitleLogo.new(), 722, 46, 640, 342) as Control
	var drift := logo.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	drift.tween_property(logo, "position:y", 54.0, 2.2)
	drift.tween_property(logo, "position:y", 46.0, 2.2)

	var started := game.begun()
	var play := button(self, "Continue" if started else "Play", 852, 392, 380, 82, main.enter_game, GOLD, 40, 42)
	var files := button(self, "Save files", 872, 492, 340, 68, go("saves"), CREAM, 31, 34)
	var settings := button(self, "Settings", 872, 576, 340, 68, go("settings"), CREAM, 31, 34)
	var leave := button(self, "Quit", 872, 660, 340, 68, quit_game, CREAM, 31, 34)
	icon(play, "bobber", 22, 12, 56)
	icon(files, "saves", 22, 13, 42)
	icon(settings, "settings", 22, 13, 42)
	icon(leave, "exit", 22, 13, 42)
	for b in [play, files, settings, leave]:
		focusable(b)
	play.grab_focus()
	if started:
		var location: String = "Home" if d.casts >= Progress.DAY_LENGTH else ZONES[d.zone]
		label(self, "Day %d  •  %s" % [d.day, location], 782, 738, 520, 42, 24, PAPER, true, HORIZONTAL_ALIGNMENT_CENTER, 6)


func saves():
	var p = window("Save files", "saves", 700, 678, main.back)
	var slots := game.summaries()
	for i in slots.size():
		slot_card(p, 28, 96 + i * 176, slots[i])
	focusable(button(p, "Back to title", 181, 592, 338, 54, main.back, GOLD, 24, 24))


func slot_card(p: Control, x: float, y: float, rec: Dictionary):
	var card := box(p, x, y, 644, 162, SAND if rec.recent else CREAM, 28, 3, INK, 3)
	label(card, "Slot %d" % (rec.index + 1), 22, 12, 220, 40, 28, INK, true, HORIZONTAL_ALIGNMENT_LEFT)
	if rec.recent:
		var badge := box(card, 148, 16, 176, 34, GOLD, 16, 2, INK)
		label(badge, "Last played", 0, 0, 176, 34, 18, INK, true)
	if erase_armed == rec.index:
		label(card, "Erase this adventure?", 22, 58, 400, 44, 24, INK, true, HORIZONTAL_ALIGNMENT_LEFT)
		var yes := button(card, "Erase", 430, 96, 190, 48, main.erase_slot.bind(rec.index), CORAL, 22, 20)
		var no := button(card, "Keep", 22, 96, 190, 48, ask_erase.bind(-1), SEA, 22, 20)
		focusable(yes)
		focusable(no)
		no.grab_focus()
		return
	if rec.used:
		label(card, "Day %d  •  %s" % [rec.day, rec.place], 22, 52, 400, 42, 24, TEAL, true, HORIZONTAL_ALIGNMENT_LEFT)
		label(card, "%d species   •   %d coins" % [rec.species, rec.coins], 22, 96, 400, 40, 20, MUTED, false, HORIZONTAL_ALIGNMENT_LEFT)
		var load := button(card, "Load", 430, 96, 190, 48, main.play_slot.bind(rec.index), GOLD, 24, 20)
		var trash := button(card, "", 578, 14, 44, 44, ask_erase.bind(rec.index), CORAL, 18, 16)
		icon(trash, "close", 6, 6, 32)
		focusable(load)
		if rec.recent:
			load.grab_focus()
	else:
		label(card, "Empty  •  A new adventure", 22, 58, 400, 44, 22, MUTED, false, HORIZONTAL_ALIGNMENT_LEFT)
		var fresh := button(card, "Play", 430, 96, 190, 48, main.play_slot.bind(rec.index), SEA, 24, 20)
		focusable(fresh)
		if rec.index == 0:
			fresh.grab_focus()


func ask_erase(i: int):
	erase_armed = i
	draw_menu()


func menu(from_title := false, previous := &""):
	var show_dev: bool = not from_title and main.debug_ok()
	var extra := 72 if show_dev else 0
	var p = window("Settings" if from_title else "lil fishies", "bobber", 659, 718 + extra, main.back)
	label(p,"Hold to move right. Release to move left.\nStay in the green to fill the catch bar.",34,91,591,68,21,TEAL)
	button(p,"Fishing guide",170,166,319,50,teach.bind("cast",true),GOLD,23,23)
	var opts = [
		["relaxed", "Auto-hook and reel"],
		["auto_bait", "Use berry bait when available"],
		["muted", "Mute lake and fishing sounds"]
	]
	for i in range(opts.size()):
		var key: String = opts[i][0]
		label(p, opts[i][1], 45, 244 + i * 64, 412, 50, 22, INK, false, HORIZONTAL_ALIGNMENT_LEFT)
		var toggle := button(
			p,
			"On" if d[key] else "Off",
			470,
			244 + i * 64,
			139,
			49,
			main.toggle.bind(key),
			SEA if d[key] else SAND,
			22,
			21
		)
		if from_title:
			toggle.name = key
			focusable(toggle)
			if i == 0 or previous == key:
				toggle.grab_focus()
	var y := 436
	volume_row(p, y, from_title, previous)
	y += 56
	resolution_row(p, y, from_title, previous)
	y += 56
	if from_title:
		focusable(button(p, "Fullscreen  •  F11", 44, y, 568, 56, main.toggle_screen, SAND, 22, 23))
		focusable(button(p, "Back to title", 161, y + 76, 337, 55, main.back, GOLD, 25, 24))
		return
	if show_dev:
		button(p, "Dev tools  •  F1", 44, y, 568, 52, go("dev"), CORAL, 22, 23)
		y += 64
	button(p, "Fullscreen  •  F11", 44, y, 265, 56, main.toggle_screen, SAND, 22, 23)
	button(p, "Save & quit", 347, y, 265, 56, quit_game, SAND, 22, 23)
	button(p, "Title screen", 44, y + 76, 265, 55, go("title"), CREAM, 23, 24)
	button(p, "Back to the lake", 347, y + 76, 265, 55, main.back, GOLD, 23, 24)


func volume_row(p: Node, y: int, from_title: bool, previous: StringName):
	label(p, "Master volume", 45, y, 200, 50, 22, INK, false, HORIZONTAL_ALIGNMENT_LEFT)
	var amount := clampi(int(d.get("volume", 100)), 0, 100)
	var pct := label(p, "%d%%" % amount, 520, y, 90, 50, 22, INK, true)
	var dragging := {"on": false}
	var bar := slider(p, 250, y + 10, 260, 30, amount, func(value: float):
		main.set_volume(value, not dragging.on)
		pct.text = "%d%%" % roundi(value)
	)
	bar.drag_started.connect(func(): dragging.on = true)
	bar.drag_ended.connect(func(_changed: bool):
		dragging.on = false
		main.set_volume(bar.value, true)
	)
	if from_title:
		bar.name = "volume"
		focusable(bar)
		if previous == &"volume":
			bar.grab_focus()


func resolution_row(p: Node, y: int, from_title: bool, previous: StringName):
	label(p, "Resolution", 45, y, 240, 50, 22, INK, false, HORIZONTAL_ALIGNMENT_LEFT)
	var choice := button(
		p,
		"%d × %d" % [int(d.window_width), int(d.window_height)],
		300,
		y,
		309,
		49,
		main.cycle_resolution,
		SAND,
		22,
		21
	)
	choice.tooltip_text = (
		"Saved for when you play outside the editor"
		if Engine.is_embedded_in_editor()
		else "Click to cycle window size"
	)
	if from_title:
		choice.name = "resolution"
		focusable(choice)
		if previous == &"resolution":
			choice.grab_focus()


func quit_game():
	# Don't rotate the backup just because the player opened the title screen.
	if main.panel != "title" or game.save_failed:
		game.save()
	if game.save_failed:
		draw_menu()
	else:
		get_tree().quit()


func dev_chip(x: float, y: float):
	if not main.debug_ok():
		return
	var b = button(self, "", x, y, 58, 57, go("dev"), CORAL, 20, 27)
	label(b, "DEV", 0, 0, 58, 57, 16, INK, true)
	b.tooltip_text = "Dev tools  [F1]"


func dev_act(what: String, n := 0):
	wipe_armed = false
	main.dev_do(what, n)


func ask_wipe():
	if wipe_armed:
		wipe_armed = false
		main.dev_do("wipe")
	else:
		wipe_armed = true
		dev_note = "Click Wipe save again to confirm."
		draw_menu()


func dev():
	var p = window("Dev tools", "menu", 1020, 704, main.back)
	label(p, "F1 or `", 720, 32, 200, 42, 20, MUTED, false, HORIZONTAL_ALIGNMENT_RIGHT)
	label(
		p,
		"%d coins   •   %d berries   •   Day %d  %s   •   %d / 240" % [
			d.coins, d.bait, d.day, game.time_text(), d.book.size()
		],
		40,
		84,
		940,
		28,
		18,
		TEAL
	)
	label(
		p,
		dev_note if dev_note else "Cheats write to your save right away.",
		40,
		110,
		940,
		28,
		18,
		CORAL if wipe_armed else MUTED
	)
	var fishing: bool = main.stage != "idle"
	var can_cast: bool = d.casts < Progress.DAY_LENGTH or fishing
	dev_row(p, "Coins & berries", 142, [
		["+100 coins", "coins", 100, SEA, false],
		["+1,000 coins", "coins", 1000, SEA, false],
		["+10,000 coins", "coins", 10000, GOLD, false],
		["Empty coins", "coins", -d.coins, SAND, d.coins == 0]
	])
	dev_row(p, "", 200, [
		["+10 berries", "bait", 10, SEA, false],
		["+50 berries", "bait", 50, SEA, false],
		["Grow garden", "garden", 0, SEA, d.garden],
		["Pip's gift", "gift", 0, SEA, d.gift_day < d.day]
	])
	dev_row(p, "Time", 268, [
		["Skip hour", "hour", 0, SEA, d.casts >= Progress.DAY_LENGTH],
		["Dusk", "dusk", 0, SEA, d.casts >= Progress.DAY_LENGTH],
		["Sleep", "sleep", 0, GOLD, false],
		["Auto-reel  " + ("On" if d.relaxed else "Off"), "relaxed", 0, SEA if d.relaxed else SAND, false]
	])
	dev_row(p, "Gear", 336, [
		["Max rod", "gear", 1, SEA, d.rod >= 3],
		["Max boat", "gear", 2, SEA, d.boat >= 3],
		["Max cottage", "gear", 3, SEA, d.house >= 3],
		["Unlock shop", "shop", 0, GOLD, false]
	])
	dev_row(p, "Collection", 404, [
		["Discover zone", "book", d.zone, SEA, game.found(d.zone) >= 60],
		["Discover all", "book", -1, SEA, d.book.size() >= 240],
		["Unlock extras", "home", 0, SEA, d.home.size() >= Stock.HOME.size()],
		["Unlock everything", "complete", 0, GOLD, false]
	])
	dev_row(p, "Fishing", 472, [
		["Add 5★ catch", "catch", 0, SEA, false],
		["Clear basket", "basket", 0, SAND, d.basket.is_empty()],
		["Force bite", "bite", 0, GOLD, not can_cast],
		["Skip fight", "land", 0, GOLD, not fishing]
	])
	var travel: Array = []
	for z in range(4):
		travel.append([ZONES[z], "warp", z, GOLD if d.zone == z else SEA, d.zone == z and not main.lake.afloat])
	dev_row(p, "Travel", 540, travel)
	button(
		p,
		"Wipe save" if not wipe_armed else "Confirm wipe",
		42,
		618,
		228,
		48,
		ask_wipe,
		CORAL,
		20,
		16
	)
	label(
		p,
		"Wipes coins, book, gear and the local save file.",
		284,
		618,
		690,
		48,
		18,
		MUTED,
		false,
		HORIZONTAL_ALIGNMENT_LEFT
	)


func dev_row(p: Control, title: String, y: float, items: Array):
	if title != "":
		label(p, title, 42, y - 26, 400, 24, 18, MUTED, false, HORIZONTAL_ALIGNMENT_LEFT)
	for i in range(items.size()):
		var item: Array = items[i]
		button(p, item[0], 42 + i * 238, y, 228, 46, dev_act.bind(item[1], item[2]), item[3], 20, 16, item[4])
