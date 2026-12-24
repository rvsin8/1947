extends Node3D
## Lahore stage for the intro: sunlit courtyard (about 9x9 m) ringed by flat rooftops, far smoke
## and generic distant silhouettes. Everything is built through AssetFactory. Placeholder layout
## for Phase 1; Phase 2 replaces it with the full playable world.

const AssetFactory := preload("res://scripts/core/asset_factory.gd")

const COURT_HALF := 4.5
const WALL_H := 3.6

var sun: DirectionalLight3D
var environment: Environment
var radio_light: OmniLight3D
var radio_pos := Vector3(4.17, 1.23, -0.8)

var _flicker_t := 0.0


func build() -> void:
	_build_environment()
	_build_courtyard()
	_build_rooftops()
	_build_distance()


func _process(delta: float) -> void:
	_flicker_t += delta
	if radio_light != null:
		radio_light.light_energy = 0.55 + 0.12 * sin(_flicker_t * 9.0) + 0.08 * sin(_flicker_t * 23.0)


func _build_environment() -> void:
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-38.0, -62.0, 0.0)
	sun.light_color = Color(1.0, 0.86, 0.62)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	add_child(sun)

	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.30, 0.44, 0.72)
	sky_mat.sky_horizon_color = Color(0.96, 0.78, 0.55)
	sky_mat.ground_horizon_color = Color(0.85, 0.66, 0.46)
	sky_mat.ground_bottom_color = Color(0.45, 0.35, 0.30)
	var sky := Sky.new()
	sky.sky_material = sky_mat

	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.34, 0.35, 0.62)
	environment.ambient_light_energy = 0.8
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.93, 0.76, 0.58)
	environment.fog_density = 0.007
	environment.glow_enabled = true
	environment.glow_intensity = 0.4
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = environment
	add_child(we)


func _build_courtyard() -> void:
	var court := Node3D.new()
	court.name = "Courtyard"
	add_child(court)

	court.add_child(AssetFactory.create("courtyard_floor", {"size": Vector2(9, 9)}))

	var wall_len := COURT_HALF * 2.0 + 0.23
	var n := AssetFactory.create("brick_wall", {"size": Vector3(wall_len, WALL_H, 0.23)})
	n.position = Vector3(0, 0, -COURT_HALF)
	court.add_child(n)
	var s := AssetFactory.create("brick_wall", {"size": Vector3(wall_len, WALL_H, 0.23)})
	s.position = Vector3(0, 0, COURT_HALF)
	court.add_child(s)
	var side_len := wall_len - 0.46
	var e := AssetFactory.create("brick_wall", {"size": Vector3(side_len, WALL_H, 0.23), "coping_length": side_len - 0.10})
	e.position = Vector3(COURT_HALF, 0, 0)
	e.rotation_degrees.y = 90.0
	court.add_child(e)
	var w := AssetFactory.create("brick_wall", {"size": Vector3(side_len, WALL_H, 0.23), "coping_length": side_len - 0.10})
	w.position = Vector3(-COURT_HALF, 0, 0)
	w.rotation_degrees.y = 90.0
	court.add_child(w)

	var door := AssetFactory.create("carved_door")
	door.position = Vector3(2.0, 0, -COURT_HALF + 0.16)
	court.add_child(door)

	# Local +Z of the alcove faces the room; rotate so it faces -X from the east wall.
	var alcove := AssetFactory.create("radio_alcove")
	alcove.position = Vector3(COURT_HALF - 0.23, 0, -0.8)
	alcove.rotation_degrees.y = -90.0
	court.add_child(alcove)

	var m1 := AssetFactory.create("manji")
	m1.position = Vector3(-2.3, 0, -1.6)
	court.add_child(m1)
	var m2 := AssetFactory.create("manji")
	m2.position = Vector3(-2.2, 0, 1.3)
	m2.rotation_degrees.y = 8.0
	court.add_child(m2)

	var ghara_spots := [Vector3(3.4, 0, 3.4), Vector3(3.9, 0, 3.8), Vector3(3.55, 0, 3.95)]
	for g in ghara_spots:
		var ghara := AssetFactory.create("ghara")
		ghara.position = g
		court.add_child(ghara)

	radio_light = OmniLight3D.new()
	radio_light.name = "RadioGlow"
	radio_light.position = radio_pos + Vector3(-0.35, 0.15, 0)
	radio_light.light_color = Color(1.0, 0.78, 0.42)
	radio_light.omni_range = 3.0
	radio_light.light_energy = 0.6
	add_child(radio_light)


func _build_rooftops() -> void:
	var roofs := Node3D.new()
	roofs.name = "Rooftops"
	add_child(roofs)

	var ground := AssetFactory.box(roofs, Vector3(160, 0.2, 160), AssetFactory.EARTH.darkened(0.1),
			Vector3(0, -0.3, 0), Vector3.ZERO, {"brush_scale": 1.5}, "street_level")
	ground.name = "street_level"

	# [x, z, width, depth, height, yaw_deg, tint index]
	var houses := [
		[-9.0, -2.0, 8.0, 9.0, 5.2, 0.0, 0], [-7.5, 9.0, 7.0, 7.0, 6.4, 6.0, 1],
		[0.0, 11.0, 9.0, 7.5, 5.8, -3.0, 2], [9.0, 9.5, 7.0, 7.0, 4.8, 4.0, 0],
		[10.0, -1.0, 7.0, 9.0, 6.0, 0.0, 1], [9.0, -10.0, 8.0, 8.0, 5.4, -5.0, 2],
		[0.0, -10.5, 9.0, 7.0, 6.6, 2.0, 0], [-9.0, -10.5, 7.0, 7.0, 4.6, 0.0, 1],
		[-21.0, 2.0, 9.0, 10.0, 5.5, 3.0, 2], [-19.0, 15.0, 8.0, 8.0, 6.2, -4.0, 0],
		[0.0, 24.0, 10.0, 8.0, 5.6, 0.0, 1], [19.0, 9.0, 8.0, 9.0, 6.0, 5.0, 2],
		[21.0, -9.0, 9.0, 8.0, 5.0, 0.0, 0], [-4.0, -25.0, 10.0, 8.0, 6.0, 0.0, 1],
		[14.0, -23.0, 8.0, 9.0, 5.6, -3.0, 2], [-22.0, -14.0, 9.0, 8.0, 5.2, 4.0, 0],
		[-27.0, 23.0, 9.0, 9.0, 6.0, 0.0, 1], [10.0, 31.0, 9.0, 8.0, 5.4, 0.0, 2],
	]
	var tints: Array[Color] = [AssetFactory.LIMEWASH, AssetFactory.LIMEWASH_WARM,
			Color(0.85, 0.78, 0.66)]
	var i := 0
	for h in houses:
		var house := AssetFactory.create("rooftop_house", {
			"size": Vector3(h[2], h[4], h[3]), "color": tints[h[6]], "seed": i + 3})
		house.position = Vector3(h[0], 0, h[1])
		house.rotation_degrees.y = h[5]
		roofs.add_child(house)
		i += 1


func _build_distance() -> void:
	var far := Node3D.new()
	far.name = "Distance"
	add_child(far)
	for pos in [Vector3(-12, 5.5, -34), Vector3(6, 5.5, -40), Vector3(26, 5.5, -22), Vector3(-34, 6, -8)]:
		var plume := AssetFactory.create("smoke_plume", {"size": 4.5, "speed": 1.3})
		plume.position = pos
		far.add_child(plume)
	var minaret_spots := [Vector3(-42, 0, -48), Vector3(34, 0, -55)]
	for p in minaret_spots:
		var m := AssetFactory.create("minaret_far")
		m.position = p
		far.add_child(m)
