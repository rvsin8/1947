extends Node3D
## Optional visits outside the campaign. No access to the family save.
const Encounter := preload("encounter.gd")
const Touch := preload("res://scripts/ui/touch_controls.gd")
const Menu := preload("res://scripts/ui/menu_kit.gd")
const Lettering := preload("res://scripts/core/lettering.gd")
const Controls := preload("res://scripts/core/controls.gd")
const Child := preload("res://scripts/world/player.gd")
const Solid := preload("res://scripts/world/solid.gd")
const MODELS := [preload("dera_sahib.gd"), preload("badshahi.gd"), preload("durgiana.gd")]
const NAMES := ["Gurdwara Dera Sahib", "Badshahi Mosque", "Shri Durgiana Mandir"]
const STARTS := [Vector3(0, 0.02, 18), Vector3(0, -3.72, 182), Vector3(1.44, 0.02, 72)]
var child := Child.new()
var site: Node3D
var current := 0
var caption: Label
var subtitle: Label
var menu := CenterContainer.new()
var resume: Button
var touch := Touch.new()
var visits: Dictionary = {}
var encounter: Encounter
var player := child
var sun := DirectionalLight3D.new()


func _ready() -> void:
	Controls.register()
	add_child(child)
	child.can_move = true
	child.can_look = true
	get_viewport().disable_3d = false
	Controls.hold_mouse(true)
	Lettering.fit_to(get_window())
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("f4d9b7")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("aeb1d2")
	env.ambient_light_energy = 0.6
	get_world_3d().environment = env
	sun.rotation_degrees = Vector3(-36, -40, 0)
	sun.light_color = Color("ffe2ba")
	sun.light_energy = 0.7
	sun.shadow_enabled = true
	add_child(sun)
	caption = Menu.text("", 18)
	caption.position = Vector2(18, 16)
	caption.add_theme_constant_override("outline_size", 6)
	add_child(caption)
	subtitle = Menu.text("", 22, 560)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_constant_override("outline_size", 7)
	add_child(subtitle)
	subtitle.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	subtitle.grow_vertical = Control.GROW_DIRECTION_BEGIN
	subtitle.offset_left = -subtitle.custom_minimum_size.x / 2
	subtitle.offset_right = subtitle.custom_minimum_size.x / 2
	subtitle.offset_bottom = -68
	subtitle.offset_top = -68
	add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := Menu.panel(14)
	menu.add_child(panel)
	var list := Menu.column(2)
	panel.add_child(list)
	list.add_child(Menu.text("Places of refuge  ·  Summer 1947", 22))
	list.add_child(
		Menu.text(
			"Fictional encounters in architectural studies.\nEach visit has its own clock.", 16
		)
	)
	resume = Menu.button("Resume", set_menu.bind(false))
	list.add_child(resume)
	for i in NAMES.size():
		list.add_child(Menu.button(NAMES[i], visit.bind(i)))
	list.add_child(Menu.button("Return to the cover", leave))
	menu.hide()
	touch.game = self
	add_child(touch)
	visit(0)


func visit(index: int) -> void:
	if encounter:
		site.remove_child(encounter)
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
	if not visits.has(index):
		visits[index] = Encounter.new(index)
	encounter = visits[index]
	site.add_child(encounter)
	set_menu(false)


func set_menu(open: bool) -> void:
	menu.visible = open
	child.process_mode = Node.PROCESS_MODE_DISABLED if open else Node.PROCESS_MODE_INHERIT
	child.can_move = not open
	child.can_look = not open
	site.process_mode = Node.PROCESS_MODE_DISABLED if open else Node.PROCESS_MODE_INHERIT
	subtitle.visible = not open
	Controls.hold_mouse(not open)
	if open:
		touch.let_go()
		resume.grab_focus()
	else:
		resume.release_focus()


func leave() -> void:
	Controls.hold_mouse(false)
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _exit_tree() -> void:
	for item: Encounter in visits.values():
		if not item.get_parent():
			item.free()


func touch_active() -> bool:
	return not menu.visible


func touch_prompt() -> bool:
	return encounter != null and encounter.prompt(child.position) != ""


func touch_cloth() -> bool:
	return false


func _input(event: InputEvent) -> void:
	Controls.notice(event)
	if not menu.visible and event is InputEventMouseButton and event.pressed:
		Controls.hold_mouse(true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		set_menu(not menu.visible)
		get_viewport().set_input_as_handled()
	elif menu.visible:
		return
	elif event.is_action_pressed("use"):
		encounter.use(child.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1, KEY_2, KEY_3:
				visit(event.keycode - KEY_1)
			KEY_R:
				child.place(STARTS[current], 0, 6)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		set_menu(true)


func _physics_process(delta: float) -> void:
	if menu.visible:
		return
	encounter.advance(delta)
	# Approximate summer sun, with local +Z facing east for the mosque.
	var minute := int(encounter.clock.minute)
	var hour_angle := deg_to_rad((encounter.clock.minute / 60.0 - 12) * 15)
	var lat := deg_to_rad(31.6)
	var dec := deg_to_rad(15.0)
	var to_sun := Vector3(
		sin(dec) * cos(lat) - cos(dec) * sin(lat) * cos(hour_angle),
		sin(dec) * sin(lat) + cos(dec) * cos(lat) * cos(hour_angle),
		-cos(dec) * sin(hour_angle)
	)
	sun.look_at(sun.global_position - to_sun)
	sun.light_energy = 0.7 * smoothstep(-0.05, 0.22, to_sun.y)
	caption.text = (
		NAMES[current]
		+ "  ·  %02d:%02d" % [minute / 60 % 24, minute % 60]
		+ "\n"
		+ Controls.words("Esc   Places of refuge")
		+ "   ·   Architectural study"
	)
	var action := encounter.prompt(child.position)
	subtitle.text = encounter.guidance(child.position)
	if action != "":
		subtitle.text += "\n" + Controls.words(action)
	if child.position.y < -6:
		child.place(STARTS[current], 0, 6)
