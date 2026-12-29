extends RefCounted
## Strangers: many people drawn at once. Each figure is drawn a single time for everybody who wears it,
## so a full platform costs hardly more than a few people do. They breathe and turn their heads, but
## walk nowhere. Their clothes are dyed one by one. They are the compact people of assets/cast/light, one's
## clothes with another's face, standing as each of them stands. A figure that is missing there is
## drawn as before, with the lighter versions that lie ready in its file for people further away.

const AssetFactory := preload("res://scripts/core/asset_factory.gd")
const Person := preload("res://scripts/world/person.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Shoes := preload("res://scripts/world/shoes.gd")
const Looks := preload("res://scripts/cast/looks.gd")
const Passer := preload("res://scripts/cast/passer.gd")
const Stride := preload("res://scripts/world/stride.gd")
const Solid := preload("res://scripts/world/solid.gd")

## What takes a dye. Faces, hands and hair keep their own colour.
const CLOTH: Array[String] = ["cotton", "muslin", "check", "sprig", "dots", "turban"]
## What nobody sees from a step away.
const TRIFLES: Array[String] = ["bone", "silver", "glass"]
## How coarse the lighter versions may be, in metres.
const ROUGH := 0.022
const ROUGH_ON_OPENGL := 0.060

## Whose clothes and whose face a figure can have. OpenGL draws the first of each for everybody: every other costs it five
## more things to draw. Who wears what goes by the dye, so that a traveller is the same person on the platform and aboard.
const FACES := {
	"keeper": [["keeper", "father"], ["baldev", "baldev"], ["keeper", "carter"]],
	"aunt": [["naseem", "bimla"], ["leela", "farida"], ["devki", "naseem"], ["masi", "leela"]],
	"mother": [["shanti", "farida"], ["bimla", "masi"], ["sakina", "leela"]],
	"girl_up": [["noor", "sister"], ["noor", "noor"]],
	"reader": [["dyer", "father"], ["reader", "dyer"]],
	"lampman": [["runner", "lampman"], ["lampman", "runner"]],
	"elder_up": [["grandfather", "carter"], ["grandfather", "baldev"]],
	"elder": [["grandfather_sat", "carter"], ["grandfather_sat", "baldev"]],
	"father": [["father", "dyer"]],
	"carter": [["carter_sat", "keeper"]],
}
const COMPACT := "res://assets/cast/light/"
## The neck of each figure, for the length of a step.
const NECKS := {"mother": 1.384, "father": 1.470, "elder_up": 1.393, "girl_up": 0.958, "aunt": 1.307, "reader": 1.451, "keeper": 1.440, "lampman": 1.504}

# figure -> [[mesh, where it sits in the figure], ...]
static var _patterns: Dictionary = {}
static var _heights: Dictionary = {}


## Puts people into `parent`: each [figure, place, turn in degrees, dye]. The dye is added to what a cloth
## throws back: (0, 0, 0) leaves it as it is. `far` is how far away they are still drawn.
static func gather(parent: Node3D, title: String, who: Array, far := 90.0, solid := true, shod := false) -> Node3D:
	var root := Node3D.new()
	root.name = title
	parent.add_child(root)
	var by_figure := {}
	var each: Array[Dictionary] = []
	for one: Array in who:
		var kind := "%s/%s" % [one[0], "/".join(clothes(one[0], one[3] if one.size() > 3 else Color(0, 0, 0, 0)))]
		if not by_figure.has(kind):
			by_figure[kind] = []
		by_figure[kind].append(each.size())
		each.append({"pieces": [], "at": one[1], "here": true})
	for kind: String in by_figure:
		var figure := kind.get_slice("/", 0)
		var all: Array = by_figure[kind].map(func(n: int) -> Array: return who[n])
		var size: float = Person.ADULT / float(Person.MODELLED.get(figure, Person.ADULT))
		var new := kind.get_slice_count("/") > 2
		var layers := _compact(kind.get_slice("/", 1), kind.get_slice("/", 2), shod) if new else _pattern(figure).duplicate()
		if shod and not new:
			var pair := Shoes.pair(figure,height(figure))
			if pair:
				layers.append([pair.mesh,Transform3D.IDENTITY,"shoes"])
				pair.free()
		for piece: Array in layers:
			var many := MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			# Explicit white instance paint preserves original skin and cloth across renderers.
			many.use_colors = true
			many.use_custom_data = true
			many.mesh = piece[0]
			many.instance_count = all.size()
			for i in all.size():
				var one: Array = all[i]
				var here := Transform3D(Basis(Vector3.UP, deg_to_rad(one[2])).scaled(Vector3.ONE * size), one[1])
				many.set_instance_transform(i, here * (piece[1] as Transform3D))
				many.set_instance_color(i, Color.WHITE)
				each[by_figure[kind][i]]["pieces"].append([many, i, here * (piece[1] as Transform3D)])
				var dye: Color = one[3] if one.size() > 3 else Color(0, 0, 0, 0)
				many.set_instance_custom_data(i, Color(dye.r, dye.g, dye.b, fposmod(i * 0.618, 1.0)))
			var drawn := MultiMeshInstance3D.new()
			drawn.name = figure
			drawn.multimesh = many
			drawn.visibility_range_end = minf(far,22.) if piece.size()>2 else far
			root.add_child(drawn, true)
	if solid:
		for i in who.size():
			each[i]["post"] = Solid.post(root, who[i][1], 0.26, 1.5, Solid.Layer.PEOPLE)
	root.set_meta("each", each)
	return root


## Whose clothes and whose face somebody has; empty if that figure is not in the new cast.
static func clothes(figure: String, dye: Color) -> PackedStringArray:
	var all: Array = FACES.get(figure, [])
	if all.is_empty():
		return []
	var one: Array = all[0 if Settings.on_opengl() else (absi(roundi(dye.r * 100.0) * 3 + roundi(dye.g * 100.0) * 5 + roundi(dye.b * 100.0) * 7) % all.size())]
	return PackedStringArray(one) if ResourceLoader.exists(COMPACT + one[0] + ".glb") else PackedStringArray()


## One traveller on the move, with a body that takes real steps.
static func walker(parent: Node3D, title: String, figure: String, dye: Color, size: float, feet: Stride) -> Node3D:
	var wears := clothes(figure, dye)
	if wears.is_empty():
		return gather(parent, title, [[figure, Vector3.ZERO, 0.0, dye]], 75.0, false, true)
	var one := Passer.new()
	one.name = title
	parent.add_child(one)
	one.dress(figure, [wears[0], wears[1], dye], size, feet)
	return one


## The compact figure as it stands or sits, without bones: [[mesh, where, what], ...]. Head and clothes are one thing to draw.
static func _compact(who: String, face: String, shod: bool) -> Array:
	var key := "%s/%s" % [who, face]
	if not _patterns.has(key):
		var model := (load(COMPACT + who + ".glb") as PackedScene).instantiate()
		var body := ArrayMesh.new()
		var shoes := ArrayMesh.new()
		for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			if part.name == &"Garment":
				continue
			for i in part.mesh.get_surface_count():
				var kind := part.mesh.surface_get_material(i).resource_name
				var to := shoes if part.name == &"Shoes" else body
				_boneless(part.mesh, i, to)
				to.surface_set_material(to.get_surface_count() - 1, Looks.light_material(kind, face if kind == "skin" else who.trim_suffix("_sat"), true))
		model.free()
		_patterns[key] = [[body, Transform3D.IDENTITY]] + ([[shoes, Transform3D.IDENTITY, "shoes"]] if shoes.get_surface_count() > 0 else [])
	return _patterns[key].filter(func(one: Array) -> bool: return shod or one.size() < 3)


## A surface as it lies in the file, with its coarser versions, but without bones and faces to pull.
static func _boneless(from: Mesh, surface: int, to: ArrayMesh) -> void:
	var arrays := from.surface_get_arrays(surface)
	arrays[Mesh.ARRAY_BONES] = null
	arrays[Mesh.ARRAY_WEIGHTS] = null
	arrays[Mesh.ARRAY_TANGENT] = null
	var stored := RenderingServer.mesh_get_surface(from.get_rid(), surface)
	var coarser := {}
	for lod: Dictionary in stored.get("lods", []):
		var ready: PackedByteArray = lod["index_data"]
		var indices := PackedInt32Array()
		if int(stored["vertex_count"]) > 65536:
			indices = ready.to_int32_array()
		else:
			indices.resize(ready.size() / 2)
			for i in indices.size():
				indices[i] = ready.decode_u16(i * 2)
		coarser[float(lod["edge_length"])] = indices
	to.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], coarser)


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


static func height(figure: String) -> float:
	return _heights.get(figure, NECKS.get(figure, 1.4))


static func _pattern(figure: String) -> Array:
	if _patterns.has(figure):
		return _patterns[figure]
	var out: Array = []
	var model := AssetFactory.create(figure)
	var neck := model.find_child("Neck",true,false) as Node3D
	if neck:
		_heights[figure] = neck.position.y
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
			_lighter(part.mesh, i, mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, look)
		out.append([mesh, at])
	model.free()
	_patterns[figure] = out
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
