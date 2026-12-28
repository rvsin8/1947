extends RefCounted
## Strangers: many people drawn at once. Each figure is drawn a single time for everybody who wears it,
## so a full platform costs hardly more than a few people do. They breathe and turn their heads, but
## walk nowhere. Their clothes are dyed one by one. They are drawn with the lighter versions of the
## figures that lie ready in their files for people further away.

const AssetFactory := preload("res://scripts/core/asset_factory.gd")
const Person := preload("res://scripts/world/person.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Solid := preload("res://scripts/world/solid.gd")

## What takes a dye. Faces, hands and hair keep their own colour.
const CLOTH: Array[String] = ["cotton", "muslin", "check", "sprig", "dots", "turban"]
## What nobody sees from a step away.
const TRIFLES: Array[String] = ["bone", "silver", "glass"]
## How coarse the lighter versions may be, in metres.
const ROUGH := 0.022
const ROUGH_ON_OPENGL := 0.060

# figure -> [[mesh, where it sits in the figure], ...]
static var _patterns: Dictionary = {}


## Puts people into `parent`: each [figure, place, turn in degrees, dye]. The dye is added to what a cloth
## throws back: (0, 0, 0) leaves it as it is. `far` is how far away they are still drawn.
static func gather(parent: Node3D, title: String, who: Array, far := 90.0, solid := true, solo := -1) -> Node3D:
	var root := Node3D.new()
	root.name = title
	parent.add_child(root)
	var by_figure := {}
	var each: Array[Dictionary] = []
	for one: Array in who:
		# A speaking passenger needs her own shader parameters. Keep the
		# other passengers batched, even those wearing the same model.
		var group: String = "Solo" if each.size() == solo else one[0]
		if not by_figure.has(group):
			by_figure[group] = []
		by_figure[group].append(each.size())
		each.append({"pieces": [], "at": one[1], "here": true})
	for group: String in by_figure:
		var all: Array = by_figure[group].map(func(n: int) -> Array: return who[n])
		var figure: String = all[0][0]
		var size: float = Person.ADULT / float(Person.MODELLED.get(figure, Person.ADULT))
		for piece: Array in _pattern(figure, group == "Solo"):
			var many := MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			many.use_custom_data = true
			# Preserve the vertex tones read by folk.gdshader on Compatibility.
			many.use_colors = true
			many.mesh = piece[0]
			many.instance_count = all.size()
			for i in all.size():
				var one: Array = all[i]
				var here := Transform3D(Basis(Vector3.UP, deg_to_rad(one[2])).scaled(Vector3.ONE * size), one[1])
				many.set_instance_color(i, Color.WHITE)
				many.set_instance_transform(i, here * (piece[1] as Transform3D))
				each[by_figure[group][i]]["pieces"].append([many, i, here * (piece[1] as Transform3D)])
				var dye: Color = one[3] if one.size() > 3 else Color(0, 0, 0, 0)
				many.set_instance_custom_data(i, Color(dye.r, dye.g, dye.b, fposmod(i * 0.618, 1.0)))
			var drawn := MultiMeshInstance3D.new()
			drawn.name = group
			if group == "Solo":
				drawn.add_to_group("StationPassenger")
			drawn.multimesh = many
			drawn.visibility_range_end = far
			root.add_child(drawn, true)
	if solid:
		for i in who.size():
			each[i]["post"] = Solid.post(root, who[i][1], 0.26, 1.5, Solid.Layer.PEOPLE)
	root.set_meta("each", each)
	return root


## Whether one of them is there: number `i` in the order in which they were named.
static func be(crowd: Node3D, i: int, here: bool) -> void:
	var one: Dictionary = crowd.get_meta("each")[i]
	if one["here"] == here:
		return
	one["here"] = here
	for piece: Array in one["pieces"]:
		var at: Transform3D = piece[2]
		(piece[0] as MultiMesh).set_instance_transform(piece[1], at if here else Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), at.origin - Vector3(0, 30, 0)))
	if one.has("post"):
		(one["post"] as StaticBody3D).collision_layer = Solid.Layer.PEOPLE if here else 0


static func is_here(crowd: Node3D, i: int) -> bool:
	return crowd.get_meta("each")[i]["here"]


static func _pattern(figure: String, speaking := false) -> Array:
	var key := figure + (":speaker" if speaking else "")
	if _patterns.has(key):
		return _patterns[key]
	var out: Array = []
	var model := AssetFactory.create(figure)
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var at := part.transform
		var above := part.get_parent()
		while above != model and above is Node3D:
			at = (above as Node3D).transform * at
			above = above.get_parent()
		var mesh := ArrayMesh.new()
		for i in part.mesh.get_surface_count():
			var look := part.get_surface_override_material(i)
			var stuff := String(part.mesh.surface_get_material(i).resource_name)
			if stuff in TRIFLES:
				continue
			if look is ShaderMaterial and stuff in CLOTH:
				look = look.duplicate()
				(look as ShaderMaterial).set_shader_parameter("dyed", 1.0)
			# Keep the shawl and hair at matching detail around the animated face.
			if speaking:
				mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, part.mesh.surface_get_arrays(i))
			else:
				_lighter(part.mesh, i, mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, look)
		out.append([mesh, at])
	model.free()
	_patterns[key] = out
	return out


## Copies one surface with fewer triangles: the same points, joined up more coarsely.
static func _lighter(from: Mesh, surface: int, to: ArrayMesh) -> void:
	var rough := ROUGH_ON_OPENGL if Settings.on_opengl() else ROUGH
	var arrays := from.surface_get_arrays(surface)
	var stored := RenderingServer.mesh_get_surface(from.get_rid(), surface)
	var best := PackedByteArray()
	for lod: Dictionary in stored.get("lods", []):
		if float(lod["edge_length"]) <= rough:
			best = lod["index_data"]
	if not best.is_empty():
		var indices := PackedInt32Array()
		if int(stored["vertex_count"]) > 65536:
			indices = best.to_int32_array()
		else:
			indices.resize(best.size() / 2)
			for i in indices.size():
				indices[i] = best.decode_u16(i * 2)
		arrays[Mesh.ARRAY_INDEX] = indices
	to.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
