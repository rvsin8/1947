extends "res://tests/run_tests.gd"
## Is the baked light in the lanes still that of the walls that stand there? Along every way of the quarter the
## openness kept in assets/light is laid beside what rays through the game's own collision find. The two worlds are made
## differently (every triangle there, plain boxes here), so they agree in order and not in number. After a
## wall, a storey or a roof has been moved this fails, and the light has to be baked again: docs/lane-light.
##
##   godot --headless --path . --fixed-fps 60 --script res://tests/crossing/light.gd

const Data := preload("res://scripts/world/lane_light_data.gd")
const LaneLight := preload("res://scripts/world/lane_light.gd")
const East := preload("res://scripts/world/east.gd")
const Season := preload("res://scripts/world/season.gd")
const Solid := preload("res://scripts/world/solid.gd")
const Ways := preload("res://scripts/world/ways.gd")
const LOW := Vector3(-16.0, -0.55, -28.0)

var _data: Data


func _run() -> void:
	await process_frame
	_group = "light in the lanes"
	_data = load(LaneLight.FILE)
	check(_data.size == Vector3i(100, 18, 168), "the volume has its size")
	same(_data.pictures.size(), _data.size.x * _data.size.y * _data.size.z * 8 * (1 + _data.suns.size()), "every picture is there")
	check(_data.low.is_equal_approx(LOW) and _data.wide.is_equal_approx(Vector3(_data.size) * 0.5), "the box is where the shader looks for it")
	_under_things(_data, "Lahore")
	var east: Data = load(LaneLight.file(1))
	check(east.wide.is_equal_approx(Vector3(east.size) * 0.5) and AABB(east.low, east.wide).encloses(AABB(East.ORIGIN + Vector3(-13, 0, -32), Vector3(26, 7, 44))), "Amritsar's box holds the square, the lane and the yard")
	same(east.pictures.size(), east.size.x * east.size.y * east.size.z * 8 * (1 + east.suns.size()), "every picture of Amritsar is there")
	_under_things(east, "Amritsar")
	for look: String in LaneLight.SUN_OF_AMRITSAR:
		var at: Vector2 = Season.LOOKS[look]["sun"]
		var way := Vector3(cos(deg_to_rad(at.x)) * sin(deg_to_rad(at.y)), sin(deg_to_rad(at.x)), cos(deg_to_rad(at.x)) * cos(deg_to_rad(at.y)))
		check(rad_to_deg(way.angle_to(east.suns[LaneLight.SUN_OF_AMRITSAR[look]])) < 8.0, "the sun of “%s” is the one that was followed" % look)
	same(_data.eyes.size(), _data.eyes_size.x * _data.eyes_size.y * _data.eyes_size.z * 3 * (1 + _data.suns.size()), "every place to look from is there")
	for look: String in LaneLight.SUN_OF:
		var at: Vector2 = Season.LOOKS[look]["sun"]
		var way := Vector3(cos(deg_to_rad(at.x)) * sin(deg_to_rad(at.y)), sin(deg_to_rad(at.x)), cos(deg_to_rad(at.x)) * cos(deg_to_rad(at.y)))
		var off := rad_to_deg(way.angle_to(_data.suns[LaneLight.SUN_OF[look]]))
		check(off < 8.0, "the sun of “%s” is the one that was followed (%.1f degrees off)" % [look, off])
	var checks: RefCounted = load(CHECKS).new(self)
	await checks.start_game()
	await checks.jump("train")
	var game: Node = checks.main
	await checks.robot.until(func() -> bool: return game.player.can_move and not game.story.morning.station.building, 120.0, "the station")
	var space: PhysicsDirectSpaceState3D = game.player.get_world_3d().direct_space_state
	var ours: Array[float] = []
	var theirs: Array[float] = []
	for link: Array in Ways.LINKS:
		var a := Ways.at(link[0])
		var b := Ways.at(link[1])
		for i in maxi(int(a.distance_to(b) / 2.5), 1):
			var p := a.lerp(b, (i + 0.5) / maxi(int(a.distance_to(b) / 2.5), 1)) + Vector3(0, 1.3, 0)
			# Roofs on posts have no body, and at the volume's edge there is nothing to compare.
			if p.z > 37.0 or not Rect2(-14.0, -26.0, 44.0, 78.0).has_point(Vector2(p.x, p.z)):
				continue
			ours.append(_open_at(p))
			theirs.append(_rays_out(space, p))
	var r := _agreement(ours, theirs)
	note("%d places on the ways: baked openness %.2f to %.2f, by collision %.2f to %.2f, agreement r = %.2f" % [ours.size(), ours.min(), ours.max(), theirs.min(), theirs.max(), r])
	check(r > 0.70, "the light belongs to these walls (r = %.2f)" % r)
	var yard := _open_at(Vector3(0.0, 1.3, 0.0))
	var lane := _open_at(Vector3(-6.5, 1.3, -4.0))
	check(yard > lane * 1.2, "the yard is more open to the sky than the lane (%.2f, %.2f)" % [yard, lane])
	await checks.end_game()
	complaints.take()
	_report()


## The fit has bent the volume at faces that look down, and hardly ever to more light than the open curve would give them.
func _under_things(data: Data, where: String) -> void:
	var n := data.size.x * data.size.y * data.size.z
	var bent := 0
	var sum := 0.0
	for i in range(0, n, 11):
		var a := data.pictures[4 * i + 3]
		if a != 128:
			bent += 1
			sum += a / 128.0
	check(bent > n / 11 / 20 and sum / maxi(bent, 1) < 1.02, "%s: undersides were fitted at %d of %d points, to %.2f of the plain curve" % [where, bent, n / 11, sum / maxi(bent, 1)])


func _open_at(p: Vector3) -> float:
	var g := ((p - LOW) / 0.5 - Vector3.ONE * 0.5).round().clamp(Vector3.ZERO, Vector3(_data.size - Vector3i.ONE))
	var from := 4 * (int(g.x) + _data.size.x * (int(g.y) + _data.size.y * int(g.z)))
	var root := _data.pictures[from + 1] / 255.0
	return root * root * _data.tops[0]


func _rays_out(space: PhysicsDirectSpaceState3D, p: Vector3) -> float:
	var out := 0
	var many := 160
	for i in many:
		var y := (i + 0.5) / many
		var a := 2.39996323 * i
		var d := Vector3(sqrt(1.0 - y * y) * cos(a), y, sqrt(1.0 - y * y) * sin(a))
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + d * 60.0, Solid.Layer.WORLD)).is_empty():
			out += 1
	return float(out) / many


func _agreement(a: Array[float], b: Array[float]) -> float:
	var ma: float = a.reduce(func(s: float, x: float) -> float: return s + x, 0.0) / a.size()
	var mb: float = b.reduce(func(s: float, x: float) -> float: return s + x, 0.0) / b.size()
	var ab := 0.0
	var aa := 0.0
	var bb := 0.0
	for i in a.size():
		ab += (a[i] - ma) * (b[i] - mb)
		aa += (a[i] - ma) * (a[i] - ma)
		bb += (b[i] - mb) * (b[i] - mb)
	return ab / sqrt(aa * bb)
