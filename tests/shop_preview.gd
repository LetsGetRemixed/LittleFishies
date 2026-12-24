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
	for tab in range(4):
		shop.choose(tab, [5, 2, 3, 2][tab])
		await shot("shelf" + str(tab))
	shop.purchase()
	await shot("equipped")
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
