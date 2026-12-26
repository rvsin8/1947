extends RefCounted
## Hangs the cloths on every line anew: thrown over the rope with both ends down, in folds that run from
## where it is pinched, printed and striped, and thin enough for the sun to come through.

const Looks := preload("res://scripts/world/detail/looks.gd")

const ACROSS := 60
const DOWN := 26
# For each cloth of lane.gd and lahore_stage.gd: its dyes (linear light) and what they are made up as.
const DYES := {
	"indigo": [[Color(0.030, 0.052, 0.150), "line_print"], [Color(0.040, 0.066, 0.170), "line_cloth"]],
	"madder": [[Color(0.215, 0.042, 0.027), "line_print"], [Color(0.235, 0.052, 0.034), "line_cloth"]],
	"turmeric": [[Color(0.480, 0.245, 0.040), "line_cloth"], [Color(0.430, 0.200, 0.036), "line_stripes"]],
	"leaf": [[Color(0.085, 0.135, 0.045), "line_cloth"], [Color(0.072, 0.120, 0.050), "line_print"]],
	"quilt": [[Color(0.430, 0.345, 0.215), "line_print_dark"], [Color(0.460, 0.385, 0.255), "line_stripes"]],
}


static func hang_anew(world: Node3D) -> ShaderMaterial:
	var family: ShaderMaterial
	for line: Node3D in world.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.has_meta("made_of") and n.get_meta("made_of")[0] == "cloth_line"):
		var p: Dictionary = line.get_meta("made_of")[1]
		for part: Node in line.get_children():
			if part is MeshInstance3D and not String(part.name) in ["rope", "beam"]:
				line.remove_child(part)
				part.free()
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(line.position)
		for c: Array in p.get("cloths", []):
			var look: Array = DYES[c[0]][0 if rng.randf() < 0.62 else 1]
			var cloth := MeshInstance3D.new()
			cloth.name = "Cloth"
			cloth.mesh = _cloth(p, c, look[0], rng)
			cloth.material_override = Looks.of(look[1])
			if p.get("family_line", false) and c[0] == "indigo":
				world.indigo_sheet = cloth
				family = mended()
				cloth.material_override = family
			line.add_child(cloth, true)
	return family


static func mended(origin := Vector3.ZERO) -> ShaderMaterial:
	var source := Looks.of("line_print") as ShaderMaterial
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/indigo.gdshader")
	for key in ["weave_tex", "weave_normal", "prints_tex", "noise_tex"]:
		mat.set_shader_parameter(key, source.get_shader_parameter(key))
	mat.set_shader_parameter("parcel", origin)
	return mat


## `c`: [dye, distance along the line, width, how far down the front].
static func _cloth(p: Dictionary, c: Array, dye: Color, rng: RandomNumberGenerator) -> ArrayMesh:
	var long: float = p.get("long", 3.0)
	var high: float = p.get("high", 2.05)
	var slack: float = p.get("slack", 0.10)
	var middle: float = float(c[1]) - long * 0.5
	var wide: float = c[2]
	var front: float = c[3]
	var back := front * rng.randf_range(0.72, 0.94)
	var around := front + back
	# Folds start where the cloth is pinched on the rope and widen on their way down.
	var pinches := []
	for i in maxi(roundi(wide / 0.24), 3):
		pinches.append([(i + rng.randf_range(0.2, 0.8)) / maxi(roundi(wide / 0.24), 3) - 0.5, rng.randf_range(0.5, 1.0), rng.randf_range(0.055, 0.12)])
	var phase := rng.randf() * TAU
	var skew := rng.randf_range(-0.05, 0.05)
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var hangs := PackedVector2Array()
	for j in DOWN * 2 + 1:
		# From the hem behind, up, over the rope and down to the hem in front; closer together at the top.
		var v := j / float(DOWN) - 1.0
		var down := signf(v) * pow(absf(v), 1.35) * (front if v > 0.0 else back)
		var side := clampf(down / 0.02, -1.0, 1.0)
		var h := absf(down) / (front if v > 0.0 else back)
		for i in ACROSS + 1:
			var u := i / float(ACROSS) - 0.5
			var narrow := 1.0 - 0.05 * h - 0.03 * sin(PI * h)
			var x := middle + u * wide * narrow + skew * h
			var along := clampf(x / long + 0.5, 0.0, 1.0)
			var top := high - slack * 4.0 * along * (1.0 - along) + 0.010
			var fold := 0.0
			for pinch: Array in pinches:
				var away: float = (u - float(pinch[0])) * wide / (float(pinch[2]) * (0.45 + 1.35 * sqrt(h)))
				fold += float(pinch[1]) * exp(-away * away) * (0.016 + 0.088 * pow(h, 0.7))
			fold += 0.022 * sin(u * wide * 17.0 + phase + h * 1.4 * side) * h + 0.005 * sin(u * wide * 43.0 - phase * 2.0 + side) * (0.4 + h)
			var hem := (0.030 * sin(u * 3.1 + phase + side) + 0.012 * sin(u * 11.0 - phase)) * h
			points.append(Vector3(x, top - absf(down) * (1.0 - 0.02 * absf(u)) - hem, side * (0.007 + 0.020 * h) + (fold - 0.03 * h) * (1.0 if side >= 0.0 else -0.8)))
			uvs.append(Vector2(u * wide, down))
			hangs.append(Vector2(h, absf(down)))
	var indices := PackedInt32Array()
	var row := ACROSS + 1
	for j in DOWN * 2:
		for i in ACROSS:
			var a := j * row + i
			indices.append_array([a, a + 1, a + row, a + 1, a + row + 1, a + row])
	var normals := PackedVector3Array()
	normals.resize(points.size())
	for t in range(0, indices.size(), 3):
		var n := (points[indices[t + 2]] - points[indices[t]]).cross(points[indices[t + 1]] - points[indices[t]])
		for k in 3:
			normals[indices[t + k]] += n
	var tangents := PackedFloat32Array()
	var colors := PackedColorArray()
	for i in points.size():
		normals[i] = normals[i].normalized()
		var t := (Vector3.RIGHT - normals[i] * normals[i].x).normalized()
		tangents.append_array([t.x, t.y, t.z, 1.0])
		colors.append(dye)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = tangents
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = hangs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	# It sways out of these bounds a little.
	mesh.custom_aabb = mesh.get_aabb().grow(0.15).merge(AABB(Vector3(middle, high - around * 0.5, 0), Vector3.ZERO))
	return mesh
