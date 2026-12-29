extends Node3D
## Dust where the sun comes in between the houses. It asks the stage's own sun where it stands and how
## strong it is, a few times a second, so it follows the clock of the morning, the walk home in July and
## every other hour without being told. OpenGL uses two thin bands per opening and no depth copy.

const Settings := preload("res://scripts/core/settings.gd")
const Shaft: Shader = preload("res://shaders/old_city/sun_shaft.gdshader")

# Where light can come in: [upper edge of the gap, which way it looks out (x, z), width along the wall,
# how far the dust reaches, how much of it].
const GAPS: Array = [
	# Over the shelter, into the lane.
	[Vector3(-8.0, 4.3, -1.2), Vector2(-1.0, 0.0), 4.6, 5.6, 1.0],
	# Over the wall by the bend.
	[Vector3(-8.0, 5.2, -12.9), Vector2(-1.0, 0.0), 2.4, 5.4, 0.8],
	# Over the family's roof, on to the shops across the bazaar.
	[Vector3(-3.0, 4.3, -10.2), Vector2(-0.3, 0.95), 3.0, 5.2, 0.7], [Vector3(4.6, 4.2, -10.2), Vector2(-0.3, 0.95), 3.4, 5.2, 0.8],
	# Into the courtyard: in the evening from the lane, in the morning over the radio's wall.
	[Vector3(-4.5, 2.9, 1.2), Vector2(-1.0, 0.0), 5.0, 4.6, 0.26], [Vector3(4.4, 3.8, 0.0), Vector2(1.0, 0.0), 6.0, 8.5, 0.85],
	# From the dyers' lane.
	[Vector3(4.6, 3.6, -20.8), Vector2(-0.3, 0.95), 5.0, 4.6, 0.6],
]
const SHEETS := 6

var _stage: Node3D
var _beams: Array[MeshInstance3D] = []
var _wait := 0.0
var _seen: Array = []
var _wash: ShaderMaterial
var _streaks: MeshInstance3D
var _drift := 0.0


func hang_in(parent: Node3D, stage: Node3D) -> void:
	name = "SunInDust"
	_stage = stage
	parent.add_child(self)
	if Settings.on_opengl():
		_thin_sun()
		return
	for g: Array in GAPS:
		var beam := MeshInstance3D.new()
		var m := ShaderMaterial.new()
		m.shader = Shaft
		m.set_shader_parameter("noise_tex", load("res://assets/textures/materials/noise.png"))
		beam.material_override = m
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.mesh = _sheets(g[2], g[3])
		beam.visible = false
		add_child(beam)
		_beams.append(beam)


## Sheets side by side across x, each reaching down along -y for `long`: UV.y runs with the light.
static func _sheets(wide: float, long: float) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for i in SHEETS:
		var u := (i + 0.5) / SHEETS - 0.5
		var turn := Basis(Vector3.UP, 0.55 * sin(i * 2.4))
		var from := Vector3(u * wide, 0, 0.10 * sin(i * 1.7))
		var half := turn * Vector3(wide / SHEETS * 1.15, 0, 0)
		var a := points.size()
		points.append_array([from - half, from + half, from + half - Vector3(0, long, 0), from - half - Vector3(0, long, 0)])
		for k in 4:
			normals.append(turn * Vector3.BACK)
			colors.append(Color(1, 1, 1, 0.55 + 0.45 * absf(sin(i * 3.1 + 0.7))))
		uvs.append_array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
		indices.append_array([a, a + 1, a + 2, a, a + 2, a + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _process(delta: float) -> void:
	if _streaks and _streaks.visible and not Settings.steady_view:
		_drift += delta
		_wash.set_shader_parameter("drift", _drift)
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.25
		follow_sun()


func follow_sun() -> void:
	var sun: DirectionalLight3D = _stage.sun
	var way := sun.global_transform.basis.z
	var now := [way.snapped(Vector3.ONE * 0.002), snappedf(sun.light_energy, 0.01), sun.light_color, Settings.picture]
	if now == _seen:
		return
	_seen = now
	if _streaks:
		_streaks.visible = not sun.get_meta("moon", false) and way.y > .12
		_wash.set_shader_parameter("sun_direction", way)
		var tint := sun.light_color
		_wash.set_shader_parameter("beam_colour", Vector3(tint.r,tint.g*.81,tint.b*.56))
		return
	var flat := Vector2(way.x, way.z)
	for i in _beams.size():
		var g: Array = GAPS[i]
		# Only if the sun stands on the open side, and neither overhead nor on the horizon.
		var into := flat.normalized().dot(g[1])
		var strong := smoothstep(0.35, 0.85, into) * smoothstep(0.10, 0.24, way.y) * smoothstep(0.96, 0.78, way.y) * clampf((sun.light_energy - 0.5) / 0.9, 0.0, 1.2)
		var beam := _beams[i]
		beam.visible = strong > 0.02 and Settings.picture < Settings.LIGHTEST
		if not beam.visible:
			continue
		var along := Vector3(-(g[1] as Vector2).y, 0, (g[1] as Vector2).x)
		var side := (along - way * along.dot(way)).normalized()
		beam.transform = Transform3D(Basis(side, way, side.cross(way)), g[0])
		var c := sun.light_color.srgb_to_linear()
		var m := beam.material_override as ShaderMaterial
		m.set_shader_parameter("light", Vector3(c.r, c.g, c.b))
		m.set_shader_parameter("strength", 0.105 * strong * float(g[4]))


## One batch, following the sun at the change of hour.
## The shader collapses each pair to zero area when the sun is on the wrong side.
func _thin_sun() -> void:
	var points := PackedVector3Array()
	var faces := PackedVector2Array()
	var uv := PackedVector2Array()
	var ink := PackedColorArray()
	var indices := PackedInt32Array()
	var volume := AABB()
	for gap: Array in GAPS:
		var origin: Vector3 = gap[0]
		var open: Vector2 = gap[1]
		var side := Vector3(-open.y, 0.0, open.x)
		var wide: float = gap[2]
		var reach: float = gap[3]
		var power: float = gap[4]
		for ribbon in 2:
			var first := points.size()
			var mid := origin + side * wide * (-.14 if ribbon == 0 else .27)
			var breadth := wide * (.34 if ribbon == 0 else .116)
			for v in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
				var start: Vector3 = mid + side * (2.0 * v.x - 1.0) * breadth
				points.append(start)
				uv.append(v)
				faces.append(open)
				ink.append(Color(power, reach * .10, .1 * ribbon))
				volume = volume.expand(start)
			indices.append_array([first,first+1,first+2,first,first+2,first+3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = faces
	arrays[Mesh.ARRAY_COLOR] = ink
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.custom_aabb = volume.grow(9.0)
	_streaks = MeshInstance3D.new()
	_streaks.mesh = mesh
	_streaks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wash = ShaderMaterial.new()
	_wash.shader = preload("res://shaders/old_city/sun_dust.gdshader")
	_wash.set_shader_parameter("fibre", preload("res://assets/textures/materials/noise.png"))
	_streaks.material_override = _wash
	_streaks.visible = false
	add_child(_streaks)
