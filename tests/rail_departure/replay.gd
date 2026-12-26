extends "res://tests/run_tests.gd"
## From the cover, using keys and simulated mouse aim, at 60 physics ticks per second.
## godot --headless --fixed-fps 60 --script res://tests/rail_departure/replay.gd -- four
## Omit --headless and give an absolute frame output directory after four or missed for 12 fps.

const Station := preload("res://scripts/world/rail/station.gd")
const Ways := preload("res://scripts/world/ways.gd")
const Robot := preload("res://tests/robot.gd")
const Settings := preload("res://scripts/core/settings.gd")
const ROUTE := ["court", "court_south", "door_in", "door_out", "lane_door", "lane_south",
	"gate", "square", "alley", "alley_end", "road", "road_end", "forecourt", "steps", "entrance", "hall"]

var game: Node
var keys: Robot
var day: Node
var output := ""
var frames := 0


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 1 or args[0] not in ["four", "missed"]:
		printerr("Choose four or missed, then optionally an absolute frame output directory.")
		quit(2)
		return
	_group = args[0]
	if args.size() > 1:
		output = args[1]
		if DisplayServer.get_name() == "headless" or not output.is_absolute_path() or DirAccess.make_dir_recursive_absolute(output) != OK:
			printerr("Frame capture requires a window and writable absolute directory.")
			quit(2)
			return
	await process_frame
	var checks: RefCounted = load(CHECKS).new(self)
	if output != "":
		RenderingServer.render_loop_enabled = false
	await checks.start_game()
	game = checks.main
	keys = checks.robot
	if output != "":
		Settings.picture_chosen = true
		await _still("cover")
	await keys.tap(KEY_DOWN)
	await keys.rest(0.1)
	check(root.gui_get_focus_owner() == game.cover._morning, "morning highlighted")
	await keys.tap(KEY_ENTER)
	if await keys.until(func() -> bool: return game.story.morning != null and game.player.can_move, 70.0, "wake"):
		day = game.story.morning
		print("Cover -> ", game.story.beat, " at ", day.clock.minute, " minutes")
		await _journey()
	if output != "":
		RenderingServer.render_loop_enabled = true
	await checks.end_game()
	for words in complaints.take():
		check(false, "engine: " + words)
	_report()


func _walk(route: Array) -> bool:
	var points: Array = []
	for mark in route:
		var point: Vector3 = Ways.at(mark) if mark is String else mark
		points.append(Vector2(point.x, point.z))
	return await keys.go(points)


func _journey() -> void:
	if not await _walk(ROUTE.slice(0, 11)):
		return
	keys.face(Vector3(-8, 4.5, 40))
	await _still("clock")
	if not await _walk(ROUTE.slice(11)):
		return
	if not await _walk([Vector3(-6.1, 0, 43.35)]):
		return
	keys.face(Station.BOARD)
	await _still("board")
	if output != "":
		keys.press(KEY_CTRL)
		await keys.rest(0.5)
		keys.face(Station.BOARD)
		await _still("board-low")
		keys.release(KEY_CTRL)
		await keys.rest(0.5)
	if not await keys.use("board"):
		return
	await keys.until(func() -> bool: return not game.story.speaking, 25, "read board")
	same(day._knows_time(), "board", "learned time by reading the board")
	print("Board at ", day.clock.minute, " feet ", keys.at())
	if _group == "four":
		var back := ROUTE.duplicate()
		back.reverse()
		back.pop_back()
		if not await _walk(back):
			return
		if not await keys.use("father"):
			return
		for answer in ["train", "father"]:
			if not await keys.until(func() -> bool: return game.story.choosing(), 55, "offered " + answer):
				return
			await keys.rest(0.8)
			same(game.story.reply.lines[0][0], answer, "first response")
			await keys.tap(KEY_ENTER)
		if not await keys.until(func() -> bool: return day.home.knows() and game.player.can_move, 35, "Father believes it"):
			return
		print("Told Father at ", day.clock.minute)
		if not await _walk(ROUTE.slice(2)):
			return
	elif not await _walk(["hall"]):
		return
	if not await _walk(["platform", "platform_middle"]):
		return
	print("Platform at ", day.clock.minute, " feet ", keys.at())
	keys.face(Vector3(-13.18, 2.05, 53.25))
	if not await keys.until(func() -> bool: return day.clock.minute >= 493, 610, "08.13"):
		return
	check(day.train.standing, "train is stopped")
	await _still("step")
	if _group == "four":
		if not await _walk(["our_door", Vector3(-13.175, 1.0, 53.65)]):
			return
		keys.face(Vector3(-13.1, 2.24, 46.6))
		check(day.home.child_aboard(), "child walked up the ramp")
	else:
		if not await _walk([Vector3(-16.4, 0.78, 48.95)]):
			return
		keys.face(Vector3(-12.6, 2.5, 53.1))
	await _still("threshold")
	print("Waiting at ", day.clock.minute, " feet ", keys.at(), " roles ", day.home.doing)
	if not await keys.until(func() -> bool: return day.clock.minute >= 519.75, 250, "08.39.45"):
		return
	print("Before departure: ", day.home.doing, " feet ", keys.at())
	if output != "":
		await _clip(96 if _group == "four" else 252)
	else:
		await keys.rest(3.0)
	same(day.how, _group, "departure reached via keys")
	print("RESULT ", day.how, " at ", day.clock.minute, " riders=", day.home.travelling,
		" feet=", keys.at(), " frames=", frames)


func _still(label: String) -> void:
	if output == "":
		return
	await keys.rest(0.35)
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	check(img.save_png(output.path_join(label + ".png")) == OK, "save " + label)
	RenderingServer.render_loop_enabled = false
	print(label, " ", img.get_size(), " eye ", game.player.eyes())


func _clip(count: int) -> void:
	var samples: Array[float] = []
	for i in count:
		var start := Time.get_ticks_usec()
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		RenderingServer.render_loop_enabled = false
		samples.append((Time.get_ticks_usec() - start) / 1000.0)
		if img.save_png(output.path_join("frame%04d.png" % i)) != OK:
			check(false, "write departure frame")
			return
		frames += 1
		for tick in 5:
			await process_frame
	samples.sort()
	print("Rendered samples incl. readback, ms median=", samples[count / 2], " p95=", samples[int(count * 0.95)])
