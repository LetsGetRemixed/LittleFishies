extends SceneTree
var game
func _initialize(): run.call_deferred()

func snap(name:String):
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("TEMP").path_join("lil-"+name+".png"))

func run():
	game=load("res://main.tscn").instantiate()
	game.tests=true
	root.add_child(game)
	game.open("water")
	await snap("outings")
	game.show_journal()
	await snap("journal")
	game.journal.choose(false)
	for j in 35: game.lake._process(.04)
	await snap("flock")
	game.river.pos=game.outings.location(0,0)
	game.river.heading=PI/2
	await snap("pickup")
	game.river.pos=game.outings.location(0,4)
	await snap("bottle")
	game.show_journal()
	game.journal.choose(true)
	await snap("puzzle")
	game.journal.hint()
	game.journal.hint()
	await snap("hint")
	for j in 25:
		if game.journal.puzzle.complete:break
		game.journal.hint()
	for j in 30: await process_frame
	await snap("prize")
	game.close_journal()
	for i in [1,2]:
		game.river.pos=game.outings.location(0,i)
		for k in 4: await process_frame
	for k in 26:
		game.friends.update(.04)
		game.lake._process(.04)
	await snap("parade")
	game.show_journal()
	game.d.boat=3
	for i in 4:
		var rec:Dictionary=game.outings.record(i)
		rec.maps=3
		game.outings.save_record(i,rec)
	game.journal.show_area(0)
	await snap("pins")
	quit()

