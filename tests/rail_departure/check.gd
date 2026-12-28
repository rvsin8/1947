extends "res://tests/run_tests.gd"
## Keyboard events and real movement from the cover through the morning.
## Robot supplies the aim and Plays selects the requested answers and knot.
## Only waiting uses accelerated town time, unless CROSSING_PACE=normal.
## Use --disable-render-loop with CROSSING_VIEWS for in-game stills.
const Cases := preload("res://tests/checks.gd")
const Plays := preload("res://tests/plays.gd")
const Robot := preload("res://tests/robot.gd")
const Station := preload("res://scripts/world/rail/station.gd")
const Train := preload("res://scripts/world/rail/train.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Save := preload("res://scripts/core/save_game.gd")
const Facts := preload("res://scripts/story/facts.gd")

const Words := preload("res://scripts/story/morning_text.gd")
const ROAD := [Vector2(-6.4, 3.0), Vector2(-6.5, 10.7), Vector2(-7.6, 11.9),
		Vector2(-9.3, 13.4), Vector2(-9.3, 19.9), Vector2(-8.9, 23.4),
		Vector2(-8.2, 32.8), Vector2(-8.0, 37.75), Vector2(-8.0, 40.1), Vector2(-8.4, 43.6)]
const PLATFORM := [Vector2(-8.6, 48.0), Vector2(-13.18, 49.4), Vector2(-13.18, 51.9)]
const BOARD := [Vector2(-13.18, 53.92)]
const RIDERS := {
	"five": ["mother", "father", "sister", "grandfather"],
	"four": ["mother", "father", "sister"], "two": ["mother", "sister"],
	"found": ["mother", "father", "sister"], "with_him": ["grandfather"],
	"alone": [], "missed": []
}

var game: Node
var trip: Cases
var r: Robot
var m: Node
var marked: Array[int] = []
var selection := OS.get_environment("CROSSING_SHOTS").split(",", false)
var out := ""
var scenario := ""
var resume := OS.get_environment("CROSSING_RESUME")
var spot := OS.get_environment("CROSSING_SPOT")
var normal := OS.get_environment("CROSSING_PACE") == "normal"
var samples := OS.get_environment("CROSSING_BENCH").to_int()
var buildings: Array = []
var filming := OS.has_environment("CROSSING_FILM")
var last_second := -100
var rolling := false


func _run() -> void:
	await process_frame
	trip = Cases.new(self)
	out = OS.get_environment("CROSSING_VIEWS")
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		args = PackedStringArray(Words.ALL_ENDS)
	if filming and (args.size() != 1 or args[0] not in ["alone", "missed"] or not resume.is_empty() or spot == "jump"):
		printerr("Film one uninterrupted route, alone or missed")
		quit(2)
		return
	if not spot.is_empty() and (args.size() != 1 or spot not in ["window", "step", "rear", "jump", "signal"]
			or args[0] not in ["alone", "missed"] or spot in ["jump", "window"] and args[0] != "alone"
			or spot in ["step", "signal"] and args[0] != "missed"):
		printerr("Use window or jump with alone, step or signal with missed, or rear with either")
		quit(2)
		return
	if (samples > 0 or not out.is_empty()) and (out.is_empty() or DisplayServer.get_name() == "headless"):
		printerr("Choose a windowed renderer and set CROSSING_VIEWS for pictures or measurements")
		quit(2)
		return
	if not resume.is_empty() and (args.size() != 1 or args[0] not in ["alone", "missed"] or resume not in ["auto", "late"]):
		printerr("Choose auto or late and one route, alone or missed")
		quit(2)
		return
	for name in args:
		if name not in Words.ALL_ENDS:
			printerr("No such morning: ", name)
			quit(2)
			return
	print("ENGINE ", Engine.get_version_info().string, " ", RenderingServer.get_current_rendering_method(), " ", RenderingServer.get_video_adapter_name(), " ", root.size)
	for route: String in args:
		_group = "station_" + route
		scenario = route
		marked.clear()
		var passed_before := passed
		var failed_before := failed.size()
		_steps = 0
		complaints.broken = false
		if out != "":
			DirAccess.make_dir_recursive_absolute(out.path_join(route))
		await _trip()
		m = null
		# The next chapter keeps the same station while the child is aboard.
		await trip.end_game()
		_restored()
		for words in complaints.take():
			check(false, "engine: " + words)
		print("ROUTE ", route, "  passed=", passed - passed_before, "  failed=", failed.size() - failed_before)
	OS.delay_msec(160)
	for i in 5:
		await process_frame
	_report()


func _controls() -> void:
	r = trip.robot


func _trip() -> void:
	await trip.start_game()
	game = trip.main
	_controls()
	game.frame_watch.set_process(false)
	if OS.has_environment("CROSSING_PICTURE"):
		Settings.picture = clampi(OS.get_environment("CROSSING_PICTURE").to_int(), 0, 2)
		Settings.picture_chosen = true
		Settings.apply(root)
	if filming:
		# Movie Maker writes from the cover. Skip only the cost of drawing the
		# world on the way there. All the inputs, physics and cues still run.
		root.disable_3d = true
		process_frame.connect(_preroll)
	await r.rest(2.1)
	check(game.cover != null, "the cover is present")
	await r.tap(KEY_DOWN)
	_capture("01-morning")
	await r.tap(KEY_ENTER)
	if not await trip.plays.beat("train", 8.0):
		return
	if not await r.until(func() -> bool: return game.story.morning != null and game.story.morning.home != null and game.player.can_move, 70.0, "the family is ready"):
		return
	m = game.story.morning
	game.frame_watch.set_process(false)
	buildings = m.station._hidden.duplicate()
	check(root.get_camera_3d() == game.player.camera, "the child's camera drives the view")
	m.clock.passed.connect(_minute)
	if filming:
		root.disable_3d = true
	if not await r.go([Vector2(-0.65, -0.42)]) or not await r.use("mother"):
		return
	await r.until(func() -> bool: return m.from_mother.size() == 1, 35.0, "where to wait")
	if not await r.use("mother"):
		return
	await r.until(func() -> bool: return m.from_mother.size() == 2, 35.0, "the address")
	await trip.plays.tie("aunt_house")
	if not await r.go(Plays.OUT_ON_SUNDAY + ROAD.slice(0, 6)):
		return
	await _look(Station.CLOCK - Vector3.UP * 2.8, "02-approach")
	await _low(Station.CLOCK - Vector3.UP * 2.8, "03-approach-low")
	if not await r.go(ROAD.slice(6, 7)):
		return
	await _look(Station.CLOCK - Vector3.UP * 1.8, "04-clock")
	if not await r.go(ROAD.slice(7)):
		return
	await _look(Station.BOARD, "05-board")
	await _low(Station.BOARD, "06-board-low")
	if not await r.use("board"):
		return
	await r.until(func() -> bool: return game.story.knots.parts("train_board") == Facts.ALL, 20.0, "both the time and its source")
	same(game.story.knots.parts("train_board"), Facts.ALL, "first-hand timetable information")
	_capture("07-chalk")
	if scenario not in ["alone", "missed"]:
		await _with_family()
		return
	if not await r.go([Vector2(-6.13, 43.43)]):
		return
	await _look(Station.BOARD, "07b-full")
	if not await r.go([ROAD[-1]]):
		return
	await _look(Vector3(-8.6, 2.15, 51.1), "07c-hall")
	await _low(Vector3(-8.6, 2.15, 51.1), "07d-hall-low")
	if not await r.go(PLATFORM.slice(0, 1)):
		return
	await _look(Vector3(-16.0, 2.2, 50.35), "08-platform")
	if not await r.go([Vector2(-8.6, 52.3)]):
		return
	r.face(Vector3(-8.6, 2.2, 56))
	r.press(KEY_W)
	await r.rest(0.64)
	r.release(KEY_W)
	await r.rest(0.20)
	check(r.at().z > 52.36 and r.at().z < Station.EDGE and r.at().y >= Station.FLOOR - 0.01, "the open platform stops the child's feet")
	if not await r.go(PLATFORM.slice(0, 1)):
		return
	await _wait_until(486.73)
	await _look(Vector3(-16.2, 2.32, 54.4), "08b-arriving")
	await _wait_until(487.75)
	check(not m.train.standing, "still rolling before the eighth minute")
	_bounds(false)
	var hisses: int = game.story.sounds.played.count("hiss")
	await _wait_until(488.15)
	check(m.train.standing and absf(m.train.position.x) < 0.0001, "the 8.08 arrival is at rest")
	check(game.story.sounds.played.count("hiss") > hisses, "steam at the 8.08 stop")
	_bounds(true)
	await _look(Train.door(Train.OURS, 1) + Vector3.UP * 0.9, "09-door")
	if not await r.go(PLATFORM.slice(1, 2)):
		return
	await _look(Train.door(Train.OURS, 1) + Vector3.UP * 0.77, "10-step")
	await _low(Train.door(Train.OURS, 1) + Vector3.UP * 0.77, "11-step-low")
	# Both her places must be out of sight for the woman to board.
	# Watch the hanging clock while the other passengers file in.
	await _look(Vector3(-8.60, 3.52, 49.60), "11b-platform-clock")
	# Give the child time to finish the conversation before the 8.30 strike.
	await _wait_until(505.0 if resume == "auto" and scenario == "alone" else 509.0)
	check(m.station.has_boarded(Station.WOMAN), "the woman boarded before the child")
	var riding := scenario == "alone"
	var rear := Train.door(Train.OURS, 0).x
	# Take the clear strip on the hall side of the stacked trunks.
	if spot == "rear" and not await r.go([Vector2(-13.18, 48.28), Vector2(rear, 48.28), Vector2(rear, 49.4)]):
		return
	if riding:
		var entry := [Vector2(rear, 51.9), Vector2(rear, 53.92)] if spot == "rear" else PLATFORM.slice(2) + BOARD
		if not await r.go(entry):
			return
		check(m.home.child_aboard(), "boarded through the open step")
		await trip.plays.answer("nobody", 60.0)
	else:
		check(not m.home.child_aboard(), "the child remains on the platform")
	if resume == "auto":
		await _wait_until(510.25)
		if not await _continue_from(510.25):
			return
		if riding:
			await _watch_question(513.0)
	if spot == "signal":
		if not await r.go([Vector2(-13.18, 48.29), Vector2(20.4, 48.29), Vector2(27.95, 49.45)]):
			return
		r.face(m.station.signal_arm.global_position - Vector3.UP * 0.7)
	await _wait_until(514.93)
	near(m.station.signal_arm.rotation_degrees.z, 0, 0.01, "line held until handbell")
	if spot == "signal":
		_capture("11e-held")
	await _wait_until(515.08)
	near(m.station.signal_arm.rotation_degrees.z, -42.0, 0.01, "signal dropped at handbell")
	check("handbell" in game.story.sounds.played, "the handbell sounded")
	if spot == "signal":
		_capture("11f-clear")
	if riding:
		if spot == "window":
			# Step clear of the woman with the trunk and walk along the
			# narrow aisle to the first window left of the threshold.
			if not await r.go([Vector2(-13.18, 53.58), Vector2(-14.62, 53.58)]):
				return
			await _look(r.at() + Vector3(0, 1.07, -6), "12-sash")
			await _low(r.at() + Vector3(0, 1.32, -6), "12-sash-low")
		await _look(r.at() + Vector3(-0.42, 0.79, -6.0), "12-window")
	else:
		if spot in ["step", "rear"]:
			if not await r.go([Vector2(rear if spot == "rear" else -13.18, 52.66)]):
				return
		if spot == "signal":
			await _look(Vector3(15.22, 2.14, 54.4), "12-engine")
		else:
			await _look(Vector3(-9.6, 1.83, 53.6), "12-side")
			await _look(Vector3(-12.0, 1.92, 54.1), "12-outside")
	await _wait_until(517.73)
	await r.tap(KEY_ESCAPE)
	var frozen: float = m.clock.minute
	check(paused, "the pause menu opened")
	await r.rest(2.2)
	near(m.clock.minute, frozen, 0.0001, "the clock stops in the pause")
	await r.tap(KEY_ESCAPE)
	await r.rest(0.50)
	check(m.clock.minute > frozen and not paused, "the morning resumed")
	await _wait_until(518.42)
	_save_take()
	if resume == "late":
		if not await _continue_from(518.42):
			return
		await r.rest(2.3)
		near(m.station.signal_arm.rotation_degrees.z, -42.0, 0.01, "Continue after handbell restores a cleared line")
	if filming:
		process_frame.disconnect(_preroll)
		rolling = true
		root.disable_3d = false
		process_frame.connect(_frame)
	await _wait_until(518.90, 1.0)
	_capture("13-wait")
	var sounded: int = game.story.sounds.played.count("whistle")
	await _wait_until(519.12, 1.0)
	if riding and resume == "late":
		await _watch_question(519.88)
		await _wait_until(519.12, 1.0)
	check(game.story.sounds.played.count("whistle") > sounded, "the warning whistle sounded at 8.39, separately from the arrival")
	_capture("14-whistle")
	await _wait_until(519.97, 1.0)
	check(m.how == "" and m.train.standing, "boardable until the last instant")
	if not riding and spot in ["step", "rear"]:
		check(r.at().z > 52.3 and not m.home.child_aboard(), "one foot on the step")
	_capture("15-still")
	var at_rest := r.at()
	var look := Vector2(game.player.yaw, game.player.pitch)
	await _wait_until(520.04, 1.0)
	same(m.how, scenario, "the outcome was sealed at 8.40")
	same(m.home.child_aboard(), riding, "inside and outside remain distinct")
	if not riding and spot == "step":
		check(r.at().z < 52.3, "the child is drawn back to the platform")
	if not riding and spot == "rear":
		print("REAR STEP ", at_rest, " to ", r.at())
		check(r.at().z < Station.EDGE and r.at().y >= Station.FLOOR - 0.01, "safe at the rear opening")
	check(not m.train.standing and m.train.gone > 0.0, "the train moves")
	_bounds(false)
	check(marked == [488, 515, 519, 520], "crossed each cue exactly once: " + str(marked))
	_check_passengers()
	print("PEOPLE ", m.home.doing, " on train ", m.home.travelling)
	if spot == "jump":
		await _jump()
		return
	for t: float in [1.5, 3.7, 6.0, 9.0, 12.0, 15.0, 18.0, 19.0, 20.0, 21.0, 22.0, 23.0, 24.0, 26.0]:
		if not is_instance_valid(m) or game.story.beat != "train" or m._over:
			break
		await _wait_until(520.0 + t / 8.0, 1.0)
		if game.story.beat == "train" and is_instance_valid(m):
			_capture("16-moving-%03d" % roundi(t * 10))
			if not m._over:
				# From the carriage the bend stretches the last part of the
				# conversation. On the platform the timetable runs unchanged.
				var seconds: float = (m.clock.minute - 520.0) * 8.0
				if riding and seconds > 16.0:
					seconds = 24.0 - 8.0 * exp((16.0 - seconds) / 8.0)
				var distance := 0.135 * seconds * seconds
				near(m.train.gone, distance, 0.001, "train displacement at %.1f seconds" % t)
				near(r.at().x - at_rest.x, distance if riding else 0.0, 0.25, "child stays with the carriage or platform")
				check(look.is_equal_approx(Vector2(game.player.yaw, game.player.pitch)), "unchanged gaze during departure")
			if t >= 18.0 and not riding:
				check(m.train.gone > 39.0, "a stretch of platform is uncovered")
	if filming:
		rolling = false
		process_frame.disconnect(_frame)
	print("END ", scenario, " ", game.story.beat, " ", r.at(), " at step ", r._steps)
	await _finish()


func _jump() -> void:
	await r.rest(1.2)
	if not check(game.hud.prompt_text.contains("jump down"), "the open step still offers the choice"):
		return
	await r.tap(KEY_E)
	if not await r.until(func() -> bool: return not m._rides, 3.0, "the child jumped down"):
		return
	await r.rest(1.5)
	print("LANDED ", r.at(), " train ", m.train.gone)
	near(r.at().y, Station.FLOOR, 0.01, "on the paving")
	check(r.at().z < Station.EDGE and game.player.vehicle == null, "off the moving train")
	if await r.until(func() -> bool: return m.how == "missed", 30.0, "the missed departure after jumping"):
		await _august()


func _restored() -> void:
	if not buildings.is_empty():
		var restored := 0
		for h: Array in buildings:
			var at := (h[0] as MultiMesh).get_instance_transform(h[1])
			if at.is_equal_approx(h[2]):
				restored += 1
		print("SCENERY ", restored, " of ", buildings.size(), " instance transforms restored")
		same(restored, buildings.size(), "the distant town is put back")
		buildings.clear()


func _bounds(open: bool) -> void:
	same(m.station._doorway.size(), 2, "both doors of the family coach")
	for body: StaticBody3D in m.station._doorway:
		same(body.collision_layer == 0, open, "the edge is open only while stopped")
	for body: StaticBody3D in m.train._floor:
		if (body.collision_layer != 0) != open:
			check(false, "the floor collides only while stopped")
			return
	check(not m.train._floor.is_empty(), "carriage bodies are present")


## Answer a second time if necessary so we can still check the departure.
func _watch_question(until: float) -> void:
	await _wait_until(until, 1.0)
	if not check(not game.story.choosing(), "Continue should remember who was travelling with the child"):
		print("SECOND QUESTION ", m.clock.minute)
		_capture("14-repeat")
		await trip.plays.answer("nobody")


## The regular save runs every quiet minute. Pausing writes a fresh
## checkpoint, which is the one Continue will actually read.
func _continue_from(at: float) -> bool:
	var before: Dictionary = Save.read().get("hour", {})
	if not check(before.has("minute"), "a morning to continue"):
		return false
	if resume == "auto":
		var age: float = m.clock.minute - before.minute
		check(age >= -0.001 and age <= 1.0, "the automatic save is at most one minute old")
	if not near(m.clock.minute, at, 0.025, "the intended moment to pause"):
		return false
	await r.tap(KEY_ESCAPE)
	await r.rest(0.24)
	var data: Dictionary = Save.read().get("hour", {})
	if not check(paused and data.has("minute"), "the pause menu wrote a checkpoint"):
		return false
	if not near(data.minute, m.clock.minute, 0.001, "the checkpoint keeps the exact paused minute"):
		return false
	same(data.get("asked_with"), scenario == "alone", "the conversation is saved on the right side of the step")
	await r.tap(KEY_DOWN)
	await r.tap(KEY_DOWN)
	await r.tap(KEY_ENTER)
	if not await r.until(func() -> bool: return game.cover != null, 5.0, "back to the cover"):
		return false
	_restored()
	m = null
	await r.rest(2.15)
	check(game.cover.can_continue, "Continue is offered")
	_capture("11c-continue")
	await r.tap(KEY_ENTER)
	if not await r.until(func() -> bool: return game.story.morning != null and game.story.morning.home != null and game.player.can_move, 70.0, "the saved morning"):
		return false
	m = game.story.morning
	game.frame_watch.set_process(false)
	buildings = m.station._hidden.duplicate()
	m.clock.passed.connect(_minute)
	near(m.clock.minute, data.minute, 0.05, "the same minute on Continue")
	var saved := Vector3(data.child[0], data.child[1], data.child[2])
	check(r.at().distance_to(saved) < 0.04, "the child stays on the same side")
	check(m.train.standing and is_zero_approx(m.train.gone), "Continue restores a standing train")
	_bounds(true)
	await r.rest(0.35)
	print("CONTINUE ", resume, " from ", data.minute, " to ", m.clock.minute, " at ", r.at(), " signal ", m.station.signal_arm.rotation_degrees.z)
	_capture("11d-resumed")
	return true


## A different conversation at home changes who leaves. No family member
## is placed, moved or updated by the test.
func _with_family() -> void:
	var elder := scenario in ["with_him", "five"]
	var back := ROAD.duplicate()
	back.reverse()
	if not await r.go(back):
		return
	if elder:
		if not await r.use("neighbour"):
			return
		await r.until(func() -> bool: return not game.story.speaking, 45.0, "the neighbour's news")
	if not await r.go([Vector2(-5.6, 3.05), Vector2(-3.4, 3.05), Vector2(-1.9, 3.35), Vector2(0.05, 2.7)]):
		return
	if scenario != "with_him":
		if scenario == "found":
			await _wait_until(506.5)
		if not await r.use("father"):
			return
		await trip.plays.answer("train")
		if scenario != "found":
			await trip.plays.answer("father", 60.0)
		await r.until(func() -> bool: return m.home.knows(), 70.0, "Father believes us")
	if elder:
		if not await r.go([Vector2(0.55, 1.3), Vector2(1.2, -0.7)]):
			return
		r.press(KEY_CTRL)
		await r.rest(0.5)
		await r.use("shoes")
		r.release(KEY_CTRL)
		await r.until(func() -> bool: return not game.story.speaking, 30.0, "the shoes")
		await r.use("grandfather")
		await trip.plays.answer("found")
		await r.until(func() -> bool: return m.home.doing.grandfather == "walks", 70.0, "Grandfather sets off")
		await r.follow(game.story.person("grandfather"), func() -> bool: return m.home.doing.grandfather in ["rests", "aboard"], 140.0, "keep pace with Grandfather")
	elif scenario == "four":
		if not await r.go(Plays.OUT_ON_SUNDAY + ROAD):
			return
	if scenario not in ["two", "found"]:
		await _wait_until(509.0)
		if not await r.go(PLATFORM.slice(2) if elder else PLATFORM):
			return
		if not await r.go(BOARD):
			return
		check(m.home.child_aboard(), "went up the step")
		await _look(r.at() + Vector3(-0.42, 0.79, -6.0), "12-window")
	await _wait_until(518.42)
	_save_take()
	await _wait_until(520.21)
	_check_passengers()
	print("FAMILY ", scenario, " ", m.clock.minute, " ", m.home.doing, " ", m.home.travelling, " ", r.at())
	if not same(m.how, scenario, "the minute fixed the outcome"):
		return
	check(marked == [488, 515, 519, 520], "the family crossed all four cues once")
	_capture("15-leaving")
	await _finish()


func _check_passengers() -> void:
	for role: String in ["mother", "sister", "father", "grandfather"]:
		var aboard: bool = role in RIDERS[scenario]
		same(role in m.home.travelling, aboard, role + " counted correctly")
		same(game.story.person(role).get_parent() == m.train, aboard, role + " is on only one side")


func _finish() -> void:
	if scenario == "missed":
		await _august()
		return
	if not await trip.plays.beat("passage", 680.0):
		return
	if not await r.until(func() -> bool: return game.story.passage.live, 45.0, "the journey out of Lahore"):
		return
	var journey: RefCounted = game.story.journey
	var riding := scenario not in ["two", "found"]
	same(journey.route, scenario, "the journey remembers who left")
	same(journey.by_rail(), riding, "the child continues by train or by road")
	same(game.story.passage.shared, riding, "only riders keep the departing train")
	check(not journey.train_notes.is_empty(), "the family carries memories from the station")
	var saved := Save.read()
	same(saved.get("beat"), "passage", "the journey is checkpointed")
	check(scenario in saved.get("mornings", []), "the book remembers this outcome")
	var record: Dictionary = saved.get("journey", {})
	same(record.get("route"), scenario, "the route survives in the checkpoint")
	same(record.get("train_notes"), journey.train_notes, "the checkpoint keeps the same memories")
	print("CHAPTER ", scenario, " into ", "the line east" if riding else "the cart road")
	# Keep the picture live across the handover for the 25-second departure take.
	await r.rest(4.0 if filming else 2.0)
	_capture("17-passage")


func _august() -> void:
	if await trip.plays.beat("august", 220.0):
		same(game.story.doings.missed, "knew", "the child knew the right time")
		print("CHAPTER missed into August")


func _preroll() -> void:
	root.disable_3d = true


func _frame() -> void:
	if not rolling or not is_instance_valid(m) or game.story.beat != "train":
		return
	var t: float = (m.clock.minute - 520.0) * 8.0
	if last_second != floori(t):
		last_second = floori(t)
		print("FRAME ", Engine.get_process_frames(), " seconds ", last_second, " actual %.4f" % t,
				" train %.3f" % m.train.gone, " eyes ", game.player.camera.global_position, " wall ", Time.get_ticks_msec())
		check(is_equal_approx(m.clock.rush, 1.0) and not paused, "unbroken playback")


func _minute(n: int) -> void:
	if n in [488, 515, 519, 520]:
		marked.append(n)
		print("CUE ", scenario, "  ", n, " at step ", r._steps)


func _wait_until(minute: float, rate := 5.0) -> void:
	if normal:
		rate = 1.0
	else:
		m.clock.rush = rate
	await r.until(func() -> bool:
		return not is_instance_valid(m) or game.story.beat != "train" or m._over or m.clock.minute >= minute or game.story.choosing(),
		maxf(20, (minute - m.clock.minute) * 10 / rate + 6), "town minute %.3f" % minute)
	if is_instance_valid(m) and not normal:
		m.clock.rush = 1.0


func _look(point: Vector3, label: String) -> void:
	r.face(point)
	await r.rest(0.21)
	_capture(label)


func _low(point: Vector3, label: String) -> void:
	r.press(KEY_CTRL)
	await r.rest(0.66)
	near(game.player.eye, 0.9, 0.012, "eye height, crouched at " + label)
	await _look(point, label)
	r.release(KEY_CTRL)
	await r.rest(0.66)
	near(game.player.eye, 1.4, 0.012, "eye height, standing again at " + label)


func _save_take() -> void:
	if out.is_empty() and resume != "late":
		return
	game.story._keep()
	var data := Save.read()
	if not check(data.has("hour"), "a real morning save was written"):
		return
	near(float(data.hour.minute), m.clock.minute, 0.001, "the minute is the one saved")
	if out.is_empty():
		return
	var file := FileAccess.open(out.path_join(scenario).path_join("take.json"), FileAccess.WRITE)
	if check(file != null, "open a copy of the morning save"):
		file.store_string(JSON.stringify(data, "\t"))
		file.close()


func _capture(label: String) -> void:
	if is_instance_valid(m):
		print("VIEW ", scenario, "  ", label, "  time=%.4f x=%.3f " % [m.clock.minute, m.train.gone], "eyes ", game.player.camera.global_position, " look ", Vector2(game.player.yaw, game.player.pitch))
	if out.is_empty() or DisplayServer.get_name() == "headless" or (not selection.is_empty() and label not in selection):
		return
	var start := Time.get_ticks_msec()
	RenderingServer.force_draw(false)
	RenderingServer.force_draw(false)
	var image := root.get_texture().get_image()
	var result := image.save_png(out.path_join(scenario).path_join(label + ".png"))
	var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var tris := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	print("SHOT ", label, "  preset=", Settings.picture, "  calls=", calls, "  primitives=", tris, "  ms for two draws and PNG=", Time.get_ticks_msec() - start)
	same(result, OK, "save frame " + label)
	if samples > 0:
		_measure(label)


## Compare like for like on this machine. Draw to the same viewport without
## stepping the simulation. Reading back the image waits for completion.
## These times include readback, but neither file I/O nor the two warm-ups.
func _measure(label: String) -> void:
	var times: Array[float] = []
	var pixels: Image
	for i in samples:
		var start := Time.get_ticks_usec()
		RenderingServer.force_draw(false)
		pixels = root.get_texture().get_image()
		times.append((Time.get_ticks_usec() - start) * 0.001)
	same(pixels.get_size(), root.size, "measured the whole window")
	times.sort()
	var mid := (times[floori((samples - 1) * 0.5)] + times[floori(samples * 0.5)]) * 0.5
	var p95 := times[ceili(samples * 0.95) - 1]
	print("TIMES ", label, " scale=", root.scaling_3d_scale, " median=%.2f p95=%.2f ms " % [mid, p95], times)
