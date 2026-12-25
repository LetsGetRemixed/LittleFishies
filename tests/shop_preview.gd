extends SceneTree
var game


func _initialize():
	run.call_deferred()


func shot(title: String):
	for i in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(
		OS.get_environment("TEMP").path_join("lil-" + title + ".png")
	)


func run():
	game = load("res://main.tscn").instantiate()
	game.tests = true
	root.add_child(game)
	game.open("shop")
	var shop = game.ui.get_child(0)
	await shot("counter")
	shop.gift()
	await shot("present")
	game.d.coins = 1000
	for id in [0, 5, 10, 30, 40, 60, 61, 120, 121, 122, 123]:
		game.game.land(
			{"id": id, "price": 18, "weight": .4, "length": 21.5, "stars": 4 if id < 60 else 3}
		)
	for tab in range(4):
		shop.choose(tab, [5, 2, 3, 2][tab])
		await shot("shelf" + str(tab))
	game.hooked = {"id": 124, "price": 21, "weight": .42, "length": 24.0, "stars": 5}
	var before = game.game.milestones()
	game.first = game.game.land(game.hooked)
	game.open("caught")
	game.ui.show_unlocks(game.game.newly_unlocked(before))
	await shot("unlock-notice")
	game.open("shop")
	shop = game.ui.shop_view
	shop.purchase()
	await shot("equipped")
	for id in range(62, 66):
		game.game.land({"id": id, "price": 20, "weight": .3, "length": 21.0, "stars": 3})
	shop.choose(2, 3)
	shop.preview()
	await shot("try")
	shop.leave_preview()
	game.open("water")
	for i in range(1, 6):
		for tab in range(1, 4):
			game.d[Stock.SLOTS[tab]] = Stock.item(tab, i).key
		game.open("water", true)
		await shot("look" + str(i))
	quit()


const Stock = preload("res://stock.gd")
