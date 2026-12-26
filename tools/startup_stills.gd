extends "res://tools/stills.gd"

func _run() -> void:
	Save.path = "user://startup-test.json"
	Settings.path = "user://startup-test.cfg"
	DirAccess.make_dir_recursive_absolute(folder)
	var start := Time.get_ticks_msec()
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	var stage := 0
	while not game.world_ready and stage<55:
		var now := Time.get_ticks_msec()
		await RenderingServer.frame_post_draw
		var elapsed := Time.get_ticks_msec()-start
		print("Stage ", stage, "  elapsed ", elapsed, " ms  cost ", Time.get_ticks_msec()-now, " ms")
		if stage in [0,7,11]:
			var im := root.get_texture().get_image()
			im.save_png(folder.path_join("start%d.png" % stage))
		stage += 1
	await shot("menu_now")
	game.queue_free()
	await process_frame
	await create_timer(0.2).timeout
	quit()
