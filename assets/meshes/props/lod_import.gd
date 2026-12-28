@tool
extends EditorScenePostImport
## Runs once, when Godot imports a prop. It gives the three levels of detail in each .glb the distances
## they are drawn at and puts the shared atlas on them. So AssetFactory.create("props/tiffin") works as
## it stands, and nothing has to look after the levels while the game runs.

const HOME := "res://assets/meshes/props/"
## Where the second and the third level take over, in metres for a thing one metre large.
const SWITCH: Array[float] = [6.0, 16.0]
## Nobody sees it from further away than this.
const GONE := 62.0
const OVERLAP := 0.05


func _post_import(scene: Node) -> Object:
	var parts := scene.find_children("*", "MeshInstance3D", true, false)
	var large := 0.0
	for part: MeshInstance3D in parts:
		large = maxf(large, part.mesh.get_aabb().get_longest_axis_size())
	# Small things change sooner. Nothing changes within arm's reach.
	var k := clampf(sqrt(large), 0.45, 1.1)
	for part: MeshInstance3D in parts:
		var level := int(String(part.name).get_slice("_LOD", 1))
		# One level takes over a little before the other ends, and neither has a margin. With margins, a prop
		# that comes into view just there would be drawn by none of them.
		part.visibility_range_begin = 0.0 if level == 0 else SWITCH[level - 1] * k - OVERLAP
		part.visibility_range_end = GONE * k if level == 2 else SWITCH[level] * k
		if level == 2:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in part.mesh.get_surface_count():
			var kind := part.mesh.surface_get_material(i).resource_name
			part.mesh.surface_set_material(i, load(HOME + kind + ".tres"))
	return scene
