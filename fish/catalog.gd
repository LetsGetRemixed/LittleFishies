extends RefCounted
## Species IDs are permanent save keys. Each group of five shares an anatomy.
## The order within a group runs from the smallest species to the largest.

enum { MINNOW, TROUT, SUNFISH, PERCH, CARP, PIKE, CATFISH, VEIL, EEL, TUNA,
	SHARK, PUFFER, ANGEL, SAIL, ANGLER, BILL, FLYER, DRAGON, LANTERN, GOBY,
	WRASSE, LION, BANNER, OAR }
enum { ORANGE, MINT, ROSE, BLUE, CREAM, GOLD, GREEN, LILAC, RED, CYAN,
	VIOLET, INDIGO, WHITE, PLUM, PEACH, NAVY }
enum { DOT, BAR, LINE, PATCH, STAR, SCALE, EYE, DIAMOND, TIGER }

const FAMILIES := [
	# Willow Cove
	[MINNOW, 14,
		["Buttercup Minnow", GOLD, DOT, "Hides among fallen petals until the wind dies down."],
		["Glassfin", CYAN, LINE, "Almost invisible except for a sliver of blue."],
		["Cherry Dace", RED, SCALE, "Swims upstream when the cherries ripen."],
		["Pebble Shiner", CREAM, DIAMOND, "Each school has a favorite patch of gravel."],
		["Thimbletail", LILAC, EYE, "Stitches little circles into the shallows."]],
	[SUNFISH, 21,
		["Peach Button", PEACH, DOT, "Sleeps upright between two lily stems."],
		["Picnic Bream", GREEN, BAR, "Knows exactly where the bread crumbs fall."],
		["Penny Sunfish", ORANGE, SCALE, "Often mistaken for a coin in the water."],
		["Lily Bluegill", BLUE, EYE, "Guards the shade of a single lily pad."],
		["Honeycomb", GOLD, DIAMOND, "Warms its broad sides in a patch of sunshine."]],
	[TROUT, 34,
		["Brook Confetti", MINT, DOT, "Leaps at the first raindrop of a shower."],
		["Cider Trout", ORANGE, PATCH, "Lingers under the old apple trees."],
		["Ribbon Char", ROSE, LINE, "A pink streak gives away its hiding place."],
		["Dusk Trout", INDIGO, STAR, "Its spots brighten when the swallows appear."],
		["Freckled Salmon", RED, DOT, "Returns to the same bend every spring."]],
	[PERCH, 26,
		["Acorn Perch", CREAM, BAR, "Rolls acorn caps around with its nose."],
		["Sunbeam Bass", GOLD, LINE, "Darts from shadow to shadow at noon."],
		["Rosemary Ruffe", GREEN, TIGER, "Its sharp little fins resemble rosemary leaves."],
		["Maple Bass", RED, PATCH, "Turns the color of autumn long before the trees."],
		["Hearth Perch", ORANGE, DIAMOND, "Circles the reflections of cottage lamps."]],
	[CARP, 37,
		["Tea Leaf Carp", GREEN, SCALE, "Sips at the surface on misty mornings."],
		["Marmalade", ORANGE, PATCH, "A very sticky friend to anyone with snacks."],
		["Ginger Koi", GOLD, BAR, "Follows the warm currents from a hidden spring."],
		["Inkstone Carp", NAVY, SCALE, "Leaves little clouds of black silt in its wake."],
		["Paper Lantern", WHITE, PATCH, "Drifts downstream like a festival lantern."]],
	[GOBY, 15,
		["Biscuit Goby", CREAM, DOT, "Crumbles a sandcastle to make its bed."],
		["Reed Skipper", GREEN, LINE, "Bounces between reeds on its sturdy fins."],
		["Plum Sculpin", PLUM, PATCH, "Looks rather cross when woken from a nap."],
		["Pumpkin Chub", ORANGE, BAR, "Patrols the shallows in a little orange squad."],
		["Puddle Hopper", CYAN, EYE, "A champion jumper on rainy afternoons."]],
	[CATFISH, 40,
		["Moss Whisker", GREEN, DOT, "Its whiskers tickle snails out of their shells."],
		["Stone Loach", CREAM, TIGER, "Wedges itself under a stone for a good rest."],
		["Milk Cap Cat", WHITE, PATCH, "A pale mushroom shape in the soft mud."],
		["Blackberry Cat", PLUM, DOT, "Searches for berries below the brambles."],
		["Old Mustache", NAVY, LINE, "Can feel a mayfly land halfway across the cove."]],
	[VEIL, 22,
		["Sakura Fantail", ROSE, PATCH, "Folds its fins like a flower at night."],
		["Custard Veil", GOLD, SCALE, "Wobbles gently even in perfectly still water."],
		["Silk Tassel", RED, LINE, "Threads the reeds without a single snag."],
		["Porcelain Koi", BLUE, PATCH, "No two have the same brushstrokes."],
		["Wedding Lace", WHITE, STAR, "Pairs dance whenever distant bells ring."]],
	[PIKE, 50,
		["Cattail Needle", GREEN, LINE, "Stands on its tail among the rushes."],
		["Mudlark Gar", CREAM, DOT, "Burrows snout first when it hears a splash."],
		["Fox Pike", ORANGE, TIGER, "Creeps up on prey behind floating twigs."],
		["Silver Pickerel", CYAN, DIAMOND, "Shines like a spoon in the morning light."],
		["Willow Pike", MINT, BAR, "As still and patient as the old willow."]],
	[EEL, 43,
		["Shoelace Eel", CREAM, LINE, "Unties its own knots surprisingly well."],
		["Bramble Eel", PLUM, TIGER, "Weaves through the prickliest roots."],
		["Duckweed Rope", GREEN, DOT, "Wears a crown of tiny green leaves."],
		["Raindrop Eel", BLUE, EYE, "Climbs wet stones in a summer downpour."],
		["Cinnamon Coil", ORANGE, DIAMOND, "Spirals into a bun for its afternoon nap."]],
	[MINNOW, 19,
		["Little Comet", RED, LINE, "Races its own reflection at sunrise."],
		["Mint Drop", MINT, EYE, "A tiny splash of color in the cold springs."],
		["Wheatfin", GOLD, SCALE, "Gathers in golden sheaves under the pier."],
		["Orchid Shiner", VIOLET, BAR, "Stays close to the wildflowers on the bank."],
		["Poppy Sprat", ROSE, DOT, "Sprinkles pink specks through the clear water."]],
	[CARP, 55,
		["Quiltback", ROSE, DIAMOND, "The softest blanket in the pond."],
		["Bonsai Carp", MINT, PATCH, "Tends a garden of algae around its rock."],
		["Kingfisher Koi", CYAN, LINE, "Flashes blue to startle birds overhead."],
		["Copper Mirror", ORANGE, SCALE, "Each scale holds a tiny sunset."],
		["Wishing Carp", GOLD, STAR, "A favorite of children with pennies to spare."]],
	# Sunset Shoals
	[GOBY, 21,
		["Shell Button", PEACH, EYE, "Collects shell halves for little sunshades."],
		["Saltwater Taffy", ROSE, LINE, "Stretches out in the warm tide pools."],
		["Crabapple Goby", RED, DOT, "Shares its burrow with a tiny red crab."],
		["Sandcastle", GOLD, BAR, "Builds a fresh rampart at every low tide."],
		["Foam Skipper", WHITE, PATCH, "Pops out of the surf with a mouthful of foam."]],
	[WRASSE, 29,
		["Paint Pot", ORANGE, PATCH, "Paints the tide pools with orange flashes."],
		["Palm Leaf", GREEN, LINE, "Sways like a palm frond just beneath the waves."],
		["Hammock Wrasse", MINT, DIAMOND, "Slings a bed between two strands of kelp."],
		["Fandango", RED, TIGER, "Dances sideways to impress its neighbors."],
		["Lagoon Parrot", CYAN, SCALE, "Grinds broken shells into silky sand."]],
	[PUFFER, 23,
		["Marshmallow", WHITE, DOT, "Puffs up whenever someone sneezes."],
		["Dandelion Puff", GOLD, STAR, "Drifts wherever the sea breeze takes it."],
		["Beach Ball", RED, BAR, "Bobs along the edge of the swimming beach."],
		["Coconut Puffer", CREAM, EYE, "Two big spots keep hungry gulls guessing."],
		["Pineapple Puff", GREEN, DIAMOND, "Prickly outside and surprisingly shy."]],
	[FLYER, 28,
		["Kitefin", GOLD, DIAMOND, "A yellow kite without a string."],
		["Surf Swallow", BLUE, LINE, "Catches a lift from the breaking waves."],
		["Fruit Bat", PLUM, PATCH, "Flies at dusk with a belly full of fruit."],
		["Breeze Glider", WHITE, SCALE, "Can glide from one boat to the next."],
		["Apricot Wing", PEACH, EYE, "Traces peach ribbons across the horizon."]],
	[TUNA, 47,
		["Skipjack Plum", PLUM, LINE, "Skips the last wave and dives for shelter."],
		["Mackerel Sky", CYAN, TIGER, "Its markings foretell a change in weather."],
		["Sunset Bonito", ORANGE, BAR, "Chases the sun all the way out to sea."],
		["Lemon Jack", GOLD, DOT, "Leaves a yellow blur beneath the bow."],
		["Cobalt Runner", BLUE, SCALE, "Outpaces the quickest boats in the harbor."]],
	[PERCH, 43,
		["Paprika Bass", RED, DOT, "Its fiery freckles spread with age."],
		["Golden Snapper", GOLD, SCALE, "Cracks open clams with a cheerful snap."],
		["Sea Grape", LILAC, EYE, "Takes shelter in the waving sea grapes."],
		["Compass Bass", NAVY, STAR, "Always faces north when it falls asleep."],
		["Rum Barrel", PLUM, BAR, "Rolls with the waves beside the old wreck."]],
	[BILL, 69,
		["Sewing Needle", WHITE, LINE, "Noses through nets without tangling a thread."],
		["Lime Skewer", MINT, DOT, "Loves the little shrimp under the pier."],
		["Sundial Gar", GOLD, BAR, "Points its bill toward the setting sun."],
		["Rose Thorn", ROSE, TIGER, "Pokes at drifting flower petals."],
		["Sapphire Lance", BLUE, DIAMOND, "Splits a wave neatly in two."]],
	[SHARK, 81,
		["Cookie Shark", CREAM, DOT, "Leaves tiny crescent bites in driftwood."],
		["Sandal Shark", PEACH, PATCH, "A notorious thief of unattended sandals."],
		["Bamboo Pup", GREEN, BAR, "Rests inside discarded bamboo traps."],
		["Tide Tiger", ORANGE, TIGER, "Stripes ripple like shadows in the surf."],
		["Blue Sandbar", CYAN, LINE, "Traces the shoreline just beyond the breakers."]],
	[SAIL, 76,
		["Spinnaker", RED, SCALE, "Spreads its sail on a following breeze."],
		["Candy Flag", ROSE, LINE, "A cheerful welcome at the harbor mouth."],
		["Sunspot Sail", GOLD, EYE, "Tilts its sail to catch the morning warmth."],
		["Regatta", WHITE, DIAMOND, "Always first over the finish line."],
		["Dawn Marlin", INDIGO, BAR, "Sails home as the first light breaks."]],
	[ANGEL, 26,
		["Lemon Tart", GOLD, PATCH, "Chases its friends in little yellow loops."],
		["Cabana Angel", ORANGE, BAR, "Stripes match the umbrellas on the shore."],
		["Sherbet Disc", PEACH, LINE, "Melts into the colors of a sunset."],
		["Seashell Angel", LILAC, SCALE, "Picks the prettiest shells for a nest."],
		["Sun Kiss", ROSE, STAR, "Greets the evening sky with a tiny kiss."]],
	[EEL, 72,
		["Sandy Ribbon", GOLD, LINE, "Buries everything except its nose in sand."],
		["Garden Eel", MINT, BAR, "Grows in a meadow of swaying little heads."],
		["Pepper Moray", RED, DOT, "Guards the spiciest crevice on the shoal."],
		["Sunbather", PEACH, PATCH, "Reluctant to leave a warm flat rock."],
		["Tidepool Snake", NAVY, TIGER, "Slips into a new pool with each wave."]],
	[TROUT, 46,
		["Sea Peach", PEACH, PATCH, "Lingers where warm streams meet the sea."],
		["Shore Char", GREEN, LINE, "Hunts small crabs between the rocks."],
		["Coral Trout", RED, EYE, "Its first spots appear after a year at sea."],
		["Driftwood", CREAM, TIGER, "Floats on one side to fool its lunch."],
		["Sunberry Salmon", GOLD, DOT, "A golden visitor from the northern rivers."]],
	# Moonlit Reef
	[BANNER, 36,
		["Pennant", GOLD, BAR, "Marks the edge of the reef for passing boats."],
		["Purple Sash", VIOLET, LINE, "Shimmers as it bows between the corals."],
		["Black Tie", NAVY, DIAMOND, "Arrives at every gathering dressed for dinner."],
		["Harlequin", RED, PATCH, "Darts about in a bright patchwork coat."],
		["Moon Banner", WHITE, EYE, "Raises a white flag at the rising moon."]],
	[LION, 42,
		["Pin Cushion", PEACH, DOT, "Its soft colors hide a very sharp secret."],
		["Peppermint Lion", RED, BAR, "Fans the water with candy-striped fins."],
		["Twilight Mane", INDIGO, SCALE, "Spreads a dark ruff in the fading light."],
		["Briar Crown", ROSE, LINE, "Every rose on the reef has its thorns."],
		["Emperor Lion", GOLD, TIGER, "The whole reef gives this one room to pass."]],
	[ANGEL, 33,
		["Bluebell", BLUE, DOT, "Hovers in a little garden of blue corals."],
		["Orchid Angel", VIOLET, PATCH, "Blossoms of purple ripple along its back."],
		["Pearl Disc", WHITE, SCALE, "A glimmer of pearl in the oyster beds."],
		["Moon Moth", INDIGO, EYE, "Drawn to the brightest light on the reef."],
		["Jade Angel", MINT, DIAMOND, "Polishes its scales against the smooth rocks."]],
	[WRASSE, 51,
		["Bubblegum", ROSE, DOT, "Blows bubbles out of both gills at once."],
		["Cleaner Sprite", BLUE, LINE, "Scrubs the scales of sleepy neighbors."],
		["Grape Crush", PLUM, TIGER, "Crushes shells with a satisfying crunch."],
		["Opal Parrot", LILAC, SCALE, "Flashes a new color with every turn."],
		["Jigsaw Wrasse", GREEN, PATCH, "Fits into the most unlikely crevices."]],
	[PUFFER, 32,
		["Polka Puff", NAVY, DOT, "Its dots drift apart when it gets excited."],
		["Moon Cake", CREAM, DIAMOND, "Roundest on the night of the harvest moon."],
		["Sea Urchin", PLUM, STAR, "Imitates a prickly neighbor when cornered."],
		["Bumble Puff", GOLD, BAR, "Buzzes from anemone to anemone."],
		["Cloudberry", LILAC, PATCH, "Looks like a tiny cloud caught underwater."]],
	[VEIL, 32,
		["Tutu", PEACH, SCALE, "Pirouettes in the gentlest currents."],
		["Aurora Veil", MINT, LINE, "Its silken tail trails curtains of light."],
		["Velvet Ribbon", PLUM, BAR, "Wraps a soft ribbon around a coral branch."],
		["Firework", ORANGE, STAR, "Bursts into color when a friend swims by."],
		["Peacock Fan", CYAN, EYE, "Spreads its tail to claim the best perch."]],
	[EEL, 95,
		["Zebra Lace", WHITE, BAR, "Counts its stripes to fall asleep."],
		["Reef Python", VIOLET, DIAMOND, "Loops through a dozen coral arches at once."],
		["Ink Ribbon", INDIGO, LINE, "Draws a flowing line through the reef."],
		["Jade Moray", GREEN, EYE, "A pair of green eyes in a dark cave."],
		["Starry Serpent", CYAN, STAR, "A string of lights in the moonlit water."]],
	[SHARK, 113,
		["Dapple Nurse", GOLD, DOT, "Naps beneath a canopy of soft coral."],
		["Coral Cat", ROSE, BAR, "Stalks the sandy paths between the coral."],
		["Night Watch", NAVY, LINE, "Patrols the same route every evening."],
		["Checkers", LILAC, DIAMOND, "Plays hide and seek among the anemones."],
		["Waxing Moon", WHITE, STAR, "A pale crescent gliding over the reef."]],
	[FLYER, 42,
		["Glasswing", CYAN, SCALE, "Catches the moonlight on its delicate fins."],
		["Swallowtail", NAVY, EYE, "Swoops over the reef at high tide."],
		["Night Kite", INDIGO, BAR, "Glides on a breeze while the world sleeps."],
		["Lavender Finch", LILAC, DOT, "Flocks in lilac clouds above the waves."],
		["Starling", VIOLET, STAR, "Hundreds turn together like a single bird."]],
	[GOBY, 27,
		["Anemone Bean", ORANGE, TIGER, "A tiny tenant with a very wiggly home."],
		["Mushroom Goby", RED, PATCH, "Perches on a coral cap like a little hat."],
		["Watchman", GOLD, EYE, "Warns its shrimp roommate of passing sharks."],
		["Marble Goby", BLUE, DIAMOND, "Rolls smooth pebbles to the mouth of its den."],
		["Moon Hopper", WHITE, STAR, "Jumps at the moon and lands in the sand."]],
	[SAIL, 97,
		["Violet Crest", VIOLET, BAR, "Its fin glows purple in the last light."],
		["Wind Rose", ROSE, EYE, "Finds a breeze even on still evenings."],
		["Blue Horizon", CYAN, LINE, "Often seen racing beyond the reef."],
		["Lunar Sail", WHITE, STAR, "Catches moonbeams in its billowing sail."],
		["Midnight Racer", NAVY, TIGER, "Crosses the reef in the blink of an eye."]],
	[LANTERN, 31,
		["Firefly", GOLD, DOT, "Blinks hello to the lights on shore."],
		["Glow Drop", MINT, EYE, "A single bright drop in a sea of blue."],
		["Plum Lantern", PLUM, LINE, "Gathers in clusters like a string of lanterns."],
		["Neon Tetra", BLUE, BAR, "Pulses in time with its school."],
		["Starlight Sprat", INDIGO, STAR, "Maps the constellations on its little sides."]],
	# Starfall Deep
	[ANGLER, 38,
		["Reading Light", GOLD, DOT, "Keeps a warm lamp lit until very late."],
		["Rosebud Angler", ROSE, PATCH, "Dangles a little pink bud in the darkness."],
		["Night Porter", NAVY, SCALE, "Guides travelers through a sunken doorway."],
		["Glowberry", VIOLET, EYE, "Waves a tempting berry just out of reach."],
		["Wisp Keeper", MINT, STAR, "Follows a light that is always a step ahead."]],
	[DRAGON, 71,
		["Ember Drake", RED, DOT, "Glides through clouds of hot spring bubbles."],
		["Jade Dragon", GREEN, SCALE, "Leaves an emerald trail in the darkness."],
		["Storm Ribbon", BLUE, TIGER, "Zigzags like lightning through the deep."],
		["Cloud Serpent", WHITE, LINE, "Slips through billows of pale sea snow."],
		["Imperial Drake", PLUM, DIAMOND, "A royal visitor from the trench below."]],
	[OAR, 161,
		["Silver Thread", WHITE, LINE, "A thread of silver from a sailor's tale."],
		["Crimson Oar", RED, BAR, "Rows through the deep with a single red fin."],
		["Silk Road", GOLD, DIAMOND, "Travels farther than any merchant ship."],
		["Comet Train", CYAN, STAR, "Its tail arrives long after its head."],
		["Horizon Eel", INDIGO, DOT, "A long blue line where the light runs out."]],
	[LANTERN, 40,
		["Signal Lamp", ORANGE, LINE, "Flickers twice to call the rest of its school."],
		["Lost Button", CREAM, EYE, "Glows like a tiny pearl on a dark coat."],
		["Prism Fish", LILAC, DIAMOND, "Splits the faintest light into a rainbow."],
		["Magenta Flare", ROSE, TIGER, "A flash of pink sends its rivals scattering."],
		["Little Dipper", NAVY, STAR, "Seven bright friends are never far away."]],
	[SHARK, 144,
		["Ghost Hound", WHITE, PATCH, "Slips between shipwrecks without a sound."],
		["Thresher Plum", PLUM, LINE, "Stirs a cloud of plankton with one tail flick."],
		["Soot Shark", NAVY, DOT, "Camouflaged against black volcanic sand."],
		["Glacier Shark", BLUE, BAR, "Rides a chilly current from the far north."],
		["Galaxy Whale", INDIGO, STAR, "Carries a whole night sky on its broad back."]],
	[BILL, 119,
		["Glass Rapier", CYAN, BAR, "The tip of its bill is almost transparent."],
		["Flame Saber", RED, LINE, "Cuts a red streak across the vents."],
		["Shooting Star", VIOLET, STAR, "Look away for a second and it is gone."],
		["Deep Compass", NAVY, EYE, "Points to a treasure only it can find."],
		["Ivory Sword", WHITE, SCALE, "An old knight of the underwater canyons."]],
	[CATFISH, 77,
		["Velvet Mouse", LILAC, DOT, "Scurries between stones on the seabed."],
		["Smoke Whisker", INDIGO, TIGER, "Its whiskers curl like chimney smoke."],
		["Dowsing Cat", GOLD, LINE, "Hunts for buried coins in old wrecks."],
		["Star Beard", CYAN, STAR, "Sifts through the sparkling sea snow."],
		["Dream Eater", VIOLET, EYE, "Hums a lullaby as the last light fades."]],
	[TUNA, 109,
		["Meteor Jack", ORANGE, STAR, "Dives headfirst into the dark."],
		["Polar Runner", MINT, LINE, "Follows the coldest current it can find."],
		["Obsidian Tuna", NAVY, SCALE, "A shard of volcanic glass come to life."],
		["Blue Giant", BLUE, DIAMOND, "Its wake rocks even the biggest boats."],
		["Red Eclipse", RED, PATCH, "Swallows a school of glowing plankton whole."]],
	[PUFFER, 54,
		["Truffle Puff", PLUM, DOT, "Sniffs out tiny treats beneath the silt."],
		["Snow Globe", WHITE, STAR, "Stirs up a flurry with its little fins."],
		["Blue Marble", CYAN, PATCH, "A pocket-sized ocean on a round belly."],
		["Orbit", INDIGO, LINE, "Circles one rock for days at a time."],
		["Dark Matter", NAVY, EYE, "Much heavier than it looks."]],
	[LION, 59,
		["Frost Crown", WHITE, SCALE, "Each fin catches light like a shard of ice."],
		["Bengal Flame", ORANGE, TIGER, "A bright orange mane among the vents."],
		["Abyssal Rose", PLUM, PATCH, "Unfurls a dozen petals when disturbed."],
		["Northern Lights", MINT, LINE, "Its fins ripple in waves of green."],
		["Supernova", VIOLET, STAR, "A bright burst of light in a silent sea."]],
	[ANGLER, 68,
		["Tiny Lighthouse", CREAM, BAR, "Sweeps a beam over the sunken harbor."],
		["Hot Coal", RED, SCALE, "Its lure burns red without giving off heat."],
		["Frostbite", BLUE, DIAMOND, "A cold blue glow over a very warm smile."],
		["Distant Sun", ORANGE, EYE, "A sunrise for fish that have never seen one."],
		["Wish Catcher", INDIGO, STAR, "Waits below the path of a falling star."]],
	[DRAGON, 151,
		["Sapphire Wyrm", CYAN, DIAMOND, "Guards a hoard of sea glass."],
		["Scarlet Spiral", ROSE, LINE, "Twists like a ribbon around the tallest vents."],
		["Ancient Gold", GOLD, SCALE, "Older than the oldest ship on the seabed."],
		["Void Serpent", NAVY, TIGER, "Leaves a swirl of darkness in its wake."],
		["Starfall Dragon", INDIGO, STAR, "They say its scales become stars at dawn."]]
]

const COUNT := 240
const PER_ZONE := 60

static func get_fish(id: int) -> Dictionary:
	@warning_ignore("integer_division")
	var family: Array = FAMILIES[id / 5]
	var slot := id % 5
	var entry: Array = family[slot + 2]
	@warning_ignore("integer_division")
	var zone := id / PER_ZONE
	return {
		"id": id, "name": entry[0], "zone": zone, "hint": entry[3],
		"shape": family[0], "palette": entry[1], "pattern": entry[2],
		"adult_cm": family[1] * (0.72 + 0.14 * slot)
	}

static func _condition(shape: int) -> float:
	match shape:
		EEL, OAR, DRAGON: return 0.28
		PIKE, BILL, SHARK, MINNOW, FLYER: return 0.86
		PUFFER, SUNFISH, ANGLER, ANGEL, BANNER: return 2.9
		CARP, TUNA, LION, GOBY: return 1.85
	return 1.32

static func roll(zone: int, rod: int, bait: bool, discovered: Dictionary, lure := "plain", hole := -1) -> Dictionary:
	# Some casts draw directly from the remaining species to avoid a long tail
	# when the angler is down to the last few pages in a habitat.
	var first := zone * PER_ZONE
	var id := randi_range(first, first + PER_ZONE - 1)
	# Each pool favors a different third of the local species list.
	if hole >= 0 and randf() < .6:
		id = first + (hole%3)*20 + randi_range(0,19)
	var reroll := (0.68 if bait else 0.33) + (0.20 if lure == "clover" else 0.0)
	if discovered.has(str(id)) and randf() < reroll:
		var unseen: Array[int] = []
		for candidate in range(first, first + PER_ZONE):
			if not discovered.has(str(candidate)):
				unseen.append(candidate)
		if not unseen.is_empty():
			id = unseen.pick_random()
	var species := get_fish(id)
	var adult: float = species.adult_cm
	var condition := _condition(species.shape)
	var growth := 0.6 * randf() + 0.4 * randf() + 0.04 * rod + (0.08 if bait else 0.0)
	# Keep full precision in the book. Round only the numbers shown on screen.
	var length := adult * (0.57 + growth * 0.90)
	var weight := condition * pow(length, 3) * randf_range(0.81, 1.22) / 100000.0
	# Compare both measured values to this species' mature size. A minnow can
	# be a five-star catch just as easily as a marlin.
	var typical_weight := condition * pow(adult, 3) / 100000.0
	var size_score := 0.5 * (length / adult + pow(weight / typical_weight, 1.0 / 3.0))
	var stars := 1
	for threshold in [0.83, 1.02, 1.19, 1.34]:
		if size_score >= threshold:
			stars += 1
	var price := roundi((9.0 + stars * 5 + 5.0 * size_score + id % 5) * (1 << zone))
	if lure == "gold" or lure == "storm":
		price = roundi(price * (1.15 if lure == "gold" else 1.35))
	if hole >= 0:
		price = roundi(price * 1.2)
	return {"id": id, "length": length, "weight": weight, "stars": stars, "price": price}
