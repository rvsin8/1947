extends SceneTree
## Use an isolated user data directory. Run with --disable-render-loop --fixed-fps 15.
const Settings := preload("res://scripts/core/settings.gd")
const SaveGame := preload("res://scripts/core/save_game.gd")


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var args := OS.get_cmdline_user_args()
	Settings.path = "user://cloth_%d.cfg" % OS.get_process_id()
	SaveGame.path = "user://cloth_%d.json" % OS.get_process_id()
	var cfg := ConfigFile.new()
	cfg.set_value("view", "picture", 2)
	cfg.set_value("view", "picture_chosen", true)
	cfg.save(Settings.path)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	DirAccess.remove_absolute(Settings.path)
	main._close_cover()
	main._play(args[0])
	for i in 75:
		await process_frame
	var p = main.player
	print("Preset ", Settings.picture, " viewport ", root.size, " Eyes ", p.camera.global_position, " lens ", p.camera.fov)
	main.hud.visible = false
	if args.has("walk"):
		p.place(Vector3(-0.52, 0, -0.61), 145, -14)
		for i in 8:
			await process_frame
		Input.action_press("move_forward", 0.52)
		for i in 72:
			if i == 13:
				Input.action_release("move_forward")
			var turn := smoothstep(25.0, 58.0, float(i))
			p.yaw = deg_to_rad(145.0 + turn * 136.0)
			p.pitch = deg_to_rad(-14.0 + turn * 10.0)
			await process_frame
			RenderingServer.force_draw(true, 1.0/15.0)
			root.get_texture().get_image().save_png(args[1] + "%03d.png" % i)
			if i % 12 == 0:
				print(i, " ", p.camera.position)
		main._quit()
		return
	for view in [["first", p.position, rad_to_deg(p.yaw), rad_to_deg(p.pitch)], ["mark", Vector3(-1.14,0,0.28), 145,-14], ["lane", Vector3(-5.55,0,0), -108,-9], ["low", Vector3(1,0,1.8), -54.5,-9]]:
		if args.size() > 2 and view[0] != "mark":
			continue
		p.place(view[1], view[2], view[3])
		if view[0] == "low":
			Input.action_press("crouch")
		for i in 10:
			await process_frame
		if args.has("compare"):
			compare_lantern(main.stage, args[1])
			continue
		RenderingServer.force_draw()
		root.get_texture().get_image()
		var start := Time.get_ticks_usec()
		for i in 3:
			RenderingServer.force_draw()
		root.get_texture().get_image()
		print("Mean forced draw ms ", (Time.get_ticks_usec()-start)/3000.0)
		print(view[0], " ", p.camera.position, " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		root.get_texture().get_image().save_png(args[1] + view[0] + ".png")
	main._quit()


## Keep the camera and simulation still. Reverse order halfway through so a cold
## first draw does not always affect the same lighting setup.
func compare_lantern(stage, prefix: String) -> void:
	var lamp := stage.home_lamp_lit.get_node("Glow") as OmniLight3D
	var initial := lamp.shadow_enabled
	for enabled in [true, false, false, true]:
		lamp.shadow_enabled = enabled
		RenderingServer.force_draw()
		root.get_texture().get_image()
		var start := Time.get_ticks_usec()
		for i in 4:
			RenderingServer.force_draw()
		var shot := root.get_texture().get_image()
		var ms := (Time.get_ticks_usec() - start) / 4000.0
		var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		print("Lantern shadow %s, %d draws, %.2f ms including readback" % [enabled, calls, ms])
		shot.save_png(prefix + ("shadow.png" if enabled else "lightest.png"))
	lamp.shadow_enabled = initial
