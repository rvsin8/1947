extends SceneTree
## The same moments of the July afternoon and of the morning of 13 August, from the same places and at
## the child's own height, in any revision of the game. For a comparison run this one file on both:
##
##   godot --path CHECKOUT --resolution 1280x720 --fixed-fps 60 --script /ABSOLUTE/tools/matched_frames.gd -- /ABSOLUTE/OUT [moment ...]
##
## The game makes every moment itself: its chapter is opened, the town's clock moves its people on, and
## then the child is put on a mark. No light, lens or figure is set here. MATCHED_BENCH=30 also times
## that many frames of the standing picture. Such numbers belong to the renderer and the adapter that
## are printed with them, and say nothing about any other machine.

const Save := preload("res://scripts/core/save_game.gd")
const Settings := preload("res://scripts/core/settings.gd")

## Moment: part of the story, minute of the morning (or 0), the child's feet, what it looks at, low or not.
const MOMENTS := {
	"july_home": ["radio", 0.0, Vector3(1.0, 0.0, 1.8), Vector3(3.1, 0.95, 0.3), false],
	"july_yard": ["radio", 0.0, Vector3(-3.3, 0.0, 3.0), Vector3(2.0, 1.1, -0.6), false],
	"july_lane": ["errand_out", 0.0, Vector3(-6.5, -0.1, 5.2), Vector3(-6.5, 1.45, -5.0), false],
	"july_bend": ["errand_out", 0.0, Vector3(-6.2, -0.1, -9.3), Vector3(1.5, 1.35, -12.2), false],
	"morning_home": ["train", 426.0, Vector3(1.0, 0.0, 1.8), Vector3(3.1, 0.95, 0.3), false],
	"morning_yard": ["train", 426.0, Vector3(-3.3, 0.0, 3.0), Vector3(2.0, 1.1, -0.6), false],
	"morning_low": ["train", 430.0, Vector3(1.08, 0.0, -0.55), Vector3(2.52, 0.20, -1.70), true],
	"morning_lane": ["train", 432.0, Vector3(-6.5, -0.1, 5.2), Vector3(-6.5, 1.45, -5.0), false],
	"morning_bend": ["train", 436.0, Vector3(-6.2, -0.1, -9.3), Vector3(1.5, 1.35, -12.2), false],
	"road": ["told", 500.0, Vector3(-8.9, -0.12, 23.43), Vector3(-8.2, 3.4, 40.0), false],
	"platform": ["told", 511.0, Vector3(-17.4, 0.78, 49.2), Vector3(-10.5, 1.9, 52.6), false],
	"window": ["told", 520.9, Vector3(-15.805, 1.0, 53.55), Vector3(-15.0, 2.0, 46.8), false],
}

var game: Node
var out := ""
var bench := int(OS.get_environment("MATCHED_BENCH"))
var troubles := 0
var _part := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() == "headless" or args.is_empty() or not args[0].is_absolute_path():
		printerr("Run with a display and an absolute output directory.")
		quit(2)
		return
	out = args[0]
	if DirAccess.make_dir_recursive_absolute(out) != OK:
		quit(2)
		return
	var wanted: Array = args.slice(1) if args.size() > 1 else MOMENTS.keys()
	Save.path = "user://matched-%d.json" % OS.get_process_id()
	Settings.path = "user://matched-%d.cfg" % OS.get_process_id()
	RenderingServer.render_loop_enabled = false
	print("RUN ", RenderingServer.get_current_rendering_method(), " | ", RenderingServer.get_video_adapter_name(), " | ", root.size)
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	if "world_ready" in game:
		while not game.world_ready:
			await process_frame
	# 0 is the fullest picture, 2 the lightest. The frame watch must not change it on the way.
	Settings.picture = int(OS.get_environment("MATCHED_PICTURE"))
	Settings.picture_chosen = true
	Settings.apply(root)
	game._close_cover()
	for moment: String in wanted:
		if not MOMENTS.has(moment):
			printerr("There is no moment “%s”. There are: %s" % [moment, ", ".join(MOMENTS.keys())])
			troubles += 1
			continue
		await _take(moment)
	Save.erase()
	if FileAccess.file_exists(Settings.path):
		DirAccess.remove_absolute(Settings.path)
	game.queue_free()
	for i in 3:
		await process_frame
	OS.delay_msec(160)
	quit(1 if troubles else 0)


func _take(moment: String) -> void:
	var m: Array = MOMENTS[moment]
	root.disable_3d = true
	paused = false
	await _open(m[0])
	var player: Node = game.player
	var minute: float = m[1]
	if minute >= 520.0:
		# Aboard while the train still stands. Then the game itself carries the child along.
		_advance(519.75)
		player.place(m[2], 0.0)
		await _frames(4)
		while is_instance_valid(game.story.morning) and game.story.morning.clock.minute < minute:
			await process_frame
	else:
		if minute > 0.0:
			_advance(minute)
		player.place(m[2], 0.0)
	if m[4]:
		Input.action_press("crouch")
	await _frames(24)
	var way: Vector3 = m[3] + (Vector3(player.position.x - m[2].x, 0, 0) if minute >= 520.0 else Vector3.ZERO) - player.eyes()
	player.yaw = atan2(-way.x, -way.z)
	player.pitch = atan2(way.y, Vector2(way.x, way.z).length())
	game.hud.visible = false
	game.hud.lids.closure = 0.0
	await _frames(2)
	if absf(player.eye - (0.9 if m[4] else 1.4)) > 0.02:
		printerr(moment, ": the child's eyes are at ", player.eye)
		troubles += 1
	# Everything stands still, so that a second picture is the same picture.
	paused = true
	root.disable_3d = false
	RenderingServer.render_loop_enabled = true
	# The light from all round is worked out anew over several drawn frames. Few points will do for that.
	var share := root.scaling_3d_scale
	root.scaling_3d_scale = 0.15
	for i in 10:
		await RenderingServer.frame_post_draw
	root.scaling_3d_scale = share
	for i in 4:
		await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	if picture.save_png(out.path_join(moment + ".png")) != OK:
		troubles += 1
	print("VIEW %s | eyes %s yaw %.4f pitch %.4f fov %.1f | look %s | draws %d primitives %d | video memory %.1f MB static %.1f MB" % [moment, player.eyes(), player.yaw, player.pitch, player.camera.fov, game.stage.season.look,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0, OS.get_static_memory_peak_usage() / 1048576.0])
	if bench > 1:
		var times: Array[float] = []
		for i in bench:
			var began := Time.get_ticks_usec()
			await RenderingServer.frame_post_draw
			times.append((Time.get_ticks_usec() - began) / 1000.0)
		times.sort()
		print("TIME %s | median %.1f ms p95 %.1f ms of %d frames" % [moment, times[times.size() / 2], times[mini(int(times.size() * 0.95), times.size() - 1)], times.size()])
	RenderingServer.render_loop_enabled = false
	paused = false
	Input.action_release("crouch")
	game.hud.visible = true


## Opens a part of the story, unless it is open already. "told" is the morning on which Father believes it.
func _open(part: String) -> void:
	if part == _part:
		return
	_part = part
	game.jump_to("train" if part == "told" else part)
	if "frame_watch" in game:
		game.frame_watch.set_process(false)
	for i in 60 * 90:
		await process_frame
		if part not in ["train", "told"]:
			if game.player.can_move or i > 60:
				break
		elif is_instance_valid(game.story.morning) and game.story.morning.home != null and game.player.can_move and not game.story.speaking:
			break
	if part == "told":
		game.story.morning.home.said_with = "father"
		game.story.morning.home.tell_father()


## The town's own clock, in steps no longer than a quarter of a second.
func _advance(minute: float) -> void:
	var day: Node = game.story.morning
	while minute - day.clock.minute > 0.00001:
		day._tick(minf((minute - day.clock.minute) * day.clock.pace, 0.25))


func _frames(n: int) -> void:
	for i in n:
		await physics_frame
		await process_frame
