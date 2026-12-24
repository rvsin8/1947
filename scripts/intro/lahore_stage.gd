extends Node3D
## Lahore stage for the intro: a sunlit courtyard (about 9x9 m) among flat-roofed houses, under the
## same haze and smoke as the rooftops shot. Everything is built through AssetFactory. Placeholder
## layout for Phase 1; Phase 2 replaces it with the full playable world.
## North is -z. The sun is in the south-west, on the left as in the reference picture.

const AssetFactory := preload("res://scripts/core/asset_factory.gd")
const MeshKit := preload("res://scripts/core/mesh_kit.gd")
const RooftopsView := preload("res://scripts/intro/rooftops_view.gd")
const DomeShader: Shader = preload("res://shaders/haze_dome.gdshader")

const COURT_HALF := 4.5
const HAZE := Color(0.785, 0.695, 0.575)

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
# [house kind, x, z, quarter turns, small turn in degrees]
const STREETS: Array = [
	[0, -10.6, -8.6, 0, 2.0], [1, 11.2, -8.2, 0, -2.0],
	[3, -14.6, -18.0, 0, 3.0], [2, -5.6, -16.6, 1, -4.0], [0, 2.6, -17.6, 0, 1.0], [4, 12.0, -18.0, 0, -3.0],
	[4, -21.0, -28.0, 0, 2.0], [1, -10.4, -27.0, 0, 4.0], [3, -1.2, -28.0, 3, -2.0], [2, 8.0, -26.5, 0, 5.0], [0, 17.4, -28.0, 0, 0.0],
	[0, -27.0, -39.5, 0, 0.0], [2, -15.0, -38.0, 0, -5.0], [1, -4.4, -40.0, 0, 2.0], [4, 7.0, -38.5, 0, 3.0], [3, 18.0, -39.5, 0, -2.0], [2, 28.0, -37.0, 1, 0.0],
	[4, -20.0, -52.0, 0, 0.0], [3, -8.0, -53.0, 0, 3.0], [0, 3.0, -52.0, 0, -3.0], [1, 14.0, -53.0, 0, 2.0], [4, 27.0, -51.0, 0, 0.0],
	[3, 11.4, 2.2, 3, 2.0], [0, 11.0, 12.4, 0, -3.0], [2, 21.0, -7.0, 0, 3.0], [4, 21.5, 5.0, 3, 0.0],
	[2, -16.6, -0.4, 1, 3.0], [1, -13.6, 11.0, 1, -2.0], [0, -22.5, -9.0, 0, 0.0], [3, -23.0, 5.0, 1, 2.0],
	[4, -3.6, 16.4, 2, 2.0], [2, 6.4, 16.8, 2, -3.0], [1, 1.0, 26.0, 2, 0.0],
]

var sun: DirectionalLight3D
var environment: Environment
var radio_light: OmniLight3D
var radio_pos := Vector3(4.64, 1.24, -0.8)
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
	_build_light()
	_build_sky()
	_build_courtyard()
	_build_streets()


func _process(delta: float) -> void:
	_flicker_t += delta
	smoke_clock += delta
	_dome.set_shader_parameter("clock", smoke_clock)
	if radio_light != null:
		radio_light.light_energy = 0.20 + 0.03 * sin(_flicker_t * 9.0) + 0.02 * sin(_flicker_t * 23.0)


func _build_light() -> void:
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-36.0, -53.0, 0.0)
	# The warmth of the picture is in its walls; the light itself measures close to white.
	sun.light_color = Color(1.0, 0.985, 0.95)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.shadow_blur = 1.8
	sun.directional_shadow_max_distance = 52.0
	sun.directional_shadow_split_1 = 0.13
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
	environment.ssao_enabled = true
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
	_dome.set_shader_parameter("layer_tex", load(RooftopsView.TEXTURES + "layer4.webp"))
	_dome.set_shader_parameter("motion_tex", load(RooftopsView.TEXTURES + "motion.png"))
	_dome.set_shader_parameter("rect", RooftopsView.LAYERS[4])
	_dome.set_shader_parameter("picture", RooftopsView.PICTURE)
	_dome.set_shader_parameter("focal", RooftopsView.focal())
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


func _put(parent: Node3D, asset: String, at: Vector3, turn_deg: float = 0.0, params: Dictionary = {}) -> Node3D:
	var made := AssetFactory.create(asset, params)
	made.position = at
	made.rotation_degrees.y = turn_deg
	parent.add_child(made)
	return made


func _build_courtyard() -> void:
	var court := Node3D.new()
	court.name = "Courtyard"
	add_child(court)
	_put(court, "courtyard_floor", Vector3.ZERO, 0.0, {"size": Vector2(9.1, 9.1)})

	# Rooms to the north and south, walls to the east (with the radio) and west (towards the lane).
	_put(court, "house", Vector3(0, 0, -COURT_HALF - 2.8), 0.0, {"near": true, "size": Vector3(10.4, 3.35, 5.6),
			"openings": {MeshKit.FRONT: [["door", 2.0], ["window", -1.3]]}, "beams": [MeshKit.FRONT], "mumti": Vector2(-3.3, -1.3), "parapet": 0.7})
	_put(court, "house", Vector3(0, 0, COURT_HALF + 2.6), 180.0, {"near": true, "size": Vector3(10.4, 3.05, 5.2),
			"openings": {MeshKit.FRONT: [["door", 1.7], ["window", -1.9]]}, "beams": [MeshKit.FRONT], "eave": true, "parapet": 0.5})
	_put(court, "wall", Vector3(COURT_HALF + 0.25, 0, 0), -90.0,
			{"size": Vector3(9.5, 3.6, 0.5), "openings": [["niche", radio_pos.z]], "band": true, "beams": true})
	_put(court, "wall", Vector3(-COURT_HALF - 0.22, 0, 0), 90.0, {"size": Vector3(9.5, 2.7, 0.44), "openings": [["door", -3.0]]})

	_put(court, "radio", Vector3(radio_pos.x, radio_pos.y - 0.17, radio_pos.z), -90.0)
	_put(court, "manji", Vector3(-2.3, 0, -1.6), 2.0)
	_put(court, "manji", Vector3(-2.2, 0, 1.3), 8.0, {"spread": true})
	_put(court, "trunk", Vector3(-1.45, 0.02, -4.12), 2.0)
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
	_put(court, "draped_cloth", Vector3(COURT_HALF + 0.25, 3.63, 1.25), -90.0, {"wide": 1.15, "drop": 0.95, "thick": 0.5})
	_put(court, "draped_cloth", Vector3(1.05, 4.08, -COURT_HALF - 0.175), 0.0, {"wide": 0.9, "drop": 0.6, "thick": 0.33, "cloth": "madder"})
	# On the roof of the north rooms: pots left to dry, firewood, a bed for hot nights.
	var roof := 3.35
	_put(court, "ghara", Vector3(0.3, roof, -8.9), 0.0, {"shape": "jar", "scale": 0.9})
	_put(court, "ghara", Vector3(0.9, roof, -9.3), 30.0)
	_put(court, "ghara", Vector3(1.4, roof, -8.95), 60.0, {"scale": 0.8})
	_put(court, "manji", Vector3(3.2, roof, -7.4), 82.0)
	var sticks := _put(court, "stick_bundle", Vector3(-0.9, roof + 0.05, -6.6), 40.0)
	sticks.rotation_degrees.x = 88.0

	radio_light = OmniLight3D.new()
	radio_light.name = "RadioGlow"
	radio_light.position = radio_pos + Vector3(-0.28, 0.12, 0)
	radio_light.light_color = Color(1.0, 0.80, 0.52)
	radio_light.omni_range = 1.6
	radio_light.light_energy = 0.2
	add_child(radio_light)


func _build_streets() -> void:
	var town := Node3D.new()
	town.name = "Town"
	add_child(town)
	_put(town, "street", Vector3(0, -0.12, 0))
	# Shade by the lane, under the tree, as at the left of the picture.
	_put(town, "shelter", Vector3(-8.7, -0.12, -1.5), 4.0)
	_put(town, "manji", Vector3(-8.9, -0.12, -1.6), 3.0)
	_put(town, "ghara", Vector3(-6.6, -0.12, -3.6), 0.0, {"shape": "jar"})
	_put(town, "ghara", Vector3(-6.2, -0.12, -3.3), 50.0)
	_put(town, "stick_bundle", Vector3(-12.4, -0.12, -5.3), 0.0)
	for h: Array in STREETS:
		_put(town, "house", Vector3(h[1], -0.12, h[2]), h[3] * 90.0 + h[4], HOUSES[h[0]])
	for t: Array in [[-10.8, 1.6, 0.0, 0], [8.6, -13.6, 0.0, 1], [-9.5, -22.6, 130.0, 1], [14.5, -33.5, 60.0, 0],
			[-19.0, -13.4, 215.0, 0], [7.8, 7.6, 280.0, 1]]:
		_put(town, "tree", Vector3(t[0], -0.12, t[1]), t[2], TREES[t[3]])
	_build_far_town(town)


## Beyond the streets: a few plain kinds of house and tree, repeated to the horizon.
func _build_far_town(town: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1947
	var spots: Array[Array] = [[], [], [], []]
	for i in range(-20, 21):
		for j in range(-20, 21):
			var at := Vector3(i * 8.6 + rng.randf_range(-1.6, 1.6), -0.12, j * 8.6 + rng.randf_range(-1.6, 1.6))
			var away := maxf(absf(at.x) * 0.9, absf(at.z))
			var edge := 60.0 if at.z < 0.0 else 34.0
			if away < edge or at.length() > 175.0 or rng.randf() < 0.13:
				continue
			var turn := (rng.randi() % 4) * PI * 0.5 + rng.randf_range(-0.08, 0.08)
			spots[rng.randi() % 4].append(Transform3D(Basis(Vector3.UP, turn), at))
	for k in FAR_HOUSES.size():
		var pattern := AssetFactory.create("house", FAR_HOUSES[k])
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
		pattern.free()
	for i in 34:
		var turn := rng.randf_range(-2.0, 2.0) - PI * 0.5
		var far := rng.randf_range(62.0, 150.0)
		_put(town, "tree", Vector3(cos(turn) * far, -0.12, sin(turn) * far), rng.randf() * 360.0, FAR_TREES[i % FAR_TREES.size()])
