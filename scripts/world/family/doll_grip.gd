extends Node3D
## The hand and cuff that carried the pretend tea. The thumb rests over
## the narrow waist, leaving the mend on the skirt in view.
const Offer := preload("res://scripts/world/detail/offer.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Doll := preload("res://scripts/world/family/rag_doll.gd")

var _hand: Offer
var _upper: Node3D
var _lower: Node3D
var _eye: Camera3D
var _held: Node3D
var _from := Transform3D.IDENTITY
var _returning := false
var _time := 0.0


func _init(doll: Node3D) -> void:
	name = "CarryHer"
	_held = doll
	doll.add_child(self)
	# The root always belongs to the right place for saving, even mid-lift.
	for part in doll.get_children():
		if part is MeshInstance3D:
			part.reparent(self, false)
	_hand = Offer.new(true, true)
	add_child(_hand)
	_upper = Offer.sleeve(self, true)
	_lower = Offer.sleeve(self, false)


func _pose() -> Transform3D:
	var at := Doll.IN_HAND
	var wide := minf(1.0, _eye.get_viewport().get_visible_rect().size.aspect() * 0.79)
	at.x *= wide
	at.y *= tan(deg_to_rad(_eye.fov * 0.5)) / tan(deg_to_rad(31.0))
	if not Settings.steady_view:
		at.y += 0.0017 * sin(_time * 2.14)
	return Transform3D(Basis.from_euler(Vector3(-0.11, -0.41, 0.12)), at)


func take(camera: Camera3D, quiet: bool) -> void:
	_eye = camera
	_from = camera.global_transform.affine_inverse() * global_transform
	_held.reparent(camera, false)
	transform = Transform3D.IDENTITY
	_returning = false
	_time = 0.5 if quiet else 0.0
	_hand.visible = true
	_upper.visible = true
	_lower.visible = true
	set_process(true)
	_process(0.0)


func release(to: Node, at: Vector3, turn: Vector3) -> void:
	var carried := global_transform
	_held.reparent(to, false)
	_held.position = at
	_held.rotation_degrees = turn
	_from = _held.global_transform.affine_inverse() * carried
	_returning = true
	_time = 0.0
	_process(0.0)


func _process(delta: float) -> void:
	_time += delta
	var reach := smoothstep(0.015, 0.32, _time)
	if _returning:
		transform = _from.interpolate_with(Transform3D.IDENTITY, smoothstep(0.0, 0.39, _time))
		reach = 1.0 - smoothstep(0.05, 0.35, _time)
		if _time >= 0.39:
			transform = Transform3D.IDENTITY
			_hand.visible = false
			_upper.visible = false
			_lower.visible = false
			set_process(false)
			return
	else:
		_held.transform = _from.interpolate_with(_pose(), smoothstep(0.0, 0.46, _time))

	# Limit the reach. Even from the far side of the cloth, the forearm
	# and upper arm keep their own lengths as the wrist enters from below.
	var grip := Basis.from_euler(Vector3(-0.11, -0.41, 0.12))
	_hand.global_basis = (_eye.global_basis * grip).slerp(global_basis, reach)
	_hand.position = Vector3(0.005, 0.032, -0.001)
	var shoulder := _eye.to_global(Vector3(0.16, -0.19, 0.02))
	var cuff := _hand.to_global(Offer.WRIST + Offer.AXIS.normalized() * 0.048)
	var touch := shoulder + (cuff - shoulder).limit_length(0.474)
	var start := _eye.to_global(Vector3(0.26, -0.40, -0.257))
	_hand.global_position += start.lerp(touch, reach) - cuff
	_hand.fit_arm(_upper, _lower, shoulder, _eye.global_basis * Vector3(0.76, -1.0, 0.15))
