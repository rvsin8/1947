extends SubViewport
## The two women speaking in the lane, seen in profile like shadows on
## the washing. Keep the poses, the lift of a chin, the fall of a chador.
## No scenery or lights of our own. The sheet uses only their silhouettes.

const SILHOUETTES := 1 << 19
var _parts: Array[MeshInstance3D] = []
var _sheet: MeshInstance3D
var _original: ShaderMaterial
var _cotton: ShaderMaterial
var _strength := 0.0


func watch(sheet: MeshInstance3D, mother: Node3D, neighbour: Node3D) -> void:
	name = "AtTheLine"
	_sheet = sheet
	_original = sheet.material_override
	_cotton = _original.duplicate()
	size = Vector2i(480, 192)
	transparent_bg = true
	render_target_update_mode = UPDATE_DISABLED
	handle_input_locally = false
	for person: Node3D in [mother, neighbour]:
		for part: MeshInstance3D in person.find_children("*", "MeshInstance3D", true, false):
			_parts.append(part)
			part.layers |= SILHOUETTES
	var view := Camera3D.new()
	view.cull_mask = SILHOUETTES
	view.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.size = 1.06
	view.position = Vector3(-4.66, 1.24, 0.4)
	view.rotation.y = PI
	view.far = 4.8
	add_child(view)
	view.make_current()
	_cotton.set_shader_parameter("visitors", get_texture())


func listen(eyes: Vector3, attention: float, delta: float) -> void:
	var amount := 0.0
	if attention > 0.0 and eyes.z < 2.13:
		var to_sheet := Vector2(eyes.x + 3.35, eyes.z - 2.15).abs()
		to_sheet.x = maxf(0.0, to_sheet.x - 0.60)
		amount = attention * (1.0 - smoothstep(0.56, 1.36, to_sheet.length()))
	if _strength == amount:
		return
	_strength = move_toward(_strength, amount, delta * (1.6 if amount > _strength else 1.1))
	_cotton.set_shader_parameter("near_voice", _strength)
	if _strength > 0.0 and render_target_update_mode == UPDATE_DISABLED:
		_sheet.material_override = _cotton
		render_target_update_mode = UPDATE_WHEN_VISIBLE
	elif _strength == 0.0:
		_sheet.material_override = _original
		render_target_update_mode = UPDATE_DISABLED


func _exit_tree() -> void:
	if is_instance_valid(_sheet) and _sheet.material_override == _cotton:
		_sheet.material_override = _original
	for part in _parts:
		if is_instance_valid(part):
			part.layers &= ~SILHOUETTES
