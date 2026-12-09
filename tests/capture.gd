extends SceneTree
var game
func _initialize() -> void:
	call_deferred("run")
func shot(name: String) -> void:
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/private/tmp/pomi-"+name+".png")
func run() -> void:
	game = load("res://main.tscn").instantiate()
	game.persistence_enabled = false
	root.add_child(game)
	await create_timer(1).timeout
	await shot("menu")
	game.begin_chapter(1)
	game.transition_time = 1.5
	await shot("chapter")
	game.mode = "play"
	game.flags = {"mirror":true,"cabinet":true,"kitten":true,"crank":true}
	game.role = 1
	game.human_x = 1190
	game.cat_x = 1450
	game.camera_x = 790
	await shot("cooperation")
	game.say([["林澈", "你是想让我帮忙救它……姐姐是不是也这样帮过你？"]])
	await shot("dialogue")
	game.begin_chapter(2)
	game.mode = "play"
	game.flags = {"mirror":true,"prints":true,"reflection":true}
	game.role = 1
	game.cat_x = 1350
	game.human_x = 1110
	game.camera_x = 600
	await shot("investigation")
	game.effects.stop()
	game.queue_free()
	game = null
	await create_timer(0.25).timeout
	quit()
