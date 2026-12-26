extends SceneTree
## GPU submission counts for fixed midpoint views. Run with a real rendering driver.
const Benchmark := preload("res://scripts/world/landmarks/benchmark.gd")


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Requires a display with 3D rendering enabled.")
		quit(1)
		return
	var probe := Benchmark.new()
	var game := probe.game
	game.automated_camera = true
	root.add_child(game)
	game.set_physics_process(false)
	game.caption.hide()
	for i in probe.VIEWS.size():
		if i % 2 == 0:
			game.visit(i / 2)
			game.child.process_mode = Node.PROCESS_MODE_DISABLED
			game._light_visit()
		probe.aim(i, 0.5)
		for j in 4:
			await RenderingServer.frame_post_draw
		var values := []
		for kind in [Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_TYPE_SHADOW]:
			values.append(root.get_render_info(kind, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
			values.append(root.get_render_info(kind, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
		print(probe.VIEWS[i], " ", values)
		if not OS.get_cmdline_user_args().is_empty():
			root.get_texture().get_image().save_png("%s%d.png" % [OS.get_cmdline_user_args()[0], i])
	probe.free()
	quit()
