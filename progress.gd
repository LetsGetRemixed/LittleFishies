extends RefCounted
const Catalog = preload("res://fish/catalog.gd")
const Fight = preload("res://fish/fight.gd")
const Stock = preload("res://stock.gd")
const ZONES := ["Willow Cove", "Sunset Shoals", "Moonlit Reef", "Starfall Deep"]
const CAPS := {"boat": 3, "rod": 3, "house": 3, "nursery": 3, "dock": 3}
const COSTS := {
	"boat": [160, 650, 1750],
	"rod": [95, 380, 1150],
	"house": [120, 490, 1450],
	"nursery": [180, 720, 1680],
	"dock": [210, 880, 2100]
}
const DAY_LENGTH := 12
const BOSSES := ["Briarfin", "Sunflare Marlin", "Chorus Veil", "Nova Leviathan"]
const PARTS := ["Heartwood Keel", "Sunsteel Rudder", "Echo Compass", "Nova Lens"]
const PORTRAITS := [57, 94, 149, 239]
const START := {
	"story": {},
	"day": 1,
	"casts": 0,
	"coins": 0,
	"zone": 0,
	"mooring": {},
	"explored": [],
	"boss_days": {},
	"boss_parts": {},
	"boat": 0,
	"rod": 0,
	"house": 0,
	"nursery": 0,
	"dock": 0,
	"palette": 0,
	"garden": true,
	"bait": 0,
	"book": {},
	"basket": [],
	"latest": -1,
	"owned": [],
	"home": [],
	"hidden_decor": [],
	"lure": "plain",
	"outfit": "yellow",
	"pal": "solo",
	"gift_day": 0,
	"muted": false,
	"auto_bait": true,
	"relaxed": false,
	"volume": 100,
	"window_width": 1280,
	"window_height": 720
}
const SETTINGS := ["muted", "auto_bait", "relaxed", "volume", "window_width", "window_height"]
const SLOT_COUNT := 3
var save_stem := "user://fishing"
var slot := 0
var save_path: String:
	get:
		return slot_path()
	set(value):
		save_stem = value.trim_suffix(".save")
		slot = 0
var data := START.duplicate(true)
var saving := true
var save_failed := false


func slot_path(i: int = -1) -> String:
	if i < 0:
		i = slot
	return "%s%s.save" % [save_stem, "" if i == 0 else "-%d" % (i + 1)]


func boot():
	if not saving:
		return
	var recent := last_played()
	slot = recent if recent >= 0 else 0
	load_game()


func load_game():
	if not saving:
		return
	var obj := read_save(slot_path())
	if obj.is_empty():
		return
	data.merge(obj, true)
	migrate_home()


func read_save(path: String) -> Dictionary:
	for extra in ["", ".bak"]:
		if not FileAccess.file_exists(path + extra):
			continue
		var file := FileAccess.open(path + extra, FileAccess.READ)
		if file == null:
			continue
		var obj = file.get_var(false)
		if obj is Dictionary and obj.has_all(["day", "book", "basket", "zone", "coins"]):
			return obj
	return {}


func save():
	if not saving:
		return
	save_failed = true
	var path := slot_path()
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if not file:
		return
	file.store_var(data)
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	if not ok:
		return
	var folder := DirAccess.open(path.get_base_dir())
	if folder == null:
		return
	var name := path.get_file()
	if folder.file_exists(name) and folder.rename(name, name + ".bak") != OK:
		return
	save_failed = folder.rename(name + ".tmp", name) != OK


func begun(save: Dictionary = data) -> bool:
	if save.get("played_at", 0) > 0:
		return true
	for key in START:
		if key in SETTINGS:
			continue
		if save.get(key, START[key]) != START[key]:
			return true
	return false


func prefs() -> Dictionary:
	var options := {}
	for key in SETTINGS:
		options[key] = data[key]
	return options


func reset(keep := true):
	var options := prefs() if keep else {}
	data.clear()
	data.merge(START.duplicate(true))
	data.merge(options)


func open_slot(i: int):
	i = clampi(i, 0, SLOT_COUNT - 1)
	if i == slot:
		return
	var options := prefs()
	slot = i
	reset(false)
	data.merge(options)
	load_game()


func touch():
	data.played_at = Time.get_unix_time_from_system()
	save()


func last_played() -> int:
	var best := -1
	var when := -1.0
	for i in SLOT_COUNT:
		var rec := slot_data(i)
		if not begun(rec):
			continue
		var stamp: float = rec.get("played_at", 0)
		if stamp >= when:
			when = stamp
			best = i
	return best


func slot_data(i: int) -> Dictionary:
	var rec := START.duplicate(true)
	if not saving:
		if i == slot:
			rec.merge(data, true)
		return rec
	rec.merge(read_save(slot_path(i)), true)
	migrate_save(rec)
	return rec


func summaries() -> Array[Dictionary]:
	var recent := last_played()
	var list: Array[Dictionary] = []
	for i in SLOT_COUNT:
		var rec := slot_data(i)
		var used := begun(rec)
		var night: bool = used and rec.casts >= DAY_LENGTH
		list.append(
			{
				"index": i,
				"used": used,
				"recent": i == recent,
				"day": rec.day,
				"coins": rec.coins,
				"species": rec.book.size() if used else 0,
				"place": "Home" if night else ZONES[rec.zone]
			}
		)
	return list


func delete_slot(i: int):
	i = clampi(i, 0, SLOT_COUNT - 1)
	remove_save(slot_path(i))
	if slot == i:
		reset()
	var recent := last_played()
	if recent >= 0 and recent != slot:
		open_slot(recent)
	elif recent < 0:
		slot = 0


func remove_save(path: String):
	var folder := DirAccess.open(path.get_base_dir())
	if folder == null:
		return
	var name := path.get_file()
	for extra in ["", ".bak", ".tmp"]:
		if folder.file_exists(name + extra):
			folder.remove(name + extra)


func use_bait() -> bool:
	return data.auto_bait and data.bait > 0


func new_cast(hole := -1) -> Dictionary:
	var bait := use_bait()
	if bait:
		data.bait -= 1
	data.casts += 1
	var fish := Catalog.roll(data.zone, data.rod, bait, data.book, data.lure, hole)
	if data.boss_parts.has(3):
		fish.price = roundi(fish.price * 1.2)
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


func migrate_home():
	migrate_save(data)


func migrate_save(save: Dictionary):
	save.erase("outings")
	if not save.has("nursery"):
		save.nursery = 0
	if not save.has("dock"):
		save.dock = 0
	if save.house > 3:
		var extra: int = save.house - 3
		save.house = 3
		if extra >= 1:
			save.nursery = maxi(save.nursery, 2)
		if extra >= 2:
			save.dock = maxi(save.dock, 2)


func cost(kind: String) -> int:
	if data[kind] >= CAPS[kind]:
		return -1
	return COSTS[kind][data[kind]]


func boss_ready(z: int) -> bool:
	return z >= 0 and z <= data.boat and z < 4 and data.casts < DAY_LENGTH and not data.boss_parts.has(z) and data.boss_days.get(z,0) != data.day

func begin_boss(z: int) -> bool:
	if z != data.zone or not boss_ready(z): return false
	# Reserve today's attempt before the first move, including on quit/reload.
	data.boss_days[z] = data.day
	save()
	return true

func claim_part(z: int):
	if data.boss_days.get(z,0) != data.day or data.boss_parts.has(z): return
	data.boss_parts[z] = data.day
	save()

func upgrade(kind: String) -> bool:
	if kind == "boat" and not data.boss_parts.has(data.boat):
		return false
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
		elif item.key == "boat" and not item.owned and not data.boss_parts.has(current):
			item.locked = true
			item.description = "Needs the %s. Catch %s at the star on the %s map." % [PARTS[current], BOSSES[current], ZONES[current]]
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


func harvest_amount() -> int:
	var extras: Array = data.get("home", [])
	var amount: int = 3 + data.house * 2 + int(data.get("nursery", 0))
	if extras.has("herbs"):
		amount += 1
	if extras.has("beds"):
		amount += 2
	return amount


func extra(key: String) -> Dictionary:
	if not data.has("home"):
		data.home = []
	var item := Stock.home_item(key)
	item.owned = data.home.has(key)
	item.locked = key == "beds" and data.house < 1
	item.requirement = "Upgrade your cottage once" if item.locked else ""
	item.available = not item.owned and not item.locked and item.price <= data.coins
	return item


func buy_home(key: String) -> bool:
	var item := extra(key)
	if not item.available:
		return false
	data.coins -= item.price
	if not data.has("home"):
		data.home = []
	data.home.append(key)
	save()
	return true


func toggle_decor(key: String):
	if not data.home.has(key):
		return
	if data.hidden_decor.has(key):
		data.hidden_decor.erase(key)
	else:
		data.hidden_decor.append(key)
	save()


func harvest() -> int:
	if not data.garden:
		return 0
	data.garden = false
	var amount := harvest_amount()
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
	if not data.mooring.get("docked", false):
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


func grant_coins(n: int):
	data.coins = maxi(0, data.coins + n)
	save()


func grant_bait(n: int):
	data.bait = maxi(0, data.bait + n)
	save()


func skip_casts(n := 1):
	data.casts = clampi(data.casts + n, 0, DAY_LENGTH)
	save()


func warp(zone: int) -> bool:
	if zone < 0 or zone > 3:
		return false
	data.zone = zone
	data.mooring = {}
	save()
	return true


func max_gear(kind := ""):
	if kind == "":
		for key in CAPS:
			data[key] = CAPS[key]
	elif CAPS.has(kind):
		data[kind] = CAPS[kind]
	save()


func unlock_home():
	for row in Stock.HOME:
		var key: String = row[0]
		if not data.home.has(key):
			data.home.append(key)
	save()


func unlock_items():
	for tab in [Stock.LURES, Stock.OUTFITS, Stock.PALS]:
		for n in range(1, Stock.ITEMS[tab].size()):
			var key: String = Stock.ITEMS[tab][n][0]
			if not data.owned.has(key):
				data.owned.append(key)
	save()


func unlock_holes():
	for i in range(12):
		if not data.explored.has(i):
			data.explored.append(i)
	save()


func debug_fish(id: int, stars := 5) -> Dictionary:
	@warning_ignore("integer_division")
	var zone := clampi(id / 60, 0, 3)
	var fish := Catalog.roll(zone, maxi(data.rod, 3), true, {}, data.lure)
	fish.id = id
	fish.stars = clampi(stars, 1, 5)
	return fish


func grant_catch(id := -1, stars := 5) -> Dictionary:
	if id < 0:
		id = randi_range(data.zone * 60, data.zone * 60 + 59)
	var fish := debug_fish(id, stars)
	land(fish)
	return fish


func fill_book(zone := -1, stars := 5):
	var first := 0 if zone < 0 else zone * 60
	var last := 240 if zone < 0 else first + 60
	for id in range(first, last):
		var fish := debug_fish(id, stars)
		var key := str(id)
		if data.book.has(key):
			var record: Dictionary = data.book[key]
			record.count = maxi(record.count, 1)
			if record.best.stars < stars:
				record.best = fish
		else:
			data.book[key] = {"count": 1, "best": fish, "day": data.day}
	data.latest = last - 1
	save()


func empty_basket():
	data.basket.clear()
	save()


func restock_gift():
	data.gift_day = 0
	save()


func restock_garden():
	data.garden = true
	save()


func wipe():
	reset(false)
	save()
