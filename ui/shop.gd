extends "res://ui/paper.gd"

const Stock = preload("res://stock.gd")
const Progress = preload("res://progress.gd")
const TINT := ["cceadf", "ffe1ad", "eddaff", "ffdcce", "dfefb6", "cfe5fc"]
var main
var game: Progress
var tab := 0
var selected := 0
var notice := ""
var special := false
var previewing := false


func setup(controller):
	main = controller
	game = main.game
	if main.ui.last_card < 0:
		change_tab(0)
	else:
		choose(main.ui.last_tab, main.ui.last_card)


func choose(section: int, index: int):
	tab = section
	selected = index
	main.ui.last_tab = tab
	main.ui.last_card = selected
	notice = ""
	special = false
	redraw()


func change_tab(i: int):
	var pick := 0
	if i == 0:
		pick = mini(game.data.rod, 2) if game.data.rod < 3 else 3 + mini(game.data.boat, 2)
	else:
		for n in range(1, 6):
			var item := game.shop_item(i, n)
			if not item.owned and (pick == 0 or not item.locked):
				pick = n
				if not item.locked:
					break
		if pick == 0:
			pick = Stock.index_of(i, game.data[Stock.SLOTS[i]])
	choose(i, pick)


func purchase():
	var item := game.shop_item(tab, selected)
	if not game.purchase(tab, selected):
		return
	notice = "Equipped!" if item.owned else "Yours to keep!"
	if item.key == "boat":
		notice = "%s is ready!" % Stock.BOATS[game.data.boat]
		if main.lake.terrain:
			main.lake.terrain.unlock(game.data.boat)
	special = false
	main.effect(false, 1.63)
	if previewing:
		preview(0)
		return
	main.lake.dress(game.data)
	redraw()


func preview(step: int = 0):
	if tab not in [Stock.OUTFITS, Stock.PALS]:
		return
	var choices: Array[int] = []
	for i in range(Stock.ITEMS[tab].size()):
		if not game.shop_item(tab, i).locked:
			choices.append(i)
	var position_in_list := choices.find(selected)
	if position_in_list < 0:
		return
	position_in_list = posmod(position_in_list + step, choices.size())
	selected = choices[position_in_list]
	previewing = true
	var item := game.shop_item(tab, selected)
	var display := game.data.duplicate()
	display[Stock.SLOTS[tab]] = item.key
	main.lake.dress(display, true)
	clear()
	button(self, "Back to shop", 34, 28, 218, 58, leave_preview, CREAM, 24, 28)
	coin(self, game.data.coins, 1256, 28)
	var row = box(self, 284, 685, 872, 97, CREAM, 34, 3, INK, 4)
	if choices.size() > 1:
		button(row, "<", 19, 19, 59, 58, preview.bind(-1), SEA, 29, 25)
		button(row, ">", 790, 19, 59, 58, preview.bind(1), SEA, 29, 25)
	label(row, item.name, 87, 9, 371, 46, 32, INK, true)
	var subtitle := "%s   •   %d of %d" % [Stock.TABS[tab], position_in_list + 1, choices.size()]
	label(row, subtitle, 87, 53, 371, 33, 18, TEAL)
	button(row, button_text(item), 475, 18, 283, 60, purchase, GOLD, 23, 27, not item.available)


func leave_preview():
	previewing = false
	main.lake.dress(game.data)
	choose(tab, selected)


func gift():
	var pack := game.daily_gift()
	if pack.is_empty():
		return
	notice = "A little something!"
	special = true
	main.effect(false, 1.88)
	redraw(pack)


func redraw(pack: Dictionary = {}):
	clear()
	var p = window("Pip's Tackle Shop", "shop", 1180, 728, main.back)
	var gifted: bool = game.data.gift_day >= game.data.day
	var present = button(p, "", 479, 27, 208, 53, gift, GOLD, 20, 23, gifted)
	icon(present, "shop/gift", 5, 5, 58).size.y = 42
	label(
		present,
		"Gift claimed" if gifted else "Daily gift",
		61,
		1,
		136,
		49,
		22,
		MUTED if gifted else INK,
		true
	)
	var sell = button(p, "", 704, 27, 198, 53, main.open.bind("basket"), SEA, 21, 23)
	icon(sell, "basket", 13, 5, 42)
	label(sell, "Sell fish", 55, 1, 128, 49, 22, INK, true)
	coin(p, game.data.coins, 923, 25)
	var frame = box(p, 35, 106, 315, 315, INK, 28, 0, INK, 4)
	var mask = box(frame, 4, 4, 307, 307, PAPER, 24)
	mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	var pip: TextureRect = place(mask, TextureRect.new(), 0, 0, 307, 307)
	pip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pip.texture = preload("res://art/pip.png")
	var nameplate = box(p, 133, 394, 119, 43, GOLD, 21, 3, INK)
	label(nameplate, "Pip", 0, 0, 119, 41, 26, INK, true)
	# Left column stays fixed so the action button doesn't move between items.
	box(p, 35, 452, 315, 240, PAPER, 24, 2, Color("dfc591"))
	if special:
		label(p, notice, 38, 465, 309, 44, 27, TEAL, true)
		icon(p, "coin", 100, 522, 42)
		label(p, "+%d" % pack.coins, 144, 520, 60, 43, 25, INK, true)
		icon(p, "berry", 208, 522, 42)
		label(p, "+%d" % pack.berries, 246, 520, 48, 43, 25, INK, true)
		label(p, "Come back tomorrow!", 36, 574, 313, 35, 19, MUTED)
		button(p, "Thanks, Pip!", 57, 620, 270, 54, choose.bind(tab, selected), SEA, 23, 24)
	else:
		details(p, game.shop_item(tab, selected))
	for n in range(4):
		button(
			p,
			Stock.TABS[n],
			378 + 194 * n,
			106,
			182,
			56,
			change_tab.bind(n),
			SEA if n == tab else SAND,
			23,
			22
		)
	for i in range(6):
		card(p, i)
	if game.save_failed:
		label(
			self,
			"Unable to save progress",
			490,
			0,
			460,
			38,
			22,
			CORAL,
			true,
			HORIZONTAL_ALIGNMENT_CENTER,
			6
		)


func details(p: Control, item: Dictionary):
	var heading: String = notice if notice != "" else item.name
	label(p, heading, 38, 461, 309, 42, 28, TEAL, true)
	var cosmetic := tab == Stock.PALS or tab == Stock.OUTFITS
	if cosmetic and item.locked:
		var goal = label(p, item.requirement, 50, 499, 285, 52, 18, INK)
		goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box(p, 58, 558, 190, 12, SAND, 6)
		if item.current > 0:
			box(p, 58, 558, 190.0 * item.current / item.goal, 12, TEAL, 6)
		label(p, "%d / %d" % [item.current, item.goal], 248, 548, 82, 30, 18, TEAL, true)
	else:
		var desc = label(p, item.description, 50, 500, 285, 76 if cosmetic else 108, 18, MUTED)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if cosmetic and item.locked:
		label(p, "Unlock to reveal", 57, 579, 270, 42, 20, MUTED, true)
	elif cosmetic:
		button(p, "Preview on boat", 57, 579, 270, 42, preview, SEA, 21, 19)
	button(
		p,
		button_text(item),
		57,
		630 if cosmetic else 620,
		270,
		48 if cosmetic else 54,
		purchase,
		SEA if item.owned else GOLD,
		23,
		24,
		not item.available
	)


func button_text(item: Dictionary) -> String:
	var caption := "Buy & equip   •   %d" % item.cost
	if item.equipped:
		caption = "Equipped"
	elif item.locked:
		caption = "Locked   •   %d coins" % item.cost
	elif item.owned:
		caption = "Upgraded" if tab == 0 else "Equip"
	elif game.data.coins < item.cost:
		caption = "Need %d more coins" % (item.cost - game.data.coins)
	elif tab == 0:
		caption = ("Build   •   %d" if item.key == "boat" else "Upgrade   •   %d") % item.cost
	return caption


func card(p: Control, i: int):
	var item := game.shop_item(tab, i)
	var active := i == selected and not special
	var x := 378 + (i % 3) * 259
	var y := 183 + floori(i / 3.) * 260
	var b = button(
		p, "", x, y, 246, 244, choose.bind(tab, i), Color("ffe6a0") if active else PAPER, 20, 24
	)
	var outline := Color("bc681f") if active else Color("d1b68a")
	b.add_theme_stylebox_override(
		"normal", style(Color("ffdf89") if active else PAPER, 24, 4 if active else 2, outline, 3)
	)
	b.add_theme_stylebox_override("hover", style(Color("ffeaba"), 24, 3, Color("ac6030"), 4))
	if item.locked:
		box(b, 12, 12, 222, 134, Color("e6ddc9"), 16)
		icon(b, "lock", 88, 44, 70)
	else:
		box(b, 12, 12, 222, 134, Color(TINT[(i + tab * 2) % 6]), 16)
		var picture: String = item.key + str(item.tier) if tab == Stock.GEAR else item.key
		var image_rect = icon(b, "shop/" + picture, 29, 14, 188)
		image_rect.size.y = 131
		image_rect.pivot_offset = image_rect.size * .5
		if active:
			image_rect.scale = Vector2.ONE * .91
			(
				image_rect
				. create_tween()
				. tween_property(image_rect, "scale", Vector2.ONE, .28)
				. set_trans(Tween.TRANS_BACK)
				. set_ease(Tween.EASE_OUT)
			)
	label(b, item.name, 3, 151, 240, 39, 26, INK, true)
	if item.equipped or item.owned:
		box(b, 47, 195, 152, 34, SEA if item.equipped else SAND, 17)
		label(b, "Equipped" if item.equipped else "Owned", 47, 194, 152, 34, 19, TEAL, true)
	else:
		var cost_text := str(item.price)
		var start := 123 - ((37 + cost_text.length() * 14) / 2.0)
		if item.locked or item.has("requirement"):
			start = 122
		icon(b, "coin", start, 195, 34)
		label(b, cost_text, start + 38, 192, 100, 39, 23, INK, true, HORIZONTAL_ALIGNMENT_LEFT)
		if item.locked:
			box(b, 26, 198, 85, 28, SAND, 14)
			if item.has("requirement"):
				label(b, "%d / %d" % [item.current, item.goal], 26, 197, 85, 28, 17, MUTED, true)
				b.tooltip_text = item.requirement
			else:
				label(b, "Locked", 26, 197, 85, 28, 16, MUTED, true)
		elif item.has("requirement"):
			box(b, 17, 198, 98, 28, SEA, 14)
			label(b, "Unlocked", 17, 197, 98, 28, 16, TEAL, true)
