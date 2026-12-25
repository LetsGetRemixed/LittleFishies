extends "res://ui/paper.gd"

const River = preload("res://world/river.gd")
const RiverMap = preload("res://ui/river_map.gd")
var compass:RiverMap
var river_title:Label
var directions:Label
var tally:Label
const Progress = preload("res://progress.gd")
const Fight = preload("res://fish/fight.gd")
const ZONES = Progress.ZONES
const Shop = preload("res://ui/shop.gd")
const Stock = preload("res://stock.gd")
const BOATS = Stock.BOATS

const HOUSES = ["Little Cottage", "Garden Cottage", "Porch Cottage", "Lookout Cottage"]
var main
var game: Progress
var d: Dictionary
var page := 0
var selected := -1
var book_zone := 0
var shop_view: Shop
var last_tab := 0
var last_card := -1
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
	clear()
	match main.panel:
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
		"menu":
			menu()
		"caught":
			caught()
		"lost":
			var p = window("It slipped away!", "bobber", 610, 256, main.back)
			label(p, main.escape_hint, 30, 92, 550, 48, 22)
			button(p, "Got it", 185, 161, 240, 56, main.back, GOLD)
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


func rowing():
	var frame = box(self,32,28,212,248,CREAM,20,3,INK,4)
	var clip = box(frame,11,11,190,190,TEAL,2)
	clip.clip_contents = true
	compass = RiverMap.new()
	compass.river = main.river
	compass.d = d
	place(clip,compass,2,2,186,186)
	box(frame,17,17,27,27,CREAM,14,2,INK)
	label(frame,"N",17,16,27,27,18,INK,true)
	tally = label(frame,"",5,202,202,39,20,TEAL,true)
	river_title = label(self,"",420,20,600,60,43,PAPER,true,HORIZONTAL_ALIGNMENT_CENTER,8)
	directions = label(self,"",320,78,800,39,23,CREAM,true,HORIZONTAL_ALIGNMENT_CENTER,6)
	coin(self,d.coins,1193,32)
	var settings = button(self,"",1350,32,58,57,go("menu"),CREAM,20,27)
	icon(settings,"menu",12,11,34)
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
	update_river()

func update_river():
	var r:River = main.river
	compass.queue_redraw()
	tally.text = "%d / 12 fishing holes" % d.explored.size()
	river_title.text = River.HOLES[r.spot][0] if r.spot >= 0 else ZONES[d.zone]
	if r.blocked and d.boat < 3:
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
	var p = window("Travel", "map", 1110, 603, main.back)
	label(
		p,
		"Your boat   •   " + BOATS[d.boat],
		336,
		32,
		311,
		44,
		21,
		TEAL,
		false,
		HORIZONTAL_ALIGNMENT_RIGHT
	)
	label(p,"Fishing holes   •   %d / 12" % d.explored.size(),735,31,274,45,24,TEAL,true)
	for z in range(4):
		var docked:bool = d.zone==z and not main.lake.afloat
		for k in range(3):
			var i := z*3+k
			var known:bool = d.explored.has(i)
			var name_text:String = River.HOLES[i][0] if known else "Undiscovered"
			var b = button(p,name_text,740,105+z*116+k*36,329,33,main.visit.bind(i),SEA,18,13,not known)
			if not known:
				b.tooltip_text = "Row upstream to find this fishing hole"
			else:
				icon(b,"pin",12,4,25)
				b.tooltip_text = "Return here to fish for +20% value"
		var locked: bool = z > d.boat
		var row = box(
			p,
			38,
			105 + z * 116,
			687,
			105,
			[Color("c5e7ce"), Color("ffe4b1"), Color("cbe0eb"), Color("ded6f1")][z],
			22
		)
		portrait(row, [7, 89, 133, 239][z], 14, 10, 128, 85, locked)
		label(row, ZONES[z], 157, 10, 300, 44, 30, INK, true, HORIZONTAL_ALIGNMENT_LEFT)
		label(
			row,
			["Shallows", "Open sea", "Coral shelf", "Abyss"][z] + "   •   %d / 60" % game.found(z),
			157,
			53,
			315,
			38,
			20,
			MUTED,
			false,
			HORIZONTAL_ALIGNMENT_LEFT
		)
		if locked:
			label(row, "Needs", 454, 17, 221, 31, 18, MUTED)
			label(row, BOATS[z], 454, 46, 221, 35, 24, INK, true)
		else:
			button(
				row,
				"Here" if docked else "Set sail",
				488,
				24,
				174,
				57,
				main.sail.bind(z),
				GOLD,
				24,
				22,
				docked
			)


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
	coin(self, d.coins, 1261, 30)
	var p = box(self, 37, 136, 495, 634, CREAM, 35, 4, INK, 6)
	icon(p, "home", 26, 22, 60)
	label(p, HOUSES[d.house], 101, 26, 370, 55, 36, INK, true, HORIZONTAL_ALIGNMENT_LEFT)
	label(p, "Choose a roof and shutters", 29, 97, 436, 30, 20, TEAL, false, HORIZONTAL_ALIGNMENT_LEFT)
	for i in range(4):
		var b = button(
			p,
			"",
			30 + i * 112,
			142,
			98,
			54,
			main.paint.bind(i),
			[Color("de6e52"), Color("63b6a0"), Color("6f8fc9"), Color("ef8c9e")][i],
			20,
			22
		)
		if d.palette == i:
			box(b, 9, 8, 80, 38, Color.TRANSPARENT, 14, 3, PAPER)
	var price := game.cost("house")
	var upgrade := box(p, 27, 219, 441, 112, PAPER, 21)
	label(
		upgrade,
		["Berry beds & fence", "Porch & lights", "Rooftop lookout", "Fully upgraded"][d.house],
		14,
		13,
		263,
		38,
		24,
		INK,
		true,
		HORIZONTAL_ALIGNMENT_LEFT
	)
	label(
		upgrade,
		"+2 berries per harvest" if price >= 0 else "Nine berries per day",
		14,
		56,
		269,
		36,
		18,
		MUTED,
		false,
		HORIZONTAL_ALIGNMENT_LEFT
	)
	if price >= 0:
		amount(upgrade, price, 317, 4)
		button(
			upgrade,
			"Upgrade",
			277,
			48,
			152,
			48,
			main.improve.bind("house"),
			GOLD,
			21,
			21,
			d.coins < price
		)
	icon(p, "berry", 27, 353, 55)
	label(p, "%d berry bait" % d.bait, 89, 358, 200, 44, 24, TEAL, true, HORIZONTAL_ALIGNMENT_LEFT)
	button(
		p,
		("Pick  +%d" % (3 + d.house * 2)) if d.garden else "Picked",
		300,
		348,
		163,
		57,
		main.harvest,
		SEA,
		24,
		22,
		not d.garden
	)
	label(
		p,
		"Berries help find bigger and new fish.\nThe garden grows back overnight.",
		20,
		421,
		455,
		65,
		19,
		MUTED
	)
	var night: bool = d.casts >= Progress.DAY_LENGTH
	button(p, "Sleep until morning", 32, 507, 431, 54, main.sleep, GOLD, 24, 24)
	if night:
		label(p, "Dusk has fallen. Time to rest.", 25, 571, 445, 40, 21, TEAL)
	else:
		button(p, "Go fishing", 32, 572, 431, 46, go("water"), SEA, 22, 22)


func menu():
	var p = window("lil fishies", "bobber", 659, 622, main.back)
	label(
		p,
		"Click or press Space at the bite. Follow the fish!\nHold to move right. Release to move left.\nStay in the green to fill the catch bar.",
		34,
		109,
		591,
		105,
		21,
		TEAL
	)
	var opts = [
		["relaxed", "Auto-hook and reel"],
		["auto_bait", "Use berry bait when available"],
		["muted", "Mute lake and fishing sounds"]
	]
	for i in range(opts.size()):
		var key: String = opts[i][0]
		label(p, opts[i][1], 45, 244 + i * 64, 412, 50, 22, INK, false, HORIZONTAL_ALIGNMENT_LEFT)
		button(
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
	button(p, "Fullscreen  •  F11", 44, 452, 265, 56, main.toggle_screen, SAND, 22, 23)
	button(p, "Save & quit", 347, 452, 265, 56, quit_game, SAND, 22, 23)
	button(p, "Back to the lake", 161, 528, 337, 55, main.back, GOLD, 25, 24)


func quit_game():
	game.save()
	if game.save_failed:
		draw_menu()
	else:
		get_tree().quit()
