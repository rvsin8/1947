extends Node3D
## Optional visits outside the campaign. No access to the family save.
const Encounter := preload("encounter.gd")
const Touch := preload("res://scripts/ui/touch_controls.gd")
const Menu := preload("res://scripts/ui/menu_kit.gd")
const Lettering := preload("res://scripts/core/lettering.gd")
const Controls := preload("res://scripts/core/controls.gd")
const Child := preload("res://scripts/world/player.gd")
const Solid := preload("res://scripts/world/solid.gd")
const Lahore := preload("lahore.gd")
const Mandir := preload("amritsar.gd")
const Passage := preload("passage.gd")
const TownClock := preload("res://scripts/world/town_clock.gd")
var automated_camera := false
var journey: Passage
var confirmed := false
var departures: Array[Button] = []
var departure_minute := 0.0
const NAMES := ["Gurdwara Dera Sahib", "Badshahi Mosque", "Shri Durgiana Mandir"]
var starts := [
	Lahore.locate(Lahore.DERA) + Vector3(0, 0.02, 18),
	Vector3(0, -3.72, 182),
	Vector3(1.44, 0.02, 72)
]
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


func _backing(label: Label) -> void:
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(Lettering.BOX, 0.86)
	plate.set_corner_radius_all(6)
	plate.content_margin_left = 16
	plate.content_margin_right = 16
	plate.content_margin_top = 7
	plate.content_margin_bottom = 7
	label.add_theme_stylebox_override("normal", plate)


func _place_dialogue() -> void:
	var room := get_viewport().get_visible_rect().size.x
	var width := 660.0 * Lettering.grow
	if Controls.touching() or Controls.hand_held():
		# Keep both edges inside the innermost touch button (Low).
		var low: Array = Touch.BUTTONS[1]
		width = minf(width, room - 2 * (low[2] + low[4] + 12) * Lettering.grow)
	subtitle.custom_minimum_size.x = width
	subtitle.offset_left = -width / 2
	subtitle.offset_right = width / 2
	subtitle.offset_bottom = -32
	subtitle.offset_top = -32


func _ready() -> void:
	Controls.register()
	add_child(child)
	child.can_move = true
	child.can_look = true
	get_viewport().disable_3d = false
	if not automated_camera:
		Controls.hold_mouse(true)
	Lettering.fit_to(get_window(), Controls.touching())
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
	if (
		OS.has_feature("mobile")
		or RenderingServer.get_current_rendering_method() == "gl_compatibility"
	):
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.directional_shadow_max_distance = 44.0
		sun.directional_shadow_split_1 = 0.30
	add_child(sun)
	caption = Menu.text("", 23)
	caption.position = Vector2(18, 16)
	_backing(caption)
	add_child(caption)
	subtitle = Menu.text("", 25, 560)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_backing(subtitle)
	add_child(subtitle)
	subtitle.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	subtitle.grow_vertical = Control.GROW_DIRECTION_BEGIN
	get_viewport().size_changed.connect(_place_dialogue)
	_place_dialogue()
	add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := Menu.panel(14)
	menu.add_child(panel)
	var list := Menu.column(2)
	panel.add_child(list)
	list.add_child(Menu.text("Places of refuge  ·  Summer 1947", 22))
	var note := "Architectural studies with fictional encounters.\nWalk via Hazuri Bagh or take a cart to the railway."
	list.add_child(Menu.text(note, 16))
	resume = Menu.button("Resume", set_menu.bind(false))
	list.add_child(resume)
	for i in NAMES.size():
		var button := Menu.button(NAMES[i], visit.bind(i))
		list.add_child(button)
		departures.append(button)
	list.add_child(Menu.button("Return to the cover", leave))
	menu.hide()
	touch.game = self
	add_child(touch)
	visit(0)


func visit(index: int) -> void:
	if journey:
		return
	confirmed = false
	if not site or (index == 2) != (current == 2):
		if site:
			for item: Encounter in visits.values():
				if item.get_parent() == site:
					site.remove_child(item)
			remove_child(site)
			site.queue_free()
		site = Mandir.new() if index == 2 else Lahore.new()
		add_child(site)
		Passage.stand(site, index == 2)
		for i in [2] if index == 2 else [0, 1]:
			if not visits.has(i):
				visits[i] = Encounter.new(i)
				if i == 0:
					visits[i].position = Lahore.locate(Lahore.DERA)
				elif visits.has(0):
					visits[i].clock = visits[0].clock
			site.add_child(visits[i])
	current = index
	encounter = visits[index]
	child.place(starts[index], 0, 6)
	set_menu(false)


func _near_cart() -> bool:
	return child.position.distance_to(Passage.rank(current == 2)) < 3.2


func _board() -> void:
	confirmed = false
	departure_minute = encounter.clock.minute
	journey = Passage.new(current != 2)
	add_child(journey)
	site.hide()
	site.process_mode = Node.PROCESS_MODE_DISABLED
	# The coach rides on a separate strip of track. Disable city collisions while seated.
	child.collision_mask = 0
	child.can_move = false
	child.place(journey.coach.position + Vector3(-0.59, 0.86, -0.93), 0)
	child.ride(journey.coach)
	for button in departures:
		button.hide()


func _travel(delta: float) -> void:
	journey.advance(delta)
	var wanted := departure_minute + Passage.MINUTES * journey.elapsed / Passage.TIME
	encounter.advance(maxf(0, wanted - encounter.clock.minute) * TownClock.PACE)
	_light_visit()
	var minute := int(encounter.clock.minute)
	caption.text = (
		("Lahore → Amritsar" if journey.eastbound else "Amritsar → Lahore")
		+ "  ·  %02d:%02d" % [minute / 60 % 24, minute % 60]
	)
	subtitle.text = journey.description() + "\n" + Controls.words("E   Skip the ride")
	if journey.elapsed < Passage.TIME:
		return
	var target := 2 if journey.eastbound else 1
	child.collision_mask = Solid.WALKER
	journey.queue_free()
	journey = null
	for button in departures:
		button.show()
	visit(target)
	var stop := Passage.rank(target == 2)
	child.place(stop + Vector3(3.55, 0.03, 0), 0 if target == 2 else -90, 0)


func _on_walk() -> bool:
	return current != 2 and child.position.z > 195 and child.position.distance_to(starts[0]) > 33


func _route() -> String:
	if child.position.x > 41 and child.position.z < 302:
		return "Follow the garden wall south to the central path."
	if child.position.x > 41 and child.position.z > 324:
		return "Dera Sahib is at the north end of the lane beside the fort."
	if child.position.x > 41:
		return "Follow the brick bands north to Dera Sahib or south to Hazuri Bagh."
	return "Badshahi Mosque lies west of the garden. The lane to Dera Sahib runs north along the fort."


func set_menu(open: bool) -> void:
	menu.visible = open
	child.process_mode = Node.PROCESS_MODE_DISABLED if open else Node.PROCESS_MODE_INHERIT
	child.can_move = not open
	child.can_look = not open
	site.process_mode = Node.PROCESS_MODE_DISABLED if open or journey else Node.PROCESS_MODE_INHERIT
	if journey:
		child.can_move = false
	caption.visible = not open
	subtitle.visible = not open and subtitle.text != ""
	if not automated_camera:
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
	return (
		journey != null
		or _near_cart()
		or (encounter != null and encounter.prompt(child.position) != "")
	)


func touch_cloth() -> bool:
	return false


func _input(event: InputEvent) -> void:
	Controls.notice(event)
	if not menu.visible and event is InputEventMouseButton and event.pressed:
		Controls.hold_mouse(true, true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		set_menu(not menu.visible)
		get_viewport().set_input_as_handled()
	elif menu.visible:
		return
	elif event.is_action_pressed("use"):
		if journey:
			_travel(Passage.TIME)
		elif _near_cart():
			if confirmed:
				_board()
			else:
				confirmed = true
		else:
			encounter.use(child.position)
	elif journey:
		return
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1, KEY_2, KEY_3:
				visit(event.keycode - KEY_1)
			KEY_R:
				child.place(starts[current], 0, 6)


func _notification(what: int) -> void:
	if not automated_camera and what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		set_menu(true)


func _physics_process(delta: float) -> void:
	if menu.visible:
		return
	if journey:
		_travel(delta)
		subtitle.visible = true
		return
	if current != 2:
		current = 0 if child.position.x > 62 and child.position.z > 195 else 1
		encounter = visits[current]
	encounter.advance(delta)
	_light_visit()
	var minute := int(encounter.clock.minute)
	caption.text = (
		("Lahore  ·  Hazuri Bagh" if _on_walk() else NAMES[current])
		+ "  ·  %02d:%02d" % [minute / 60 % 24, minute % 60]
		+ "\n"
		+ Controls.words("Esc   Places of refuge")
		+ "   ·   Architectural study"
	)
	var action := encounter.prompt(child.position)
	subtitle.text = _route() if _on_walk() else encounter.guidance(child.position)
	if subtitle.text == "" and current != 2 and encounter.rested:
		subtitle.text = (
			"Pass through the pavilion and turn left for Hazuri Bagh."
			if current == 0
			else "Take the east steps down to Hazuri Bagh."
		)
	if action != "":
		subtitle.text += "\n" + Controls.words(action)
	if _near_cart():
		var destination := "Lahore" if current == 2 else "Amritsar"
		subtitle.text = Controls.words("E   Ask about the train to " + destination)
		if confirmed:
			subtitle.text = (
				"Cart and train to "
				+ destination
				+ "  ·  90 minutes in the story\n"
				+ Controls.words("E   Travel     Walk away to stay")
			)
	else:
		confirmed = false
		if current == 2 and child.position.z > 74:
			subtitle.text = "The temple bank is at one end of the street. The cart for the station waits at the other."
		elif current == 2 and child.position.z > 66 and child.position.x < -7:
			subtitle.text = "Take the street opposite the bank to the station cart."
		elif (
			current == 2
			and child.position.z > 66
			and action == ""
			and encounter.line == ""
			and encounter.phase == Encounter.INTRO
		):
			subtitle.text += "\nThe station road is to the left as you face the bridge."
		elif _on_walk() and child.position.x < 42:
			subtitle.text += "\nThe station cart waits south of the pavilion."
	subtitle.visible = subtitle.text != ""
	if child.position.y < -6:
		child.place(starts[current], 0, 6)


func _light_visit() -> void:
	# Approximate summer sun, with local +Z facing east for the mosque.
	var hour_angle := deg_to_rad((encounter.clock.minute / 60.0 - 12) * 15)
	var lat := deg_to_rad(31.6)
	var dec := deg_to_rad(15.0)
	var to_sun := Vector3(
		sin(dec) * cos(lat) - cos(dec) * sin(lat) * cos(hour_angle),
		sin(dec) * sin(lat) + cos(dec) * cos(lat) * cos(hour_angle),
		-cos(dec) * sin(hour_angle)
	)
	if current != 2:
		var offset := Lahore.metres(Lahore.PAVILION)
		to_sun = to_sun.rotated(Vector3.UP, -atan2(offset.x, offset.y))
	sun.look_at(sun.global_position - to_sun)
	sun.light_energy = 0.7 * smoothstep(-0.05, 0.22, to_sun.y)
	var day := smoothstep(-0.14, 0.16, to_sun.y)
	var warmth := smoothstep(0.0, 0.38, to_sun.y)
	var env := get_world_3d().environment
	env.background_color = Color("28354f").lerp(Color("e49262").lerp(Color("f4d9b7"), warmth), day)
	env.ambient_light_color = Color("889cc7").lerp(Color("aeb1d2"), day)
	env.ambient_light_energy = lerpf(0.28, 0.6, day)
	sun.light_color = Color("ff9c63").lerp(Color("ffe2ba"), warmth)
	if site is Mandir:
		site.light_street(1.0 - smoothstep(-0.045, 0.025, to_sun.y))
