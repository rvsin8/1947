extends SceneTree
## In-engine composition checks. Run in an isolated data directory with --fixed-fps 30.
const Save := preload("res://scripts/core/save_game.gd")
const Settings := preload("res://scripts/core/settings.gd")
var game: Node
var camera: Camera3D
var folder := "/tmp/stills"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	Save.path = "user://stills.json"
	Save.erase()
	Settings.path = "user://stills.cfg"
	DirAccess.make_dir_recursive_absolute(folder)
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	while not game.world_ready:
		await process_frame
	root.disable_3d = true
	await process_frame
	game.cover._seconds = 3.0
	await shot("cover")
	game._close_cover()
	Save.write({"beat":"train", "mornings":["alone","four"]})
	game._show_cover()
	game.cover._seconds = 3.0
	await shot("resume")
	game._close_cover()
	Save.erase()
	game.intro.start()
	game.intro.set_process(false)
	for t: float in [12, 23, 31, 38, 44, 49, 56, 69]:
		game.intro._apply(t)
		await shot("intro%d" % t)
	game._play("radio")
	game.frame_watch.set_process(false)
	game.hud.lids.closure = 0.0
	var sample := "Then I owe you a ride on my shoulders. All the way to the shop."
	for script in 3:
		Settings.punjabi = script
		game.hud.say("Grandfather", sample, 8.0)
		game.hud._spoken_left -= 1.0
		await shot("tea%d" % script)
	game.hud.visible = false
	camera = Camera3D.new()
	root.add_child(camera)
	camera.make_current()
	await view("home", Vector3(1.2,1.4,1.9), Vector3(2.8,1.1,0.25))
	await view("court", Vector3(-3.3,1.4,3.0), Vector3(2,1.2,-1))
	await view("roof", Vector3(-1.25,7.35,10.4), Vector3(-1.25,5.5,-7))
	game.story.arrange("errand_out")
	await view("lane", Vector3(-6.5,1.35,5.2), Vector3(-6.5,1.45,-5))
	await view("shop", Vector3(3.1,1.3,-12), Vector3(8.6,1.3,-12))
	game.story.arrange("august")
	await view("night", Vector3(1.5,1.3,1.7), Vector3(-1.4,1.25,1.45))
	game.jump_to("train")
	game.hud.visible = false
	root.disable_3d = true
	camera.make_current()
	while game.story.morning.train == null:
		await process_frame
	var morning: Node = game.story.morning
	root.disable_3d = false
	morning.clock.set_to(498.0)
	morning.train.stand_at(498.0)
	await view("forecourt", Vector3(-6.5,1.3,26.5), Vector3(-8,4,43))
	await view("platform", Vector3(-23,2.15,48), Vector3(0,3,54))
	await close_still(true)

func view(id: String, at: Vector3, target: Vector3) -> void:
	camera.global_position = at
	camera.look_at(target)
	camera.fov = 58
	await shot(id)

func shot(id: String) -> void:
	if not OS.get_cmdline_user_args().is_empty() and not id in OS.get_cmdline_user_args():
		return
	for i in 2:
		await RenderingServer.frame_post_draw
	print(id, " draw calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " primitives ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	var pixels := root.get_texture().get_image()
	print(id, " ", pixels.save_png(folder.path_join(id + ".png")))


## Engine physics time runs faster than the output device in fixed-fps
## captures. Let the real mixer release its playback on the way out.
func close_still(erase_test_save := false) -> void:
	game.queue_free()
	await process_frame
	if erase_test_save:
		Save.erase()
	OS.delay_msec(160)
	await process_frame
	quit()
