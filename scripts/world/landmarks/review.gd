extends Node3D
## Standalone desktop review only. No story state, persistence or travel implied.
const Controls := preload("res://scripts/core/controls.gd")
const Child := preload("res://scripts/world/player.gd")
const Solid := preload("res://scripts/world/solid.gd")
const MODELS := [preload("dera_sahib.gd"), preload("badshahi.gd"), preload("durgiana.gd")]
const NAMES := ["Gurdwara Dera Sahib", "Badshahi Mosque", "Shri Durgiana Mandir"]
const STARTS := [Vector3(0, 0.02, 18), Vector3(0, -3.72, 182), Vector3(1.44, 0.02, 69)]
var child := Child.new()
var site: Node3D
var current := 0
var caption := Label.new()


func _ready() -> void:
	Controls.register()
	add_child(child)
	child.can_move = true
	child.can_look = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("f4d9b7")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("aeb1d2")
	env.ambient_light_energy = 0.6
	get_world_3d().environment = env
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-36, -40, 0)
	sun.light_color = Color("ffe2ba")
	sun.light_energy = 0.7
	sun.shadow_enabled = true
	add_child(sun)
	caption.position = Vector2(18, 16)
	caption.add_theme_constant_override("outline_size", 6)
	add_child(caption)
	visit(0)


func visit(index: int) -> void:
	if site:
		remove_child(site)
		site.queue_free()
	current = index
	site = MODELS[index].new()
	add_child(site)
	if index == 0:
		var apron := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(42, 0.3, 42)
		apron.mesh = mesh
		apron.position.y = -0.16
		site.add_child(apron)
		Solid.box(site, Vector3(0, -0.15, 0), mesh.size)
	child.place(STARTS[index], 0, 6)
	caption.text = (
		NAMES[index]
		+ "   ·   Architectural study\n1–3  Change site     R  Return to start     Esc  Exit"
	)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1, KEY_2, KEY_3:
				visit(event.keycode - KEY_1)
			KEY_R:
				child.place(STARTS[current], 0, 6)
			KEY_ESCAPE:
				get_tree().quit()


func _physics_process(_delta: float) -> void:
	if child.position.y < -6:
		child.place(STARTS[current], 0, 6)
