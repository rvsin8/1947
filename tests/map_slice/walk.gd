extends "res://tests/run_tests.gd"
## The whole route in the real game, on the morning of 13 August, with real key presses and the game's own
## collision: yard, lane, shelter, bend, bazaar, dyers' lane, carts, cart road, forecourt, hall, platform.
## It says how long each part takes at a child's walk, and how much of the morning is left for looking.
##
##   godot --headless --path . --fixed-fps 60 --script res://tests/map_slice/walk.gd
##
## Run it on main and on a tree with one of the patches: both must arrive, over the same ground.
## With a display, FILM=/ABSOLUTE/FOLDER keeps every sixth picture (10 a second) of the walk.

const Ways := preload("res://scripts/world/ways.gd")

const LEGS: Array = [
	["the yard", [Vector2(0.45, 1.75), Vector2(1.6, 1.2), Vector2(0.15, 3.05), Vector2(-3.95, 3.02)]],
	["out of the door and down to the gate", ["door_out", "lane_door", "lane_south"]],
	["up the lane", ["lane_door", "lane_shelter"]],
	["the men's shelter", ["shelter_north", "lane_shelter"]],
	["to the bend", ["lane_north", "bend"]],
	["the bazaar, as far as the corner shop", ["bend_east", "dyers", "lane_middle", "shop"]],
	["back to the dyers' gate", ["lane_middle", "dyers", "dyers_gate"]],
	["the dyers' lane", ["dyers_corner", "dyers_east", "dyers_long", "dyers_end"]],
	# Round the goat and what people have put down there.
	["the carts", [Vector2(17.4, -20.6), Vector2(18.6, -18.4), Vector2(18.6, -14.9), Vector2(18.8, -13.6), Vector2(19.6, -12.3), Vector2(21.6, -10.3), Vector2(25.2, -8.4)]],
	["the cart road", ["cart_road", "cart_road_wall", "cart_road_field", "cart_road_end"]],
	["the forecourt", [Vector2(24.0, 35.2), Vector2(17.4, 34.0), Vector2(13.0, 32.9), Vector2(10.5, 32.6), Vector2(-4.0, 32.4), Vector2(-7.6, 35.6), "forecourt"]],
	["up the steps to the platform", ["steps", "entrance", "hall", "platform"]],
]

var _film := OS.get_environment("FILM")
var _frame := 0
var _shots := 0
var _game: Node


func _run() -> void:
	await process_frame
	_group = "the walk"
	var filming := _film != "" and not _headless
	RenderingServer.render_loop_enabled = false
	var checks: RefCounted = load(CHECKS).new(self)
	await checks.start_game()
	_game = checks.main
	await checks.jump("train")
	var robot: RefCounted = checks.robot
	await robot.until(func() -> bool: return _game.player.can_move and not _game.story.speaking, 90.0, "control")
	var morning: Node = _game.story.morning
	morning._open_dyers_gate()
	_game.stage.lane.home_door.swing(true, 0.0)
	_game.player.place(Vector3(-1.02, 0.0, 0.84), -90.0)
	await robot.rest(0.5)
	if filming:
		DirAccess.make_dir_recursive_absolute(_film)
		_game.hud.visible = false
		physics_frame.connect(_expose)
	var began: float = morning.clock.minute
	var ends: float = morning.LEAVES
	var pace: float = morning.clock.pace
	var steps := 0.0
	var walked := 0.0
	for leg: Array in LEGS:
		var points: Array = leg[1].map(func(p: Variant) -> Vector2: return p if p is Vector2 else Vector2(Ways.POINTS[p].x, Ways.POINTS[p].z))
		var from: Vector3 = robot.at()
		var long := 0.0
		var last := Vector2(from.x, from.z)
		for p: Vector2 in points:
			long += last.distance_to(p)
			last = p
		var ticks := Engine.get_physics_frames()
		check(await robot.go(points, 0.35), leg[0])
		var seconds := (Engine.get_physics_frames() - ticks) / 60.0
		steps += seconds
		walked += long
		note("%-40s %5.1f m  %5.1f s  now at (%.1f, %.1f, %.1f)" % [leg[0], long, seconds, robot.at().x, robot.at().y, robot.at().z])
	note("%.0f m on foot in %.0f s of steady walking" % [walked, steps])
	note("the game's own clock gives this route %.1f minutes, from seven until the train leaves at %d:%02d (%.0f s to a minute)" % [(ends - 420.0) * pace / 60.0, int(ends) / 60, int(ends) % 60, pace])
	if is_instance_valid(morning):
		note("the walk took it from minute %.1f to minute %.1f of the day" % [began, morning.clock.minute])
	same(robot.troubles, [] as Array[String], "nobody stood in a wall, nothing blocked the way")
	if filming:
		physics_frame.disconnect(_expose)
		print("FILM %d pictures" % _shots)
	await checks.end_game()
	for words in complaints.take():
		if not ("status < 0" in words or "audio" in words.to_lower()):
			check(false, "engine: " + words)
	_report()


## Every sixth step of the game one drawn picture.
func _expose() -> void:
	_frame += 1
	if _frame % 6 != 0:
		return
	RenderingServer.force_draw(false, 0.1)
	root.get_texture().get_image().save_jpg(_film.path_join("%05d.jpg" % _shots), 0.88)
	_shots += 1
