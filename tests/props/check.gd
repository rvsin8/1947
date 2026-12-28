extends SceneTree
## What the manifest says about the props, checked against the props themselves and against the real world.
##   godot --headless --path . --fixed-fps 60 --script res://tests/props/check.gd
## With `--rendering-method gl_compatibility` as well, the world is put together as browsers get it.

const FOLDER := "res://assets/meshes/props/"
const AssetFactory := preload("res://scripts/core/asset_factory.gd")
const Places := preload("res://scripts/story/places.gd")
const Save := preload("res://scripts/core/save_game.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Station := preload("res://scripts/world/rail/station.gd")
const Ways := preload("res://scripts/world/ways.gd")
## Half as wide as whoever walks, with a hand's width to spare.
const ELBOWS := 0.42

var passed := 0
var failed: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func same(what: String, ok: bool, seen: Variant = "") -> void:
	if ok:
		passed += 1
	else:
		failed.append("%s: %s" % [what, seen])


func _run() -> void:
	var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "manifest.json"))
	_files(words)
	for id: String in words["props"]:
		_prop(id, words["props"][id], words["budgets"])
	var placed: Script = load("res://scripts/world/detail/keepings.gd") if ResourceLoader.exists("res://scripts/world/detail/keepings.gd") else null
	if placed != null:
		await _world(words, placed)
	for f in failed:
		printerr("FAILED ", f)
	print("%d passed, %d failed" % [passed, failed.size()])
	quit(1 if not failed.is_empty() else 0)


func _files(words: Dictionary) -> void:
	var total := 0
	for atlas: String in words["atlases"]:
		var material := load(words["atlases"][atlas]["material"].insert(0, "res://")) as BaseMaterial3D
		same(atlas + " has its material", material != null and material.albedo_texture != null and material.normal_texture != null)
		for file: String in words["atlases"][atlas]["files"]:
			var size := FileAccess.get_file_as_bytes("res://" + file).size()
			same(file + " is the file in the manifest", size == int(words["atlases"][atlas]["files"][file]), size)
			total += size
	same("textures stay within their budget", total <= int(words["budgets"]["texture_bytes_all"]), total)
	same("meshes stay within their budget", int(words["totals"]["glb_bytes"]) <= int(words["budgets"]["glb_bytes_all"]), words["totals"]["glb_bytes"])
	var here: Array[String] = []
	for file in DirAccess.get_files_at(FOLDER):
		if file.ends_with(".glb"):
			here.append(file.get_basename())
	for id in here:
		same(id + " is in the manifest", words["props"].has(id))


func _prop(id: String, says: Dictionary, budget: Dictionary) -> void:
	for needed: String in ["reason", "answers_to", "seen", "colours"]:
		same("%s says its %s" % [id, needed], not says[needed].is_empty())
	same(id + " claims nothing as checked", says["claim"]["status"] == "UNVERIFIED" and says["claim"]["needs_review"])
	var made := AssetFactory.create("props/" + id)
	var levels: Array[MeshInstance3D] = []
	for part: MeshInstance3D in made.find_children("*", "MeshInstance3D", true, false):
		levels.append(part)
	levels.sort_custom(func(a: MeshInstance3D, b: MeshInstance3D) -> bool: return String(a.name) < String(b.name))
	same(id + " has three levels", levels.size() == 3, levels.size())
	if levels.size() != 3:
		made.free()
		return
	var box := levels[0].get_aabb()
	var size: Dictionary = says["size_m"]
	same(id + " is as large as written", (box.size - Vector3(size["wide"], size["high"], size["deep"])).abs().length() < 0.006, box.size)
	match says["origin"]:
		"ground":
			same(id + " stands on the ground", absf(box.position.y) < 0.008, box.position.y)
		"wall":
			same(id + " touches the wall", box.position.z > -0.030 and box.position.z < 0.005, box.position.z)
		"hook":
			same(id + " hangs from its hook", box.end.y > -0.004 and box.end.y < 0.008, box.end.y)
	for i in 3:
		var part := levels[i]
		var count: int = (part.mesh as ArrayMesh).surface_get_array_index_len(0) / 3
		same("%s level %d has one surface" % [id, i], part.mesh.get_surface_count() == 1)
		same("%s level %d has the triangles written" % [id, i], absi(count - int(says["triangles"][i])) <= 2, count)
		same("%s level %d has the shared atlas" % [id, i], part.mesh.surface_get_material(0).resource_path == "%sprops_%s.tres" % [FOLDER, says["atlas"]], part.mesh.surface_get_material(0).resource_path)
		same("%s level %d ends where written" % [id, i], absf(part.visibility_range_end - float(says["drawn_to_m"][i])) < 0.6, part.visibility_range_end)
		if i > 0:
			var before := levels[i - 1].visibility_range_end - levels[i - 1].visibility_range_end_margin
			same("%s level %d leaves no gap" % [id, i], part.visibility_range_begin + part.visibility_range_begin_margin < before and part.visibility_range_begin > before - 0.2, [part.visibility_range_begin, before])
			same("%s level %d is simpler" % [id, i], count < (levels[i - 1].mesh as ArrayMesh).surface_get_array_index_len(0) / 3)
			same("%s level %d keeps its outline" % [id, i], (part.get_aabb().size - box.size).abs().length() < maxf(0.02, box.size.length() * 0.05), part.get_aabb().size)
	same(id + " is not too fine", (levels[0].mesh as ArrayMesh).surface_get_array_index_len(0) / 3 <= int(budget["triangles_nearest_level_per_prop"]))
	same(id + " is plain from afar", (levels[2].mesh as ArrayMesh).surface_get_array_index_len(0) / 3 <= int(budget["triangles_last_level_per_prop"]))
	made.free()


## In the game itself, with everything else that stands there.
func _world(words: Dictionary, placed: Script) -> void:
	Save.path = "user://props-check.json"
	Settings.path = "user://props-check.cfg"
	var game: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	while not game.world_ready:
		await process_frame
	var stage: Node3D = game.stage
	var station := Station.new()
	station.build(stage)
	while station.building:
		await process_frame
	var lists: Array = [placed.HOME, placed.EVERYDAY, placed.AUGUST, placed.STATION]
	var groups: Array = [stage.find_child("Keepings", true, false), stage.everyday.get_node_or_null("EverydayKeepings"), stage.august.get_node_or_null("AugustKeepings"), station.get_node_or_null("PlatformKeepings")]
	var used: Array[String] = []
	for g in lists.size():
		same("group %d is in the world" % g, groups[g] != null)
		if groups[g] == null:
			continue
		var there: Array = groups[g].get_children().filter(func(n: Node) -> bool: return not n is StaticBody3D)
		same("group %d has all its things" % g, there.size() == lists[g].size(), there.size())
		for thing: Array in lists[g]:
			if not thing[0] in used:
				used.append(thing[0])
			_clear_of_the_ways(thing)
	for id: String in words["props"]:
		same(id + " is used in the game", id in used)
	# Shown and put away with what they belong to.
	stage.set_month(false)
	stage.put_away(false)
	same("the tiffin is there in July", groups[1].is_visible_in_tree())
	same("the dhurrie is not there in July", not groups[2].is_visible_in_tree())
	stage.put_away(true)
	same("the tiffin is packed on 13 August", not groups[1].is_visible_in_tree())
	stage.put_away(false)
	stage.set_month(true)
	same("the tiffin is gone on 14 August", not groups[1].is_visible_in_tree())
	same("the dhurrie waits on 14 August", groups[2].is_visible_in_tree())
	same("the school bag is still on its peg", groups[0].get_node("SchoolBag").is_visible_in_tree())
	game.queue_free()
	Save.erase()
	if FileAccess.file_exists(Settings.path):
		DirAccess.remove_absolute(Settings.path)
	for i in 4:
		await process_frame


## Whatever stops feet stays clear of the net of ways and of everybody's marks.
func _clear_of_the_ways(thing: Array) -> void:
	var size: Vector3 = thing[3]
	if size == Vector3.ZERO:
		return
	var at: Vector3 = thing[1]
	var turn := deg_to_rad((thing[2] as Vector3).y)
	var half := Vector2(size.x, size.z) * 0.5
	var least := INF
	var where := ""
	for link: Array in Ways.LINKS:
		var a := _seen_from(Ways.POINTS[link[0]], at, turn)
		var b := _seen_from(Ways.POINTS[link[1]], at, turn)
		if absf((Ways.POINTS[link[0]] as Vector3).y - at.y) > 1.2:
			continue
		for i in 41:
			var p := a.lerp(b, i / 40.0).abs() - half
			var far := p.max(Vector2.ZERO).length() + minf(maxf(p.x, p.y), 0.0)
			if far < least:
				least = far
				where = "%s to %s" % link
	same("%s is clear of the ways" % thing[0], least > ELBOWS, "%.2f m from %s" % [least, where])
	for spot: String in Places.THINGS:
		var p := _seen_from(Places.THINGS[spot][0], at, turn).abs() - half
		same("%s is clear of the %s" % [thing[0], spot], p.max(Vector2.ZERO).length() > 0.10 or absf((Places.THINGS[spot][0] as Vector3).y - at.y) > 0.6)


static func _seen_from(p: Vector3, at: Vector3, turn: float) -> Vector2:
	var q := (p - at).rotated(Vector3.UP, -turn)
	return Vector2(q.x, q.z)
