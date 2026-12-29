extends SceneTree
## Check the pose that is actually drawn, after the modifier and before Godot restores
## the animation. Run with godot --headless --fixed-fps 60 --script res://tests/cast/grips.gd
const Cast := preload("res://scripts/cast/cast.gd")
const Person := preload("res://scripts/world/person.gd")
const Household := preload("res://scripts/story/household.gd")
const ROLES := {"mother": "Mother", "father": "Father", "reader": "Man with the newspaper"}
const HZ := 60

var passed := 0
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL ", label)


func _run() -> void:
	for role: String in ["father", "mother"]:
		var luggage: Array = Household.LUGGAGE[role]
		await _take(role, "bundle", luggage[0], luggage[1])
		await _take(role, "bundle", Vector3(0, 1.07, 0.24), {"size": 0.16, "cloth": "madder" if role == "father" else "khes"})
	await _take("father", "bundle", Vector3(0, 1.10, 0.27), {"size": 0.17, "cloth": "madder"})
	await _take("mother", "folded_blanket", Household.BLANKET_AT, {})
	await _take("reader", "newspaper", Vector3(0, 1.02, 0.37), {"wide": 0.46, "tall": 0.33}, Vector3(24, 0, 0))
	print(passed, " grip checks passed, ", failed, " failed")
	quit(1 if failed else 0)


## Independent of the target frames. Measure a distal finger bone against the prop's
## actual triangles, including the bends in the paper and the irregular pleats.
func _distance(thing: Node3D, point: Vector3) -> float:
	var least := INF
	for part: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		var faces := part.mesh.get_faces()
		var local := part.to_local(thing.to_global(point))
		for i in range(0, faces.size(), 3):
			var a := faces[i]
			var b := faces[i + 1]
			var c := faces[i + 2]
			var normal := (b - a).cross(c - a).normalized()
			if not normal.is_zero_approx():
				var flat := Plane(normal, a).project(local)
				var weights := Geometry3D.get_triangle_barycentric_coords(flat, a, b, c)
				if minf(weights.x, minf(weights.y, weights.z)) >= 0.0:
					least = minf(least, flat.distance_to(local))
					continue
			for j in 3:
				var near := Geometry3D.get_closest_point_to_segment(local, faces[i + j], faces[i + (j + 1) % 3])
				least = minf(least, near.distance_to(local))
	return least


func _take(role: String, item: String, at: Vector3, params: Dictionary, turn := Vector3.ZERO) -> void:
	var label := "%s %s %s" % [role, item, params.get("size", "")]
	var p := Person.new(ROLES[role])
	p.paper_reader = role == "reader"
	p.wear(role)
	root.add_child(p)
	p.stand(Vector3(-6, 0.1, 46), 20.0)
	p.be(true)
	var figure := Cast.attach(p)
	var s := figure._skeleton
	var record := {"age": 0, "samples": 0, "drift": 0.0, "jump": 0.0, "last": {}, "marks": {}, "lift": 0.0}
	var measure := func() -> void:
		var thing := p.held(item)
		for side: String in [".L", ".R"]:
			for name: String in ["f31", "f33", "f13"]:
				var key := name + side
				var joint := s.get_bone_global_pose(s.find_bone(key)).origin
				if record.last.has(key) and (record.age < 3 * HZ or record.age > 13 * HZ):
					record.jump = maxf(record.jump, joint.distance_to(record.last[key]))
				record.last[key] = joint
				if thing == null or record.age < 2 * HZ:
					continue
				var here := thing.to_local(s.to_global(joint))
				if not record.marks.has(key):
					record.marks[key] = here
					if name == "f33":
						var gap := _distance(thing, here)
						_check(gap < 0.032, "%s %s middle finger reaches the surface (%.1f mm)" % [label, side, gap * 1000])
				record.drift = maxf(record.drift, here.distance_to(record.marks[key]))
		if thing != null and record.age >= 2 * HZ:
			record.samples += 1
			record.lift = maxf(record.lift, thing.position.y - at.y)
	figure.bearing.modification_processed.connect(measure)
	var path: Array[Vector3] = [Vector3(-6, 0.1, 86)]
	for i in 15 * HZ:
		record.age = i
		if i == HZ:
			p.carry(item, at, params, turn)
		if i == 3 * HZ:
			p.performance.cue(p.to_global(Vector3(1, 1.1, -0.7)), 3.6, 0.11)
			p.speak_pose("Your hand is cold.", 3.5)
		if i >= 5 * HZ and i < 12 * HZ:
			p.go_along(path, 1.68 / HZ, 1.0 / HZ)
			p.give_way(p.to_global(Vector3(-0.4, 0, 0.5)) if i > 8 * HZ and i < 10 * HZ else Vector3.ZERO, 1.0 / HZ)
			p.gaze = p.to_global(Vector3(1, 0.8, 0.1)) if i < 11 * HZ else null
		if i == 12 * HZ:
			p.halt()
		if i == 14 * HZ:
			p.put_down(item)
		await process_frame
	figure.bearing.modification_processed.disconnect(measure)
	_check(record.samples > 11 * HZ and record.marks.size() == 6, label + " measured through the full carrying cycle")
	_check(record.drift < 0.003, "%s grips stay with the moving load (%.2f mm)" % [label, record.drift * 1000])
	_check(record.jump < 0.050, "%s moves continuously at both ends (%.1f mm per frame)" % [label, record.jump * 1000])
	_check(not p.held(item) and figure.player.current_animation == "idle", label + " hands are free again")
	if role == "father":
		_check(record.lift > 0.025, label + " the authored lift still moves the load")
	p.free()
	await process_frame
