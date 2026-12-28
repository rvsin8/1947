extends "res://tools/matched_frames.gd"
## The same moment of the real game twice, without the props and with them. Everything stands still in
## between: only the groups that keepings.gd has made are hidden and shown again.
##
##   godot --path . --resolution 1280x720 --fixed-fps 60 --script res://tests/props/frames.gd -- /ABSOLUTE/OUT [mark ...]

## Mark: part of the story, minute of the morning (or 0), the child's feet, what it looks at, low or not.
const MARKS := {
	"july_hearth": ["radio", 0.0, Vector3(-1.05, 0.0, -2.35), Vector3(-3.05, 0.35, -3.62), false],
	"july_north_wall": ["radio", 0.0, Vector3(0.75, 0.0, -2.05), Vector3(1.05, 0.55, -4.40), false],
	"july_home": ["radio", 0.0, Vector3(1.0, 0.0, 1.8), Vector3(3.1, 0.95, 0.3), false],
	"morning_home": ["train", 426.0, Vector3(1.0, 0.0, 1.8), Vector3(3.1, 0.95, 0.3), false],
	"morning_lesson": ["train", 426.0, Vector3(2.55, 0.0, 0.95), Vector3(4.45, 0.72, 0.62), false],
	"morning_fan": ["train", 426.0, Vector3(2.75, 0.0, -2.85), Vector3(4.45, 1.45, -2.62), false],
	"august_door": ["august", 0.0, Vector3(-1.75, 0.0, 3.85), Vector3(-2.25, 0.18, 2.32), false],
	"platform": ["told", 511.0, Vector3(-17.4, 0.78, 49.2), Vector3(-10.5, 1.9, 52.6), false],
	"platform_rack": ["told", 505.0, Vector3(-14.15, 0.78, 48.25), Vector3(-13.52, 2.32, 46.0), false],
	"platform_wall": ["told", 505.0, Vector3(-11.9, 0.78, 49.9), Vector3(-7.3, 1.35, 46.1), false],
	"platform_crate": ["told", 505.0, Vector3(-11.35, 0.78, 48.70), Vector3(-10.92, 1.02, 50.66), false],
}


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() == "headless" or args.is_empty() or not args[0].is_absolute_path():
		printerr("Run with a display and an absolute output directory.")
		quit(2)
		return
	out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Save.path = "user://props-%d.json" % OS.get_process_id()
	Settings.path = "user://props-%d.cfg" % OS.get_process_id()
	RenderingServer.render_loop_enabled = false
	print("RUN ", RenderingServer.get_current_rendering_method(), " | ", RenderingServer.get_video_adapter_name(), " | ", root.size)
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	while not game.world_ready:
		await process_frame
	Settings.picture = int(OS.get_environment("MATCHED_PICTURE"))
	Settings.picture_chosen = true
	Settings.apply(root)
	game._close_cover()
	for mark: String in (args.slice(1) if args.size() > 1 else MARKS.keys()):
		await _twice(mark)
	Save.erase()
	if FileAccess.file_exists(Settings.path):
		DirAccess.remove_absolute(Settings.path)
	game.queue_free()
	for i in 3:
		await process_frame
	OS.delay_msec(160)
	quit(1 if troubles else 0)


func _twice(mark: String) -> void:
	var m: Array = MARKS[mark]
	root.disable_3d = true
	paused = false
	await _open(m[0])
	var player: Node = game.player
	if float(m[1]) > 0.0:
		_advance(m[1])
	player.place(m[2], 0.0)
	await _frames(24)
	var way: Vector3 = m[3] - player.eyes()
	player.yaw = atan2(-way.x, -way.z)
	player.pitch = atan2(way.y, Vector2(way.x, way.z).length())
	game.hud.visible = false
	game.hud.lids.closure = 0.0
	await _frames(2)
	paused = true
	root.disable_3d = false
	RenderingServer.render_loop_enabled = true
	var share := root.scaling_3d_scale
	root.scaling_3d_scale = 0.15
	for i in 10:
		await RenderingServer.frame_post_draw
	root.scaling_3d_scale = share
	var groups := game.find_children("*Keepings", "Node3D", true, false)
	var seen: Array = groups.map(func(g: Node3D) -> bool: return g.visible)
	for on: bool in [false, true]:
		for i in groups.size():
			(groups[i] as Node3D).visible = on and seen[i]
		for i in 4:
			await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(out.path_join("%s_%s.png" % [mark, "after" if on else "before"])) != OK:
			troubles += 1
		print("VIEW %s %s | eyes %s | look %s | draws %d primitives %d | video memory %.1f MB textures %.1f MB" % [mark, "after" if on else "before", player.eyes(), game.stage.season.look,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0])
	RenderingServer.render_loop_enabled = false
	paused = false
	game.hud.visible = true
