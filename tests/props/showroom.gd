extends Node3D
## Every prop by itself, in the courtyard's own light and air, so that it can be judged before it
## stands in a scene. Open tests/props/showroom.tscn in the editor and press F6, or make pictures:
##
##   godot --path . --resolution 1600x900 --script res://tests/props/pictures.gd -- /ABSOLUTE/OUT
##
## Keys: left and right go from prop to prop, L goes through the levels of detail, N turns the light from
## afternoon to first sun, the mouse turns the prop. Nothing here is part of the game or of its exports.

const MESHES := "res://assets/meshes/props/"
const AssetFactory := preload("res://scripts/core/asset_factory.gd")

const HOME: Array[String] = ["writing_board", "ink_and_pen", "school_bag", "hand_fan", "low_stool", "tiffin", "rolled_dhurrie"]
const STATION: Array[String] = ["lamp_rack", "tail_lamp", "handbell", "fire_buckets", "water_bucket", "parcel_crate"]
## These hang on a wall. The rest stands on the ground.
const HUNG := {"school_bag": 1.05, "hand_fan": 1.0, "lamp_rack": 1.05, "handbell": 0.62, "tail_lamp": 0.92}
## From sun to first_sun in scripts/world/season.gd, as near as a room without a town can come.
const LIGHTS := {
	"afternoon": [Vector3(-36, -53, 0), Color(1.0, 0.985, 0.95), 1.35, 0.50],
	"first_sun": [Vector3(-9, 62, 0), Color(1.0, 0.80, 0.58), 0.85, 0.34],
}

var camera: Camera3D
var sun: DirectionalLight3D
var environment: Environment
var stand: Node3D
var shown := ""
var level := -1
var light := "afternoon"


func _ready() -> void:
	_build_room()
	show_prop(HOME[0])


func _build_room() -> void:
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 14.0
	add_child(sun)
	var fill := ProceduralSkyMaterial.new()
	fill.sky_top_color = Color(0.87, 0.82, 0.80)
	fill.sky_horizon_color = Color(0.97, 0.89, 0.83)
	fill.ground_horizon_color = Color(0.93, 0.79, 0.71)
	fill.ground_bottom_color = Color(0.82, 0.67, 0.57)
	fill.sun_angle_max = 0.0
	var sky := Sky.new()
	sky.sky_material = fill
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	environment.ssao_enabled = true
	environment.ssao_radius = 0.9
	environment.ssao_intensity = 2.6
	environment.ssao_power = 1.5
	environment.ssao_light_affect = 0.2
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	# The game's own plaster and earth, so that the props are seen against what they will stand on.
	for part: Array in [["wall", {"size": Vector3(9, 3.4, 0.5)}, Vector3(0, 0, -0.25)], ["courtyard_floor", {"size": Vector2(9, 9), "crumbs": 40}, Vector3(0, 0, 4.4)]]:
		var made := AssetFactory.create(part[0], part[1])
		made.position = part[2]
		add_child(made)
	camera = Camera3D.new()
	camera.fov = 42.0
	camera.near = 0.02
	add_child(camera)
	stand = Node3D.new()
	add_child(stand)
	set_light(light)


func set_light(which: String) -> void:
	light = which
	var l: Array = LIGHTS[which]
	sun.rotation_degrees = l[0]
	sun.light_color = l[1]
	sun.light_energy = l[2]
	environment.background_energy_multiplier = l[3]


## `only`: a level of detail to be seen at any distance, or -1 for what the game would draw.
func show_prop(which: String, only := -1) -> void:
	shown = which
	level = only
	for old in stand.get_children():
		old.free()
	stand.rotation = Vector3.ZERO
	var made := _place(which, Vector3.ZERO, only)
	if which == "lamp_rack":
		for x: float in [-0.38, 0.0]:
			_place("tail_lamp", made.position + Vector3(x, 0.158, 0.103), only)
	_look_at_it(made)


func _place(which: String, at: Vector3, only: int) -> Node3D:
	var made := AssetFactory.create("props/" + which)
	if at == Vector3.ZERO:
		at = Vector3(0, HUNG[which], 0.03) if HUNG.has(which) else Vector3(0, 0.045, 0.62)
		if which == "writing_board":
			at.z = 0.13
			made.rotation_degrees.x = -15.0
		elif which == "tail_lamp":
			at.z = 0.12
	made.position = at
	stand.add_child(made)
	if only >= 0:
		force(made, only)
	return made


## Shows one level of detail and hides the others, whatever the distance.
static func force(prop: Node3D, only: int) -> void:
	for part: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
		part.visibility_range_begin = 0.0
		part.visibility_range_end = 0.0
		part.visible = String(part.name).ends_with("_LOD%d" % only)


static func room_of(prop: Node3D) -> AABB:
	var room := AABB()
	for part: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
		if part.visible and not String(part.name).contains("_LOD1") and not String(part.name).contains("_LOD2") or room.size == Vector3.ZERO:
			var here := prop.transform * part.get_aabb()
			room = here if room.size == Vector3.ZERO else room.merge(here)
	return room


func _look_at_it(prop: Node3D) -> void:
	var room := room_of(prop)
	var middle := room.get_center()
	var far := maxf(room.size.y, maxf(room.size.x, room.size.z) * 0.72) * 1.75 + 0.10
	camera.position = middle + Vector3(-0.42, 0.40, 1.0).normalized() * far
	camera.look_at(middle)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask != 0:
		var middle := room_of(stand.get_child(0)).get_center()
		var arm := (camera.position - middle).rotated(Vector3.UP, -event.relative.x * 0.008)
		camera.position = middle + arm
		camera.look_at(middle)
	elif event is InputEventKey and event.pressed and not event.echo:
		var all := HOME + STATION
		match event.keycode:
			KEY_RIGHT, KEY_LEFT:
				show_prop(all[posmod(all.find(shown) + (1 if event.keycode == KEY_RIGHT else -1), all.size())])
			KEY_L:
				show_prop(shown, wrapi(level + 1, -1, 3))
			KEY_N:
				set_light("first_sun" if light == "afternoon" else "afternoon")
