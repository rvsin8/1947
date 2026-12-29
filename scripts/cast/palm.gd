extends RefCounted
## Fit a contact to a skinned hand. The origin is the middle knuckle, Y points from wrist
## to knuckle, Z faces out of the palm. Left and right rest poses have different rolls.

var upper: int
var forearm: int
var twist: int
var wrist: int
var side: float
var last: Transform3D
var _knuckle_to_wrist: Transform3D


func _init(s: Skeleton3D, suffix: String) -> void:
	side = 1.0 if suffix == ".L" else -1.0
	upper = s.find_bone("upperarm" + suffix)
	forearm = s.find_bone("forearm" + suffix)
	twist = s.find_bone("twist" + suffix)
	wrist = s.find_bone("hand" + suffix)
	var base := s.get_bone_global_rest(wrist)
	var index := s.get_bone_global_rest(s.find_bone("f21" + suffix)).origin
	var middle := s.get_bone_global_rest(s.find_bone("f31" + suffix)).origin
	var little := s.get_bone_global_rest(s.find_bone("f51" + suffix)).origin
	var way := middle - base.origin
	var palm := frame(middle, way, way.cross(index - little) * side)
	_knuckle_to_wrist = palm.affine_inverse() * base


static func frame(at: Vector3, along: Vector3, normal: Vector3) -> Transform3D:
	var y := along.normalized()
	var x := y.cross(normal).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), at)


## All measurements are in metres from the prop's own origin. The poses leave the
## fingers in their authored curl, including the opposed thumbs on the page.
func on_bundle(radius: float) -> Transform3D:
	# Right arm wraps round the higher side. The other hand supports the underside.
	if side < 0:
		return frame(Vector3(-0.80 * radius, 0.48 * radius - 0.046, 0.76 * radius + 0.012),
				Vector3(0.46, -0.30, 0.84), Vector3(0.83, 0.49, -0.28))
	return frame(Vector3(0.30 * radius + 0.015, 0.010, 0.54 * radius + 0.066),
			Vector3(-0.66, -0.216, 0.72), Vector3(-0.55, 0.79, -0.265))


func under_blanket() -> Transform3D:
	# The bottom fold is flat. Rest it on the heels of both hands.
	return frame(Vector3(side * 0.104, -0.063, 0.104),
			Vector3(-side * 0.24, -0.39, 0.89), Vector3(side * 0.05, 0.91, 0.42))


## The paper bows more at the reader's right hand. As it folds, follow
## each edge on a shallow arc. Keep the knuckles on the printed side.
func on_page(fold: float) -> Transform3D:
	var opened: Transform3D
	var folded: Transform3D
	var bow: Vector3
	if side < 0:
		opened = frame(Vector3(-0.2340, 0.1532, 0.1124),
				Vector3(0.518, 0.566, 0.641), Vector3(0.822, -0.124, -0.555))
		if fold == 0.0:
			return opened
		folded = frame(Vector3(-0.1174, 0.1255, 0.0603),
				Vector3(0.512, 0.426, 0.746), Vector3(0.831, -0.023, -0.556))
		bow = Vector3(-0.0004, 0.001, -0.0040)
	else:
		opened = frame(Vector3(0.2443, 0.1603, 0.0867),
				Vector3(-0.346, 0.516, 0.784), Vector3(-0.930, -0.076, -0.361))
		if fold == 0.0:
			return opened
		folded = frame(Vector3(0.1252, 0.1312, 0.0536),
				Vector3(-0.388, 0.422, 0.819), Vector3(-0.908, -0.022, -0.419))
		bow = Vector3(0, 0, -0.0021)
	var grip := opened.interpolate_with(folded, fold)
	grip.origin += bow * (4.0 * fold * (1.0 - fold))
	return grip


## Discard the inverse figure scale after positioning the knuckle, so the hand itself
## keeps its size. Mother's figure and the reader's are both scaled up by Person.
func target(contact: Transform3D) -> Transform3D:
	return contact.orthonormalized() * _knuckle_to_wrist


## Let the forearm take part of the roll, without changing the wrist's solved position.
func turn(s: Skeleton3D, aim: Basis, roll_from_elbow := false) -> void:
	var hand := s.get_bone_global_pose(wrist)
	var lower := s.get_bone_global_pose(twist)
	var axis := (hand.origin - lower.origin).normalized()
	var q := (aim * hand.basis.inverse()).get_rotation_quaternion()
	var angle := wrapf(2.0 * atan2(axis.dot(Vector3(q.x, q.y, q.z)), q.w), -PI, PI)
	# An open palm rising from the lap turns much further than a grip.
	# Spread that motion along the line of the forearm to keep its volume.
	if roll_from_elbow:
		var elbow := s.get_bone_global_pose(forearm)
		elbow.basis = Basis(axis, angle * 0.34) * elbow.basis
		s.set_bone_global_pose(forearm, elbow)
	lower.basis = Basis(axis, angle * (0.71 if roll_from_elbow else 0.62)) * lower.basis
	s.set_bone_global_pose(twist, lower)
	hand.basis = aim
	s.set_bone_global_pose(wrist, hand)
