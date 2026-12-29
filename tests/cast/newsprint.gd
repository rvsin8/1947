extends "res://tests/run_tests.gd"
## On a continued July errand, inspect both sides of the moving sheet
## from the first grip through the fold and the tuck behind the door rail.
## godot --headless --fixed-fps 60 --script res://tests/cast/newsprint.gd

const Cast := preload("res://scripts/cast/cast.gd")
const Person := preload("res://scripts/world/person.gd")
const ShopHour := preload("res://scripts/story/shop_hour.gd")

var _paper := TriangleMesh.new()
var _faces := PackedVector3Array()
var _bones := PackedInt32Array()
var _ends := PackedInt32Array()
var _weights := PackedFloat32Array()
var _bind_points := PackedVector3Array()
var _tags := PackedInt32Array()
var _indices := PackedInt32Array()
var _samples := {"open": 0, "fold": 0, "walk": 0, "tuck": 0}
var _last_tick := -1000


func _run() -> void:
	await process_frame
	var game: RefCounted = load(CHECKS).new(self)
	await game._continue(game._at_six(ShopHour.FOLD - 2.0, Vector3(-7.5, -0.1, 1.5), true))
	var reader: Person = game.main.story.person("reader")
	var page := reader.held("newspaper")
	if check(page != null, "Continue restores the open sheet"):
		var hour: ShopHour = game.main.story.shops
		var figure := Cast.attach(reader)
		_cache_hands(figure._body, figure._skeleton)
		for piece: MeshInstance3D in page.find_children("*", "MeshInstance3D", true, false):
			var local := page.global_transform.affine_inverse() * piece.global_transform
			_faces.append_array(local * piece.mesh.get_faces())
		# Work in millimetres so short probes stay above the intersection tolerance.
		for i in _faces.size():
			_faces[i] *= 1000.0
		check(_paper.create_from_faces(_faces), "the newspaper has surfaces")
		check(not _indices.is_empty(), "the reader has skinned hands")
		var observe := _sample.bind(reader, figure._skeleton, hour)
		figure.bearing.modification_processed.connect(observe)
		await game.robot.until(func() -> bool: return hour.elapsed > ShopHour.SLIP + 0.5, 12.0, "the reader visits the fifth house")
		figure.bearing.modification_processed.disconnect(observe)
		note("Newspaper poses %s" % [_samples])
		for phase: String in _samples:
			check(_samples[phase] > 0, "saw the paper during " + phase)
		check(reader.held("newspaper") == null and game.main.stage.lane.folded_paper.visible, "one paper stays on the rail")
	await game.end_game()
	OS.delay_msec(180)
	for i in 6:
		await process_frame
	_report()


func _sample(reader: Person, skeleton: Skeleton3D, hour: ShopHour) -> void:
	var page := reader.held("newspaper")
	if page == null:
		return
	var tick := roundi((hour.elapsed - ShopHour.FOLD) * 60.0)
	if tick == _last_tick:
		return
	_last_tick = tick
	var phase := "open"
	if hour.elapsed >= ShopHour.SLIP - 0.71:
		phase = "tuck"
	elif page.scale.x < 0.501:
		phase = "walk"
		# Sample the steady walk less often than the two changes in grip.
		if tick % 20 != 0:
			return
	elif page.scale.x < 1.0:
		phase = "fold"
	_samples[phase] += 1
	_inspect(skeleton, page, tick)


## Cache just the triangles of the hands and the bind-space points that
## drive them. This also works with the headless renderer.
func _cache_hands(body: MeshInstance3D, skeleton: Skeleton3D) -> void:
	var skin := body.skin
	var joints := PackedInt32Array()
	for i in skin.get_bind_count():
		var joint := skeleton.find_bone(skin.get_bind_name(i))
		joints.append(skin.get_bind_bone(i) if joint < 0 else joint)
	for surface in body.mesh.get_surface_count():
		var arrays := body.mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var stride := weights.size() / vertices.size()
		var selected := {}
		for i in vertices.size():
			var first := i * stride
			var top := first
			for k in range(first + 1, first + stride):
				if weights[k] > weights[top]:
					top = k
			var bone := String(skeleton.get_bone_name(joints[bones[top]]))
			var finger := bone.begins_with("f") and bone.substr(1, 2).is_valid_int()
			if not finger and not bone.begins_with("hand."):
				continue
			selected[i] = _tags.size()
			# 1 and 2 are the right thumb and fingers, 3 and 4 the left.
			var tag := 1 if bone.begins_with("f1") else 2
			_tags.append((tag if bone.ends_with(".R") else tag + 2) if finger else 0)
			for k in range(first, first + stride):
				if weights[k] > 0.0:
					_bones.append(joints[bones[k]])
					_weights.append(weights[k])
					_bind_points.append(skin.get_bind_pose(bones[k]) * vertices[i])
			_ends.append(_bones.size())
		var ids: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for i in range(0, ids.size(), 3):
			if selected.has(ids[i]) and selected.has(ids[i + 1]) and selected.has(ids[i + 2]):
				for j in 3:
					_indices.append(selected[ids[i + j]])


func _inspect(s: Skeleton3D, page: Node3D, step: int) -> void:
	var local := page.global_transform.affine_inverse() * s.global_transform
	var poses: Array[Transform3D] = []
	for i in s.get_bone_count():
		poses.append(local * s.get_bone_global_pose(i))
	var points := PackedVector3Array()
	var seen := [true, false, false, false, false]
	var probe := Vector3.BACK * (3.5 / page.scale.z)
	var start := 0
	for i in _tags.size():
		var tag := _tags[i]
		var p := Vector3.ZERO
		for j in range(start, _ends[i]):
			p += (poses[_bones[j]] * _bind_points[j]) * _weights[j]
		start = _ends[i]
		p *= 1000.0
		points.append(p)
		if not seen[tag]:
			var toward := probe if tag % 2 == 1 else -probe
			seen[tag] = not _paper.intersect_segment(p, p + toward).is_empty()
	check(false not in seen, "thumb and fingertips within 3.5 mm on opposite faces at step %d, %s" % [step, seen])
	# Test both directions. A corner of the page can pass through a hand
	# without a single fingertip vertex ending up inside the paper.
	var hands := PackedVector3Array()
	for i in _indices:
		hands.append(points[i])
	var mesh := TriangleMesh.new()
	check(mesh.create_from_faces(hands), "posed hands at step %d" % step)
	check(_clear(hands, _paper), "no hand edge cuts into the sheet at step %d" % step)
	check(_clear(_faces, mesh), "no paper edge cuts into the hands at step %d" % step)


func _clear(faces: PackedVector3Array, mesh: TriangleMesh) -> bool:
	for i in range(0, faces.size(), 3):
		for j in 3:
			var hit := mesh.intersect_segment(faces[i + j], faces[i + (j + 1) % 3])
			if not hit.is_empty():
				print("  intersection in page coordinates (mm) ", hit.position)
				return false
	return true
