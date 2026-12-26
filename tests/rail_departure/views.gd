extends "res://tests/run_tests.gd"
## Staged visual regression captures. Use replay.gd for the keyboard journey.
## godot --fixed-fps 60 --resolution 800x450 --script res://tests/rail_departure/views.gd -- /absolute/output

const Station := preload("res://scripts/world/rail/station.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Player := preload("res://scripts/world/player.gd")
var game: Node
var day: Node
var output: String


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() == "headless" or args.is_empty() or not args[0].is_absolute_path():
		printerr("Run with a display and an absolute output directory.")
		quit(2)
		return
	output = args[0]
	if DirAccess.make_dir_recursive_absolute(output) != OK:
		quit(2)
		return
	await process_frame
	RenderingServer.render_loop_enabled = false
	var checks: RefCounted = load(CHECKS).new(self)
	await checks.start_game()
	game = checks.main
	Settings.picture = 1
	Settings.picture_chosen = true
	Settings.apply(root)
	game.cover.morning.emit()
	day = game.story.morning
	await day.awake
	print(RenderingServer.get_current_rendering_method(), " ", RenderingServer.get_video_adapter_name(),
		" ", root.size, " scale=", root.scaling_3d_scale)
	game.hud.visible = false
	day.home.said_with = "father"
	day.home.tell_father()
	await _shot("clock", Vector3(-8.9, -0.12, 23.43), Vector3(-8, 4.5, 40))
	await _shot("board", Vector3(-6.1, 0.78, 43.35), Station.BOARD)
	await _shot("board-low", Vector3(-6.1, 0.78, 43.35), Station.BOARD, true)
	_advance(493)
	await _shot("hall", Vector3(-8.5, 0.78, 44), Vector3(-10, 2.15, 51))
	await _shot("step", Vector3(-13.23, 0.78, 49.4), Vector3(-13.18, 2.05, 53.25))
	await _shot("platform", Vector3(-16.43, 0.78, 48.94), Vector3(-12.6, 2.5, 53.1))
	await _shot("door", Vector3(-13.175, 1, 53.69), Vector3(-13.1, 2.24, 46.6))
	await _shot("window", Vector3(-15.805, 1, 53.55), Vector3(-15.805, 2.1, 46.8))
	check(day.home.child_aboard(), "window is inside the family carriage")
	_advance(519.75)
	var times: Array[float] = []
	var n := 84 if "clip" in args else 5
	for i in n:
		var start := Time.get_ticks_usec()
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		times.append((Time.get_ticks_usec() - start) / 1000.0)
		RenderingServer.render_loop_enabled = false
		if img.save_png(output.path_join("window%04d.png" % i)) != OK:
			check(false, "save window sequence")
			break
		for j in 5:
			await process_frame
	if n > 5:
		same(day.how, "four", "family on train")
	times.sort()
	print("Window draw and readback samples=", n, " median ms=", times[n / 2], " p95 ms=", times[int(n * 0.95)])
	await checks.end_game()
	for words in complaints.take():
		check(false, "engine: " + words)
	_report()


func _advance(minute: float) -> void:
	while minute - day.clock.minute > 0.00001:
		day._tick(minf((minute - day.clock.minute) * day.clock.pace, 0.25))


func _shot(label: String, at: Vector3, target: Vector3, low := false) -> void:
	var p: Player = game.player
	p.place(at, 0)
	if low:
		Input.action_press("crouch")
	for i in 28:
		await physics_frame
	var direction := target - p.eyes()
	p.yaw = atan2(-direction.x, -direction.z)
	p.pitch = atan2(direction.y, Vector2(direction.x, direction.z).length())
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	RenderingServer.render_loop_enabled = false
	near(p.eye, 0.90 if low else 1.40, 0.01, label + " eye height")
	check(img.save_png(output.path_join(label + ".png")) == OK, "capture " + label)
	print("View ", label, " eye ", p.eyes(), " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	Input.action_release("crouch")
