extends SceneTree
## Matched pictures of the finished quarter, everything the same but the light in the shade: as the game had it
## (`even`: one light in every shade, and the lamp that stood in for a sunlit wall) and as the walls make it (`lanes`).
## Needs a display and Forward+.
##
##   godot --path . --resolution 1280x720 --fixed-fps 60 --script res://tests/crossing/pairs.gd -- /ABSOLUTE/OUT even,lanes [mark ...]
##
## PAIRS_TIME=20 times that many frames of each. The marks are those of the map slice, so that these can be laid
## beside docs/map-dec28/pairs and beside `tests/map_slice/frames.gd before` on an older tree.

const Settings := preload("res://scripts/core/settings.gd")
const Marks := preload("res://review/map/marks.gd")
const Station := preload("res://scripts/world/rail/station.gd")
const LahoreStage := preload("res://scripts/world/lahore_stage.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or not args[0].is_absolute_path() or DisplayServer.get_name() == "headless":
		printerr("Give an absolute folder and even,lanes, and run with a display.")
		quit(2)
		return
	RenderingServer.render_loop_enabled = false
	DirAccess.make_dir_recursive_absolute(args[0])
	print("RUN ", RenderingServer.get_current_rendering_method(), " | ", RenderingServer.get_video_adapter_name(), " | ", root.size)
	Settings.picture = int(OS.get_environment("PICTURE"))
	Settings.picture_chosen = true
	var stage := LahoreStage.new()
	root.add_child(stage)
	stage.build()
	Settings.apply(root)
	var camera := Camera3D.new()
	camera.near = 0.05
	camera.far = 300.0
	root.add_child(camera)
	camera.make_current()
	var station: Node3D = null
	var wanted: Array = args.slice(2) if args.size() > 2 else Marks.VIEWS.keys()
	var timed := int(OS.get_environment("PAIRS_TIME"))
	for name: String in wanted:
		var v: Array = Marks.VIEWS[name]
		if v[4] and station == null:
			station = Station.new()
			await station.build(stage)
			station.show_time(500)
		stage.set_month(v[5])
		stage.light_home_lamp(v[5])
		stage.lane.home_door.swing(true, 0.0)
		camera.position = v[1]
		camera.look_at(v[2])
		camera.fov = v[3]
		for side: String in args[1].split(","):
			if stage.season.lanes != null:
				stage.season.lanes.force = 1.0 if side == "lanes" else 0.0
				stage.season.lanes.look_from(v[1])
			stage.season.change(v[0])
			for i in 3:
				await process_frame
			await _shot(args[0].path_join("%s_%s.png" % [name, side]), side + " " + name, timed)
			if side == "lanes" and stage.season.lanes != null:
				print("  eye open ", stage.season.lanes.gain)
	OS.delay_msec(160)
	quit()


func _shot(file: String, title: String, timed: int) -> void:
	RenderingServer.render_loop_enabled = true
	# The authored sky is worked into its cube over several frames; few points will do for that.
	var share := root.scaling_3d_scale
	root.scaling_3d_scale = 0.12
	for i in 8:
		await RenderingServer.frame_post_draw
	root.scaling_3d_scale = share
	for i in 2:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(file)
	print("VIEW %s | draws %d triangles %d objects %d | video %.1f MB" % [title, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0])
	if timed > 1:
		var times: Array[float] = []
		for i in timed:
			var began := Time.get_ticks_usec()
			await RenderingServer.frame_post_draw
			times.append((Time.get_ticks_usec() - began) / 1000.0)
		times.sort()
		print("TIME %s | median %.1f ms, 95th of 100 %.1f ms, %d frames" % [title, times[times.size() / 2], times[mini(int(times.size() * 0.95), times.size() - 1)], times.size()])
	RenderingServer.render_loop_enabled = false
