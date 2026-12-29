extends RefCounted
## A direction to a figure lasts only until the next one. It can move the mesh,
## never the Person, its collision body, its gaze or its idea of where the child is.
## Where the feet come down is Stride's business, lids and lips are Face's.

const CRADLE_OFFSET := Vector3(0.037, 0.0, -0.025)
const CRADLE_ROLL := -0.12

## A seated sister holds out her left hand. The contact is the middle knuckle in
## her own coordinates, with Y towards the open palm and Z towards the fingers.
var offered := Transform3D.IDENTITY
var reaching := 0.0
var squeeze := 0.0
var seat_turn := 0.0
var head := Vector2.ZERO
var shoulders := Vector2.ZERO
## True on the family's way to the station: they carry what they own.
var crossing := false
## True while the head follows something, so that the face and not the crown points at it.
var attending := false
## Resolved once for this frame, including a doll being handed over.
var focus: Variant = null

var _target: Variant = null
var _then: Node3D
var _lean := 0.0
var _left := 0.0
var _acting := false


func cue(at: Variant, seconds: float, lean := 0.0, then: Node3D = null) -> void:
	_target = at
	_then = then
	_left = seconds
	_lean = lean


func release() -> void:
	cue(null, 0.0)


func reset() -> void:
	release()
	reaching = 0.0
	squeeze = 0.0
	crossing = false
	attending = false
	focus = null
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
	_left -= delta
	var at: Variant = _point(_target) if _left > 0.0 else null
	if _target != null and at == null:
		if is_instance_valid(_then):
			cue(_then, 1.12)
			at = _point(_target)
		else:
			release()
	attending = false
	focus = null
	if not _acting:
		head = look
		if _target == null and seat_turn == 0.0:
			return
		_acting = true
	var aim := look
	var body := Vector2.ZERO
	if at == null and seat_turn != 0.0:
		aim = Vector2(0.0, 0.10)
		at = _point(gaze)
	if at != null:
		attending = true
		focus = at
		var way: Vector3 = at - eyes
		var side := wrapf(atan2(way.x, way.z) - yaw - seat_turn, -PI, PI)
		var down := -atan2(way.y, Vector2(way.x, way.z).length())
		# Shoulders arrive a little later. Keep the neck within its painted weighting.
		body = Vector2(clampf(side * 0.42, -0.30, 0.30), _lean)
		aim = Vector2(clampf(side - shoulders.x, -0.85, 0.85), clampf(down - shoulders.y, -0.45, 0.48))
	shoulders = shoulders.lerp(body, 1.0 - exp(-delta * 4.2))
	head = head.lerp(aim, 1.0 - exp(-delta * 8.5))
	if _target == null and seat_turn == 0.0 and shoulders.length() < 0.001 and head.distance_to(look) < 0.002:
		_acting = false
		shoulders = Vector2.ZERO
		head = look


## Shoulder turn and lean. Mother walks into the weight on her arm.
func posture(figure: String, gait: float) -> Vector2:
	if crossing and figure == "mother":
		return shoulders + Vector2(0.078, 0.042) * gait
	return shoulders


## Which hand must stay where it is when the shoulders move: Grandfather's, on his stick.
static func holds(figure: String) -> float:
	return 1.0 if figure == "elder" else (2.0 if figure == "elder_up" else 0.0)


## The knot rides in the crook of Mother's arm, not in front of her.
static func cradle(thing: Node3D, gait: float, stride: float) -> void:
	thing.position += CRADLE_OFFSET
	thing.rotation.z = CRADLE_ROLL - 0.032 * gait * cos(stride)
