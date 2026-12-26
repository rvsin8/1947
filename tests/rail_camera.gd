extends SceneTree
## Run with --fixed-fps 12 --script tests/rail_camera.gd -- /tmp/ride
const Review := preload("res://scripts/world/landmarks/review.gd")


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var game := Review.new()
	root.add_child(game)
	var prefix := OS.get_cmdline_user_args()[0]
	# Sample a fixed sequence of positions without input or wall-clock drift.
	game.set_physics_process(false)
	game.child.place(Vector3(-43.2, -3.72, 294.5), 90)
	for i in 182:
		if i == 8:
			game._board()
		if i >= 8 and i <= 152:
			game._travel(1.0 / 6 if i > 8 else 0.0)
		if i == 153 and game.journey:
			game._travel(0.01)
		if i >= 153:
			var t := float(i - 153) / 28
			game.child.place(Vector3(-20.45, 0.01, 108 - 37 * t), -60 * smoothstep(0.75, 1, t), 2)
			game._physics_process(0)
		await process_frame
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png("%s%03d.png" % [prefix, i]) != OK:
			quit(1)
			return
	quit()
