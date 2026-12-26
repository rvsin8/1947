extends "res://tools/stills.gd"
## Close-up study from the same angle in the Lahore courtyard.
const Person := preload("res://scripts/world/person.gd")
const Text := preload("res://scripts/story/script_text.gd")
const CAST := {"sister":"girl","standing":"girl_up","mother":"mother","father":"father","grandfather":"elder",
	"sakina":"mother","naseem":"aunt","aunty":"aunt","leela":"aunt","baldev":"keeper","keeper":"keeper","reader":"reader","runner":"lampman"}

func _run() -> void:
	Save.path = "user://portrait-test.json"
	Settings.path = "user://portrait-test.cfg"
	DirAccess.make_dir_recursive_absolute(folder)
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	while not game.world_ready:
		await process_frame
	game._close_cover()
	game.intro.queue_free()
	game.intro = null
	for p in game.story.people.values():
		p.be(false)
	camera = Camera3D.new()
	root.add_child(camera)
	camera.far = 12
	camera.fov = 32.0
	game.stage.season.change("july")
	camera.make_current()
	var args := OS.get_cmdline_user_args()
	for role: String in CAST:
		if not args.is_empty() and not args.has(role) and not args.has(role+"_open") and not args.has(role+"_low") and not args.has(role+"_blink"):
			continue
		var person := Person.new(Text.NAMES.get(role,"Little sister"),CAST[role])
		game.stage.add_child(person)
		person.stand(Vector3(0.22,0.02,-0.86),-6.0)
		person.be(true)
		var point := person.eyes()-Vector3.UP*0.08
		camera.position = point+Vector3(-0.17,0.018,0.982)
		camera.look_at(point)
		person.gaze = camera
		person._process(1.20)
		person.set_process(false)
		root.disable_3d = false
		await shot(role)
		for direction: String in ["open", "low", "blink"]:
			var happy := direction == "open"
			var down := direction == "low"
			person._face.expression = Vector4(1.0 if direction == "blink" else 0.0, 0.92 if happy else 0.0, 0.98 if happy else (-0.67 if down else 0.0), 0.52 if happy else -0.36)
			person._face.gesture = Vector4(-0.12 if happy else 0.08, 0.07 if happy else -0.04, 0.09, -0.02)
			person._show_pose()
			await shot(role + "_" + direction)
		person.free()
	game.queue_free()
	await process_frame
	await create_timer(0.15).timeout
	quit()
