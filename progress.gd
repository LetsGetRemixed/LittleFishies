extends RefCounted
const Catalog = preload("res://fish/catalog.gd")
const Fight = preload("res://fish/fight.gd")
const Stock = preload("res://stock.gd")
const ZONES := ["Willow Cove", "Sunset Shoals", "Moonlit Reef", "Starfall Deep"]
const COSTS := {"boat": [160, 650, 1750], "rod": [95, 380, 1150], "house": [120, 490, 1450]}
const DAY_LENGTH := 12
var save_path := "user://fishing.save"
var data := {
	"day": 1,
	"casts": 0,
	"coins": 0,
	"zone": 0,
	"mooring": {},
	"explored": [],
	"boat": 0,
	"rod": 0,
	"house": 0,
	"palette": 0,
	"garden": true,
	"bait": 0,
	"book": {},
	"basket": [],
	"latest": -1,
	"owned": [],
	"lure": "plain",
	"outfit": "yellow",
	"pal": "solo",
	"gift_day": 0,
	"muted": false,
	"auto_bait": true,
	"relaxed": false
}
var saving := true
var save_failed := false


func load_game():
	if not saving:
		return
	for path in [save_path, save_path + ".bak"]:
		if not FileAccess.file_exists(path):
			continue
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null:
			continue
		var obj = file.get_var(false)
		if obj is Dictionary and obj.has_all(["day", "book", "basket", "zone", "coins"]):
			data.merge(obj, true)
			return


func save():
	if not saving:
		return
	save_failed = true
	var file := FileAccess.open(save_path + ".tmp", FileAccess.WRITE)
	if not file:
		return
	file.store_var(data)
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	if not ok:
		return
	var folder := DirAccess.open("user://")
	if folder.file_exists(save_path) and folder.rename(save_path, save_path + ".bak") != OK:
		return
	save_failed = folder.rename(save_path + ".tmp", save_path) != OK


func use_bait() -> bool:
	return data.auto_bait and data.bait > 0


func new_cast(hole := -1) -> Dictionary:
	var bait := use_bait()
	if bait:
		data.bait -= 1
	data.casts += 1
	var fish := Catalog.roll(data.zone, data.rod, bait, data.book, data.lure, hole)
	save()
	return fish


func land(fish: Dictionary) -> bool:
	data.latest = fish.id
	var key := str(fish.id)
	var first: bool = not data.book.has(key)
	if first:
		data.book[key] = {"count": 0, "best": fish.duplicate(), "day": data.day}
	var record: Dictionary = data.book[key]
	record.count += 1
	if (
		fish.stars > record.best.stars
		or (
			fish.stars == record.best.stars
			and fish.price >= record.best.price
			and fish.length * fish.weight > record.best.length * record.best.weight
		)
	):
		record.best = fish.duplicate()
	data.basket.push_front(fish)
	save()
	return first


func value() -> int:
	var total := 0
	for fish in data.basket:
		total += fish.price
	return total


func sell(which: int = -1) -> int:
	var amount := 0
	if which == -1:
		amount = value()
		data.basket.clear()
	elif which >= 0 and which < data.basket.size():
		amount = data.basket.pop_at(which).price
	data.coins += amount
	save()
	return amount


func cost(kind: String) -> int:
	if data[kind] >= 3:
		return -1
	return COSTS[kind][data[kind]]


func upgrade(kind: String) -> bool:
	var price := cost(kind)
	if price < 0 or data.coins < price:
		return false
	data.coins -= price
	data[kind] += 1
	save()
	return true


func milestones() -> Dictionary:
	# Rebuild counts from the book so earlier saves and sold catches count too.
	var stats := {
		"catches": 0,
		"species": data.book.size(),
		"house": data.house,
		"four": 0,
		"five": 0,
		"cove": 0,
		"shoals": 0,
		"reef": 0,
		"deep": 0
	}
	var styles := {}
	for key in data.book:
		var entry: Dictionary = data.book[key]
		var fish := Catalog.get_fish(int(key))
		stats[["cove", "shoals", "reef", "deep"][fish.zone]] += 1
		stats.catches += entry.count
		styles[Fight.behavior(fish.shape)] = true
		if entry.best.stars >= 4:
			stats.four += 1
		if entry.best.stars >= 5:
			stats.five += 1
	stats.styles = styles.size()
	return stats


func newly_unlocked(before: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var after := milestones()
	for tab in [Stock.OUTFITS, Stock.PALS]:
		for i in range(1, Stock.ITEMS[tab].size()):
			var item := Stock.item(tab, i)
			var req: Dictionary = Stock.REQUIREMENTS[item.key]
			if (
				before[req.metric] < req.goal
				and after[req.metric] >= req.goal
				and not data.owned.has(item.key)
			):
				result.append(item)
	return result


func shop_item(tab: int, index: int) -> Dictionary:
	var item := Stock.item(tab, index)
	item.locked = false
	if tab == Stock.GEAR:
		var current: int = data[item.key]
		item.price = COSTS[item.key][item.tier - 1]
		item.owned = current >= item.tier
		item.equipped = current == item.tier
		item.locked = current + 1 < item.tier
		if item.key == "boat":
			item.description = "Sail to %s and discover 60 more species." % ZONES[item.tier]
		else:
			item.description = (
				"Bigger catches, a wider green band and faster reeling. Rod level %d of 3." % item.tier
			)
		if item.locked:
			var names: Array = Stock.RODS if item.key == "rod" else Stock.BOATS
			item.description = "Get the %s first. " % names[item.tier - 1] + item.description
	else:
		item.owned = index == 0 or data.owned.has(item.key)
		item.equipped = data[Stock.SLOTS[tab]] == item.key
		if not item.owned and tab in [Stock.OUTFITS, Stock.PALS]:
			var req: Dictionary = Stock.REQUIREMENTS[item.key]
			item.goal = req.goal
			item.current = mini(milestones()[req.metric], req.goal)
			item.requirement = req.text
			item.locked = item.current < item.goal
	item.cost = 0 if item.owned else item.price
	item.available = (
		not item.equipped
		and not item.locked
		and item.cost <= data.coins
		and not (tab == Stock.GEAR and item.owned)
	)
	return item


func purchase(tab: int, index: int) -> bool:
	if tab < 0 or tab >= Stock.TABS.size() or index < 0 or index >= 6:
		return false
	var item := shop_item(tab, index)
	if not item.available:
		return false
	if tab == Stock.GEAR:
		return upgrade(item.key)
	if not item.owned:
		data.coins -= item.cost
		data.owned.append(item.key)
	data[Stock.SLOTS[tab]] = item.key
	save()
	return true


func daily_gift() -> Dictionary:
	if data.gift_day >= data.day:
		return {}
	var gift := {"coins": 12 + 4 * data.boat, "berries": 1 + (data.day - 1) % 3}
	data.coins += gift.coins
	data.bait += gift.berries
	data.gift_day = data.day
	save()
	return gift


func harvest() -> int:
	if not data.garden:
		return 0
	data.garden = false
	var amount: int = 3 + data.house * 2
	data.bait += amount
	save()
	return amount


func travel(zone: int) -> bool:
	if zone < 0 or zone > data.boat or data.casts >= DAY_LENGTH:
		return false
	data.zone = zone
	data.mooring = {}
	save()
	return true


func sleep():
	data.day += 1
	data.casts = 0
	data.garden = true
	data.zone = 0
	data.mooring = {}
	save()


func time_text() -> String:
	var h: int = data.casts + 7
	return "%d:00 %s" % [(h - 1) % 12 + 1, "PM" if h >= 12 else "AM"]


func found(zone: int) -> int:
	var count := 0
	for i in range(zone * 60, zone * 60 + 60):
		if data.book.has(str(i)):
			count += 1
	return count
