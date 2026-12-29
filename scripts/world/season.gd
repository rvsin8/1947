extends RefCounted
## The light and air of each part of the story, and slow changes from one to the next.

const LaneLight := preload("res://scripts/world/lane_light.gd")
const Settings := preload("res://scripts/core/settings.gd")

## How much of the light from all round, and of the sun's, comes back from a mud wall: measured on the
## picture that Vulkan makes.
const WALL_IN_SHADE := Color(0.404, 0.254, 0.142)
const WALL_IN_SUN := Color(0.242, 0.162, 0.088)

# Each look: where the sun stands [height, compass turn], its light; the light in the shade [above,
# level, below] and its strength; the air [colour, where it starts, where it closes, how much of the
# sun is seen through it]; how much light the yard's own wall throws back; and the sky.
const LOOKS := {
	# 5:45 PM in July, as the intro leaves it.
	"july": {
		"sun": Vector2(36.0, -53.0), "light": Color(1.0, 0.936, 0.827), "strength": 1.47,
		"above": Color(0.70, 0.79, 0.99), "level": Color(0.84, 0.85, 0.94), "below": Color(0.86, 0.73, 0.66), "shade": 0.57,
		"air": Color(0.785, 0.695, 0.575), "from": 12.0, "to": 190.0, "through": 0.0, "thrown": 0.0,
		"tint": Color(1, 1, 1), "veil": Color(0.785, 0.695, 0.575, 0.0), "glow": Color(0.93, 0.83, 0.65), "fire": Color(1.0, 0.5, 0.2, 0.0),
	},
	# The same hour in the lane, once the eyes have grown used to its shade.
	"july_lane": {
		"sun": Vector2(36.0, -53.0), "light": Color(1.0, 0.985, 0.95), "strength": 1.35,
		"above": Color(0.90, 0.84, 0.80), "level": Color(0.99, 0.90, 0.82), "below": Color(0.92, 0.77, 0.67), "shade": 0.72,
		"air": Color(0.785, 0.695, 0.575), "from": 10.0, "to": 170.0, "through": 0.0, "thrown": 0.0,
		"tint": Color(1, 1, 1), "veil": Color(0.785, 0.695, 0.575, 0.0), "glow": Color(0.93, 0.83, 0.65), "fire": Color(1.0, 0.5, 0.2, 0.0),
	},
	# The walk home from the shop.
	"july_late": {
		"sun": Vector2(15.0, -64.0), "light": Color(1.0, 0.82, 0.58), "strength": 1.25,
		"above": Color(0.72, 0.68, 0.72), "level": Color(0.94, 0.78, 0.66), "below": Color(0.80, 0.62, 0.52), "shade": 0.55,
		"air": Color(0.80, 0.62, 0.44), "from": 9.0, "to": 150.0, "through": 0.0, "thrown": 0.0,
		"tint": Color(1.02, 0.88, 0.74), "veil": Color(0.82, 0.60, 0.40, 0.12), "glow": Color(1.0, 0.80, 0.50), "fire": Color(1.0, 0.5, 0.2, 0.0),
	},
	# A Sunday morning in August, before the heat: the sun stands over the radio's wall.
	"sunday": {
		"sun": Vector2(43.0, 58.0), "light": Color(1.0, 0.955, 0.87), "strength": 1.30,
		"above": Color(0.88, 0.86, 0.88), "level": Color(0.99, 0.91, 0.84), "below": Color(0.92, 0.79, 0.70), "shade": 0.74,
		"air": Color(0.82, 0.75, 0.66), "from": 10.0, "to": 160.0, "through": 0.0, "thrown": 0.0,
		"tint": Color(1.0, 0.985, 0.97), "veil": Color(0.84, 0.77, 0.68, 0.08), "glow": Color(0.98, 0.89, 0.72), "fire": Color(1.0, 0.5, 0.2, 0.0),
	},
	# The yard in Amritsar in October. Sun across the left of the shawl.
	"october": {
		"sun": Vector2(42.0, -38.0), "light": Color(1.0, 0.853, 0.664), "strength": 1.62,
		"above": Color(0.719, 0.761, 0.869), "level": Color(0.93, 0.814, 0.757), "below": Color(0.86, 0.68, 0.53), "shade": 0.595,
		"air": Color(0.807, 0.66, 0.535), "from": 6.5, "to": 107.0, "through": 0.0, "thrown": 0.0,
		"tint": Color(1.0, 0.956, 0.913), "veil": Color(0.84, 0.667, 0.488, 0.17), "glow": Color(1.0, 0.81, 0.56), "fire": Color(1.0, 0.5, 0.2, 0.0),
	},
	# 13 August. The sun stands where it stood over Lahore on that day by the railway's clock, reckoned for
	# 31.55 N, 74.34 E. At seven it lies on the upper half of the lane wall alone, and all below is indigo.
	"first_sun": {
		"sun": Vector2(12.3, 99.7), "light": Color(1.0, 0.775, 0.47), "strength": 1.85,
		"above": Color(0.60, 0.70, 0.97), "level": Color(0.715, 0.755, 0.95), "below": Color(0.74, 0.685, 0.71), "shade": 0.74,
		"air": Color(0.74, 0.70, 0.71), "from": 8.0, "to": 125.0, "through": 0.16, "thrown": 0.42,
		"tint": Color(0.95, 0.97, 1.04), "veil": Color(0.88, 0.76, 0.62, 0.20), "glow": Color(1.0, 0.80, 0.50), "fire": Color(1.0, 0.5, 0.2, 0.0),
	},
	# Ten to nine: the light has come down the wall, across the doorstep and into the yard.
	"departure": {
		"sun": Vector2(35.6, 85.6), "light": Color(1.0, 0.875, 0.66), "strength": 1.66,
		"above": Color(0.68, 0.75, 0.96), "level": Color(0.79, 0.80, 0.93), "below": Color(0.82, 0.73, 0.70), "shade": 0.70,
		"air": Color(0.80, 0.73, 0.66), "from": 9.0, "to": 145.0, "through": 0.10, "thrown": 0.62,
		"tint": Color(0.99, 0.98, 1.0), "veil": Color(0.86, 0.77, 0.66, 0.14), "glow": Color(1.0, 0.86, 0.64), "fire": Color(1.0, 0.5, 0.2, 0.0),
	},
	# Seven in the morning on the road: the sun has just come over the roofs in the east.
	"morning": {
		"sun": Vector2(19.0, 98.0), "light": Color(1.0, 0.86, 0.69), "strength": 1.12,
		"above": Color(0.82, 0.83, 0.90), "level": Color(0.97, 0.89, 0.83), "below": Color(0.87, 0.75, 0.67), "shade": 0.72,
		"air": Color(0.81, 0.74, 0.66), "from": 7.0, "to": 135.0, "through": 0.0, "thrown": 0.0,
		"tint": Color(0.98, 0.95, 0.95), "veil": Color(0.84, 0.77, 0.70, 0.18), "glow": Color(1.0, 0.88, 0.70), "fire": Color(1.0, 0.5, 0.2, 0.0),
	},
	# The same day about a quarter to nine.
	"forenoon": {
		"sun": Vector2(40.0, 82.0), "light": Color(1.0, 0.95, 0.86), "strength": 1.34,
		"above": Color(0.88, 0.86, 0.88), "level": Color(0.99, 0.91, 0.84), "below": Color(0.93, 0.80, 0.71), "shade": 0.76,
		"air": Color(0.82, 0.75, 0.66), "from": 9.0, "to": 155.0, "through": 0.0, "thrown": 0.0,
		"tint": Color(1.0, 0.985, 0.97), "veil": Color(0.84, 0.77, 0.68, 0.10), "glow": Color(0.98, 0.89, 0.72), "fire": Color(1.0, 0.5, 0.2, 0.0),
	},
	"noon": {
		"sun": Vector2(70.0, 8.0), "light": Color(1.0, 0.98, 0.94), "strength": 1.42,
		"above": Color(0.90, 0.87, 0.86), "level": Color(1.0, 0.92, 0.85), "below": Color(0.95, 0.82, 0.73), "shade": 0.74,
		"air": Color(0.84, 0.78, 0.69), "from": 9.0, "to": 145.0, "through": 0.0, "thrown": 0.0,
		"tint": Color(1.0, 0.99, 0.97), "veil": Color(0.86, 0.80, 0.71, 0.14), "glow": Color(0.97, 0.90, 0.76), "fire": Color(1.0, 0.5, 0.2, 0.0),
	},
	"evening": {
		"sun": Vector2(12.0, -84.0), "light": Color(1.0, 0.76, 0.50), "strength": 1.12,
		"above": Color(0.72, 0.67, 0.70), "level": Color(0.93, 0.76, 0.63), "below": Color(0.78, 0.60, 0.50), "shade": 0.58,
		"air": Color(0.77, 0.58, 0.41), "from": 7.0, "to": 120.0, "through": 0.0, "thrown": 0.0,
		"tint": Color(0.98, 0.83, 0.68), "veil": Color(0.79, 0.57, 0.38, 0.22), "glow": Color(1.0, 0.77, 0.47), "fire": Color(1.0, 0.45, 0.16, 0.05),
	},
	# Amritsar, when the train comes in: the clock over the arch says six. The square lies in the shade of its western
	# houses, blue against the brick, and the sun has the gatehouse, the upper walls and the street that it comes in by.
	"katra": {
		"sun": Vector2(17.0, -80.0), "light": Color(1.0, 0.81, 0.56), "strength": 1.86,
		"above": Color(0.62, 0.71, 0.96), "level": Color(0.79, 0.78, 0.92), "below": Color(0.82, 0.69, 0.63), "shade": 0.78,
		"air": Color(0.82, 0.70, 0.60), "from": 10.0, "to": 150.0, "through": 0.10, "thrown": 0.0,
		"tint": Color(1.0, 0.94, 0.90), "veil": Color(0.88, 0.72, 0.57, 0.13), "glow": Color(1.0, 0.83, 0.57), "fire": Color(1.0, 0.45, 0.16, 0.0),
	},
	# The same square before noon in September, for those who come by the cart road.
	"katra_forenoon": {
		"sun": Vector2(40.0, 82.0), "light": Color(1.0, 0.925, 0.80), "strength": 1.62,
		"above": Color(0.72, 0.79, 0.98), "level": Color(0.86, 0.85, 0.94), "below": Color(0.90, 0.78, 0.71), "shade": 0.74,
		"air": Color(0.82, 0.76, 0.69), "from": 11.0, "to": 165.0, "through": 0.06, "thrown": 0.0,
		"tint": Color(1.0, 0.985, 0.98), "veil": Color(0.85, 0.79, 0.71, 0.09), "glow": Color(0.99, 0.90, 0.73), "fire": Color(1.0, 0.5, 0.2, 0.0),
	},
	# 14 August, dusk in ochre haze.
	"august": {
		"sun": Vector2(9.0, -72.0), "light": Color(1.0, 0.60, 0.27), "strength": 0.62,
		"above": Color(0.55, 0.64, 0.86), "level": Color(0.77, 0.71, 0.75), "below": Color(0.68, 0.53, 0.49), "shade": 0.63,
		"air": Color(0.66, 0.475, 0.32), "from": 2.4, "to": 42.0, "through": 0.0, "thrown": 0.0,
		"tint": Color(0.86, 0.66, 0.44), "veil": Color(0.70, 0.475, 0.235, 0.80), "glow": Color(0.96, 0.62, 0.28), "fire": Color(1.0, 0.42, 0.14, 0.22),
	},
	# Amritsar. The family's faces catch an oil light from the yard.
	"september": {
		"sun": Vector2(52.0, -24.0), "light": Color(0.53, 0.645, 0.88), "strength": 0.315,
		"above": Color(0.32, 0.372, 0.619), "level": Color(0.395, 0.419, 0.605), "below": Color(0.301, 0.27, 0.309), "shade": 0.36,
		"air": Color(0.08, 0.094, 0.18), "from": 2.1, "to": 31.0, "through": 0.0, "thrown": 0.0,
		"tint": Color(0.12, 0.145, 0.225), "veil": Color(0.047, 0.062, 0.126, 0.672), "glow": Color(0.16, 0.167, 0.256), "fire": Color(0.816, 0.351, 0.161, 0.021),
	},
	# Later the same night.
	"night": {
		"sun": Vector2(38.0, 40.0), "light": Color(0.52, 0.60, 0.86), "strength": 0.24,
		"above": Color(0.40, 0.42, 0.56), "level": Color(0.46, 0.38, 0.38), "below": Color(0.34, 0.27, 0.25), "shade": 0.21,
		"air": Color(0.125, 0.090, 0.080), "from": 1.0, "to": 40.0, "through": 0.0, "thrown": 0.0,
		"tint": Color(0.15, 0.13, 0.15), "veil": Color(0.115, 0.085, 0.085, 0.65), "glow": Color(0.13, 0.12, 0.14), "fire": Color(1.0, 0.36, 0.10, 0.42),
	},
	# At home without a lamp, once the eyes have grown used to the dark.
	"night_home": {
		"sun": Vector2(38.0, 40.0), "light": Color(0.52, 0.60, 0.86), "strength": 0.36,
		"above": Color(0.43, 0.46, 0.61), "level": Color(0.46, 0.42, 0.47), "below": Color(0.35, 0.30, 0.31), "shade": 0.52,
		"air": Color(0.125, 0.090, 0.080), "from": 1.0, "to": 40.0, "through": 0.0, "thrown": 0.0,
		"tint": Color(0.17, 0.15, 0.18), "veil": Color(0.130, 0.100, 0.105, 0.65), "glow": Color(0.15, 0.14, 0.17), "fire": Color(1.0, 0.36, 0.10, 0.42),
	},
	# First light on 15 August.
	"dawn": {
		"sun": Vector2(11.0, 68.0), "light": Color(1.0, 0.83, 0.68), "strength": 0.95,
		"above": Color(0.72, 0.76, 0.86), "level": Color(0.92, 0.84, 0.82), "below": Color(0.76, 0.65, 0.60), "shade": 0.62,
		"air": Color(0.77, 0.70, 0.66), "from": 5.0, "to": 110.0, "through": 0.0, "thrown": 0.0,
		"tint": Color(0.93, 0.90, 0.95), "veil": Color(0.84, 0.76, 0.72, 0.30), "glow": Color(1.0, 0.86, 0.70), "fire": Color(1.0, 0.5, 0.2, 0.0),
	},
}

var look := "july"

var _sun: DirectionalLight3D
var _air: Environment
var _fill: ProceduralSkyMaterial
var _dome: ShaderMaterial
var _wall: OmniLight3D
var _now: Dictionary = {}
var _from: Dictionary = {}
var _to: Dictionary = {}
var _seconds := 0.0
var _passed := 0.0
## What the walls make of the light in the shade. Null where it is not reckoned: in OpenGL and without a window.
var lanes: LaneLight
## The two looks the light stands between, and how far along.
var _between := ["july", "july", 0.0]


func _init(sun: DirectionalLight3D, environment: Environment, dome: ShaderMaterial) -> void:
	_sun = sun
	_air = environment
	_fill = environment.sky.sky_material as ProceduralSkyMaterial
	_dome = dome
	# A sunlit mud wall is a lamp for everything across from it. Its light has no edge and gives no shade.
	_wall = OmniLight3D.new()
	_wall.name = "FromTheWall"
	_wall.position = Vector3(-3.7, 2.1, 0.4)
	_wall.light_color = Color(1.0, 0.74, 0.42)
	_wall.light_specular = 0.0
	_wall.omni_range = 8.5
	_wall.omni_attenuation = 0.9
	_wall.visible = false
	sun.get_parent().add_child(_wall)
	if Settings.on_opengl():
		LaneLight.bind_sky()
	if LaneLight.wanted():
		lanes = LaneLight.new()
	change("july")


## Moves to another look over `seconds`, or at once.
func change(to: String, seconds := 0.0) -> void:
	look = to
	_to = LOOKS[to]
	_seconds = seconds
	_passed = 0.0
	if seconds <= 0.0:
		_now = _to.duplicate()
		_between = [to, to, 0.0]
		_show()
	else:
		_from = _now.duplicate()
		_between = [_between[0] if _between[2] < 0.5 else _between[1], to, 0.0]


## The light of an hour between two looks, for a day that goes by the clock: `u` from 0 to 1.
func between(a: String, b: String, u: float) -> void:
	look = a if u < 0.5 else b
	_seconds = 0.0
	_passed = 0.0
	for key: String in LOOKS[a]:
		_now[key] = lerp(LOOKS[a][key], LOOKS[b][key], u)
	_between = [a, b, u]
	_show()


func advance(delta: float) -> void:
	if _passed >= _seconds:
		return
	_passed = minf(_passed + delta, _seconds)
	var u := smoothstep(0.0, 1.0, _passed / _seconds)
	for key: String in _to:
		_now[key] = lerp(_from[key], _to[key], u)
	_between[2] = u
	_show()


func _show() -> void:
	var at: Vector2 = _now["sun"]
	_sun.rotation_degrees = Vector3(-at.x, at.y, 0.0)
	_sun.light_color = _now["light"]
	_sun.light_energy = _now["strength"]
	RenderingServer.global_shader_parameter_set("daylight", smoothstep(0.46, 1.30, _sun.light_energy))
	if Settings.on_opengl():
		var real := _for_opengl(_now["light"], _now["strength"], _now["level"], _now["shade"])
		_sun.light_energy = maxf(real.r, maxf(real.g, real.b))
		_sun.light_color = Color(real.r, real.g, real.b) / Color(_sun.light_energy, _sun.light_energy, _sun.light_energy)
		_sun.light_color = _sun.light_color.linear_to_srgb()
	# A sun as weak as this is the moon, whose soft shadows need less.
	var moon: bool = _now["strength"] < 0.5
	if _sun.get_meta("moon", false) != moon:
		_sun.set_meta("moon", moon)
		Settings.fit_shadows(_sun)
	_fill.sky_top_color = _now["above"]
	_fill.sky_horizon_color = _now["level"]
	_fill.ground_horizon_color = (_now["level"] as Color).lerp(_now["below"], 0.4)
	_fill.ground_bottom_color = _now["below"]
	_air.background_energy_multiplier = _now["shade"]
	if OS.has_feature("web"):
		_air.ambient_light_color = (_now["level"] as Color).lerp(_now["below"], 0.25)
		_air.ambient_light_energy = _now["shade"]
	_air.fog_light_color = _now["air"]
	_air.fog_depth_begin = _now["from"]
	_air.fog_depth_end = _now["to"]
	_air.fog_sun_scatter = _now["through"]
	# Where the light off the walls is reckoned, nothing has to stand in for it.
	_wall.light_energy = _now["thrown"] * (1.0 - (lanes.force if lanes != null else 0.0))
	_wall.visible = _wall.light_energy > 0.0
	if lanes != null:
		lanes.follow(_now, _between[0], _between[1], _between[2])
	var outside := ["morning", "forenoon", "noon", "evening"]
	var open_sky := lerpf(float(_between[0] in outside), float(_between[1] in outside), _between[2])
	_dome.set_shader_parameter("open_sky", open_sky)
	_dome.set_shader_parameter("sun_way", _sun.basis.z)
	_dome.set_shader_parameter("sun_glow", _now["glow"])
	var tint: Color = _now["tint"]
	_dome.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	_dome.set_shader_parameter("veil", _now["veil"])
	_dome.set_shader_parameter("far_fire", _now["fire"])


## OpenGL adds the sun to the shade only after both have been made ready for the screen, and that comes
## out much too bright. This is the sun, as linear light, with which a mud wall looks right all the same.
static func _for_opengl(light: Color, strength: float, level: Color, shade: float) -> Color:
	# By moonlight the shade is darker still, and takes less away from what is added to it.
	var dark := lerpf(0.2, 1.0, smoothstep(0.24, 0.62, strength))
	var bounced := level.srgb_to_linear() * WALL_IN_SHADE * shade * dark
	var both := bounced + light.srgb_to_linear() * WALL_IN_SUN * strength
	return (both.linear_to_srgb() - bounced.linear_to_srgb()).srgb_to_linear() / WALL_IN_SUN
