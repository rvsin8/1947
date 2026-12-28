extends SceneTree
## What the cast owes the game. Runs without a window:
##   godot --headless --path . --fixed-fps 60 --script res://tests/cast/checks.gd

const Cast := preload("res://scripts/cast/cast.gd")
const Company := preload("res://scripts/cast/company.gd")
const Figure := preload("res://scripts/cast/figure.gd")
const Person := preload("res://scripts/world/person.gd")
const PAIRS := {"mother": "Mother", "father": "Father", "elder_up": "Grandfather", "elder": "Grandfather", "girl_up": "Little sister", "girl": "Little sister",
		"aunt": "Neighbour", "reader": "Man with the newspaper"}

var passed := 0
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL ", what)


func _run() -> void:
	for asset: String in PAIRS:
		await _one(asset, PAIRS[asset])
	await _others()
	await _company()
	print(passed, " checks passed, ", failed, " failed")
	quit(1 if failed else 0)


func _steps(n: int) -> void:
	for i in n:
		await process_frame


func _one(asset: String, role: String) -> void:
	var person := Person.new(role, asset)
	root.add_child(person)
	person.stand(Vector3.ZERO, 0.0)
	person.be(true)
	var eye: float = person.eye
	var layer: int = person._collider.collision_layer
	var figure := Cast.attach(person)
	await _steps(3)
	check(figure.wearing(), asset + " has a new figure")
	if not figure.wearing():
		person.free()
		return
	check(not person._holder.visible, asset + ": the old surfaces are hidden")
	check(person.eye == eye and person._collider.collision_layer == layer, asset + ": eye height and collider are the Person's own")
	var s: Skeleton3D = figure._skeleton
	var at := (s.get_bone_global_pose(s.find_bone("eye.L")).origin + s.get_bone_global_pose(s.find_bone("eye.R")).origin) * 0.5
	var world: Vector3 = s.global_transform * at
	check(absf(world.y - eye) < 0.10, "%s: the new eyes are where the game looks for them (%.3f, %.3f)" % [asset, world.y, eye])
	check(figure._new.find_child("Neck", true, false) != null, asset + " names its neck")
	var points := 0
	var surfaces := 0
	for part: MeshInstance3D in figure._new.find_children("*", "MeshInstance3D", true, false):
		for i in part.mesh.get_surface_count():
			points += part.mesh.surface_get_array_len(i)
			surfaces += 1
			check(part.mesh.surface_get_material(i) != null, "%s: %s has a material on surface %d" % [asset, part.name, i])
	check(points < 90000, "%s: %d points" % [asset, points])
	# The feet of somebody standing are on the ground.
	for side: String in ["foot.L", "foot.R"]:
		var y := s.get_bone_global_pose(s.find_bone(side)).origin.y
		check(y > 0.02 and y < 0.11, "%s: %s stands at %.3f" % [asset, side, y])
	# A planted foot does not slide while its owner walks over it.
	if not person.seated:
		await _walk(person, figure, asset)
	# Whoever changes clothes changes the new figure as well, and nothing is left when it is taken off.
	Cast.detach(person)
	await _steps(2)
	check(person._holder.visible, asset + ": the old figure is back")
	person.free()


func _walk(person: Node3D, figure: Figure, asset: String) -> void:
	person.walk([Vector3(0, 0, 40)] as Array[Vector3], 1.1)
	await _steps(90)
	var s: Skeleton3D = figure._skeleton
	var state := {"worst": 0.0, "seen": 0, "before": {}, "knee": 0.0}
	# What a modifier sets lasts only until the skin has been drawn, so it is measured there and then.
	var measure := func() -> void:
		for side: String in ["foot.L", "foot.R"]:
			var plant: Vector4 = person._steps.right if side == "foot.L" else person._steps.left
			var at: Vector3 = person.global_position + figure._new.global_transform.basis * s.get_bone_global_pose(s.find_bone(side)).origin
			if plant.y < 0.0005 and state.before.has(side):
				state.worst = maxf(state.worst, absf(at.z - state.before[side]))
				state.seen += 1
			if plant.y < 0.0005:
				state.before[side] = at.z
			else:
				state.before.erase(side)
	figure.bearing.modification_processed.connect(measure)
	await _steps(120)
	figure.bearing.modification_processed.disconnect(measure)
	var worst: float = state.worst
	var seen: int = state.seen
	check(seen > 40 and worst < 0.012, "%s: a planted foot moved %.1f mm in a frame (%d frames)" % [asset, worst * 1000.0, seen])


func _others() -> void:
	var keeper := Person.new("Shopkeeper", "keeper")
	root.add_child(keeper)
	var figure := Cast.attach(keeper)
	await _steps(2)
	check(not figure.wearing() and keeper._holder.visible, "somebody without a new figure keeps the old one")
	keeper.free()
	# Another woman in Mother's old figure is not Mother.
	var other := Person.new("Sakina", "mother")
	root.add_child(other)
	figure = Cast.attach(other)
	await _steps(2)
	check(not figure.wearing(), "Sakina does not become Mother")
	other.free()


func _company() -> void:
	var company := Company.new()
	root.add_child(company)
	var girl := Person.new("Little sister", "girl")
	root.add_child(girl)
	await _steps(4)
	var figure: Figure = company.figures[0]
	check(figure.who == "sister_sat", "she sits")
	girl.wear("girl_up")
	await _steps(4)
	check(figure.who == "sister" and figure.wearing(), "she stands up in the same clothes")
	check(figure.perform(&"glance", Vector3(-6, 1.6, 4)), "she can be made to look toward the station")
	await _steps(200)
	check(absf(girl._look.x) < 0.02, "a glance does not turn the Person's own head")
	company.free()
	await _steps(2)
	check(girl._holder.visible, "without the company everybody has the old figure")
	girl.free()
