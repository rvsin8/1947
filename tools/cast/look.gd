extends SceneTree
## Pictures of figures in the family's courtyard, in the game's own light, without the story.
## The courtyard is lahore_stage.gd and the light is season.gd, both untouched.
##
##   godot --path . --resolution 960x720 --fixed-fps 30 --script res://tools/cast/look.gd -- OUT figure:view[:look] ...
##
## figure: an old asset name ("mother"), or "new.mother" for the cast's own. "new.mother@fold@6.5" stops a movement there.
## view: full, bust, face, side, back, hands, feet, child (from an eleven-year-old's eyes, 1.40 m).

const Person := preload("res://scripts/world/person.gd")
const Stage := preload("res://scripts/world/lahore_stage.gd")
const Settings := preload("res://scripts/core/settings.gd")
const NAMES := {"mother": "Mother", "father": "Father", "elder": "Grandfather", "elder_up": "Grandfather", "girl": "Little sister", "girl_up": "Little sister", "aunt": "Neighbour", "reader": "Man with the newspaper", "keeper": "Shopkeeper"}
const MARK := Vector3(0.35, 0.0, -0.75)

var stage: Node3D
var camera: Camera3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0]
	DirAccess.make_dir_recursive_absolute(out)
	Settings.path = "user://cast-look.cfg"
	Settings.picture = int(OS.get_environment("CAST_PICTURE")) if OS.has_environment("CAST_PICTURE") else 1
	Settings.picture_chosen = true
	Settings.apply(root)
	root.disable_3d = true
	stage = Stage.new()
	root.add_child(stage)
	for task: Callable in stage.tasks():
		task.call()
	camera = Camera3D.new()
	root.add_child(camera)
	camera.make_current()
	for spec: String in args.slice(1):
		var bits := spec.split(":")
		var look := bits[2] if bits.size() > 2 else "july"
		stage.season.change(look)
		var play := bits[0].split("@")
		var who := play[0]
		var asset := who.trim_prefix("new.")
		var person := Person.new(NAMES.get(asset, asset), asset)
		root.add_child(person)
		person.stand(MARK, 0.0)
		person.be(true)
		var figure: Node3D = null
		if who.begins_with("new."):
			figure = load("res://scripts/cast/cast.gd").attach(person)
		if play.size() > 1 and play[1] == "hold":
			person.carry("newspaper" if asset == "reader" else "bundle", Vector3(0.0, 1.02, 0.37) if asset == "reader" else (Vector3(0.0, 1.02, 0.25) if asset == "mother" else Vector3(0.0, 1.10, 0.27)),
					{"wide": 0.46, "tall": 0.33} if asset == "reader" else {"size": 0.15 if asset == "mother" else 0.17, "cloth": "khes" if asset == "mother" else "madder"}, Vector3(24, 0, 0) if asset == "reader" else Vector3.ZERO)
		frame_view(bits[1], person)
		person.gaze = camera if bits[1] != "side" and bits[1] != "back" else null
		root.disable_3d = false
		if figure != null and figure.wearing() and play.size() > 1:
			await process_frame
			if play[1] == "glance":
				figure.perform(&"glance", MARK + Vector3(-6.0, 1.6, 3.0))
			elif play[1] == "walk":
				person.walk([MARK + Vector3(0, 0, 30.0)] as Array[Vector3], 1.1)
			elif play[1] != "hold":
				figure.perform(StringName(play[1]))
			await process_frame
			if play[1] != "walk":
				figure.player.active = true
				figure.player.play(StringName(play[1]), 0.0)
				figure.player.seek(float(play[2]) if play.size() > 2 else 1.0, true)
				figure.player.speed_scale = 0.0005
		for i in 24:
			person._process(0.05)
			if figure != null and figure.wearing():
				figure._process(0.05)
		if play.size() > 1 and play[1] == "walk":
			while person.get("_stride") < float(play[2]) if play.size() > 2 else false:
				person._process(1.0 / 60.0)
			person.set_process(false)
			frame_view(bits[1], person, person.position)
		for i in 6:
			await RenderingServer.frame_post_draw
		var picture := root.get_texture().get_image()
		picture.save_png(out.path_join(spec.replace(":", "_").replace("@", "-") + ".png"))
		print(spec, " saved")
		person.free()
	quit()


func frame_view(view: String, person: Node3D, mark := MARK) -> void:
	var eye: float = person.eye
	var from := Vector3(0.0, 1.0, 3.4)
	var to := Vector3(0.0, eye * 0.52, 0.0)
	camera.fov = 34.0
	match view:
		"full":
			from = Vector3(0.55, eye * 0.75, 3.5)
		"side":
			from = Vector3(3.3, eye * 0.75, 0.9)
		"back":
			from = Vector3(-1.2, eye * 0.85, -3.2)
		"bust":
			from = Vector3(-0.22, eye + 0.02, 1.55)
			to = Vector3(0.0, eye - 0.16, 0.1)
			camera.fov = 30.0
		"face":
			from = Vector3(-0.16, eye + 0.0, 0.98)
			to = Vector3(0.0, eye - 0.02, 0.12)
			camera.fov = 25.0
		"profile":
			from = Vector3(0.82, eye + 0.02, 0.62)
			to = Vector3(0.0, eye - 0.02, 0.08)
			camera.fov = 25.0
		"hands":
			from = Vector3(0.12, eye * 0.86, 1.15)
			to = Vector3(0.0, eye * 0.66, 0.15)
			camera.fov = 30.0
		"feet":
			from = Vector3(0.35, 0.55, 1.5)
			to = Vector3(0.0, 0.12, 0.05)
			camera.fov = 32.0
		"child":
			from = Vector3(-0.25, 1.40, 1.7)
			to = Vector3(0.0, 1.28 if eye > 1.3 else eye - 0.1, 0.1)
			camera.fov = 50.0
	camera.position = mark + from
	camera.look_at(mark + to)
