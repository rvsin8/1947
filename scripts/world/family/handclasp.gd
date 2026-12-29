extends Node3D
## Beside the bed, or just inside the neighbour's door. The two children sit opposite
## one another. Neither hand belongs to the camera. Looking away leaves them together.
const Arms := preload("res://scripts/world/arms.gd")
const Craft := preload("res://scripts/world/detail/craft.gd")
const Offer := preload("res://scripts/world/detail/offer.gd")
const Person := preload("res://scripts/world/person.gd")
const Settings := preload("res://scripts/core/settings.gd")

const PALM := Vector3(0.092, 0.448, 0.347)
const LAP := Vector3(0.131, 0.332, 0.390)
const CUFF := Vector3(0.114, 0.032, 0.026)
const AXIS := Vector3(0.75, -0.16, 0.64)
# The painted model's elbow and wrist are also used in folk.gdshader.
const ELBOW := Vector3(0.170, 0.229, 0.096)
const WRIST := Vector3(0.077, 0.160, 0.175)
const KNUCKLE := Vector3(0.029, 0.130, 0.202)

var sister: Person
var hand: Node3D
var reach := 0.0
var _sleeve: Node3D
var _upper: Node3D
var _thumb: Node3D
var _arm := Arms.Arm.new(Vector3(0.121, 0.410, 0.062), ELBOW, WRIST)
var _shoulder: Vector3
var _age := 0.0
var _since := -1.0
var _withdrawn := 0.0
var _from := 0.0
var _leaving := -1.0
var _holder: Node3D


func sit(beside: Person, child: Node3D) -> void:
	name = "TheSisters"
	sister = beside
	_holder = sister._holder
	global_transform = sister.global_transform
	_shoulder = to_local(child.global_position) + Vector3(0.152, 0.498, 0.01)
	_arm.pole = Vector3(0.68, -0.75, -0.33)
	hand = _make_hand()
	_sleeve = Offer.sleeve(self, false)
	_upper = Offer.sleeve(self, true)
	beside.performance.cue(to_global(PALM), 1.0, 0.035, child)
	advance(0.0, 0.0, false)


func let_go() -> void:
	_leaving = 0.0


func advance(delta: float, progress: float, taken: bool) -> void:
	if not is_instance_valid(sister) or _holder != sister._holder:
		queue_free()
		return
	_age += delta
	if taken:
		_since = maxf(0.0, _since) + delta
	var weight := smoothstep(0.10, 0.92, _age)
	var come := 1.0 if taken else progress
	var by_her := 0.0
	var on_lap := 0.0
	if _leaving >= 0.0:
		_leaving += delta
		if taken:
			come = 1.0 - smoothstep(0.19, 0.92, _leaving)
			weight *= 1.0 - smoothstep(0.33, 1.18, _leaving)
		else:
			# "She had taken hold of my hand." Kiran's hand stays low and the
			# younger child finds it. This does not count as a reply.
			on_lap = smoothstep(0.0, 0.46, _leaving) * (1.0 - smoothstep(1.18, 1.98, _leaving))
			by_her = smoothstep(0.04, 0.78, _leaving)
			come = smoothstep(0.52, 0.78, _leaving) * (1.0 - smoothstep(1.10, 1.65, _leaving))
			weight *= 1.0 - smoothstep(1.08, 2.08, _leaving)
		if weight <= 0.0 and _age > 1.0:
			visible = false
			queue_free()
			return
	# A cancelled hold loses its progress at once. Let the arm slow down
	# on its way back. Pressing again can catch it partway through the arc.
	if _leaving < 0.0 and not taken and reach > come:
		if _withdrawn == 0.0:
			_from = reach
		_withdrawn += delta
		reach = maxf(come, _from * (1.0 - smoothstep(0.0, 0.30 + 0.23 * _from, _withdrawn)))
	else:
		_withdrawn = 0.0
		reach = move_toward(reach, come, delta * 2.6)
	var together := smoothstep(0.0, 0.98, reach) * weight
	var close := smoothstep(0.84, 1.0, reach) * weight
	var rising := smoothstep(0.0, 0.60, reach)
	var squeeze := 0.0
	if _since >= 0.0:
		squeeze = smoothstep(0.0, 0.31, _since) * (1.0 - smoothstep(0.35, 0.81, _since))
	var rest := smoothstep(0.35, 1.41, _since)
	var pulse := 0.0 if Settings.steady_view else 0.003 * sin(_age * 1.64)
	var at := PALM + Vector3(0.0, pulse - 0.036 * rest, 0.016 * rising)
	at = at.lerp(LAP, by_her)
	# Pass under the resting fingers, then curl up around them.
	at -= Vector3(0.008, 0.072, 0.049) * sin(PI * by_her)
	at += Vector3(-0.005, 0.008, -0.008) * squeeze
	var palm := Basis.from_euler(Vector3(-0.18 + 0.14 * close, -0.24, -0.16 + 0.12 * squeeze))
	var acts := sister.performance
	acts.reaching = weight
	acts.squeeze = close * (0.77 + 0.23 * squeeze)
	acts.offered = Transform3D(palm, at)
	if _holder.visible:
		_paint(acts.offered, weight)
	hand.visible = maxf(together, on_lap) > 0.001
	_sleeve.visible = hand.visible
	_upper.visible = hand.visible
	if hand.visible:
		var apart := Transform3D(Basis.from_euler(Vector3(0.35, -0.45, 0.32)), Vector3(0.176, 0.106, 0.555))
		var resting := Transform3D(Basis.from_euler(Vector3(-0.04, -0.24, -0.16)), LAP)
		hand.transform = apart.interpolate_with(resting, on_lap).interpolate_with(acts.offered, together)
		hand.position.y += 0.104 * sin(PI * together) * (1.0 - on_lap)
		_thumb.rotation.z = -0.32 * (1.0 - close)
		var cuff := hand.transform * (CUFF + AXIS.normalized() * 0.046)
		var line := cuff - _shoulder
		var out := Vector3(0.85, -0.73, 0.17).slide(line.normalized()).normalized()
		var elbow := _shoulder.lerp(cuff, 0.52) + out * sqrt(maxf(0.001, 0.245 * 0.245 - line.length_squared() * 0.25))
		Offer._join(_sleeve, to_global(cuff), to_global(elbow))
		Offer._join(_upper, to_global(elbow), to_global(_shoulder))


## The compact renderer has a single mesh. Pivot the open sleeve at the elbow,
## then roll the exposed hand without pulling the rest of the dress along.
func _paint(at: Transform3D, weight: float) -> void:
	var along := (KNUCKLE - WRIST).normalized()
	var out := Vector3(-0.165, 0.044, -0.985).slide(along).normalized()
	var roll := at.basis * Basis(out.cross(along), out, along).inverse()
	_arm.reach(at.origin - roll * (KNUCKLE - WRIST))
	var up := Quaternion.IDENTITY.slerp(_arm.upper, weight)
	var lower := Quaternion.IDENTITY.slerp(_arm.lower, weight)
	var turn := Quaternion.IDENTITY.slerp(roll.get_rotation_quaternion(), weight)
	for part in sister._parts:
		part.set_instance_shader_parameter(&"arm_r", Vector4(up.x, up.y, up.z, up.w))
		part.set_instance_shader_parameter(&"wrist_r", Vector4(lower.x, lower.y, lower.z, lower.w))
		part.set_instance_shader_parameter(&"wrist_l", Vector4(turn.x, turn.y, turn.z, turn.w))


func _exit_tree() -> void:
	if is_instance_valid(sister) and is_instance_valid(_holder) and sister._holder == _holder:
		sister.performance.reaching = 0.0
		sister.performance.squeeze = 0.0
		if _holder.visible:
			_paint(Transform3D.IDENTITY, 0.0)


## Kiran's right hand crosses her sister's, with the thumb on the near edge and
## a single steel kara between the heel of the hand and the embroidered cuff.
func _make_hand() -> Node3D:
	var k := Craft.new(1947)
	k.steady = true
	# Elliptical sections from the wrist to the bases of the fingers, in mm.
	var rows := []
	for section: Array in [[122,30,33,20,21], [105,34,18,20,21], [92,36,10,19,21],
			[78,37,1,17,25], [63,36,-8,17,28], [48,34,-16,15,30], [35,32,-22,14,31],
			[27,30,-25,12,30], [22,29,-25,8,27], [20,29,-25,3,24]]:
		var row := []
		for i in 25:
			var turn := TAU * i / 24.0
			var z := section[4] * cos(turn) as float
			row.append((Vector3(section[0], section[1], section[2]) + Vector3(-0.28 * z, section[3] * sin(turn), z)) * 0.001)
		rows.push_front(row)
	k.sheet("palm", rows, Offer.SKIN)
	# The index finger is nearest Kiran. The little finger slips behind.
	for j in 4:
		var near := -0.004 - 0.0143 * j
		var reach_mm: float = [62, 69, 64, 50][j]
		var pad := 0.00835 - j * 0.00048
		var line := []
		var widths := []
		for fraction: float in [0.0, 0.15, 0.32, 0.48, 0.56, 0.67, 0.79, 0.88, 0.94, 0.98, 1.0]:
			var x := 0.030 + 0.002 * j - reach_mm * fraction * 0.001
			var down := 0.032 - 0.008 * fraction - 0.009 * smoothstep(0.61, 1.0, fraction)
			line.append(Vector3(x, down, near - 0.015 * fraction + 0.0035 * j * fraction))
			var fat := 1.20 - 0.33 * fraction + 0.068 * cos(12.0 * fraction)
			widths.append(pad * fat * (1.0 - 0.93 * smoothstep(0.90, 1.0, fraction)))
		k.pole("palm", line, widths, 14, Offer.SKIN)
		var nail: Vector3 = line[7] + Vector3(-0.001, pad * 0.78, 0)
		k.set_at(Transform3D(Basis(Vector3.BACK, 0.55), nail),
				func() -> void: k.lump("palm", Vector3.ZERO, Vector3(0.011, 0.002, 0.009) * (pad / 0.0084), Offer.NAIL, 12))
	var axis := AXIS.normalized()
	k.ring("metal", CUFF - axis * 0.012, axis, 0.024, 0.0026, Color(0.47,0.48,0.47), 42, 12)
	k.ring("metal", CUFF - axis * 0.014, axis, 0.025, 0.0005, Color(0.81,0.83,0.87), 42)
	k.pole("cloth", [CUFF, CUFF + axis * 0.004, CUFF + axis * 0.023, CUFF + axis * 0.042, CUFF + axis * 0.067],
			[0.024,0.028,0.029,0.034,0.037], 28, Offer.INDIGO)
	for i in 3:
		k.ring("cloth", CUFF + axis * (0.007 + i * 0.006), axis, 0.028 + i * 0.00042, 0.0012,
				Offer.ROSE if i == 1 else Offer.YARN, 32)
	var palm := k.hang(self, "Kiran", 0.0, false)
	var thumb := Craft.new(1948)
	thumb.steady = true
	thumb.pole("palm", [Vector3.ZERO, Vector3(-0.009,0.001,0.007), Vector3(-0.019,0.003,0.014),
			Vector3(-0.032,0.010,0.021), Vector3(-0.043,0.019,0.020), Vector3(-0.053,0.024,0.014),
			Vector3(-0.061,0.025,0.010), Vector3(-0.065,0.024,0.008), Vector3(-0.068,0.024,0.007)],
			[0.016,0.017,0.015,0.011,0.010,0.009,0.008,0.006,0.002], 16, Offer.SKIN)
	thumb.lump("palm", Vector3(-0.059,0.030,0.014), Vector3(0.012,0.003,0.010), Offer.NAIL, 12)
	_thumb = thumb.hang(palm, "Thumb", 0.0, false)
	_thumb.position = Vector3(0.076,0.033,0.012)
	return palm
