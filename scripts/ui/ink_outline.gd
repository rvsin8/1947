extends MeshInstance3D
## F8: thin brown ink lines round everything, drawn over the finished picture. Hangs in front of the
## child's camera; while it is hidden it costs nothing.

const InkShader: Shader = preload("res://shaders/ink_outline.gdshader")


func _init() -> void:
	name = "InkOutline"
	var sheet := QuadMesh.new()
	sheet.size = Vector2.ONE
	mesh = sheet
	var paint := ShaderMaterial.new()
	paint.shader = InkShader
	paint.render_priority = 100
	material_override = paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position = Vector3(0, 0, -1)
	custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	visible = false
