extends SceneTree
## Nothing of the old city stands in anybody's way, and nothing that stops or hides a child has changed.
##
##   godot --headless --path . --script res://tests/map_slice/clear_way.gd
##   the same with --rendering-method gl_compatibility for what a browser gets
##
## 1. Every body with a shape is where main has it: same number, layer, place and size.
## 2. With every gate open, the middle of a child who goes wherever it can go (0.1 m apart, as the game's own
##    collision allows) never comes nearer than CLOSE to a corner of any new piece below 1.6 m.
## 3. Along the ways everybody walks (ways.gd) there is nothing new within 0.55 m of the line up to 2.05 m.
## 4. The sun of a July afternoon and of 13 August falls on the same points of the courtyard floor as
##    before, as far as the walls are concerned. The strip along the rooms, now shaded by the boards over
##    their doors and windows, is not counted.

const Before := preload("res://scripts/world/lahore_stage.gd")
const After := preload("res://review/map/stage.gd")
const StationBefore := preload("res://scripts/world/rail/station.gd")
const StationAfter := preload("res://review/map/station.gd")
const Ways := preload("res://scripts/world/ways.gd")
const Solid := preload("res://scripts/world/solid.gd")

const CLOSE := 0.10
const HEAD := 2.05
const STEP := 0.10

var _bad := 0
var _seen := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	RenderingServer.render_loop_enabled = false
	print("Rendering method ", RenderingServer.get_current_rendering_method())
	var old: Node3D = Before.new()
	root.add_child(old)
	old.build()
	var old_station: Node3D = StationBefore.new()
	await old_station.build(old)
	for i in 4:
		await physics_frame
	var bodies := _bodies(old)
	var light := _light(old)
	var home := _walk_home(old)
	root.remove_child(old)
	old.free()
	await process_frame
	if not (After as GDScript).can_instantiate():
		quit(2)
		return
	var now: Node3D = After.new()
	root.add_child(now)
	now.build()
	var station: Node3D = StationAfter.new()
	await station.build(now)
	for i in 4:
		await physics_frame
	var after := _bodies(now)
	_check(bodies.size() == after.size(), "%d bodies with a shape, %d before" % [after.size(), bodies.size()])
	var moved := 0
	for i in mini(bodies.size(), after.size()):
		if bodies[i] != after[i]:
			moved += 1
	_check(moved == 0, "%d of them moved or changed" % moved)
	await _room(now, station)
	var still := _walk_home(now)
	_check(still * 3 >= home * 2, "walking home: the low sun reaches %d points of the bazaar's north side, %d before" % [still, home])
	var same := _light(now)
	for hour: String in light:
		var lost := 0
		var won := 0
		for i in light[hour].size():
			lost += int(light[hour][i] and not same[hour][i])
			won += int(same[hour][i] and not light[hour][i])
		var part: float = 100.0 * (lost + won) / light[hour].size()
		_check(part < 4.0, "%s: of %d points on the yard's floor %d have lost the sun and %d have won it (%.1f per cent)" % [hour, light[hour].size(), lost, won, part])
	print("%d checks, %d wrong" % [_seen, _bad])
	quit(1 if _bad else 0)


func _check(right: bool, words: String) -> void:
	_seen += 1
	_bad += int(not right)
	print("  ok    " if right else "  WRONG ", words)


static func _bodies(from: Node) -> Array[String]:
	var out: Array[String] = []
	for shape: CollisionShape3D in from.find_children("*", "CollisionShape3D", true, false):
		var body := shape.get_parent() as CollisionObject3D
		var size := ""
		if shape.shape is BoxShape3D:
			size = str((shape.shape as BoxShape3D).size.snapped(Vector3.ONE * 0.001))
		elif shape.shape is CylinderShape3D:
			size = "%.3f %.3f" % [shape.shape.radius, shape.shape.height]
		out.append("%d %s %s %s" % [body.collision_layer, str(shape.global_position.snapped(Vector3.ONE * 0.001)), str(shape.global_rotation.snapped(Vector3.ONE * 0.001)), size])
	out.sort()
	return out


## Everywhere a child can stand, from the lane, with doors and gates open.
func _reached(stage: Node3D) -> Dictionary:
	for door: Node3D in [stage.lane.home_door, stage.lane.neighbour_door, stage.lane.dyers_gate, stage.lane.south_gate]:
		door.swing(true, 0.0)
	for i in 6:
		await physics_frame
	var space := stage.get_world_3d().direct_space_state
	var body := CapsuleShape3D.new()
	body.radius = 0.23
	body.height = 1.1
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = body
	ask.collision_mask = Solid.Layer.WORLD | Solid.Layer.EDGE
	var been := {}
	var open: Array[Vector2i] = [Vector2i(roundi(-6.4 / STEP), roundi(1.0 / STEP))]
	been[open[0]] = true
	while not open.is_empty() and been.size() < 400000:
		var at: Vector2i = open.pop_back()
		for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := at + way
			# Main has a hole west of the south square (issue 22), through which one could walk on for ever.
			if been.has(next) or next.y * STEP > 39.0 or next.x * STEP < -12.9 or next.x * STEP > 31.5:
				continue
			ask.transform = Transform3D(Basis.IDENTITY, Vector3(next.x * STEP, 0.77, next.y * STEP))
			if space.intersect_shape(ask, 1).is_empty():
				been[next] = true
				open.append(next)
	return been


## Looks at every corner that is really drawn. The streets behind ("Quarter") are left out: they stand on the
## very ground plan of houses that main draws there without any body.
func _room(stage: Node3D, station: Node3D) -> void:
	var been := await _reached(stage)
	print("        a child can stand on %.0f m2 from the yard to the station's steps" % (been.size() * STEP * STEP))
	var lines: Array = Ways.LINKS.map(func(link: Array) -> Array: return [Ways.POINTS[link[0]], Ways.POINTS[link[1]]])
	var tested := {}
	var into := {}
	var near := {}
	var near_cells: Array[Vector2i] = []
	for i in range(-2, 3):
		for j in range(-2, 3):
			near_cells.append(Vector2i(i, j))
	for home: Node in [stage.get_node("OldCity"), station.get_node("RoadOldCity"), stage.lane.july, stage.lane.august]:
		for part: MeshInstance3D in home.find_children("*", "MeshInstance3D", true, false):
			if part.mesh == null or String(part.get_parent().name) in ["SunInDust", "Quarter"] or home in [stage.lane.july, stage.lane.august] and not String(part.get_parent().name) in ["GoodsAndWashing", "PlanksUp"]:
				continue
			var arrays := part.mesh.surface_get_arrays(0)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var at := part.global_transform
			var drawn := {}
			for i: int in arrays[Mesh.ARRAY_INDEX]:
				drawn[i] = true
			for i: int in drawn:
				var spot := at * points[i]
				if spot.y > HEAD or spot.y < 0.02:
					continue
				var key := Vector3i(spot * 40.0)
				if tested.has(key):
					continue
				tested[key] = true
				var title := "%s/%s" % [part.get_parent().name, part.name]
				var plan := Vector2(spot.x, spot.z)
				if spot.y < 1.6:
					var cell := Vector2i(roundi(plan.x / STEP), roundi(plan.y / STEP))
					for by in near_cells:
						if been.has(cell + by) and (Vector2(cell + by) * STEP).distance_to(plan) < CLOSE:
							into[title] = into.get(title, []) + [spot]
							break
				for line: Array in lines:
					var from: Vector3 = line[0]
					var to: Vector3 = line[1]
					var foot := Geometry2D.get_closest_point_to_segment(plan, Vector2(from.x, from.z), Vector2(to.x, to.z))
					if foot.distance_to(plan) > 0.55:
						continue
					var ground := lerpf(from.y, to.y, clampf(Vector2(from.x, from.z).distance_to(foot) / maxf(Vector2(from.x, from.z).distance_to(Vector2(to.x, to.z)), 0.01), 0.0, 1.0))
					if spot.y > ground + 0.16 and spot.y < ground + HEAD:
						near[title] = near.get(title, []) + [spot]
	var words := ""
	for title: String in into:
		words += "\n          %s: %d, for example %s" % [title, into[title].size(), into[title][0]]
	_check(into.is_empty(), "%d corners of new pieces below %.1f m: none nearer than %.2f m to where a child can stand%s" % [tested.size(), HEAD, CLOSE, words])
	words = ""
	for title: String in near:
		words += "\n          %s: %d, for example %s" % [title, near[title].size(), near[title][0]]
	_check(near.is_empty(), "nothing new within 0.55 m of any of the %d ways%s" % [lines.size(), words])


## Everything drawn that throws a shadow over the streets.
static func _walls(stage: Node3D) -> Array:
	var walls: Array = []
	for one: MeshInstance3D in stage.find_children("*", "MeshInstance3D", true, false):
		if not one.is_visible_in_tree() or one.mesh == null or one.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or one.has_meta("dye"):
			continue
		var box: AABB = one.global_transform * one.get_aabb()
		if box.end.y > 1.0 and box.position.x < 30.0 and box.end.x > -30.0 and box.position.z < 30.0 and box.end.z > -16.0:
			walls.append([one.mesh.generate_triangle_mesh(), one.global_transform.affine_inverse()])
	return walls


static func _sees_sun(stage: Node3D, hour: String, from: Vector3, walls: Array) -> bool:
	var look: Vector2 = stage.season.LOOKS[hour]["sun"]
	var way := Basis.from_euler(Vector3(deg_to_rad(-look.x), deg_to_rad(look.y), 0.0)).z
	for w: Array in walls:
		var into: Transform3D = w[1]
		if w[0] != null and not (w[0] as TriangleMesh).intersect_ray(into * from, (into.basis * way).normalized()).is_empty():
			return false
	return true


## The errand ends late. How much of the bazaar's north side, doors and walls, the last sun still reaches.
static func _walk_home(stage: Node3D) -> int:
	var walls := _walls(stage)
	var lit := 0
	for i in 28:
		for j in 7:
			lit += int(_sees_sun(stage, "july_late", Vector3(-4.2 + i * 0.42, 0.3 + j * 0.5, -13.72), walls))
	return lit


## Which points of the courtyard's floor see the sun past the drawn walls.
static func _light(stage: Node3D) -> Dictionary:
	var out := {}
	var walls := _walls(stage)
	for hour: String in ["july", "first_sun", "departure"]:
		var row := []
		for i in 57:
			for j in 13:
				row.append(_sees_sun(stage, hour, Vector3(-4.03 + i * 0.143, 0.75, -3.52 + j * 0.587), walls))
		out[hour] = row
	return out
