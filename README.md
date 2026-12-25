# lil fishies

A cozy 3D fishing game for Godot 4.7.1. Collect 240 species across four fishing spots, trade your catch for better gear, and return to your cottage before bedtime.

![A yellow-coated fisher in a wooden skiff on Willow Cove](docs/willow-cove.png)

## Play

On this Windows PC, double-click **Play Lil Fishies.cmd**. The launcher checks the Downloads folder for Godot 4.7.1 and then looks for `godot.exe` on PATH. It imports assets on first launch.

To edit the game, import **project.godot** into Godot and press **F5**. The main scene builds the lake, models and interface at runtime. Use the Remote scene tree while playing to inspect them. No add-ons or network connection are required.

## Your first day

1. Click **Cast line** or press **Space**. Wait for the bobber to dip and an exclamation mark to appear.
2. Click or press **Space** to hook the fish. Hold the left mouse button or Space to move your marker right. Release to drift left. Follow the moving green band to fill the catch bar.
3. Check the **Book** for your new entry. Each species gets an illustration, a discovery day, a catch count, and a best catch. Stars compare both length and weight with typical specimens of the same species.
4. Open **Basket** to sell one fish or the whole catch. Your book keeps its records. Buy rods for larger catches and faster reeling, or save up for boats to unlock deeper fishing spots.
5. Visit **Home** and pick berry bait. Each baited cast improves size and the odds of finding an undiscovered species. Switch bait off to save it for later. Change your roof and shutters for free, or spend coins on a larger garden, a porch and a lookout. Each upgrade adds two berries per harvest.
6. Time starts at 7 AM. Each cast costs an hour, even if canceled. At 7 PM you return home. Sleep to refresh the garden and begin another day at Willow Cove. Unsold fish and unused bait carry over.

For leisurely play, turn on **Auto-hook and reel** in the menu. You still choose when and where to cast.

## Pip's Tackle Shop

![Pip the otter at the shop counter](docs/shop.png)

Press **S** to browse. Select a card to see its price, effects and any prerequisites. Claim a free daily gift of coins and berries once per in-game day. **Sell fish** opens the basket and returns you to the same shelf when you close it.

- **Gear** shows all three rod and boat upgrades. Buy each in order.
- **Lures** are permanent. Equip one at a time. Click its name above the water to change it. The bobber color reflects the equipped lure.
- **Outfits** include five new hats with matching coats. **Boat buddies** ride on the cooler and hop when the fish bites. These are cosmetic.
- Choose **Preview on boat** to try an unlocked outfit or buddy before buying. The arrows cycle through unlocked items. Press Esc to go back. Purchases equip immediately. Switching between owned items is free.

### Outfit and buddy milestones

Select a locked card to see your progress. Completing the goal reveals the picture, enables the free preview and unlocks the item for purchase at its listed price. Past catches count even if you sold them. You keep everything you already own.

| Outfit | Goal | Boat buddy | Goal |
| --- | --- | --- | --- |
| Lily Hopper | Discover 3 Willow Cove species | Puddle | Land 5 fish, including repeats |
| Strawberry | Upgrade the cottage once | Marmalade | Discover 12 species |
| Lilac Bunny | Discover 6 Sunset Shoals species | Sprout | Catch all 6 movement styles |
| Midnight Cat | Discover 8 Moonlit Reef species | Snowdrop | Earn at least 4 stars on 10 species |
| Honey Bee | Earn 5 stars on 5 species | Pebble | Discover 10 Starfall Deep species |

![Pip's shop showing progress toward Lilac Bunny](docs/unlocks.png)

### Lure effects

| Lure | Effect |
| --- | --- |
| Firefly | Cuts the wait for a bite by 40% |
| Clover Spoon | Adds 20 percentage points to the chance of replacing a duplicate with an undiscovered species |
| Pearl Shell | Reduces progress loss outside the green band by 20% |
| Gold Minnow | Raises the value of fish caught with it by 15% |
| Storm Squid | Increases fish movement speed by 15% and catch value by 35% |

<details>
<summary>Show an unlocked outfit and boat buddy in the preview</summary>

![Previewing the Lilac Bunny outfit with Marmalade the kitten](docs/preview-outfit.png)

</details>

## Reading the fish

![Tracking a hooked fish with the moving green band](docs/fishing.png)

The fish turns to face its next move. Watch the arrow and start braking before you reach the far edge of the band. A brief miss costs no progress, but staying outside drains the catch bar. Emptying it or pinning the marker at either end for too long loses the fish.

| Style | What to expect |
| --- | --- |
| Glider | Slow, broad sweeps with room to adjust |
| Darter | Two quick moves, then a pause |
| Diver | A fast pull left and a slower return |
| Runner | Long runs with little time between turns |
| Weaver | Short reversals mixed into wider swings |
| Surger | A burst to the right, then a slower retreat |

Deeper waters and higher-star catches mean faster fish and narrower bands. Rod upgrades widen the band and speed up reeling. Manual catches show the percentage of the fight spent on target. The book records each species' style.

| Key | Action |
| --- | --- |
| Space or left mouse | Cast, hook, hold to pull |
| B / I | Book / basket |
| M / S / H | Travel / shop / home |
| Esc | Menu, back, or cancel the cast |
| F11 | Toggle fullscreen |

![Crystal outcrops and the aurora over Starfall Deep](docs/starfall-deep.png)

## Progress

The game saves locally after each change. On Windows, the file is `%APPDATA%\Godot\app_userdata\lil fishies\fishing.save`. The previous save is retained as `fishing.save.bak`. A cast spends its hour and bait when it begins. Closing the game mid-cast does not award the fish.

![An upgraded cottage at sunset](docs/cottage.png)

## Project map

- **main.gd** handles input, audio, and the fishing sequence.
- **progress.gd** handles game time, sales, upgrades, garden and saves.
- **stock.gd** lists shop items and prices. **ui/shop.gd** builds the shelves and try-on view. See [shop artwork](docs/shop-art.md) for the illustration credits.
- **fish/catalog.gd** defines the 240 species, discovery odds, size, weight, stars and price. Species IDs are persistent, so keep their ordering stable.
- **fish/fight.gd** handles fish behavior, rod handling, catch progress and escape conditions.
- **fish/portrait.gd** draws fish from 24 body types, fins, markings and color palettes.
- **world/** contains the 3D scenery, character, boat, fish leap, cottage and shaders.
- **ui/** contains the HUD, book, shop, basket, settings and home controls.
- **art/** includes original SVG icons, lake ambience and fishing effects generated with Sound, plus Nunito and Lilita One under their included SIL Open Font Licenses.

## Tests

Run these from the project folder using the Godot console executable. The examples assume it is on PATH as `godot`. Tests use isolated state and leave the player's save untouched.

```sh
godot --headless --import
godot --headless --script res://tests/playthrough.gd
godot --headless --script res://tests/controls.gd
godot --headless --script res://tests/fights.gd
godot --headless --script res://tests/shop.gd
godot --script res://tests/preview.gd
```

The playthrough checks progression, collection completion, and saving and reloading. The controls test sends mouse and keyboard events through Godot. The preview script requires a graphics display and writes screenshots to the Windows temporary folder.
