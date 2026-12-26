extends SceneTree
const Review := preload("res://scripts/world/landmarks/review.gd")


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var game := Review.new()
	root.add_child(game)
	game.visit(2)
	game.set_physics_process(false)
	game.child.process_mode = Node.PROCESS_MODE_DISABLED
	game.caption.hide()
	game.subtitle.hide()
	var camera := game.child.camera
	camera.global_position = Vector3(-21, 1.4, 119)
	camera.look_at(Vector3(-22, 2.5, 83))
	for hour in [8, 18, 20, 32]:
		game.encounter.clock.set_to(hour * 60)
		game._light_visit()
		var night: bool = hour == 20
		if game.site.lamps.size() != 3 or game.site.glass.emission_enabled != night:
			push_error("Lamp state at hour %d" % hour)
			quit(1)
			return
		for lamp in game.site.lamps:
			if lamp.visible != night or (lamp.light_energy > 0) != night:
				quit(1)
				return
		if "capture" in OS.get_cmdline_user_args():
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("/tmp/amritsar-%d.png" % hour)
	print("Amritsar morning, evening, night and next morning passed.")
	quit()
