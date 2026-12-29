extends SceneTree
## Match the light and the static visibility bounds in a real Lahore stage.
const Stage := preload("res://scripts/world/lahore_stage.gd")
const Light := preload("res://scripts/world/lane_light.gd")
const Settings := preload("res://scripts/core/settings.gd")
var passed := 0
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if ok:
		passed += 1
	else:
		printerr("FAILED: ", message)
		failed += 1


func _run() -> void:
	_check(Stage.under_eaves(Vector3(1,1.4,1.8)), "court")
	for outside: Vector3 in [Vector3(-4.2,1.4,3),Vector3(0,2.25,0),Vector3(1,0,1),Vector3(0,1.4,-4.3),Vector3(-6.5,1.3,5.2)]:
		_check(not Stage.under_eaves(outside), "threshold, roof, ground or lane")
	_check(Stage.behind_house(AABB(Vector3(-4,0,-13),Vector3.ONE)), "occluded")
	for edge: Vector3 in [Vector3(-5,0,-13),Vector3(0,1.5,-13),Vector3(0,0,-11)]:
		_check(not Stage.behind_house(AABB(edge,Vector3.ONE)), "whole bound, including far corners")
	var original := load(Light.FILE) as Light.Data
	var field := Light.sky_mean(original)
	_check(field.size() == 100 * 18 * 168, "50 cm voxel grid")
	var exact := true
	for i in field.size():
		if field[i] != original.pictures[4 * i + 1]:
			exact = false
			break
	_check(exact, "every sky value preserved")
	var compact := Light.Data.new()
	compact.pictures = field
	compact.size = original.size
	_check(Light.sky_mean(compact) == field, "compact resource")
	var both := Light.sky_and_height(original)
	var kept := both.size() == 2 * field.size()
	for i in range(0, field.size(), 7):
		kept = kept and both[2 * i] == field[i] and both[2 * i + 1] == original.pictures[4 * (field.size() + i) + 1]
	_check(kept, "a browser gets the sky's openness and how far it comes from above")
	var stage := Stage.new()
	root.add_child(stage)
	stage.build()
	if not Settings.on_opengl():
		stage._join_what_stands_still()
		stage._index_court()
	var parts := stage._hidden_from_court
	_check(parts.size() >= 10, "actual remote geometry")
	var camera := Camera3D.new()
	root.add_child(camera)
	Settings.picture = Settings.LIGHTEST
	for month in [false,true]:
		stage.set_month(month)
		camera.position = Vector3(1,1.4,1.8)
		stage._court_view(camera)
		for piece in parts:
			_check(not piece.visible and Stage.behind_house(piece.global_transform * piece.get_aabb()), "inside: %s" % piece.name)
		camera.look_at(Vector3(3.1, 0.95, 0.3))
		stage._court_view(camera)
		_check(stage._skyline.size() >= 10 and stage._skyline.all(func(batch: Node3D) -> bool: return not batch.visible), "far town beyond the east wall")
		_check(stage._roadside.size() == 4 and stage._roadside.all(func(batch: Node3D) -> bool: return not batch.visible), "lane below the walls")
		camera.look_at(Vector3(-4.6, 1.25, 3.0))
		stage._court_view(camera)
		_check(stage._roadside.all(func(batch: Node3D) -> bool: return batch.visible) and
				stage._skyline.all(func(batch: Node3D) -> bool: return batch.visible), "a turn towards the street restores both")
		camera.position = Vector3(-4.3,1.4,3)
		stage._court_view(camera)
		for piece in parts:
			_check(piece.visible, "doorway: %s" % piece.name)
	camera.position = Vector3(1,1.4,1)
	stage._court_view(camera)
	Settings.picture = 0
	stage._court_view(camera)
	_check(parts.all(func(p: MeshInstance3D) -> bool: return p.visible), "restore quality in place")
	Settings.picture = Settings.LIGHTEST
	stage._court_view(camera)
	stage._court_view(null)
	_check(parts.all(func(p: MeshInstance3D) -> bool: return p.visible), "camera detached")
	stage.free()
	camera.free()
	print("%d checks passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
