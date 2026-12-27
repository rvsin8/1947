extends SceneTree
## Test a desktop export's content using Godot --main-pack. Keep player files untouched.
## Run at ordinary speed to distinguish physics scheduling from accelerated test runs.

const SaveGame := preload("res://scripts/core/save_game.gd")
const Settings := preload("res://scripts/core/settings.gd")


## Godot emits the capacity warning at most once per process. Keep the
## first occurrence without printing or querying the scene from a worker.
class JobWatch extends Logger:
	var _lock := Mutex.new()
	var _phase := "loading"
	var _first := ""
	var _start := Time.get_ticks_msec()

	func phase(value: String) -> void:
		_lock.lock()
		_phase = value
		_lock.unlock()

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String, _editor: bool, kind: int, _traces: Array[ScriptBacktrace]) -> void:
		if kind != ERROR_TYPE_WARNING or not "Jolt Physics job system exceeded" in (code + rationale):
			return
		_lock.lock()
		if _first.is_empty():
			_first = "%s, %d ms after start" % [_phase, Time.get_ticks_msec() - _start]
		_lock.unlock()

	func result() -> String:
		_lock.lock()
		var first := _first
		_lock.unlock()
		return first


var jobs := JobWatch.new()
var active: Array[WeakRef] = []


func _initialize() -> void:
	OS.add_logger(jobs)
	SaveGame.path = "user://packed_morning_%d.json" % OS.get_process_id()
	Settings.path = "user://packed_settings_%d.cfg" % OS.get_process_id()
	_run.call_deferred()


func _run() -> void:
	const Call := preload("res://scripts/intro/phone_call.gd")
	const Punjabi := preload("res://scripts/story/radio_punjabi.gd")
	const Dawn := preload("res://scripts/story/morning_text.gd")
	const Text := preload("res://scripts/story/script_text.gd")
	for memory_line: String in Text.PARCEL_MEMORY.values():
		for script_id in [1, 2, 3]:
			if Punjabi.caption(Text.NAMES.narrator, memory_line, script_id).is_empty():
				_fail("Missing Punjabi reading for the indigo parcel")
				return
	print("Verified all nine parcel readings")
	var memory := {"family": "four", "register": "home", "platform_feet": true}
	if not Call.page(memory, "shoes")[2].has(["Tell her about our feet", "hall"]):
		_fail("The saved platform memory did not open the call")
		return
	var curtain := preload("res://scripts/intro/hall_curtain.gd").new()
	root.add_child(curtain)
	curtain.begin("curtain")
	await create_timer(1.65).timeout
	var shown := is_equal_approx(curtain.reach, 1.0)
	curtain.queue_free()
	if not shown:
		_fail("Hallway animation did not finish")
		return
	var mugs := preload("res://scripts/intro/mug_train.gd").new()
	root.add_child(mugs)
	var beats: Array[String] = []
	mugs.begin(func(sound: String) -> void: beats.append(sound))
	await create_timer(2.1).timeout
	var stopped := beats.count("cup_tap") == 6 and not mugs.knocked and is_zero_approx(mugs._swing)
	await create_timer(1.1).timeout
	mugs.queue_free()
	if not stopped or beats.size() != 7 or beats.back() != "knock":
		_fail("The kitchen train must stop before the knock")
		return
	for scene in ["hide_again", "feet_again", "point_shoes", "feet_aboard", "platform_feet"]:
		for line: Array in Dawn.SCENES[scene]:
			for writing in [1, 2, 3]:
				if Punjabi.caption(Text.NAMES[line[0]], line[1], writing).is_empty():
					_fail("Missing Punjabi caption in " + scene)
					return
	for reply: Array in Dawn.REPLIES.trunk_seat:
		for writing in [1, 2, 3]:
			if Punjabi.caption(Text.NAMES.child, reply[1], writing).is_empty():
				_fail("Missing seat reply in the packed captions")
				return
	const Morning := preload("res://scripts/story/morning.gd")
	for writing in [1, 2, 3]:
		if Punjabi.caption(Text.NAMES.child, "Through all those people?", writing).is_empty():
			_fail("Missing platform reunion without the hiding game")
			return
		if Punjabi.caption(Text.NAMES.outside, Dawn.WINDOW_REQUEST, writing).is_empty():
			_fail("The restored request is missing from the pack")
			return
		for line: Array in Dawn.WINDOW_LINES.values():
			if Punjabi.caption(Text.NAMES[line[0]], line[1], writing).is_empty():
				_fail("Missing packed dialogue at the train window")
				return
		for reply: Array in Morning.halt_replies(true, false):
			if Punjabi.caption(Text.NAMES.child, reply[1], writing).is_empty():
				_fail("The packed door choices mix languages")
				return
	var trip := {"family": "alone", "register": "message", "route": "call", "source": "jars",
			"watched_both_ends": true, "trunk_place": "stand"}
	if not Call.page(trip, "trunk")[1].contains("on my feet") or not Call.page(trip, "take_pencil")[1].contains("Was it the same Bittu?"):
		_fail("The recording lost the passenger or the unanswered question")
		return
	for shared in [false, true]:
		trip["other_door"] = shared
		if not Call.page(trip, "trunk")[1].contains("opposite ends" if shared else "She kept watch") or not Call.page(trip, "blank_name")[1].contains("the other end" if shared else "kept a place for you"):
			_fail("The granddaughter remembered a different watch from the child")
			return
	if not Call.page(trip, "public_note")[1].contains("Ensaaf") or not Call.page(trip, "private_note")[1].contains("your brother"):
		_fail("Missing school report or private question")
		return
	const Arrival := preload("res://scripts/world/rail/arrival.gd")
	if Arrival.ruled_sheet("sail").get_pixel(74, 260).g >= 0.3 or Arrival.ruled_sheet("message").get_pixel(74, 260).g < 0.3:
		_fail("The register no longer distinguishes the shirt from a partial report")
		return
	var banks := preload("res://scripts/intro/ravi_notes.gd").new()
	root.add_child(banks)
	banks.begin(true)
	await create_timer(1.0).timeout
	var ready := banks.published and is_equal_approx(banks.progress, 1.0)
	banks.queue_free()
	if not ready or not Call.page(trip, "ravi")[2].has(["Compare with July", "july_list"]):
		_fail("Missing Gurdaspur comparison")
		return
	print("Verified hallway, passenger, register, Brampton recording, Gurdaspur, train halt, mug train and 102 Punjabi captions")
	if "cloth" in OS.get_cmdline_user_args() and not await _cloth():
		_fail("The packed cloth gestures or drawing did not finish")
		return
	if change_scene_to_file("res://scenes/main.tscn") != OK:
		quit(1)
		return
	await scene_changed
	var sounds: Node = current_scene.sounds
	if not sounds.is_ready():
		_fail("Sound bank unavailable on first frame")
		return
	for id in sounds.IDS:
		if not ResourceLoader.exists(sounds.READY_MADE % id):
			_fail("Unpacked sound " + id)
			return
	print("All effects present on the first frame")
	jobs.phase("building Lahore and waking up")
	var began := Time.get_ticks_usec()
	current_scene._begin_morning()
	print("Synchronous entry: %.2f ms" % ((Time.get_ticks_usec() - began) / 1000.0))
	var deadline := Time.get_ticks_msec() + 90000
	var station_ready := 0
	var render_enabled := 0
	var dialogue := 0
	var covered := 0
	var stepped := 0
	var last := began
	var waiting := PackedInt64Array()
	var space := root.world_3d.space
	while not current_scene.player.can_move or current_scene.story.morning == null:
		if Time.get_ticks_msec() > deadline:
			_fail("The child never got out of bed")
			return
		await physics_frame
		var now := Time.get_ticks_usec()
		var morning = current_scene.story.morning
		if station_ready == 0 and morning != null and morning.station != null and not morning.station.building:
			station_ready = now
		if render_enabled == 0 and not root.disable_3d:
			render_enabled = now
		if dialogue == 0 and render_enabled > 0 and current_scene.story.speaking:
			dialogue = now
		if root.disable_3d:
			covered += 1
			if PhysicsServer3D.space_is_active(space):
				stepped += 1
			waiting.append(now - last)
		last = now
	if covered > 0:
		waiting.sort()
		print("Hidden station ticks: %d, active physics: %d, median %.2f ms, p95 %.2f ms, max %.2f ms" % [
				covered, stepped, waiting[covered >> 1] / 1000.0, waiting[ceili(covered * 0.95) - 1] / 1000.0, waiting[-1] / 1000.0])
	if station_ready > 0 and dialogue > 0:
		print("Station ready at %.3f s, 3D enabled at %.3f s, family dialogue starts at %.3f s and lasts %.3f s" % [
				(station_ready - began) / 1e6, (render_enabled - began) / 1e6, (dialogue - began) / 1e6, (last - dialogue) / 1e6])
	print("Ready to walk in %.3f s" % ((last - began) / 1000000.0))
	if covered == 0 or stepped != 0:
		_fail("Expected an inactive space throughout the hidden station build")
		return
	if PhysicsServer3D.space_is_active(space) or not current_scene.player.is_physics_processing():
		_fail("Expected a moving character in a query-only space")
		return
	for kind in ["Area3D", "RigidBody3D", "SoftBody3D", "Joint3D", "AnimatableBody3D"]:
		if not current_scene.find_children("*", kind, true, false).is_empty():
			_fail("Review the query-only space before adding " + kind)
			return
	var compare := "times" in OS.get_cmdline_user_args()
	if compare or "resume" in OS.get_cmdline_user_args():
		jobs.phase("returning to the courtyard")
		var heard: Array = current_scene.story.recent.duplicate(true)
		if heard.is_empty() or SaveGame.read().get("hour", {}).get("recent") != heard:
			_fail("Missing wake-up checkpoint before the first pause")
			return
		if compare:
			var morning = current_scene.story.morning
			if SaveGame.read().hour.minute != 420 or not morning.train_notes().is_empty():
				_fail("The opening spent train time or revealed another departure")
				return
			# Exercise the exported save path with both sources. The courtyard
			# playthrough tests learning these lines through the actual dialogue.
			if "tea" in OS.get_cmdline_user_args():
				morning._said_once.append_array(["tea_skin", "shelter_empty", "tea_shared"])
			morning.heard_keeper = true
			morning.from_keeper = true
			current_scene.story._on_learned("train_lamp", morning.W)
			morning._overheard_time("train_lamp", morning.W)
		current_scene._pause()
		var recovery := "recovery" in OS.get_cmdline_user_args()
		if recovery:
			if not SaveGame.write({"beat": "line"}):
				_fail("Could not rotate the test checkpoint")
				return
			var damaged := FileAccess.open(SaveGame.path, FileAccess.WRITE)
			damaged.store_string("{")
			damaged.close()
		current_scene._leave()
		if recovery and not current_scene.cover.kept_words.begins_with("Recovered"):
			_fail("The cover did not disclose the fallback")
			return
		for i in 90:
			await physics_frame
		var resume_start := Time.get_ticks_usec()
		if recovery:
			var resume := current_scene.cover.find_child("Continue", true, false) as Button
			if resume == null:
				_fail("No Continue button after recovery")
				return
			resume.pressed.emit()
		else:
			current_scene._go_on()
		while current_scene.cover != null or not current_scene.player.can_move:
			await physics_frame
			if Time.get_ticks_usec() - resume_start > 60000000:
				_fail("Could not continue")
				return
		if current_scene.story.recent != heard:
			_fail("Lost or repeated captions on Continue")
			return
		print("Continue to movement in %.3f s with %d captions" % [(Time.get_ticks_usec() - resume_start) / 1000000.0, heard.size()])
	if compare:
		current_scene._pause()
		var pages: Array = current_scene.pause.times
		if pages.map(func(page: Array): return page[0]) != ["Father", "Shop", "Lampman"] or str(pages).contains("Monday"):
			_fail("Continue lost a witness or added an unheard date")
			return
		current_scene.pause._open_notes()
		await process_frame
		var dial = current_scene.pause._page.get_child(0).get_child(1).get_child(0)
		if dial.minutes != 560.0:
			_fail("The opening clock did not show Father's time")
			return
		if "tea" in OS.get_cmdline_user_args():
			var cup := {"family": "four", "route": "boat", "tea": current_scene.story.morning.tea_memory()}
			if cup.tea != "shared" or Call.page(cup, "ticket_words")[2][0][1] != "cup" or "Father told me" not in Call.page(cup, "cup")[1]:
				_fail("Continue lost the shared memory of the tea")
				return
			cup.tea = "saw"
			if "Father told me" in Call.page(cup, "cup")[1] or "charpai" not in Call.page(cup, "cup_take")[1]:
				_fail("The child’s own memory changed on the recording")
				return
			cup.erase("tea")
			if Call.page(cup, "ticket_words")[2].size() != 2:
				_fail("An older crossing inherited the cup")
				return
			print("Verified the shared, firsthand and absent shelter memories")
		current_scene._resume()
		print("Verified seven o'clock checkpoint, two witnesses and paper clock on Continue")
	jobs.phase("first walk")
	var child: CharacterBody3D = current_scene.player
	var start := child.position
	Input.action_press("move_forward")
	for i in 35:
		await physics_frame
	Input.action_release("move_forward")
	for i in 20:
		await physics_frame
	var walked := Vector2(child.position.x - start.x, child.position.z - start.z).length()
	if walked < 0.15 or not child.is_on_floor():
		_fail("The player could not walk on the courtyard floor")
		return
	if "pace" in OS.get_cmdline_user_args() and not await _pace(child):
		return
	jobs.phase("checking sounds")
	# Exercise both types of player while the pause menu suspends the world.
	for id in sounds.IDS:
		var stream: AudioStreamWAV = sounds.streams.get(id)
		if stream == null or stream.get_length() <= 0 or stream.data.count(0) == stream.data.size():
			_fail("Missing or silent sound " + id)
			return
	print("Verified %d sound effects" % sounds.IDS.size())
	sounds.play("knock")
	sounds.speak("father", current_scene.story.person("father"), 8.0, 1.0)
	await physics_frame
	# Close before the spatial door sound gets its first physics update.
	sounds.play("door", child.global_position)
	for player in sounds.get_children() + sounds._mouths.values():
		if is_instance_valid(player) and player.has_stream_playback():
			active.append(weakref(player.get_stream_playback()))
	if active.size() < 2:
		_fail("Expected overlapping sounds at pause")
		return
	jobs.phase("pause and checkpoint")
	current_scene._pause()
	var data := SaveGame.read()
	if SaveGame.temporary() or data.get("beat") != "train" or not data.get("hour", {}).has("child"):
		_fail("Pause did not write the morning checkpoint")
		return
	var point: Array = data.hour.child
	if child.position.distance_to(Vector3(point[0], point[1], point[2])) > 0.01:
		_fail("Saved position differs from the child's position")
		return
	print("Morning checkpoint verified after %.2f m on foot" % walked)
	# The window close handler saves again, so erase the test file on tree exit.
	current_scene.tree_exited.connect(_verify_exit)
	jobs.phase("closing")
	root.close_requested.emit()


## Optional so the hand materials do not warm the cache for startup measurements.
func _cloth() -> bool:
	const Hand := preload("res://scripts/world/rail/fingers.gd")
	const Drawing := preload("res://scripts/intro/stitch_drawing.gd")
	var camera := Camera3D.new()
	root.add_child(camera)
	var july := Hand.new()
	july.point_at_mend(camera, true)
	await create_timer(1.2).timeout
	var tip := july.get_node("Palm/Digit0/Tip") as Node3D
	var point := camera.to_local(tip.to_global(Vector3.UP * 0.032))
	var ok := absf(point.x) < 0.006 and point.y > 0.01 and point.y < 0.03
	await july.lower()
	var hands := Hand.new()
	hands.raise_hand(camera)
	await create_timer(0.95).timeout
	await hands.take_middle()
	ok = ok and hands.has_node("Sister/Digit4/Tip")
	await hands.release_middle()
	hands.answer("thumb")
	await hands.goodnight()
	ok = ok and hands.counted == 4 and not hands.has_node("Sister")
	camera.queue_free()
	for who in ["sister", "grandfather"]:
		var page := Drawing.new()
		root.add_child(page)
		page.begin("row" if who == "sister" else "ends", who)
		await create_timer(0.55).timeout
		ok = ok and page.middle == who and is_equal_approx(page.progress, 7.0)
		page.queue_free()
	if ok:
		print("Verified July pointing, Amritsar grasp and four goodnights, and both seven-stitch drawings")
	return ok


func _verify_exit() -> void:
	_clean()
	if active.any(func(ref: WeakRef) -> bool: return ref.get_ref() != null):
		push_error("Mixer retained a playback after close")
		quit(1)
	else:
		print("Released %d overlapping sounds on close" % active.size())


func _clean() -> void:
	OS.remove_logger(jobs)
	var first := jobs.result()
	print("First Jolt capacity warning: ", "none observed" if first.is_empty() else first)
	if not first.is_empty() and "strict-jobs" in OS.get_cmdline_user_args():
		quit(1)
	SaveGame.erase()
	if FileAccess.file_exists(Settings.path):
		DirAccess.remove_absolute(Settings.path)


func _fail(message: String) -> void:
	push_error(message)
	_clean()
	quit(1)


## Replace --fixed-fps with --max-fps 60 and append -- pace. These are wall-clock
## intervals between physics callbacks, including scheduling delays, not GPU times.
func _pace(child: CharacterBody3D) -> bool:
	jobs.phase("paced walk")
	var gaps := PackedInt64Array()
	var slow := 0
	var began := Time.get_ticks_usec()
	var last := began
	var start := child.position
	var furthest := 0.0
	for segment in 24:
		var action := "move_back" if segment % 2 == 0 else "move_forward"
		Input.action_press(action)
		for tick in 30:
			await physics_frame
			var now := Time.get_ticks_usec()
			gaps.append(now - last)
			if now - last > 50000:
				slow += 1
			last = now
			furthest = maxf(furthest, child.position.distance_to(start))
		Input.action_release(action)
	gaps.sort()
	var duration := (last - began) / 1000000.0
	print("Physics callbacks: %d in %.3f s, median %.2f ms, p95 %.2f ms, max %.2f ms, gaps above 50 ms: %d" % [
			gaps.size(), duration, gaps[gaps.size() >> 1] / 1000.0, gaps[ceili(gaps.size() * 0.95) - 1] / 1000.0, gaps[-1] / 1000.0, slow])
	if duration < 0.9 * gaps.size() / Engine.physics_ticks_per_second:
		_fail("Pacing needs real time. Remove --fixed-fps.")
		return false
	if not child.is_on_floor() or furthest < 0.5:
		_fail("Could not walk back and forth across the courtyard floor")
		return false
	return true
