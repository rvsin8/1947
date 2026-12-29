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
	await _restore()
	for role: String in ["father", "mother"]:
		var luggage: Array = Household.LUGGAGE[role]
		await _take(role, "bundle", luggage[0], luggage[1])
		await _take(role, "bundle", Vector3(0, 1.07, 0.24), {"size": 0.16, "cloth": "madder" if role == "father" else "khes"})
	await _take("father", "bundle", Vector3(0, 1.10, 0.27), {"size": 0.17, "cloth": "madder"})
	# The September walk uses a larger load over one hip.
	await _take("father", "bundle", Vector3(0.064, 1.09, 0.248), {"size": 0.207, "cloth": "madder"})
	await _take("mother", "folded_blanket", Household.BLANKET_AT, {})
	await _take("reader", "newspaper", Vector3(0, 1.02, 0.37), {"wide": 0.46, "tall": 0.33}, Vector3(24, 0, 0))
	print(passed, " grip checks passed, ", failed, " failed")
	quit(1 if failed else 0)


## Enter partway through a journey. The first pose already carries the load.
## A look or a new direction between physics steps must leave the shawl alone.
func _restore() -> void:
	var p := Person.new(ROLES.mother, "mother")
	root.add_child(p)
	p.be(true)
	p.carry("bundle", Household.LUGGAGE.mother[0], Household.LUGGAGE.mother[1])
	for i in 3:
		await process_frame
	var pose: Vector4 = p._parts[0].get_instance_shader_parameter(&"gait")
	_check(pose.w == -1.0, "restore with the bundle already in her arms")
	p._show_pose()
	pose = p._parts[0].get_instance_shader_parameter(&"gait")
	_check(pose.w == -1.0, "refreshing the pose does not close the shawl")
	p.put_down("bundle")
	for i in 13:
		await process_frame
	pose = p._parts[0].get_instance_shader_parameter(&"gait")
	_check(pose.w > -1.0 and pose.w < 0.0, "the shawl settles gradually")
	p.free()
	await process_frame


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
	if role != "reader":
		await _painted(role, item, at, params, label)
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


## Run a second copy with the lightweight mesh. Reconstruct finger positions
## from the exported vertex colours and the actual instance parameters.
func _painted(role: String, item: String, at: Vector3, params: Dictionary, label: String) -> void:
	var p := Person.new(ROLES[role], role)
	root.add_child(p)
	p.stand(Vector3(1.37, .1, -6.3), 70.)
	p.be(true)
	for i in 7:
		await process_frame
	var thing := p.carry(item, at, params)
	for i in 10:
		await process_frame
	_check(p._carrier._bearing > 0.0 and p._carrier._bearing < 1.0, label + " gradual pickup")
	var pose: Vector4 = p._parts[0].get_instance_shader_parameter(&"gait")
	if role == "mother":
		_check(pose.w < 0.0 and pose.w > -1.0, label + " the shawl opens with the arms")
	else:
		_check(pose.w == 0.0, label + " the shawl belongs to Mother")
	for i in 35:
		await process_frame
	if role == "mother":
		pose = p._parts[0].get_instance_shader_parameter(&"gait")
		_check(pose.w == -1.0, label + " the shawl stays behind both elbows")
	var cloth := TriangleMesh.new()
	var faces := PackedVector3Array()
	for part: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		faces.append_array(thing.global_transform.affine_inverse() * part.global_transform * part.mesh.get_faces())
	cloth.create_from_faces(faces)
	for sign_x in [-1, 1]:
		var touches := _touches(p, sign_x, thing, cloth)
		print("  ", label, " side ", sign_x, " close vertices ", touches)
		_check(touches > 8, label + " contact on each hand")
	p.put_down(item)
	for i in 42:
		await process_frame
	pose = p._parts[0].get_instance_shader_parameter(&"gait")
	_check(pose.w == 0.0, label + " the cloth settles")
	for axis: String in ["arm_l", "arm_r", "wrist_l", "wrist_r"]:
		var q: Vector4 = p._parts[0].get_instance_shader_parameter(axis)
		_check(q == Vector4(0, 0, 0, 1), label + " releases " + axis)
	p.free()
	await process_frame


func _touches(p: Person, sign_x: int, thing: Node3D, cloth: TriangleMesh) -> int:
	var right := sign_x > 0
	var arm := p._carrier.right if right else p._carrier.left
	var count := 0
	var centre := Vector3(0.0, .078, .0)
	for part: MeshInstance3D in p._parts:
		for surface in part.mesh.get_surface_count():
			if part.mesh.surface_get_material(surface).resource_name != "skin":
				continue
			var up: Vector4 = part.get_instance_shader_parameter(&"arm_r" if right else &"arm_l")
			var wrist: Vector4 = part.get_instance_shader_parameter(&"wrist_r" if right else &"wrist_l")
			var elbow := arm.shoulder + Quaternion(up.x, up.y, up.z, up.w) * (arm.joint - arm.shoulder)
			var turn := Quaternion(wrist.x, wrist.y, wrist.z, wrist.w)
			var mesh := part.mesh.surface_get_arrays(surface)
			var skin: PackedVector3Array = mesh[Mesh.ARRAY_VERTEX]
			var weights: PackedColorArray = mesh[Mesh.ARRAY_COLOR]
			for i in skin.size():
				# The printing rig packs the inverted alpha channel.
				var side := weights[i].a if p.figure == "father" else 1.0 - weights[i].a
				if weights[i].b > .01 or (side >= .5) != right:
					continue
				var extent := skin[i] - arm.joint
				if extent.length() < arm.b * .70:
					continue
				var point := thing.to_local(part.to_global(elbow + turn * extent))
				var along := point.direction_to(centre)
				var hit := cloth.intersect_segment(point - along * .022, point + along * .022)
				if not hit.is_empty() and point.distance_to(hit.position) < .010:
					count += 1
	return count
