extends RefCounted
## What the old city is built of. The plain names are made here; everything else still comes from
## detail/looks.gd and AssetFactory, so that new woodwork takes the same light as the old.

const Looks := preload("res://scripts/world/detail/looks.gd")
const Wall: Shader = preload("res://shaders/old_city/lahori_wall.gdshader")
const Lane: Shader = preload("res://shaders/old_city/brick_lane.gdshader")
const Cotton: Shader = preload("res://shaders/print_cloth.gdshader")
const MATERIALS := "res://assets/textures/materials/"
const DETAIL := "res://assets/textures/detail/"

# Washes, as linear light. Lime is never quite white, and blue has indigo in it.
const LIME := Color(0.640, 0.555, 0.425)
const CREAM := Color(0.640, 0.490, 0.290)
const OCHRE := Color(0.560, 0.355, 0.160)
const ROSE := Color(0.470, 0.290, 0.215)
const SKY := Color(0.330, 0.430, 0.440)
const SAGE := Color(0.350, 0.420, 0.290)
const BARE := Color(1.0, 1.0, 1.0)
const BURNT := Color(0.86, 0.80, 0.80)

# [how much brick shows, how weathered, a band along the foot (linear light, height), a wash for meshes
# that bring none of their own].
const WALLS := {
	"lahori": [2.5, 0.65, Vector4(0, 0, 0, 0)],
	"lahori_lime": [0.52, 0.70, Vector4(0, 0, 0, 0)],
	"lahori_kept": [0.16, 0.42, Vector4(0, 0, 0, 0)],
	"lahori_home": [0.26, 0.40, Vector4(0.300, 0.118, 0.074, 0.62)],
	"lahori_far": [0.62, 0.40, Vector4(0, 0, 0, 0)],
	"station": [2.5, 0.35, Vector4(0, 0, 0, 0), Vector3(1.22, 0.98, 0.90)],
}

static var _made: Dictionary = {}


static func of(kind: String) -> Material:
	var name := kind.trim_suffix("!")
	if not WALLS.has(name) and not name in ["lane_brick", "sailcloth", "sail_stripe", "clay_grille"]:
		return Looks.of(kind)
	if _made.has(kind):
		return _made[kind]
	var m := ShaderMaterial.new()
	m.set_shader_parameter("noise_tex", load(MATERIALS + "noise.png"))
	if WALLS.has(name):
		m.shader = Wall
		m.set_shader_parameter("plaster_tex", load(MATERIALS + "plaster.webp"))
		m.set_shader_parameter("plaster_normal", load(MATERIALS + "plaster_normal.jpg"))
		m.set_shader_parameter("brick_show", WALLS[name][0])
		m.set_shader_parameter("aged", WALLS[name][1])
		m.set_shader_parameter("dado", WALLS[name][2])
		m.set_shader_parameter("quarter", 1.0 if name == "lahori_far" else 0.0)
		m.set_shader_parameter("wash", WALLS[name][3] if WALLS[name].size() > 3 else Vector3.ONE)
		m.set_shader_parameter("steady", 1.0 if kind.ends_with("!") else 0.0)
	elif name == "lane_brick":
		m.shader = Lane
		m.set_shader_parameter("earth_tex", load(MATERIALS + "earth.webp"))
		m.set_shader_parameter("earth_normal", load(MATERIALS + "earth_normal.jpg"))
		m.set_shader_parameter("marks_tex", load(DETAIL + "ground_marks.webp"))
	else:
		m.shader = Cotton
		m.set_shader_parameter("weave_tex", load(MATERIALS + "weave.webp"))
		m.set_shader_parameter("weave_normal", load(MATERIALS + "weave_normal.jpg"))
		m.set_shader_parameter("prints_tex", load(DETAIL + "prints.webp"))
		m.set_shader_parameter("stripes", 0.36 if name == "sail_stripe" else 0.0)
	if name == "clay_grille":
		# The pierced screens of the windows, twice as large: burnt clay is thicker than wood.
		m = (Looks.of("lattice") as ShaderMaterial).duplicate() as ShaderMaterial
		m.set_shader_parameter("tile", 0.74)
	_made[kind] = m
	return m
