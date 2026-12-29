extends "res://tests/run_tests.gd"
## The same views of every part of the story, on this tree and on an older one: the game is taken to each part, left to
## run, and looked at from fixed places at the child's height. People, captions, hour and weather are the game's own.
## Needs a display. Copy this file into the tree to be compared.
##
##   godot --path . --resolution 1280x720 --fixed-fps 60 --script res://tests/vision/chapters.gd -- /ABSOLUTE/OUT [part ...]
##
## PICTURE=0 (finest), 1 or 2. VIEW=name takes one view only. TIMES=20 also times that many frames of each.

const Settings := preload("res://scripts/core/settings.gd")
const East := preload("res://scripts/world/east.gd")

const E := East.ORIGIN
## part -> [[name, seconds since the part began, where the child stands or null, what is looked at, lens]]
const VIEWS := {
	"radio": [["family", 3.0, Vector3(0.75, 0, 1.75), Vector3(3.2, 1.05, -0.55), 62.0], ["sister", 2.0, Vector3(1.75, 0, 1.45), Vector3(3.0, 0.62, 0.25), 62.0], ["mother", 1.0, Vector3(3.0, 0, 0.9), Vector3(3.9, 1.35, -1.2), 45.0]],
	"whisper": [["door", 3.0, null, null, 62.0]],
	"handkerchief": [["mother", 5.0, null, null, 62.0]],
	"errand_out": [["lane", 2.0, Vector3(-6.4, -0.1, 4.2), Vector3(-6.7, 1.5, -5.0), 62.0], ["men", 1.0, Vector3(-6.6, -0.1, 0.6), Vector3(-9.6, 0.95, -1.6), 62.0], ["shop", 1.0, Vector3(5.9, -0.1, -12.2), Vector3(9.0, 1.45, -12.2), 62.0]],
	"errand_back": [["bazaar", 2.0, Vector3(5.2, -0.1, -12.2), Vector3(-3.0, 1.9, -12.4), 62.0]],
	"tell": [["father", 4.0, null, null, 62.0]],
	"bundle": [["packing", 5.0, Vector3(0.75, 0, 0.75), Vector3(-0.42, 1.05, -1.75), 62.0]],
	"train": [["grandfather", 8.0, Vector3(1.15, 0, 0.15), Vector3(2.74, 0.9, -1.31), 62.0], ["shelter", 2.0, Vector3(-6.75, -0.1, 1.35), Vector3(-9.0, 0.95, -1.05), 62.0]],
	"august": [["dusk", 4.0, Vector3(-6.4, -0.1, 4.2), Vector3(-6.7, 1.7, -5.0), 62.0]],
	"line": [["carts", 4.0, null, null, 62.0]],
	"passage": [["start", 4.0, null, null, 62.0], ["fields", 70.0, null, null, 62.0], ["halt", 80.0, null, null, 62.0], ["evening", 90.0, null, null, 62.0]],
	"crossing": [["arrival", 4.0, null, null, 62.0], ["slate", 1.0, E + Vector3(1.4, 0, 4.6), E + Vector3(-0.4, 1.5, 0.4), 62.0], ["square", 1.0, E + Vector3(5.4, 0, 6.4), E + Vector3(-9.0, 2.6, -4.0), 62.0],
			["north", 1.0, E + Vector3(-1.0, 0, 7.6), E + Vector3(0.0, 2.6, -8.0), 62.0], ["lane", 1.0, E + Vector3(0.2, 0, -9.6), E + Vector3(5.4, 1.7, -21.0), 62.0], ["yard", 1.0, E + Vector3(5.6, 0, -22.9), E + Vector3(5.8, 1.2, -28.0), 62.0]],
	"after": [["table", 5.0, null, null, 62.0]],
}


func _run() -> void:
	await process_frame
	_group = "chapters"
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or not args[0].is_absolute_path() or DisplayServer.get_name() == "headless":
		printerr("Give an absolute folder, and run with a display.")
		quit(2)
		return
	RenderingServer.render_loop_enabled = false
	DirAccess.make_dir_recursive_absolute(args[0])
	print("RUN ", RenderingServer.get_current_rendering_method(), " | ", RenderingServer.get_video_adapter_name(), " | ", root.size)
	var wanted: Array = args.slice(1) if args.size() > 1 else VIEWS.keys()
	for part: String in wanted:
		var checks: RefCounted = load(CHECKS).new(self)
		await checks.start_game()
		# The game switches drawing on when it starts and when it ends.
		RenderingServer.render_loop_enabled = false
		Settings.picture = int(OS.get_environment("PICTURE"))
		Settings.picture_chosen = true
		Settings.apply(root)
		await checks.jump(part)
		RenderingServer.render_loop_enabled = false
		var game: Node = checks.main
		var robot: RefCounted = checks.robot
		if part != "after":  # Pages lie over that one.
			await robot.until(func() -> bool: return game.player.can_move, 60.0, "control in " + part)
		complaints.take()
		for v: Array in VIEWS[part]:
			if OS.get_environment("VIEW") != "" and v[0] != OS.get_environment("VIEW"):
				continue
			if v[2] != null:
				var way: Vector3 = v[3] - (v[2] + Vector3(0, 1.40, 0))
				game.player.place(v[2], rad_to_deg(atan2(-way.x, -way.z)), rad_to_deg(atan2(way.y, Vector2(way.x, way.z).length())))
			game.player.camera.fov = v[4]
			await robot.rest(v[1])
			await _shot(args[0].path_join("%02d-%s-%s.png" % [VIEWS.keys().find(part) + 1, part, v[0]]), part + " " + str(v[0]))
			print("  at ", game.player.global_position.snapped(Vector3.ONE * 0.01), " turned ", snappedf(game.player.rotation_degrees.y, 0.1))
		if part == wanted.back():
			break  # Nothing comes after it, and going back to the cover would draw the whole city again.
		await checks.end_game()
		complaints.take()
	print("done")
	quit()


func _shot(file: String, title: String) -> void:
	RenderingServer.render_loop_enabled = true
	# A sky that has just changed is worked into its cube over several frames; few points will do for that.
	var share := root.scaling_3d_scale
	root.scaling_3d_scale = 0.12
	for i in 8:
		await RenderingServer.frame_post_draw
	root.scaling_3d_scale = share
	for i in 2:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(file)
	print("VIEW %s | draws %d triangles %d | video %.0f MB" % [title, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0])
	var many := int(OS.get_environment("TIMES"))
	if many > 1:
		var times: Array[float] = []
		for i in many:
			var began := Time.get_ticks_usec()
			await RenderingServer.frame_post_draw
			times.append((Time.get_ticks_usec() - began) / 1000.0)
		times.sort()
		print("TIME %s | median %.1f ms, 95th of 100 %.1f ms, %d frames" % [title, times[times.size() / 2], times[mini(int(times.size() * 0.95), times.size() - 1)], times.size()])
	RenderingServer.render_loop_enabled = false
