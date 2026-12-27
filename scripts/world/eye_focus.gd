extends Node
## A face or a bundle an arm's length away stands out from the wall behind it, as it does for an eye. When
## the child looks along the lane or across the yard, everything is as sharp as ever.
##
## Only Forward+ can draw this, and only the fullest picture does. In a browser, on a weaker computer and
## with the steady view the picture is the same without it.

const Settings := preload("res://scripts/core/settings.gd")
const Solid := preload("res://scripts/world/solid.gd")

## Further away than this nothing is looked at closely.
const CLOSE := 2.3
const FULLY := 0.9
const MOST := 0.042
const PAUSE := 0.1

var camera: Camera3D
var _lens := CameraAttributesPractical.new()
var _at := 12.0
var _seen := 12.0
var _wait := 0.0


func _init(eyes: Camera3D) -> void:
	camera = eyes
	name = "EyeFocus"


static func wanted() -> bool:
	return Settings.picture == 0 and not Settings.on_opengl() and not Settings.steady_view


## How much softer the far things get when the eye rests on something `metres` away.
static func softness(metres: float) -> float:
	return MOST * (1.0 - smoothstep(FULLY, CLOSE, metres))


func _physics_process(delta: float) -> void:
	if not wanted():
		if camera.attributes == _lens:
			camera.attributes = null
		return
	camera.attributes = _lens
	_wait -= delta
	if _wait <= 0.0:
		_wait = PAUSE
		var from := camera.global_position
		var ray := PhysicsRayQueryParameters3D.create(from, from - camera.global_basis.z * 12.0, Solid.Layer.WORLD | Solid.Layer.CLOTH | Solid.Layer.PEOPLE)
		var hit := camera.get_world_3d().direct_space_state.intersect_ray(ray)
		_seen = from.distance_to(hit["position"]) if hit.has("position") else 12.0
	# An eye needs about a third of a second for it.
	_at = lerpf(_at, _seen, 1.0 - exp(-delta * 7.0))
	var soft := softness(_at)
	_lens.dof_blur_far_enabled = soft > 0.002
	_lens.dof_blur_amount = soft
	_lens.dof_blur_far_distance = _at + 1.0
	_lens.dof_blur_far_transition = 4.5
