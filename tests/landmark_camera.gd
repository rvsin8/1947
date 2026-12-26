extends SceneTree


## Run with --resolution 960x540 --script tests/landmark_camera.gd -- /tmp/dera
func _initialize() -> void:
	capture.call_deferred()


func capture() -> void:
	var mosque := "badshahi" in OS.get_cmdline_user_args()
	var study: Node3D = (
		preload("res://scripts/world/landmarks/badshahi.gd").new()
		if mosque
		else preload("res://scripts/world/landmarks/dera_sahib.gd").new()
	)
	var mandir := "durgiana" in OS.get_cmdline_user_args()
	if mandir:
		study.free()
		study = preload("res://scripts/world/landmarks/durgiana.gd").new()
	root.add_child(study)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("efdbc2")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b2bcda")
	env.ambient_light_energy = 0.65
	root.world_3d.environment = env
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-36, -40, 0)
	sun.light_color = Color("ffe0ae")
	sun.shadow_enabled = true
	if mandir:
		sun.light_energy = 0.63
		env.ambient_light_energy = 0.52
	root.add_child(sun)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.fov = 65
	var args := OS.get_cmdline_user_args()
	var frames := int(args[1]) if args.size() > 1 else 2
	if args.is_empty() or frames < 2:
		push_error("Supply a PNG path prefix and at least two frames")
		quit(1)
		return
	for i in frames:
		var t := float(i) / (frames - 1)
		var entry := minf(t / 0.78, 1.0)
		var angle := smoothstep(0.78, 1.0, t) * PI / 2
		camera.position = Vector3(
			9 * pow(maxf(0, 1 - 1.6 * entry), 2) + 3.65 * sin(angle),
			1.4,
			14.35 * (1 - entry) + 3.65 * cos(angle)
		)
		camera.look_at(Vector3(0, lerpf(7, 2.35, t), 0))
		if mosque:
			var approach := maxf(0, 1 - t / 0.62)
			camera.position = Vector3(
				14 * approach * approach, 1.4, 61 * approach * approach + 13 - 30 * t
			)
			camera.look_at(
				Vector3(
					18 * smoothstep(0.74, 1, t),
					4 + 18 * approach,
					-24 + 10 * smoothstep(0.74, 1, t)
				)
			)
			if "court" in args:
				var around := smoothstep(0.0, 0.34, t)
				var forward := smoothstep(0.31, 1.0, t)
				camera.position = Vector3(11 * around, 1.4, 91 - 24 * forward)
				camera.look_at(
					Vector3(
						0,
						lerpf(0, 12, smoothstep(0.5, 0.89, t)),
						lerpf(80.5, -14, smoothstep(0.46, 0.87, t))
					)
				)
			if "vaults" in args:
				camera.position = Vector3(24 * t, 1.4, -10.5)
				camera.look_at(Vector3(24 * t, 18, -14))
		if mandir:
			var u := maxf(0, 1 - t / 0.8)
			camera.position = Vector3(
				1.44 + 4.6 * smoothstep(0.79, 1, t), 1.4, 6.3 + 50 * u * u + 5 * u
			)
			camera.look_at(Vector3(0, 2.1 + 9 * u, -1))
			if "bank" in args:
				camera.position = Vector3(36 - 28 * t, 1.4, 68)
				camera.look_at(Vector3(0, 2, 0))
				camera.fov = 36
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png("%s%03d.png" % [args[0], i]) != OK:
			quit(1)
			return
	quit()
