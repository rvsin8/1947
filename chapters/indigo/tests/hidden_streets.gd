extends SceneTree
## Run with a real renderer, --disable-render-loop --fixed-fps 8 --resolution 800x450.
## Compare the exact same instant with the engine's occlusion culling off and on.
## Append -- skyline to compare the original all-around batches with sectors.
const Settings := preload("res://scripts/core/settings.gd")
const SaveGame := preload("res://scripts/core/save_game.gd")


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	Settings.path = "user://walls_%d.cfg" % OS.get_process_id()
	SaveGame.path = "user://walls_%d.json" % OS.get_process_id()
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._begin_morning()
	for i in 500:
		await process_frame
		if main.player.can_move:
			break
	if not main.player.can_move or not root.use_occlusion_culling:
		push_error("Need a rendered morning with culling enabled")
		quit(1)
		return
	main.hud.visible = false
	main.story.morning.clock.going = false
	var skyline := "skyline" in OS.get_cmdline_user_args()
	if skyline and not (Settings.software and Settings.on_opengl()):
		push_error("Skyline comparison requires a software OpenGL adapter")
		quit(1)
		return
	var control := Node3D.new()
	main.stage.add_child(control)
	if skyline:
		var town := Node3D.new()
		town.name = "Town"
		control.add_child(town)
		main.stage._build_far_town(town, 1)
		main.story.morning.station._make_room(control)
	var reduced := 0
	var mismatches := 0
	var views := [
		[Vector3(-1.02,0,0.84), -90], [Vector3(-1.02,0,0.84), 0],
		[Vector3(-1.02,0,0.84), 90], [Vector3(-1.02,0,0.84), 180],
		[Vector3(-5.85,-0.1,3.0), -90], [Vector3(-6.5,-0.1,6.0), 180],
		[Vector3(-8, -0.12, 34), 180], [Vector3(42.4,2.88,34.5), 90],
	]
	for view: Array in views:
		main.player.place(view[0], view[1], -3)
		for i in 4:
			await process_frame
		var original: Image
		var baseline := 0
		for enabled in [false, true]:
			if skyline:
				control.visible = not enabled
				main.stage.get_node("Town/Skyline").visible = enabled
			else:
				root.use_occlusion_culling = enabled
			for i in 3:
				RenderingServer.force_draw()
			root.get_texture().get_image()
			var start := Time.get_ticks_usec()
			for i in 3:
				RenderingServer.force_draw()
			var shot := root.get_texture().get_image()
			var count := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
			print(view, " sectors " if skyline else " culling ", enabled, " ms ", (Time.get_ticks_usec()-start)/3000.0, " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " primitives ", count)
			if not enabled:
				original = shot
				baseline = count
			else:
				reduced += baseline - count
				if original.get_data() != shot.get_data():
					mismatches += 1
					print("Image changed at ", view, " ", original.compute_image_metrics(shot, false))
	print("Primitives avoided across views: ", reduced, "  changed images: ", mismatches)
	SaveGame.erase()
	if FileAccess.file_exists(Settings.path):
		DirAccess.remove_absolute(Settings.path)
	quit(1 if reduced <= 0 or mismatches > 0 else 0)
