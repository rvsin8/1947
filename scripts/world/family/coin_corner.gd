extends Node3D
## Kiran testing the weight of Mother's coins. Her hand holds the narrow
## part, just below the knot. The free end takes a beat to follow the hand.

const Craft := preload("res://scripts/world/detail/craft.gd")
const Offer := preload("res://scripts/world/detail/offer.gd")
const Settings := preload("res://scripts/core/settings.gd")
const CREAM := Color(0.95, 0.78, 0.52)
const RED := Color(0.34, 0.036, 0.018)
const BLUE := Color(0.019, 0.044, 0.124)
const HOLD := Vector3(0.012, -0.001, 0.005)
const WRIST := Vector3(-0.072, -0.094, 0.064)

var _eye: Camera3D
var _hem: MeshInstance3D
var _upper: Node3D
var _lower: Node3D
var _line := -1
var _seconds := 0.0
var _clock := 0.0
var _lift := 0.0
var _incline := 0.0


func _init(camera: Camera3D) -> void:
	name = "TheHeavyCorner"
	process_priority = 10
	_eye = camera
	var k := Craft.new(233)
	k.steady = true
	k.set_at(Transform3D(Basis.IDENTITY, HOLD), func() -> void: _clasp(k))
	_knot(k)
	k.hang(self, "Tied", 0.0, false)
	_hem = _loose_end()
	_upper = Offer.sleeve(self, true)
	_lower = Offer.sleeve(self, false)
	visible = false


## The south wall catches the sunlight as the child comes round the
## washing. Let its reflection outlast the transfer, even on a skip.
static func reflected_light(parent: Node) -> OmniLight3D:
	var bounce := OmniLight3D.new()
	bounce.name = "AcrossTheDoor"
	bounce.position = Vector3(-2.12, 1.89, 3.86)
	bounce.light_color = Color(1.0, 0.91, 0.76)
	bounce.omni_range = 2.82
	bounce.light_energy = 0.0
	parent.add_child(bounce)
	bounce.create_tween().tween_property(bounce, "light_energy", 1.37 if Settings.on_opengl() else 2.17, 1.7)
	return bounce


static func let_go(bounce: OmniLight3D) -> void:
	var fade := bounce.create_tween()
	fade.tween_property(bounce, "light_energy", 0.0, 2.3)
	fade.tween_callback(bounce.queue_free)


func next_line(seconds: float) -> void:
	_line += 1
	_seconds = seconds
	_clock = 0.0


func _process(delta: float) -> void:
	_clock += delta
	# Up at “this corner”. Lower it to hear the errand clearly. Turn
	# it over when Mother says her own mother used to do the same.
	var target := 0.0
	if _line == 0 and _clock > 0.68:
		target = 1.0
	elif _line == 1:
		target = 0.67
	elif _line == 2 and _clock < _seconds - 0.96:
		target = 0.93
	_lift = move_toward(_lift, target, delta * 1.18)
	visible = _lift > 0.0
	if not visible:
		return
	var up := smoothstep(0.0, 1.0, _lift)
	var turn := smoothstep(0.15, 1.64, _clock) if _line == 2 else 0.0
	var quiet := Settings.steady_view
	var rise := 0.0 if quiet else 0.0019 * sin(_clock * 2.1)
	var width := minf(1.0, _eye.get_viewport().get_visible_rect().size.aspect() * 0.77)
	var depth := 0.183 / tan(deg_to_rad(_eye.fov * 0.5))
	var at := Vector3(-0.119 * width - 0.042 * (1.0 - up), rise - 0.34 * (1.0 - up) + 0.017, -depth)
	var angle := Vector3(0.16 - 0.34 * turn, 0.29 - 0.67 * turn, 0.28 * (1.0 - up) - 0.21 + 0.42 * turn)
	global_transform = _eye.global_transform * Transform3D(Basis.from_euler(angle), at)
	_incline = lerpf(_incline, angle.z, 1.0 - exp(-delta * 8.1))
	var fall := (-angle.z + 0.16 + (0.0 if quiet else 1.3 * (_incline - angle.z))) / 0.49
	_hem.set_blend_shape_value(0, clampf(fall, 0.0, 1.0))
	_hem.set_blend_shape_value(1, clampf(-fall, 0.0, 1.0))
	var wrist := to_global(WRIST + HOLD)
	var shoulder := _eye.to_global(Vector3(-0.155, -0.187, 0.034))
	var line := shoulder - wrist
	var pole := (_eye.global_basis * Vector3(-0.81, -1.0, 0.18)).slide(line.normalized()).normalized()
	var elbow := wrist.lerp(shoulder, 0.52) + pole * sqrt(maxf(0.001, 0.228 * 0.228 - line.length_squared() * 0.25))
	Offer._join(_upper, elbow, shoulder)
	Offer._join(_lower, wrist, elbow)


## The knuckles behind the pinch and the thumb across the fold.
static func _clasp(k: Craft) -> void:
	var skin := Offer.SKIN
	k.pole("palm", [WRIST, Vector3(-0.06,-0.076,0.044), Vector3(-0.048,-0.054,0.021),
			Vector3(-0.039,-0.048,0.012), Vector3(-0.035,-0.047,0.0), Vector3(-0.031,-0.046,-0.005)],
			[0.018,0.019,0.026,0.027,0.024,0.018], 20, skin)
	for i in 4:
		var y := -0.023 - i * 0.014
		var r := 0.0079 - i * 0.00055
		var end := 0.014 - i * 0.01
		k.pole("palm", [Vector3(-0.041,y-0.007,0.007), Vector3(-0.033,y,-0.014), Vector3(-0.021,y,-0.032),
				Vector3(end-0.013,y+0.001,-0.036), Vector3(end-0.005,y,-0.034), Vector3(end,y-0.002,-0.032),
				Vector3(end+0.003,y-0.003,-0.031)], [r*1.18,r*1.1,r,r*0.91,r,r*0.73,r*0.3], 12, skin)
	k.pole("palm", [Vector3(-0.052,-0.066,0.027),Vector3(-0.04,-0.055,0.026),Vector3(-0.028,-0.041,0.025),
			Vector3(-0.021,-0.033,0.022),Vector3(-0.013,-0.028,0.02),Vector3(-0.007,-0.025,0.018),
			Vector3(-0.004,-0.024,0.017),Vector3(-0.002,-0.024,0.016)],
			[0.013,0.016,0.012,0.009,0.0095,0.0081,0.006,0.002], 18, skin)
	k.set_at(Craft.place(-0.01,-0.026,0.027,Vector3(-7,12,31)),
			func() -> void: k.lump("palm", Vector3.ZERO, Vector3(0.0064,0.0051,0.0019), Offer.NAIL, 14))


## Twisted cotton round a flat little weight. Only the hem tells her
## which piece of cloth it is. The coins stay out of sight.
static func _knot(k: Craft) -> void:
	k.lump("cloth", Vector3(-0.003,0.025,-0.003), Vector3(0.018,0.021,0.010), CREAM, 22, 0.055)
	k.pole("cloth", [Vector3(-0.019,0.049,0.0),Vector3(-0.013,0.036,0.001),Vector3(-0.005,0.017,0.0),
			Vector3(0.002,0.001,0.0),Vector3(-0.004,-0.015,0.0),Vector3(-0.002,-0.04,0.0)],
			[0.001,0.009,0.012,0.009,0.011,0.009], 16, CREAM)
	for i in 3:
		var twist := Vector3(0.34,-0.86 + 0.81 * i,0.45).normalized()
		k.ring("cloth", Vector3(0.001,0.002 * i,0.0), twist, 0.0134, 0.0061, CREAM * (1.0 - i * 0.072), 26, 10)
	# The returning end passes over the loop.
	var line := [Vector3(-0.019,0.049,0.0), Vector3(-0.016,0.04,0.007),Vector3(-0.01,0.026,0.011),
			Vector3(-0.004,0.018,0.011),Vector3(0.006,0.01,0.018),Vector3(0.009,0.004,0.018),
			Vector3(0.009,-0.003,0.016),Vector3(0.002,-0.011,0.014),Vector3(-0.002,-0.014,0.009)]
	k.wire("cloth", line, 0.00148, RED)
	for at in line.size():
		line[at] += Vector3(0.004, 0.0, -0.0006)
	k.wire("cloth", line, 0.0009, RED)


## Let the two madder lines and the finer blue line of the open
## handkerchief run down a real fold, with no picture floating on top.
func _loose_end() -> MeshInstance3D:
	var made := ArrayMesh.new()
	made.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	made.add_blend_shape("Rising")
	made.add_blend_shape("Falling")
	var poses: Array[Array] = [_drape(0.49), _drape(-0.49)]
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _drape(0.0), poses)
	made.surface_set_material(0, Craft.Looks.of("cloth!"))
	var loose := MeshInstance3D.new()
	loose.name = "TheOtherThreeCorners"
	loose.mesh = made
	loose.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	loose.position = Vector3(0.0, -0.011, 0.0)
	add_child(loose)
	return loose


## Keep the pleats still between the fingers. The folds loosen below them.
static func _drape(bend: float) -> Array:
	var k := Craft.new(321)
	k.steady = true
	var columns := [0.0,0.028,0.046,0.065,0.077,0.096,0.106]
	for i in range(1, 26):
		columns.append(lerpf(0.106, 1.0, i / 25.0))
	for i in columns.size() - 1:
		var panel := []
		for j in 20:
			var v := j / 19.0
			var row := []
			for u: float in [columns[i], columns[i+1]]:
				var a := u - 0.5
				var spread := (1.0 - exp(-2.4 * v)) * (0.83 + 0.14 * sin(v * 7.0 + a))
				var x := a * (0.014 + 0.221 * spread) + 0.017 * sin(v * 3.3)
				var y := -0.235 * v * (1.0 - a * a * 0.49)
				var z := (0.003 + v * 0.028) * sin(22.0*u + 1.7*v) + 0.011 * sin(9.0*a - 2.6*v)
				var out := smoothstep(0.05, 0.19, -y)
				var twist := Basis.from_euler(Vector3(-0.37 * bend, 0.0, bend) * out)
				row.append(twist * Vector3(x, y + 0.05, z) + Vector3.DOWN * 0.05)
			panel.append(row)
		var dye := RED if i in [1,3] else (BLUE if i == 5 else CREAM)
		var bag := k._bag("cloth")
		var first := bag.points.size()
		k.sheet("cloth", panel, dye)
		for at in range(first, bag.points.size()):
			var fold := bag.points[at]
			var ridge := 0.5 + 0.5 * smoothstep(-0.018, 0.018, fold.z)
			var below := lerpf(0.6, 1.0, smoothstep(0.01, 0.05, -fold.y))
			bag.colors[at] = dye * (ridge * below)
	var geometry := k._bag("cloth")
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = geometry.points
	data[Mesh.ARRAY_NORMAL] = geometry.normals
	data[Mesh.ARRAY_TANGENT] = geometry.tangents
	if bend == 0.0:
		data[Mesh.ARRAY_COLOR] = geometry.colors
		data[Mesh.ARRAY_TEX_UV] = geometry.uvs
		data[Mesh.ARRAY_INDEX] = geometry.indices
	return data
