extends "res://tests/run_tests.gd"
## Can the child walk out of the world? Every place the child's own capsule can reach is filled in,
## step by step, from where a chapter starts and with every door and gate of it open, by the same collision
## that stops the player. A chapter holds if the filled ground never touches the frame round it.
##
##   godot --headless --path . --fixed-fps 60 --script res://tests/crossing/containment.gd -- [/ABSOLUTE/FOLDER for maps] [beat ...]
##
## A robot that walks the route finds a wall in the way. Only this finds a wall that is missing.

const Solid := preload("res://scripts/world/solid.gd")
const CELL := 0.30
const Byway := preload("res://scripts/world/landmarks/byway.gd")
const FRAMES := {"train": Rect2(-480.0, -290.0, 530.0, 356.0), "": Rect2(-48.0, -52.0, 96.0, 118.0)}
const LIFT := 0.12  ## Carries the capsule over sills and the lower end of a slope, as floor snapping does.
const BEATS := ["radio", "errand_out", "bundle", "train", "august"]
## Beyond these lines nothing is built to be walked on: [x from, z from, x to, z to].
## The walk to the garden, which leaves the station road by a covered way, says itself where one may be.
const BUILT := {"train": Rect2(-47.0, -30.0, 83.0, 84.0), "": Rect2(-16.0, -30.0, 46.0, 42.0)}

var FRAME: Rect2
var _space: PhysicsDirectSpaceState3D
var _shape := CapsuleShape3D.new()
var _look := PhysicsShapeQueryParameters3D.new()


func _run() -> void:
	await process_frame
	RenderingServer.render_loop_enabled = false
	var args := Array(OS.get_cmdline_user_args())
	var folder := ""
	if not args.is_empty() and String(args[0]).is_absolute_path():
		folder = args.pop_front()
	var beats: Array = args if not args.is_empty() else BEATS
	for beat: String in beats:
		_group = "containment, " + beat
		FRAME = FRAMES.get(beat, FRAMES[""])
		var checks: RefCounted = load(CHECKS).new(self)
		await checks.start_game()
		await checks.jump(beat)
		var game: Node = checks.main
		var robot: RefCounted = checks.robot
		await robot.until(func() -> bool: return game.player.can_move, 120.0, "control")
		if beat == "train":
			await robot.until(func() -> bool: return game.story.morning != null and game.story.morning.station != null and not game.story.morning.station.building, 60.0, "the station")
			game.story.morning._open_dyers_gate()
			if game.story.morning.station.byway != null:
				# It is put up piece by piece as the child comes nearer. Here all of it has to stand.
				for i in 12:
					game.story.morning.station.byway.approach(Vector3(-70.0, 0.0, 30.0), true)
		game.stage.lane.home_door.swing(true, 0.0)
		await robot.rest(0.4)
		_space = game.player.get_world_3d().direct_space_state
		_shape.radius = game.player.RADIUS
		_shape.height = game.player.STAND_EYE + 0.08
		_look.shape = _shape
		_look.collision_mask = Solid.WALKER
		_look.exclude = [game.player.get_rid()]
		var from: Array[Vector3] = [game.player.position, Vector3(-6.5, 0.0, 3.0)]
		if beat == "train":
			from.append_array([Vector3(-7.6, -0.1, 12.0), Vector3(24.0, -0.1, 30.0), Vector3(-7.6, 0.8, 48.5)])
		var ground := _fill(from)
		var built: Rect2 = BUILT.get(beat, BUILT[""])
		var out: Array[Vector2] = []
		var on_edge := 0
		for c: Vector2i in ground:
			var p := _place(c)
			if not FRAME.grow(-CELL * 1.5).has_point(p):
				on_edge += 1
			if not _allowed(built, p, ground[c]):
				out.append(p)
		if OS.get_environment("LIST") != "":
			for o in out:
				print("OUT ", o, " ", ground[Vector2i(((o - FRAME.position) / CELL).floor())])
		note("%d cells of %.2f m, %.0f square metres in reach, %d of them beyond what is built" % [ground.size(), CELL, ground.size() * CELL * CELL, out.size()])
		check(on_edge == 0, "the ground in reach comes to an end (%d cells at the frame)" % on_edge)
		check(out.is_empty(), "nobody gets beyond what is built" + ("" if out.is_empty() else ", first at (%.1f, %.1f)" % [out[0].x, out[0].y]))
		if beat == "train":
			var lost := ground.keys().filter(func(c: Vector2i) -> bool: return not _can_be_kept(_place(c), ground[c])).size()
			check(lost == 0, "a story kept anywhere within reach can be taken up again (%d places where not)" % lost)
		if folder != "":
			_draw(ground, built, folder.path_join("reach_%s.png" % beat))
		await checks.end_game()
		complaints.take()
	_report()


func _allowed(built: Rect2, p: Vector2, y: float) -> bool:
	return built.has_point(p) or Byway.valid(Vector3(p.x, y, p.y))


## A place Morning.valid_record() refuses makes the whole morning begin anew on Continue.
func _can_be_kept(p: Vector2, y: float) -> bool:
	return (absf(p.x) <= 55.0 and p.y >= -27.0 and p.y <= 57.0 and absf(y) <= 4.0) or Byway.valid(Vector3(p.x, y, p.y))


func _place(c: Vector2i) -> Vector2:
	return FRAME.position + (Vector2(c) + Vector2(0.5, 0.5)) * CELL


func _floor(at: Vector2, near: float) -> float:
	var ray := PhysicsRayQueryParameters3D.create(Vector3(at.x, near + 0.55, at.y), Vector3(at.x, near - 0.75, at.y), Solid.Layer.WORLD)
	var hit := _space.intersect_ray(ray)
	return hit["position"].y if not hit.is_empty() else -INF


func _fill(from: Array[Vector3]) -> Dictionary:
	var seen := {}
	var line: Array[Vector2i] = []
	for p in from:
		var c := Vector2i(((Vector2(p.x, p.z) - FRAME.position) / CELL).floor())
		var y := _floor(_place(c), p.y)
		if y > -INF and not seen.has(c) and _stands(Vector3(_place(c).x, y, _place(c).y)):
			seen[c] = y
			line.append(c)
	var many := Vector2i((FRAME.size / CELL).floor())
	var i := 0
	while i < line.size():
		var c := line[i]
		i += 1
		var y: float = seen[c]
		var here := _place(c)
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var n := c + step
			if seen.has(n) or n.x < 0 or n.y < 0 or n.x >= many.x or n.y >= many.y:
				continue
			var there := _place(n)
			var next := _floor(there, y)
			if next == -INF or absf(next - y) > 0.36:
				continue
			_look.transform = Transform3D(Basis.IDENTITY, Vector3(here.x, maxf(y, next) + LIFT + _shape.height * 0.5, here.y))
			_look.motion = Vector3(there.x - here.x, 0.0, there.y - here.y)
			if _space.cast_motion(_look)[0] < 1.0:
				continue
			if _stands(Vector3(there.x, next, there.y)):
				seen[n] = next
				line.append(n)
	return seen


func _stands(foot: Vector3) -> bool:
	_look.motion = Vector3.ZERO
	_look.transform = Transform3D(Basis.IDENTITY, foot + Vector3(0, LIFT + _shape.height * 0.5, 0))
	return _space.intersect_shape(_look, 1).is_empty()


## From above, north at the top. Ochre: within reach. Red: within reach and beyond what is built. Dark: solid.
func _draw(ground: Dictionary, built: Rect2, file: String) -> void:
	var many := Vector2i((FRAME.size / CELL).floor())
	var sheet := Image.create(many.x, many.y, false, Image.FORMAT_RGB8)
	for x in many.x:
		for z in many.y:
			var c := Vector2i(x, z)
			var p := _place(c)
			var colour := Color(0.90, 0.87, 0.80)
			if ground.has(c):
				colour = Color(0.80, 0.55, 0.22) if _allowed(built, p, ground[c]) else Color(0.75, 0.08, 0.06)
			elif not _stands(Vector3(p.x, 0.0, p.y)):
				colour = Color(0.22, 0.18, 0.17)
			sheet.set_pixel(x, z, colour)
	var by := 3 if many.x < 500 else 1
	sheet.resize(many.x * by, many.y * by, Image.INTERPOLATE_NEAREST)
	sheet.save_png(file)
