extends RefCounted
## Rows match the order of the shop tabs. Save keys are independent of display names.
const GEAR = 0
const LURES = 1
const OUTFITS = 2
const PALS = 3
const TABS = ["Gear", "Lures", "Outfits", "Boat buddies"]
const SLOTS = ["", "lure", "outfit", "pal"]
const RODS = ["Willow Rod", "Maple Rod", "Pearl Rod", "Golden Rod"]
const BOATS = ["Puddle Skiff", "Tide Runner", "Reef Hopper", "Star Voyager"]
const LURE_COLORS = ["f54d2e", "ff902f", "70bf49", "c186ed", "f6ba30", "405ade"]
const COATS = ["ffba1a", "7ec64c", "f05565", "be91ed", "41455c", "ffb322"]
const BANDS = ["1e6863", "267d63", "46945b", "784f9d", "db7165", "774131"]
## These milestones use permanent book records and cottage upgrades.
const REQUIREMENTS = {
	"frog": {"metric": "cove", "goal": 3, "text": "Discover 3 Willow Cove species"},
	"berry": {"metric": "house", "goal": 1, "text": "Upgrade your cottage once"},
	"bunny": {"metric": "shoals", "goal": 6, "text": "Discover 6 Sunset Shoals species"},
	"cat": {"metric": "reef", "goal": 8, "text": "Discover 8 Moonlit Reef species"},
	"bee": {"metric": "five", "goal": 5, "text": "Earn 5 stars on 5 different species"},
	"duck": {"metric": "catches", "goal": 5, "text": "Land 5 fish of any kind"},
	"kitten": {"metric": "species", "goal": 12, "text": "Discover 12 different species"},
	"toad": {"metric": "styles", "goal": 6, "text": "Catch all 6 fish movement styles"},
	"seal": {"metric": "four", "goal": 10, "text": "Earn 4+ stars on 10 species"},
	"penguin": {"metric": "deep", "goal": 10, "text": "Discover 10 Starfall Deep species"}
}
const HOME := [
	["herbs", "Herb pots", 45, "Glazed pots • +1 berry per harvest"],
	["lamps", "Path lanterns", 85, "Copper lights along the path"],
	["chimes", "Wind chimes", 110, "Sea glass sways under the eaves"],
	["bath", "Birdbath", 160, "A stone bath for a little bluebird"],
	["vane", "Weather vane", 210, "A golden fish turns in the wind"],
	["beds", "Extra berry bed", 340, "Raised bed • +2 berries per harvest"]
]
const ITEMS = [
	[],
	[
		["plain", "Classic Float", 0, "A red and cream float for fishing without a special effect."],
		["fly", "Firefly", 40, "Fish bite 40% sooner. Great for quick trips before supper."],
		[
			"clover",
			"Clover Spoon",
			135,
			"Adds 20 percentage points to your chance of rerolling a duplicate for a new species."
		],
		[
			"pearl",
			"Pearl Shell",
			210,
			"Lose progress 20% more slowly when you slip outside the green band."
		],
		["gold", "Gold Minnow", 325, "Fish caught with this lure sell for 15% more."],
		["storm", "Storm Squid", 480, "Fish move 15% faster. Land one and it sells for 35% more."]
	],
	[
		["yellow", "Rainy Day", 0, "Your sunny yellow coat and trusty daisy hat."],
		[
			"frog",
			"Lily Hopper",
			55,
			"A green raincoat and a frog hat with two extra eyes to watch the water."
		],
		["berry", "Strawberry", 90, "A berry-red coat with a leafy cap and golden seeds."],
		["bunny", "Lilac Bunny", 150, "A lavender coat with floppy pink ears poking out of the hat."],
		["cat", "Midnight Cat", 230, "A midnight blue coat and pointed ears with rosy pink tips."],
		["bee", "Honey Bee", 320, "A honey-striped hat, fuzzy antennae and a warm golden coat."]
	],
	[
		["solo", "Solo Trip", 0, "Keep the cooler seat free. Your buddies will be waiting here."],
		["duck", "Puddle", 65, "A little duckling who cheers every time you hook a fish."],
		["kitten", "Marmalade", 125, "A ginger kitten with a cream muzzle. Loves a front-row seat."],
		["toad", "Sprout", 185, "A tiny green frog who hops along when you get a bite."],
		["seal", "Snowdrop", 280, "A fluffy white seal pup who rides along on your cooler."],
		["penguin", "Pebble", 420, "A pocket-sized penguin who dreams of sailing the deep waters."]
	]
]


static func item(tab: int, index: int) -> Dictionary:
	if tab == GEAR:
		var tier := index % 3 + 1
		var kind := "rod" if index < 3 else "boat"
		return {"key": kind, "tier": tier, "name": RODS[tier] if index < 3 else BOATS[tier]}
	var row: Array = ITEMS[tab][index]
	return {"key": row[0], "name": row[1], "price": row[2], "description": row[3]}


static func index_of(tab: int, key: String) -> int:
	for n in range(ITEMS[tab].size()):
		if ITEMS[tab][n][0] == key:
			return n
	return 0


static func home_item(key: String) -> Dictionary:
	for row in HOME:
		if row[0] == key:
			return {"key": row[0], "name": row[1], "price": row[2], "description": row[3]}
	return {}
