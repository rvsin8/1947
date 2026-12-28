extends RefCounted
## A direction to a figure lasts only until the next one. It can move the mesh,
## never the Person, its collision body, its gaze or its idea of where the child is.

## Direction of the staged sight line in the seated or standing frame.
var sight_line: Variant = null
var seat_turn := 0.0
var head := Vector2.ZERO
var shoulders := Vector2.ZERO
var grip := Vector3.ZERO
var crossing := false
var _length := 0.0

var _target: Variant = null
var _then: Node3D
var _lean := 0.0
var _left := 0.0
var _acting := false


func cue(at: Variant, seconds: float, lean := 0.0, then: Node3D = null) -> void:
	sight_line = null
	_target = at
	_then = then
	_left = seconds
	_lean = lean


func release() -> void:
	cue(null, 0.0)


func reset() -> void:
	release()
	crossing = false
	_length = 0.0
	seat_turn = 0.0
	_acting = false
	head = Vector2.ZERO
	shoulders = Vector2.ZERO


func _point(target: Variant) -> Variant:
	if target is Vector3:
		return target
	if not is_instance_valid(target):
		return null
	var person := target as Node3D
	if not person.is_inside_tree() or not person.is_visible_in_tree() or person.is_queued_for_deletion():
		return null
	if person.has_method("eyes"):
		return person.call("eyes")
	# A little below the doll's face, including when laid on its back.
	return person.to_global(Vector3(0.0, 0.13, 0.0))


func advance(delta: float, eyes: Vector3, yaw: float, look: Vector2, gaze: Variant) -> void:
	sight_line = null
	_left -= delta
	if _target != null and (_left <= 0.0 or _point(_target) == null):
		if is_instance_valid(_then):
			cue(_then, 1.12)
		else:
			release()
	if not _acting:
		head = look
		if _target == null and seat_turn == 0.0:
			return
		_acting = true
	var aim := look
	var body := Vector2.ZERO
	var at: Variant = _point(_target)
	if at == null and seat_turn != 0.0:
		aim = Vector2(0.0, 0.10)
		at = _point(gaze)
	if at != null:
		var way: Vector3 = at - eyes
		var side := wrapf(atan2(way.x, way.z) - yaw - seat_turn, -PI, PI)
		var down := -atan2(way.y, Vector2(way.x, way.z).length())
		sight_line = Vector2(side, down)
		# Shoulders arrive a little later. Keep the neck within its painted weighting.
		body = Vector2(clampf(side * 0.42, -0.30, 0.30), _lean)
		aim = Vector2(clampf(side - shoulders.x, -0.85, 0.85), clampf(down - shoulders.y, -0.45, 0.48))
	shoulders = shoulders.lerp(body, 1.0 - exp(-delta * 4.2))
	head = head.lerp(aim, 1.0 - exp(-delta * 8.5))
	if _target == null and seat_turn == 0.0 and shoulders.length() < 0.001 and head.distance_to(look) < 0.002:
		_acting = false
		shoulders = Vector2.ZERO
		head = look


## One step per half-turn. A hurried step lengthens before the cadence picks up.
func step(figure: String, metres: float, speed: float) -> float:
	var length := 0.62
	match figure:
		"girl_up":
			length = 0.37
		"elder_up":
			length = 0.49
		"mother":
			length = 0.54
	crossing = true
	if metres > 0.0:
		_length = length * clampf(0.79 + 0.17 * speed, 0.80, 1.25)
		return metres * PI / _length
	return 0.0


## Each pair is forward offset and clearance in metres. In stance the foot
## travels backward by exactly the distance covered by the body. The swing
## starts and ends with the same velocity, avoiding a snap at heel strike.
func feet(stride: float) -> Vector4:
	var phase := fposmod(stride / PI - 0.5, 2.0)
	var u := fmod(phase, 1.0)
	var planted := (0.5 - u) * _length
	var forward := _length * (2.0 * smoothstep(0.0, 1.0, u) - 0.5 - u)
	var clearance := _length * 0.12 * pow(4.0 * u * (1.0 - u), 2.0)
	if phase < 1.0:
		return Vector4(planted, 0, forward, clearance)
	return Vector4(forward, clearance, planted, 0)


func posture(figure: String, gait: float, stride: float) -> Vector4:
	var pose := Vector4(shoulders.x, shoulders.y, 0.0, 0.0)
	if figure == "elder" and shoulders != Vector2.ZERO:
		pose.w = -1.0
	if not crossing or gait < 0.001:
		return pose
	pose.w = 1.0
	# Over the planted foot. Grandfather has to bring his weight over before lifting.
	if figure == "elder_up":
		pose.w = 2.0
		pose.z = -0.044 * gait * cos(stride + 0.25)
	elif figure == "mother":
		pose.z = -0.022 * gait * cos(stride)
		pose.x += 0.078 * gait
		pose.y += 0.042 * gait
	else:
		pose.z = -0.014 * gait * cos(stride)
	return pose


## The knot rides in the crook of her arm, with the same give-way offset as her dress.
func bundle(thing: Node3D, mother: bool, aside: float, gait: float, stride: float, pose: Vector4) -> void:
	var at := grip
	at.x += aside
	if crossing:
		at.x += pose.z + 0.07 * sin(stride) * gait * grip.z
		at.y += gait * (0.016 * cos(2.0 * stride) - 0.012)
		at.z += 0.020 * gait
	if mother:
		at.x += 0.037
		at.z -= 0.025
		thing.rotation.z = -0.12 - 0.032 * gait * cos(stride)
	thing.position = at
