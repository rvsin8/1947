extends Node3D
## The world of the story: the family's courtyard (about 9x9 m) among flat-roofed houses, under the
## same haze and smoke as the rooftops shot, with the lane and what lies along it (lane.gd). The
## intro flies down into it and the child then walks about in it. Everything is built through
## AssetFactory. North is -z. In July the sun is in the south-west, as in the reference picture.

const HandMill := preload("res://scripts/world/detail/hand_mill.gd")
const AssetFactory := preload("res://scripts/core/asset_factory.gd")
const MeshKit := preload("res://scripts/core/mesh_kit.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Heights := preload("res://scripts/world/detail/height_marks.gd")
const Terrace := preload("res://scripts/world/detail/terrace.gd")
const Lane := preload("res://scripts/world/lane.gd")
const Season := preload("res://scripts/world/season.gd")
const Washing := preload("res://scripts/world/detail/washing.gd")
const TerraceVine := preload("res://scripts/world/detail/terrace_vine.gd")
const CourtFinish := preload("res://scripts/world/detail/court_finish.gd")
const Dress := preload("res://scripts/world/detail/dress.gd")
const OldCity := preload("res://scripts/world/old_city/old_city.gd")
const Katra := preload("res://scripts/world/old_city/katra.gd")
const Gather := preload("res://scripts/world/gather.gd")
const Solid := preload("res://scripts/world/solid.gd")
const DomeShader: Shader = preload("res://shaders/haze_dome.gdshader")

const COURT_HALF := 4.5
const GRANDFATHERS_BED := Vector3(2.58, 0, -1.60)
const GRANDFATHERS_TURN := 55.0
const HOME_LAMP := Vector3(4.36, 1.80, 0.55)
const HAZE := Color(0.785, 0.695, 0.575)
## Turned like this, the sky shows its tallest smoke over the wall that the child sees first.
const CHILD_SKY_TURN := 54.0

# House kinds in the streets around, repeated in different spots and directions.
const HOUSES: Array = [
	{"size": Vector3(6.2, 3.5, 6.4), "mumti": Vector2(-1.4, -1.2)},
	{"size": Vector3(7.4, 5.0, 6.0), "mumti": Vector2(1.7, -0.9),
		"openings": {0: [["window", -2.4], ["door", -0.2], ["window", 2.1, 3.2], ["window", -1.6, 3.2]], 3: [["window", 0.8, 3.2], ["window", -1.2]]}},
	{"size": Vector3(5.2, 3.0, 5.0), "eave": true, "beams": [0, 2, 3]},
	{"size": Vector3(6.6, 5.6, 6.8), "mumti": Vector2(0.9, 1.1),
		"openings": {0: [["door", 1.2], ["window", -1.6, 3.7], ["window", 1.4, 3.7]], 3: [["window", 1.1], ["window", -1.3, 3.7]]}},
	{"size": Vector3(8.8, 3.3, 5.4), "mumti": Vector2(-2.7, -0.4), "openings": {0: [["window", -2.8], ["door", 0.4], ["window", 2.6]]}},
]
const FAR_HOUSES: Array = [
	{"far": true, "size": Vector3(6.4, 3.5, 6.2), "mumti": Vector2(-1.4, -1.2)},
	{"far": true, "size": Vector3(7.0, 5.2, 6.4), "mumti": Vector2(1.6, 0.9)},
	{"far": true, "size": Vector3(5.6, 3.0, 5.4)},
	{"far": true, "size": Vector3(7.4, 4.3, 5.8), "mumti": Vector2(-2.0, 1.0)},
]
const TREES: Array = [
	{"tall": 8.6, "spread": 3.5, "seed": 1},
	{"tall": 6.8, "spread": 2.9, "seed": 2},
]
const FAR_TREES: Array = [
	{"tall": 8.0, "spread": 3.4, "seed": 11, "sprays": 22, "spray_size": 1.5},
	{"tall": 7.0, "spread": 3.8, "seed": 12, "sprays": 22, "spray_size": 1.5},
]
# The houses along the lane itself are in lane.gd.
# [house kind, x, z, quarter turns, small turn in degrees]
const STREETS: Array = [
	[1, 11.4, -6.9, 0, 0.0], [3, -14.6, -18.4, 0, 3.0],
	[4, -21.0, -28.0, 0, 2.0], [1, -10.4, -27.0, 0, 4.0],
	[0, -27.0, -39.5, 0, 0.0], [2, -15.0, -38.0, 0, -5.0], [1, -4.4, -40.0, 0, 2.0], [4, 7.0, -38.5, 0, 3.0], [3, 18.0, -39.5, 0, -2.0], [2, 28.0, -37.0, 1, 0.0],
	[4, -20.0, -52.0, 0, 0.0], [3, -8.0, -53.0, 0, 3.0], [0, 3.0, -52.0, 0, -3.0], [1, 14.0, -53.0, 0, 2.0], [4, 27.0, -51.0, 0, 0.0],
	[3, 11.4, 2.2, 3, 2.0], [0, 11.0, 12.4, 0, -3.0], [2, 21.0, -7.0, 0, 3.0], [4, 21.5, 5.0, 3, 0.0],
	[2, -17.6, -0.4, 1, 3.0], [1, -13.6, 12.4, 1, -2.0], [0, -22.5, -9.0, 0, 0.0], [3, -23.0, 5.0, 1, 2.0],
	[4, -3.6, 16.4, 2, 2.0], [2, 6.4, 16.8, 2, -3.0], [1, 1.0, 26.0, 2, 0.0],
]

var mill: HandMill
var sun: DirectionalLight3D
var environment: Environment
var _branches: ShaderMaterial
var door_sheet: MeshInstance3D
var radio_light: OmniLight3D
var radio_pos := Vector3(4.64, 1.24, -0.8)
var lane: Lane
## What belongs to every day here and is packed or taken in on the morning of 13 August.
var everyday: Node3D
## The blanket on the child's own bed.
var blanket: Node3D
var _put_away := false
var _threshold: OmniLight3D
var roof: Terrace
var heights: Heights
var season: Season
## Things in the courtyard that are only there in one of the two months.
var july: Node3D
var august: Node3D
## The family's lantern in the wall niche: once dark, once lit.
var home_lamp: Node3D
var home_lamp_lit: Node3D
## The bar across the lane door; only there when somebody has put it up.
var home_bar: Node3D
## The little sister's top, and Grandfather's shoes, which are only there on 13 August.
var top: Node3D
var shoes: Node3D
## Moment of the smoke's drift, in seconds. The director sets it while the intro runs.
var smoke_clock := 0.0
## Turns the picture in the sky round the horizon, in degrees clockwise seen from above.
var sky_turn := 0.0:
	set(value):
		sky_turn = value
		_dome.set_shader_parameter("turned", deg_to_rad(value))

var _dome: ShaderMaterial
var _flicker_t := 0.0


func build() -> void:
	for make: Callable in tasks():
		make.call()


## The title can draw another few stitches between long operations.
## The stage does not process or render until this list is finished.
func tasks() -> Array[Callable]:
	var work: Array[Callable] = [_build_light,_build_sky,_build_courtyard,_build_lane,_build_streets,_build_solids,_weather]
	work.append_array(Dress.new().tasks(self))
	work.append_array(OldCity.new().tasks(self))
	work.append(_finish)
	return work


func _build_lane() -> void:
	lane = Lane.new()
	lane.name = "Lane"
	add_child(lane)
	lane.build()


func _weather() -> void:
	season = Season.new(sun, environment, _dome)
	lane.glow(home_lamp_lit, 2.0, 7.5, -0.20).position.x = -0.22
	light_home_lamp(false)


func _finish() -> void:
	CourtFinish.dress(self)
	_sort_the_linen()
	mill = HandMill.new(HandMill.LAHORE,-90.,11)
	add_child(mill)
	heights = Heights.new()
	add_child(heights)
	heights.build()
	set_month(false)
	if Gather.wanted():
		_join_what_stands_still()
		_index_court()
		# Evaluate after the player and every story camera have moved, even
		# on the first frame of a cut. Never expose a blank doorway for a frame.
		RenderingServer.frame_pre_draw.connect(_before_drawing)
	_branches = TerraceVine.new(1369).plant(self)


## Doors, bars, lamps and the like stay as they are: the stage and the lane keep them at hand.
func _join_what_stands_still() -> void:
	var apart := Gather.held_by(self) + Gather.held_by(lane)
	# The last one is where the lampman stands with his.
	var lamps: Array[Vector3] = [HOME_LAMP, lane.room_lamp.position, lane.shop_lamp.position, Vector3(17.4, 1.0, -21.0)]
	Gather.join(self, [get_node("Courtyard"), lane, get_node("Town")], apart, "Town", lamps)
	for month: Node3D in [july, everyday, august, lane.july, lane.august]:
		Gather.join(month, [month], apart)


## The two quilts on the family's line and the blanket on the child's bed can be taken away by themselves.
func _sort_the_linen() -> void:
	var line := july.get_node("cloth_line") as Node3D
	for cloth: Node3D in line.get_children():
		if cloth.get_meta("dye", "") == "quilt":
			line.remove_child(cloth)
			cloth.transform = line.transform * cloth.transform
			everyday.add_child(cloth, true)
			var sheet := cloth as MeshInstance3D
			if sheet.mesh.get_aabb().get_center().x < 0.0:
				door_sheet = sheet
	blanket = Node3D.new()
	blanket.name = "Blanket"
	for bed: Node3D in july.get_parent().get_children():
		if bed.has_meta("made_of") and bed.get_meta("made_of")[1].get("spread", false):
			var spread := bed.get_node("khes") as Node3D
			bed.remove_child(spread)
			spread.transform = bed.transform * spread.transform
			blanket.add_child(spread)
	july.get_parent().add_child(blanket)


## On the morning of 13 August. See detail/leaving.gd.
func put_away(on: bool) -> void:
	_put_away = on
	everyday.visible = not on
	if july.visible:
		Lane.harden([everyday])


## The top lies on its side by the string.
func lay_top() -> void:
	top.position = Vector3(0.44, 0.059, 3.62)
	top.rotation_degrees = Vector3(68, 20, 0)


func light_home_lamp(on: bool) -> void:
	home_lamp.visible = not on
	home_lamp_lit.visible = on
	lane.light(home_lamp_lit, on)


## Sets out the courtyard and the lane for July, or for 14 August. Without `solid` only the look
## changes: nothing appears in the way of a child who already stands there.
func set_month(is_august: bool, solid := true) -> void:
	roof.bedclothes.visible = not is_august
	july.visible = not is_august
	august.visible = is_august
	if solid:
		Lane.harden([july, august])
		put_away(_put_away)
	home_bar.visible = false
	lay_top()
	shoes.visible = false
	lane.set_month(is_august, solid)


func _process(delta: float) -> void:
	_flicker_t += delta
	if _branches and not Settings.steady_view:
		_branches.set_shader_parameter("breeze", _flicker_t)
	smoke_clock += delta
	_dome.set_shader_parameter("clock", smoke_clock)
	_threshold.visible = season.look == "august"
	var eyes := get_viewport().get_camera_3d()
	if eyes != null:
		if season.lanes != null:
			season.lanes.look_from(eyes.global_position)
		elif Settings.on_opengl():
			Season.LaneLight.sky_from(eyes.global_position.x)
	if radio_light != null:
		radio_light.visible = everyday.is_visible_in_tree()
		radio_light.light_energy = 0.20 + 0.03 * sin(_flicker_t * 9.0) + 0.02 * sin(_flicker_t * 23.0)


func _build_light() -> void:
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-36.0, -53.0, 0.0)
	# The warmth of the picture is in its walls; the light itself measures close to white.
	sun.light_color = Color(1.0, 0.985, 0.95)
	sun.light_energy = 1.35
	Settings.fit_shadows(sun)
	sun.directional_shadow_split_2 = 0.28
	sun.directional_shadow_split_3 = 0.55
	sun.directional_shadow_blend_splits = true
	add_child(sun)

	# This sky is never seen; it lights the shadows, warm from the ground and pale from above.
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
	# Light from a sky is scaled by the background's energy, not by ambient_light_energy.
	environment.background_energy_multiplier = 0.50
	if OS.has_feature("web"):
		# The painted dome supplies the visible sky. Use a bounded fill light
		# instead of filtering the changing procedural sky into a cubemap.
		environment.background_mode = Environment.BG_COLOR
		environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	environment.fog_enabled = true
	environment.fog_light_color = HAZE
	# Clear air close by, then the houses sink into the haze, as in the picture.
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_depth_begin = 12.0
	environment.fog_depth_end = 190.0
	environment.fog_depth_curve = 0.85
	environment.fog_density = 0.92
	environment.fog_sky_affect = 0.0
	# OpenGL would first have to put the picture through a second round, which swallows its dark tones.
	environment.ssao_enabled = not Settings.on_opengl()
	environment.ssao_radius = 0.9
	environment.ssao_intensity = 2.6
	environment.ssao_power = 1.5
	environment.ssao_light_affect = 0.2
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = environment
	add_child(we)


func _build_sky() -> void:
	_dome = ShaderMaterial.new()
	_dome.shader = DomeShader
	_dome.set_shader_parameter("sun_way", sun.basis.z)
	var ball := SphereMesh.new()
	ball.radius = 10.0
	ball.height = 20.0
	var dome := MeshInstance3D.new()
	dome.name = "Haze"
	dome.mesh = ball
	dome.material_override = _dome
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The shader keeps it centred on whoever is looking, so never cull it.
	dome.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	add_child(dome)


func _put(parent: Node3D, asset: String, at: Vector3, turn_deg: float = 0.0, params: Dictionary = {}, coarse := false) -> Node3D:
	var made := AssetFactory.create(asset, params, coarse)
	made.position = at
	made.rotation_degrees.y = turn_deg
	parent.add_child(made)
	return made


func _build_courtyard() -> void:
	var court := Node3D.new()
	court.name = "Courtyard"
	add_child(court)
	july = Node3D.new()
	july.name = "July"
	court.add_child(july)
	everyday = Node3D.new()
	everyday.name = "Everyday"
	july.add_child(everyday)
	august = Node3D.new()
	august.name = "August"
	court.add_child(august)
	_put(court, "courtyard_floor", Vector3.ZERO, 0.0, {"size": Vector2(9.1, 9.1)})

	# Rooms to the north and south, walls to the east (with the radio) and west (towards the lane).
	_put(court, "house", Vector3(0, 0, -COURT_HALF - 2.8), 0.0, {"near": true, "size": Vector3(10.4, 3.35, 5.6),
			"openings": {MeshKit.FRONT: [["door", 2.0], ["window", -1.3]]}, "beams": [MeshKit.FRONT], "mumti": Vector2(-3.3, -1.3), "parapet": 0.7})
	_put(court, "house", Vector3(0, 0, COURT_HALF + 2.6), 180.0, {"near": true, "size": Vector3(10.4, 3.05, 5.2),
			"openings": {MeshKit.FRONT: [["door", 1.7], ["window", -1.9]]}, "beams": [MeshKit.FRONT], "eave": true, "parapet": 0.5})
	_put(court, "wall", Vector3(COURT_HALF + 0.25, 0, 0), -90.0,
			{"size": Vector3(9.5, 3.6, 0.5), "openings": [["niche", radio_pos.z]], "band": true, "beams": true})
	_put(court, "wall", Vector3(-COURT_HALF - 0.22, 0, 0), 90.0, {"size": Vector3(9.5, 2.7, 0.44), "openings": [["way", -3.0]]})

	_put(everyday, "radio", Vector3(radio_pos.x, radio_pos.y - 0.17, radio_pos.z), -90.0)
	# There is no current on 14 August: the radio stands there dark.
	_put(august, "radio", Vector3(radio_pos.x, radio_pos.y - 0.17, radio_pos.z), -90.0, {"dark": true})
	_put(court, "manji", Vector3(-2.3, 0, -1.6), 2.0)
	_put(court, "manji", Vector3(-2.4, 0, 0.75), 6.0, {"spread": true})
	_put(court, "manji", GRANDFATHERS_BED, GRANDFATHERS_TURN, {"high": 0.40})
	_put(everyday, "trunk", Vector3(-1.45, 0.02, -4.12), 2.0)
	# Washing hung by the lane door.
	var family_linen := _put(july, "cloth_line", Vector3(-2.2, 0, 2.15), 0.0, {"long": 3.7, "high": 1.92, "slack": 0.07, "posts": true,
			"cloths": [["quilt", 0.70, 1.16, 1.52], ["indigo", 1.88, 1.08, 1.44], ["quilt", 3.00, 1.06, 1.50]]})
	family_linen.set_meta("family_linen", true)
	# August: what can be carried stands ready by the door.
	_put(august, "trunk", Vector3(-3.55, 0.02, 1.72), 96.0)
	_put(august, "bedroll", Vector3(-2.75, 0.02, 2.05), 24.0)
	_put(august, "bundle", Vector3(-3.15, 0.02, 2.45), 0.0, {"size": 0.25, "cloth": "madder"})
	var folded := _put(august, "bundle", Vector3(-2.62, 0.02, 2.62), 50.0, {"size": 0.21, "cloth": "indigo"})
	folded.set_meta("family_bundle", true)
	Washing.mend_bundle(folded)
	# The last of the light off the lime at the mouth of the lane.
	_threshold = OmniLight3D.new()
	_threshold.name = "DoorwayBounce"
	_threshold.position = Vector3(-3.10, 1.43, 3.04)
	_threshold.light_color = Color(1.0, 0.87, 0.71)
	_threshold.light_energy = 1.15 if Settings.on_opengl() else 2.1
	_threshold.omni_range = 2.90
	_threshold.visible = false
	august.add_child(_threshold)
	_put(court, "ghara", Vector3(0.62, 0.02, -4.12), 0.0, {"stuff": "brass", "scale": 0.82})
	_put(court, "ghara", Vector3(3.85, 0.02, 3.75), 0.0, {"shape": "jar"})
	_put(court, "ghara", Vector3(3.25, 0.02, 3.95), 40.0)
	_put(court, "ghara", Vector3(3.95, 0.02, 3.15), 0.0, {"shape": "wide"})
	_put(court, "ghara", Vector3(3.86, 0.02, -3.82), 70.0, {"shape": "jar", "scale": 1.12})
	_put(court, "ghara", Vector3(3.30, 0.02, -4.08), 10.0, {"scale": 0.95})
	_put(court, "ghara", Vector3(4.10, 0.02, -3.15), 0.0, {"shape": "wide", "scale": 0.9})
	var ladder := _put(court, "ladder", Vector3(-0.15, 0, -3.1), 0.0, {"length": 4.5})
	ladder.rotation_degrees.x = -17.5
	_put(court, "stick_bundle", Vector3(-4.0, 0, -4.44), 4.0)
	_put(court, "loose_planks", Vector3(4.47, 0, 2.5), -90.0)
	_put(everyday, "draped_cloth", Vector3(COURT_HALF + 0.25, 3.63, 1.25), -90.0, {"wide": 1.15, "drop": 0.95, "thick": 0.5})
	_put(everyday, "draped_cloth", Vector3(1.05, 4.08, -COURT_HALF - 0.175), 0.0, {"wide": 0.9, "drop": 0.6, "thick": 0.33, "cloth": "madder"})
	# On the roof of the north rooms: pots left to dry, firewood, a bed for hot nights.
	var surface := 3.35
	_put(court, "ghara", Vector3(0.3, surface, -8.9), 0.0, {"shape": "jar", "scale": 0.9})
	_put(court, "ghara", Vector3(0.9, surface, -9.3), 30.0)
	_put(court, "ghara", Vector3(1.4, surface, -8.95), 60.0, {"scale": 0.8})
	_put(court, "manji", Vector3(3.2, surface, -7.4), 82.0)
	roof = Terrace.new()
	add_child(roof)
	roof.build()

	home_lamp = _put(court, "lantern", HOME_LAMP, 0.0, {"peg": 0.16})
	home_lamp_lit = _put(court, "lantern", HOME_LAMP, 0.0, {"peg": 0.16, "lit": true})
	home_bar = _put(court, "bar", Lane.HOME_DOOR + Vector3(0.10, 1.10, 0.0), 90.0, {"long": 1.5})
	home_bar.visible = false

	radio_light = OmniLight3D.new()
	radio_light.name = "RadioGlow"
	radio_light.position = radio_pos + Vector3(-0.28, 0.12, 0)
	radio_light.light_color = Color(1.0, 0.80, 0.52)
	radio_light.omni_range = 1.6
	radio_light.light_energy = 0.2
	add_child(radio_light)


## What the child cannot walk through in and around the courtyard.
func _build_solids() -> void:
	Solid.box(self, Vector3(0, -0.25, 0), Vector3(9.3, 0.5, 9.3))
	Solid.masonry(self, Vector3(0, 1.67, -COURT_HALF - 2.8), Vector3(10.4, 3.35, 5.6))
	Solid.masonry(self, Vector3(0, 1.52, COURT_HALF + 2.6), Vector3(10.4, 3.05, 5.2))
	Solid.masonry(self, Vector3(COURT_HALF + 0.25, 1.8, 0), Vector3(0.5, 3.6, 9.5))
	# The west wall, either side of the lane door and over it.
	Solid.masonry(self, Vector3(-4.72, 1.35, -1.15), Vector3(0.44, 2.7, 7.2))
	Solid.masonry(self, Vector3(-4.72, 1.35, 4.15), Vector3(0.44, 2.7, 1.2))
	Solid.masonry(self, Vector3(-4.72, 2.35, 3.0), Vector3(0.44, 0.7, 1.2))
	for bed: Array in [[Vector3(-2.3, 0, -1.6), 2.0], [Vector3(-2.4, 0, 0.75), 6.0], [GRANDFATHERS_BED, GRANDFATHERS_TURN]]:
		Solid.box(self, bed[0] + Vector3(0, 0.23, 0), Vector3(2.0, 0.46, 1.1), deg_to_rad(bed[1]))
	for jar: Array in [[0.62, -4.12, 0.19, 0.36], [3.85, 3.75, 0.30, 0.73], [3.25, 3.95, 0.24, 0.45], [3.95, 3.15, 0.19, 0.27], [3.86, -3.82, 0.33, 0.82], [3.30, -4.08, 0.23, 0.43], [4.10, -3.15, 0.17, 0.24]]:
		Solid.post(self, Vector3(jar[0], 0, jar[1]), jar[2], jar[3])
	Solid.box(self, Vector3(-0.15, 1.0, -3.55), Vector3(0.6, 2.0, 1.1))
	Solid.box(self, Vector3(-4.0, 0.7, -4.2), Vector3(0.7, 1.4, 0.5))
	Solid.box(self, Vector3(4.3, 0.8, 2.5), Vector3(0.45, 1.6, 0.85))
	Solid.box(everyday, Vector3(-1.45, 0.38, -4.12), Vector3(0.95, 0.76, 0.55))
	# The three cloths on the line. Edge to edge they hide a child from end to end.
	Solid.box(everyday, Vector3(-3.335, 1.12, 2.15), Vector3(1.19, 1.55, 0.08), 0.0, Solid.Layer.CLOTH)
	Solid.box(july, Vector3(-2.1725, 1.12, 2.15), Vector3(1.135, 1.55, 0.08), 0.0, Solid.Layer.CLOTH)
	Solid.box(everyday, Vector3(-1.0375, 1.12, 2.15), Vector3(1.135, 1.55, 0.08), 0.0, Solid.Layer.CLOTH)
	for x: float in [-4.05, -0.35]:
		Solid.post(july, Vector3(x, 0, 2.15), 0.06, 2.0)
	Solid.box(august, Vector3(-3.55, 0.38, 1.72), Vector3(0.95, 0.76, 0.55), deg_to_rad(96.0))
	Solid.box(august, Vector3(-2.75, 0.16, 2.05), Vector3(0.95, 0.32, 0.34), deg_to_rad(24.0))


func _build_streets() -> void:
	var town := Node3D.new()
	town.name = "Town"
	add_child(town)
	_put(town, "street", Vector3(0, -0.12, 0))
	for h: Array in STREETS:
		_put(town, "house", Vector3(h[1], -0.12, h[2]), h[3] * 90.0 + h[4], HOUSES[h[0]], Gather.wanted())
	for t: Array in [[-12.4, 0.9, 0.0, 0], [14.4, -11.6, 0.0, 1], [-9.5, -22.6, 130.0, 1], [14.5, -33.5, 60.0, 0],
			[-19.0, -13.4, 215.0, 0], [7.8, 7.6, 280.0, 1]]:
		_put(town, "tree", Vector3(t[0], -0.12, t[1]), t[2], TREES[t[3]])
	_build_far_town(town)


## Beyond the streets: a few plain kinds of house and tree, repeated to the horizon.
func _build_far_town(town: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1947
	var spots: Array[Array] = [[], [], [], []]
	var reach := 130.0 if Gather.wanted() else 175.0
	for i in range(-20, 21):
		for j in range(-20, 21):
			var at := Vector3(i * 8.6 + rng.randf_range(-1.6, 1.6), -0.12, j * 8.6 + rng.randf_range(-1.6, 1.6))
			var away := maxf(absf(at.x) * 0.9, absf(at.z))
			var edge := 60.0 if at.z < 0.0 else 34.0
			if (at.x > 29.0 and at.z > -36.0 and at.z < 76.0) or away < edge or at.length() > reach or rng.randf() < 0.13:
				continue
			var turn := (rng.randi() % 4) * PI * 0.5 + rng.randf_range(-0.08, 0.08)
			spots[rng.randi() % 4].append(Transform3D(Basis(Vector3.UP, turn), at))
	for k in FAR_HOUSES.size():
		# Seen from the roof, and when the story comes down over the town, these are the skyline. A browser keeps the
		# plain ones: it has four hundred pieces to draw and no more.
		var holder := Node3D.new()
		var pattern: Node3D = AssetFactory.create("house", FAR_HOUSES[k]) if Gather.wanted() else Katra.pattern(k).hang(holder, "house")
		for part: MeshInstance3D in pattern.get_children():
			var many := MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			many.mesh = part.mesh
			many.instance_count = spots[k].size()
			for i in spots[k].size():
				many.set_instance_transform(i, spots[k][i])
			var crowd := MultiMeshInstance3D.new()
			crowd.multimesh = many
			crowd.material_override = part.material_override
			crowd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			town.add_child(crowd)
			_skyline.append(crowd)
		pattern.free()
		holder.free()
	var groves: Array[Array] = [[], []]
	for i in 34:
		var turn := rng.randf_range(-2.0, 2.0) - PI * 0.5
		var far := rng.randf_range(62.0, 150.0)
		if cos(turn) * far > 30.0 and sin(turn) * far > -32.0:
			continue
		groves[i % FAR_TREES.size()].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(cos(turn) * far, -0.12, sin(turn) * far)))
	for k in FAR_TREES.size():
		var grove := AssetFactory.create_grove(FAR_TREES[k], Array(groves[k], TYPE_TRANSFORM3D, &"", null))
		town.add_child(grove)
		_skyline.append(grove)


## The court has a single way out, on the west. Below the eaves and
## entirely beyond the *back* of the northern house there is no sight
## line from inside it. Do not touch the west lane, actors, flies,
## triggers, doors or any of the independently switched story props.
## The browser shadow map ends at eighteen metres.
var _hidden_from_court: Array[MeshInstance3D] = []
var _inside := false
var _roadside: Array[Node3D] = []
var _skyline: Array[Node3D] = []
var _road_out := false
var _sky_out := false


static func behind_house(bounds: AABB) -> bool:
	return bounds.end.z < -10.15 and bounds.position.x > -4.4 and bounds.end.y < 2.45


static func under_eaves(eye: Vector3) -> bool:
	return eye.y > 0.2 and eye.y < 2.25 and absf(eye.x) < 4.15 and absf(eye.z) < 4.15


func _index_court() -> void:
	var parts := find_children("Joined*", "MeshInstance3D", false, false)
	parts.append_array(lane.july.find_children("Joined*", "MeshInstance3D", false, false))
	parts.append_array(lane.august.find_children("Joined*", "MeshInstance3D", false, false))
	for group: String in ["ShopGoods", "DyersThings", "Belongings"]:
		var rack := get_node_or_null("Detail/" + group)
		if rack != null:
			parts.append_array(rack.find_children("*", "MeshInstance3D", true, false))
			if rack is MeshInstance3D:
				parts.append(rack)
	for kind: String in ["Bullock*", "Goat*", "Hen*"]:
		parts.append_array(get_node("Animals").find_children(kind, "MeshInstance3D", false, false))
	for part: MeshInstance3D in parts:
		if part.visible and part.mesh and behind_house(part.global_transform * part.get_aabb()):
			_hidden_from_court.append(part)
	# These batches lie outside, below every wall. Other batches,
	# including Fronts, also contain visible parts of this house.
	for group: String in ["lane_floor", "drain", "drain_water", "LaneThings"]:
		var batch := get_node_or_null("Detail/" + group) as Node3D
		if batch and batch.visible:
			_roadside.append(batch)


func _before_drawing() -> void:
	if is_inside_tree() and is_visible_in_tree():
		_court_view(get_viewport().get_camera_3d())


## Test the farthest corner of the west opening against the eye plane.
## Works for a wide phone, any pitch and any FOV, including a sudden turn.
static func facing_in(eye: Vector3, forward: Vector3) -> bool:
	var gate := Vector3(-4.65, 1.25, 3.0)
	return (gate - eye).dot(forward) + forward.abs().dot(Vector3(0.29, 1.56, 1.26)) < -0.05


## The far town begins beyond 34 metres (60 to the north), before the
## width of a house. Even a point eight metres high on its nearest edge
## must fall below the four parapets from this eye. Allow for the roofs,
## their overhangs and the sway of the distant groves.
static func below_roofs(eye: Vector3) -> bool:
	var rise := 8.0 - eye.y
	return eye.y + rise * (4.6 + eye.x) / (30.0 + eye.x) < 2.64 \
		and eye.y + rise * (4.6 - eye.x) / (30.0 - eye.x) < 3.48 \
		and eye.y + rise * (4.6 + eye.z) / (52.0 + eye.z) < 3.22 \
		and eye.y + rise * (4.6 - eye.z) / (27.0 - eye.z) < 3.32


func _court_view(camera: Camera3D) -> void:
	var inside := camera != null and Settings.picture == Settings.LIGHTEST and under_eaves(camera.global_position)
	if inside != _inside:
		_inside = inside
		for part in _hidden_from_court:
			part.visible = not inside
	var road_out := inside and facing_in(camera.global_position, -camera.global_basis.z)
	if road_out != _road_out:
		_road_out = road_out
		for batch in _roadside:
			batch.visible = not road_out
	var sky_out := road_out and below_roofs(camera.global_position)
	if sky_out != _sky_out:
		_sky_out = sky_out
		for batch in _skyline:
			batch.visible = not sky_out
