extends SceneTree
## Light stage to inspect actor and carried-prop contact independently of the town.

const Person := preload("res://scripts/world/person.gd")
const Factory := preload("res://scripts/core/asset_factory.gd")
const Craft := preload("res://scripts/world/detail/craft.gd")
const Things := preload("res://scripts/world/detail/things.gd")

var out := OS.get_environment("FAMILY_FRAMES")
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if out.is_empty() or DisplayServer.get_name() == "headless" or DirAccess.make_dir_recursive_absolute(out) != OK:
		push_error("Set FAMILY_FRAMES to an absolute output directory and run with a renderer.")
		quit(2)
		return
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("92806b")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("fbebe0")
	env.environment.ambient_light_energy = 0.6
	root.add_child(env)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55, 28, 0)
	light.shadow_enabled = true
	root.add_child(light)
	var stage := MeshInstance3D.new()
	stage.mesh = PlaneMesh.new()
	stage.mesh.size = Vector2(20, 20)
	stage.material_override = Factory.material("earth")
	root.add_child(stage)
	var actors: Array[Person] = []
	for figure: String in ["girl", "elder", "girl_up", "elder_up", "mother", "father"]:
		var p := Person.new(figure, figure)
		root.add_child(p)
		var x := [-1.0, 0.0, 1.35, -1.35, -0.45, 0.45]
		p.stand(Vector3(x[actors.size()], 0, 0 if p.seated else -4.0), -12.0)
		p.be(true)
		print(figure, " eye ", p.eye, " pivot ", p._holder.find_child("Neck", true, false).position, " scale ", p._size)
		actors.append(p)
	var mother := actors[4]
	mother.carry("bundle", Vector3(0, 1.02, 0.25), {"size": 0.14, "cloth": "khes"})
	actors[5].carry("bundle", Vector3(0, 1.10, 0.27), {"size": 0.17, "cloth": "madder"})
	var doll: Node3D
	if ResourceLoader.exists("res://scripts/world/family/rag_doll.gd"):
		doll = load("res://scripts/world/family/rag_doll.gd").make()
	else:
		doll = Factory.create("rag_doll", {"held": true})
	root.add_child(doll)
	doll.position = Vector3(-0.72, 0.02, 0.42)
	if "performance" in actors[0]:
		actors[0].performance.cue(doll, 1.2, 0.16)
		actors[1].performance.cue(Vector3(0.5, 1.4, 2), 1.2, 0.12)
	var lens := Camera3D.new()
	lens.fov = 62.0
	root.add_child(lens)
	lens.position = Vector3(-0.36, 0.9, 1.65)
	lens.look_at(Vector3(-0.36, 0.65, 0))
	for i in 30:
		await process_frame
	_snap("seated_low")
	var pair := Craft.new(440)
	Things.shoes(pair)
	var shoes := pair.hang(lens, "Shoes", 0.0, false)
	shoes.position = Vector3(0.285, -0.205, -0.615)
	shoes.rotation_degrees = Vector3(19, 62, 5)
	lens.position.y = 1.4
	lens.look_at(Vector3(-0.36, 0.58, 0))
	await process_frame
	_snap("seated_high")
	shoes.hide()
	for p: Person in actors:
		if p.seated:
			p.be(false)
	doll.visible = false
	for i in 54:
		for p: Person in actors:
			if p.seated:
				continue
			var speed := 0.95 if p.figure == "elder_up" else 1.3
			var path: Array[Vector3] = [Vector3(p.position.x, 0, 0)]
			var seconds := (1.0 if i < 42 else 5.0) / 60.0
			p.go_along(path, speed * seconds, seconds)
		await process_frame
		if i in [22, 31, 41, 48, 53]:
			lens.position = Vector3(0, 0.9 if i < 32 else 1.4, mother.position.z + 2.03)
			lens.look_at(Vector3(0, 0.82, mother.position.z))
			await process_frame
			_snap("walk_%s" % i)
	quit(1 if failed else 0)


func _snap(label: String) -> void:
	RenderingServer.force_draw(false, 1.0 / 12.0)
	var image := root.get_texture().get_image()
	var ok := image != null and image.save_png(out.path_join(label + ".png")) == OK
	failed = failed or not ok
	print("capture ", label, " ", ok)
