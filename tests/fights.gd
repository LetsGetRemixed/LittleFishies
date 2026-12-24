extends SceneTree
## Check all 240 species without loading the world or touching saved games.
const Fight = preload("res://fish/fight.gd")
var errors := 0


func _initialize():
	check_rods()
	for zone in range(4):
		var results := []
		for mode in ["idle", "hold", "middle", "slow", "normal", "expert", "auto"]:
			var wins := 0
			var seconds := 0.0
			for id in range(zone * 60, (zone + 1) * 60):
				var encounter := {"id": id, "stars": 1 + (id * 7) % 5}
				var f := Fight.new(encounter, zone, id + 109)
				var elapsed := 0.0
				var next_input := 0.0
				var held: bool = mode == "hold"
				while elapsed < 40 and not f.escaped and f.progress < 1.0:
					if elapsed >= next_input:
						var reaction := .15
						match mode:
							"middle":
								held = f.marker < .5 - f.velocity * .06
								reaction = .05
							"normal", "expert", "slow":
								reaction = .24 if mode == "slow" else (.10 if mode == "expert" else .17)
								held = f.marker + f.velocity * .105 < f.center + f.fish_speed * .12
						next_input += reaction
					f.advance(1.0 / 30.0, held, mode == "auto")
					elapsed += 1.0 / 30.0
					if f.center < f.width * .5 or f.center > 1.0 - f.width * .5:
						push_error("Target left the track")
						quit(1)
						return
				if f.progress >= 1.0:
					wins += 1
					seconds += elapsed
			results.append("%s %d/60 (%.1fs)" % [mode, wins, seconds / maxi(1, wins)])
			if (
				(mode in ["hold", "idle", "middle"] and wins > 0)
				or (mode in ["auto", "expert"] and wins < 60)
			):
				errors += 1
		print("Zone ", zone, "   ", "  ".join(results))
	print("Fight checks finished with ", errors, " failure(s).")
	quit(errors)


func check_rods():
	# Use identical five-star encounters to isolate the effect of the rod.
	for rod in [0, 3]:
		var wins := 0
		var seconds := 0.0
		for id in range(180, 240):
			var f := Fight.new({"id": id, "stars": 5}, rod, id + 223)
			var easy := Fight.new({"id": id, "stars": 1}, rod, id + 223)
			var elapsed := 0.0
			if easy.width <= f.width:
				errors += 1
			while elapsed < 45 and not f.escaped and f.progress < 1.0:
				var pull := f.marker + .105 * f.velocity < f.center + .12 * f.fish_speed
				f.advance(.10, pull, false)
				elapsed += .1
			if f.progress >= 1:
				wins += 1
				seconds += elapsed
		print(
			(
				"Five-star deep fish with rod %d   %d/60 in %.1fs on average"
				% [rod, wins, seconds / maxi(wins, 1)]
			)
		)
		if wins != 60:
			errors += 1
