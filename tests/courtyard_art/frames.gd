extends "res://tests/run_tests.gd"
## Place the child only between shots. Use the same marks in each real chapter.
const Settings := preload("res://scripts/core/settings.gd")
var game: Node
var out: String
var set_name: String
var checks: RefCounted
var options: PackedStringArray
var profile: int
var elapsed: Array[float] = []

func _run() -> void:
	options = OS.get_cmdline_user_args()
	if options.size() < 2 or DisplayServer.get_name() == "headless" or not options[0].is_absolute_path():
		printerr("Supply an absolute capture path followed by picture level 0, 1 or 2. Requires a display.")
		quit(2)
		return
	out = options[0]
	profile = clampi(options[1].to_int(),0,2)
	if DirAccess.make_dir_recursive_absolute(out) != OK:
		quit(2)
		return
	await process_frame
	RenderingServer.render_loop_enabled = false
	checks = load(CHECKS).new(self)
	for chapter in ["radio","august"]:
		_group = chapter
		set_name = "july" if chapter == "radio" else "august"
		await checks.start_game()
		game = checks.main
		Settings.picture = profile
		Settings.picture_chosen = true
		Settings.apply(root)
		await checks.jump(chapter)
		game.frame_watch.set_process(false)
		var ok: bool = await checks.robot.until(func() -> bool: return game.story.beat == chapter and game.player.can_move, 90.0, chapter)
		if not check(ok, "controllable chapter"):
			break
		game.hud.visible = false
		print(chapter, " ", RenderingServer.get_current_rendering_method(), " ", RenderingServer.get_video_adapter_name(), " ", root.size, " fov=", game.player.camera.fov, " preset=", Settings.picture, " scale=", root.scaling_3d_scale)
		if "walk" in options:
			await _walk()
			await checks.end_game()
			continue
		await _capture("first")
		await _mark("threshold", Vector3(-0.29,0,3.55), Vector3(-2.94,0.97,2.05))
		await _mark("radio", Vector3(-1.45,0,3.21), Vector3(3.3,1.18,-0.55))
		await _mark("low", Vector3(-1.18,0,1.48), Vector3(-2.86,0.94,2.09), true)
		await _mark("lane", Vector3(-6.44,-0.1,3.0), Vector3(-3.0,1.16,3.0))
		await _mark("fold", Vector3(-1.52,0,3.53), Vector3(-2.28,0.66,2.36), true)
		await _mark("door", Vector3(-0.13,0,0.98), Vector3(-4.72,0.95,3.0))
		await _mark("group", Vector3(0.12,0,0.0), Vector3(3.6,1.12,-0.50))
		await checks.end_game()
	elapsed.sort()
	if not elapsed.is_empty():
		print("Warm draws including readback ",elapsed.size()," median_ms=",elapsed[elapsed.size()/2]," p95_ms=",elapsed[floori(0.95*elapsed.size())])
	for issue in complaints.take():
		check(false,issue)
	_report()

func _mark(label: String, feet: Vector3, toward: Vector3, low := false) -> void:
	var r: RefCounted = checks.robot
	r.release(KEY_CTRL)
	game.player.place(feet,0)
	if low:
		r.press(KEY_CTRL)
	await r.rest(0.5)
	r.face(toward)
	await r.rest(0.08)
	near(game.player.eye,0.9 if low else 1.4,0.01,label+" eye")
	check(game.player.position.distance_to(feet)<0.12,label+" standing clear")
	await _capture(label)
	r.release(KEY_CTRL)

## One continuous walk and turn at 12 fps. Only the initial mark is placed.
func _walk() -> void:
	var r: RefCounted = checks.robot
	var p: Node = game.player
	p.place(Vector3(0.14,0,3.35), PI / 2)
	r.press(KEY_CTRL)
	await r.rest(0.55)
	var start: Vector3 = p.position
	for frame in 36:
		if frame == 1:
			r.press(KEY_W)
		if frame == 12:
			r.release(KEY_W)
		if frame == 19:
			r.release(KEY_CTRL)
		for tick in 5:
			var t := frame + tick / 5.0
			var turn := smoothstep(19.0, 29.0, t)
			p.yaw = deg_to_rad(90.0 - 35.0 * smoothstep(10.5, 19.0, t) - 104.0 * turn)
			p.pitch = deg_to_rad(-6.0 - 7.0 * smoothstep(5.0, 16.0, t) + 10.0 * turn)
			await r.step()
		await _capture("walk%03d" % frame, 1)
	check(start.distance_to(p.position) > 0.85, "walked to linen")
	near(p.eye, 1.4, 0.01, "stood to look toward the radio")


func _capture(label: String, repeats := 2) -> void:
	var path := out.path_join(set_name + "-" + label + ".png")
	var img: Image
	var ms := 0.0
	for i in repeats:
		var start := Time.get_ticks_usec()
		RenderingServer.force_draw(false,1.0/12 if repeats == 1 else 1.0/60)
		img = root.get_texture().get_image()
		ms = (Time.get_ticks_usec()-start)/1000.0
	elapsed.append(ms)
	check(img.save_png(path) == OK,"saved "+label)
	var p: Node = game.player
	print(set_name," ",label, " feet=",p.position, " eye=",p.eyes()," yaw=",rad_to_deg(p.yaw)," pitch=",rad_to_deg(p.pitch)," draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," ms=",ms)
