extends SceneTree
## Pairs of pictures from the same marks in the same light: the stage as main has it, and the same stage
## with the old city on it. Needs a display.
##
##   godot --path . --resolution 1280x720 --fixed-fps 60 --script res://tests/map_slice/frames.gd -- /ABSOLUTE/OUT before,after 0 [mark ...]
##
## The number is the picture setting: 0 finest, 2 lightest. FRAMES_BENCH=20 also times that many frames.

const Settings := preload("res://scripts/core/settings.gd")
const Marks := preload("res://review/map/marks.gd")
const Station := preload("res://scripts/world/rail/station.gd")
const STAGES := {"before": "res://scripts/world/lahore_stage.gd", "after": "res://review/map/stage.gd"}
const STATIONS := {"before": "res://scripts/world/rail/station.gd", "after": "res://review/map/station.gd"}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 3 or not args[0].is_absolute_path() or DisplayServer.get_name() == "headless":
		printerr("Give an absolute folder, before,after and a picture setting, and run with a display.")
		quit(2)
		return
	RenderingServer.render_loop_enabled = false
	DirAccess.make_dir_recursive_absolute(args[0])
	print("RUN ", RenderingServer.get_current_rendering_method(), " | ", RenderingServer.get_video_adapter_name(), " | ", root.size)
	var wanted: Array = args.slice(3) if args.size() > 3 else Marks.VIEWS.keys()
	var bench := int(OS.get_environment("FRAMES_BENCH"))
	for side: String in args[1].split(","):
		Settings.picture = int(args[2])
		Settings.picture_chosen = true
		var began := Time.get_ticks_msec()
		var stage: Node3D = load(STAGES[side]).new()
		root.add_child(stage)
		stage.build()
		print("BUILT %s in %d ms" % [side, Time.get_ticks_msec() - began])
		Settings.apply(root)
		var camera := Camera3D.new()
		camera.near = 0.05
		camera.far = 300.0
		root.add_child(camera)
		camera.make_current()
		var station: Node3D = null
		for name: String in wanted:
			var v: Array = Marks.VIEWS[name]
			if v[4] and station == null:
				station = load(STATIONS[side]).new()
				await station.build(stage)
				station.show_time(500)
			stage.set_month(v[5])
			stage.light_home_lamp(v[5])
			stage.season.change(v[0])
			stage.lane.home_door.swing(true, 0.0)
			camera.position = v[1]
			camera.look_at(v[2])
			camera.fov = v[3]
			for i in 24:
				await process_frame
			await _shot(args[0].path_join("%s_%s.png" % [name, side]), side + " " + name, bench)
		camera.free()
		if station != null:
			station.clear()
		stage.free()
		await process_frame
	OS.delay_msec(160)
	quit()


func _shot(file: String, title: String, bench: int) -> void:
	RenderingServer.render_loop_enabled = true
	# The light from all round is worked out anew over several frames; few points will do for that.
	var share := root.scaling_3d_scale
	root.scaling_3d_scale = 0.12
	for i in 8:
		await RenderingServer.frame_post_draw
	root.scaling_3d_scale = share
	for i in 2:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(file)
	print("VIEW %s | draws %d primitives %d objects %d | video %.1f MB" % [title, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0])
	if bench > 1:
		var times: Array[float] = []
		for i in bench:
			var began := Time.get_ticks_usec()
			await RenderingServer.frame_post_draw
			times.append((Time.get_ticks_usec() - began) / 1000.0)
		times.sort()
		print("TIME %s | median %.1f ms, worst of the best 95 per cent %.1f ms, %d frames" % [title, times[times.size() / 2], times[mini(int(times.size() * 0.95), times.size() - 1)], times.size()])
	RenderingServer.render_loop_enabled = false
