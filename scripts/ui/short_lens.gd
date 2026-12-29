extends MeshInstance3D
## The same shallow focus in the two games of shop. Only the distant
## background softens. The child's hands and every caption stay sharp.

func _init(depth: float) -> void:
	name = "ShortLens"
	mesh = QuadMesh.new()
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://shaders/counter_focus.gdshader")
	glass.render_priority = -100
	material_override = glass
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position.z = -1.0
	focus(depth)


func focus(depth: float) -> void:
	(material_override as ShaderMaterial).set_shader_parameter("focus", depth)
