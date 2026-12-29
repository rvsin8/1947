extends MultiMeshInstance3D
## The canopy cuts out direct sunlight. Keep the last few centimetres of
## occlusion under a grounded sole, even with the browser's shadows off.
## One soft pool and two shoe prints per person, in a single draw.
const Person := preload("res://scripts/world/person.gd")
const Shoes := preload("res://scripts/world/shoes.gd")
const Station := preload("res://scripts/world/rail/station.gd")
const Shade := preload("res://shaders/sole.gdshader")

var _family: Array[Person] = []
var _next := 0


func _init(people: Dictionary) -> void:
	name = "UnderTheCanopy"
	process_priority = 2
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for role: String in ["mother", "father", "sister", "grandfather"]:
		_family.append(people[role])
	var paper := PlaneMesh.new()
	paper.size = Vector2(2.0, 2.0)
	var ink := ShaderMaterial.new()
	ink.shader = Shade
	ink.set_shader_parameter("bounds", Vector4(Station.PLATFORM_WEST, Station.PLATFORM_EAST,
			Station.BACK, Station.EDGE - 0.58))
	paper.material = ink
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = paper
	multimesh.use_colors = true
	multimesh.instance_count = 3 * _family.size()
	multimesh.visible_instance_count = 0


func _print(base: Transform3D, centre: Vector3, angle: float, width: float, length: float, weight: float) -> void:
	var place := base * Transform3D(Basis(Vector3.UP, angle).scaled_local(Vector3(width, 1, length)), centre)
	place.origin.y = Station.FLOOR + 0.009
	multimesh.set_instance_transform(_next, place)
	multimesh.set_instance_color(_next, Color(1, 1, 1, weight))
	_next += 1


func _process(_delta: float) -> void:
	_next = 0
	for p: Person in _family:
		if not is_instance_valid(p) or not p.is_visible_in_tree() or not Shoes.LAST.has(p.figure):
			continue
		var at := p.global_position
		if absf(at.y - Station.FLOOR) > 0.033 or at.z < Station.BACK - 0.4 or at.z > Station.EDGE:
			continue
		if at.x < Station.PLATFORM_WEST or at.x > Station.PLATFORM_EAST or not p._holder.visible:
			continue
		var base := p._holder.global_transform
		var last: Array = Shoes.LAST[p.figure]
		var scale_by: float = last[2] / 0.26
		_print(base, Vector3(0, 0, 0.07), 0, 0.63 * scale_by, 0.44 * scale_by, 0.28)
		for i in 2:
			var fit: Vector3 = last[i]
			var step := p._steps.left if i == 0 else p._steps.right
			var centre := Vector3(fit.x, 0, fit.y + step.x * p._gait)
			var lifted := smoothstep(0.0, 0.092, step.y * p._gait)
			_print(base, centre, deg_to_rad(fit.z), last[3] * (1.5 + lifted * 0.5),
					last[2] * (1.1 + lifted * 0.1), lerpf(0.65, 0.07, lifted))
	multimesh.visible_instance_count = _next
