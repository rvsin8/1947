extends "res://tests/run_tests.gd"
## Godot 4.8 after import, from the game root:
## godot --headless --fixed-fps 60 --script res://tests/rail_departure/outcomes.gd
##
## Schedule simulations. Start through the cover's
## morning signal. Inject choices and child positions, then step Morning._tick
## through the real train, crowd and family schedules until the departure.
## Never set an outcome, a boarding flag or a family member's position.
## Uses the existing test runner's logger, watchdog and isolated save paths.

const Morning := preload("res://scripts/story/morning.gd")
const MorningText := preload("res://scripts/story/morning_text.gd")
const SaveGame := preload("res://scripts/core/save_game.gd")
const Station := preload("res://scripts/world/rail/station.gd")
const Train := preload("res://scripts/world/rail/train.gd")
const FAMILY := ["father", "mother", "sister", "grandfather"]
const RIDERS := {
	"five": ["father", "mother", "sister", "grandfather"],
	"four": ["father", "mother", "sister"],
	"two": ["mother", "sister"],
	"found": ["father", "mother", "sister"],
	"alone": [], "with_him": ["grandfather"], "missed": [],
}
const EIGHT := 8 * 60
var game: Node


func _run() -> void:
	await process_frame
	var checks: RefCounted = load(CHECKS).new(self)
	await checks.start_game()
	game = checks.main
	# These simulations advance 13 minutes in a handful of frames. The sound
	# dispatch log is real. Skip playback so the dummy mixer never has to
	# process the whole morning as one enormous burst of simultaneous sounds.
	while not game.sounds.is_ready():
		await process_frame
	game.sounds.streams.clear()
	game.audio.set_process(false)
	for channel in game.audio.get_children():
		if channel is AudioStreamPlayer:
			channel.stop()
	same(Train.COMES, EIGHT + 8, "scheduled arrival")
	same(Train.LEAVES, EIGHT + 40, "scheduled departure")
	same(MorningText.ALL_ENDS.size(), RIDERS.size(), "all morning outcomes have fixtures")
	for which in MorningText.ALL_ENDS:
		_group = which
		_steps = 0
		if not check(RIDERS.has(which), "fixture exists for " + which):
			continue
		var before := failed.size()
		game.cover.morning.emit()
		var day: Morning = game.story.morning
		await day.awake
		await process_frame
		await _simulate(day, which)
		game._leave()
		await process_frame
		await process_frame
		for words in complaints.take():
			check(false, "engine: " + words)
		print("Simulated ", which, ": ", "PASS" if before == failed.size() else "FAIL")
	await checks.end_game()
	for words in complaints.take():
		check(false, "engine: " + words)
	_report()


## Quarter-second chunks of motion, or fivefold speed on the missed trip.
## Stay near Grandfather when he needs company on the way to the platform.
func _to(day: Morning, target: float, escort := false) -> void:
	for i in 5000:
		var remaining := (target - day.clock.minute) * day.clock.pace / day.clock.rush
		if remaining < 0.000001:
			return
		if escort and day.home.doing["grandfather"] in ["walks", "rests"]:
			game.player.position = game.story.person("grandfather").position + Vector3.RIGHT
		day._tick(minf(remaining, 0.25))
	check(false, "schedule stalled on the way to minute %s" % target)


func _barriers(day: Morning, stopped: bool) -> void:
	same(day.train.standing, stopped, "train at rest")
	same(day.station._doorway.size(), 2, "two ways into the family carriage")
	var space := day.station.get_world_3d().direct_space_state
	for which in 2:
		var step := Train.door(Train.OURS, which)
		for offset: float in [-1.0, 0.0, 1.0]:
			var at := Vector3(step.x + offset, Station.FLOOR + 0.6, Station.EDGE)
			var ray := PhysicsRayQueryParameters3D.create(at + Vector3.FORWARD, at + Vector3.BACK, Station.EDGE_LAYER)
			same(space.intersect_ray(ray).is_empty(), stopped and offset == 0.0,
					"edge crossing at door %d, offset %.1f" % [which, offset])
	check(not day.train._floor.is_empty(), "carriage has collision geometry")
	check(day.train._floor.all(func(body: StaticBody3D) -> bool:
		return (body.collision_layer != 0) == stopped), "carriage floor and ramps")


func _resume_at_station(day: Morning) -> Morning:
	# Use an actual on-disk save and the cover's Continue signal.
	game.story._keep()
	var kept := SaveGame.read()
	var time := day.clock.minute
	var position: Vector3 = game.player.position
	var roles := day.home.doing.duplicate()
	same(kept.get("beat"), "train", "save points at this chapter")
	game._leave()
	await process_frame
	await process_frame
	check(game.cover.can_continue, "cover offers Continue")
	game.cover.continued.emit()
	var resumed: Morning = game.story.morning
	await resumed.awake
	await process_frame
	near(resumed.clock.minute, time, 0.01, "resumed time")
	same(resumed.home.doing, roles, "resumed household plans")
	check(game.player.position.distance_to(position) < 0.01, "resumed child position")
	_barriers(resumed, true)
	return resumed


func _simulate(day: Morning, which: String) -> void:
	var escort := which in ["five", "with_him"]
	var rides := which in ["five", "four", "alone", "with_him"]
	var step := Train.door(Train.OURS, 1)
	if which == "missed":
		var time := day.clock.minute
		game._pause()
		await process_frame
		await process_frame
		same(day.clock.minute, time, "pause freezes town time")
		game._resume()
		await process_frame
		await process_frame
		check(day.clock.minute > time, "resuming moves town time")
		day.clock.rush = 5.0
		var before := day.clock.minute
		day._tick(0.5)
		near(day.clock.minute - before, 2.5 / day.clock.pace, 0.00001, "fivefold acceleration")
	_to(day, 7 * 60 + 20)
	if which in ["five", "four", "two"]:
		day.home.said_with = "father"
		day.home.tell_father()
	if escort:
		day.home.begin("grandfather", "rises")
	_to(day, EIGHT + 7.9, escort)
	_barriers(day, false)
	game.sounds.played.clear()
	_to(day, EIGHT + 8.1, escort)
	_barriers(day, true)
	check("hiss" in game.sounds.played, "08:08 arrival cue")
	near(day.station.signal_arm.rotation_degrees.z, 0.0, 0.01, "signal at stop")
	_to(day, EIGHT + 12)
	if which in ["five", "four", "with_him"]:
		game.player.place(step + Vector3(0, 0, 0.75), 0)
	elif which == "found":
		# Late news separates Mother and Father across two carriages.
		_to(day, EIGHT + 28)
		day.home.tell_father()
	_to(day, EIGHT + 30.5)
	if which == "four":
		day = await _resume_at_station(day)
		near(day.station.signal_arm.rotation_degrees.z, 0.0, 0.01, "Continue before handbell keeps signal at stop")
	_to(day, EIGHT + 34.9)
	game.sounds.played.clear()
	_to(day, EIGHT + 35.1)
	check("handbell" in game.sounds.played, "08:35 handbell")
	near(day.station.signal_arm.rotation_degrees.z, -42.0, 0.01, "signal lowered")
	if which == "four":
		game.sounds.played.clear()
		day = await _resume_at_station(day)
		near(day.station.signal_arm.rotation_degrees.z, -42.0, 0.01, "Continue restores cleared signal after handbell")
		check("handbell" not in game.sounds.played, "Continue does not replay the handbell")
	_to(day, EIGHT + 38.9)
	game.sounds.played.clear()
	_to(day, EIGHT + 39.1)
	check("whistle" in game.sounds.played, "08:39 whistle")
	_to(day, EIGHT + 39.75)
	if which == "alone":
		game.player.place(step + Vector3(0, 0, 0.75), 0)
	elif which == "missed":
		# One foot on the step is still off the train.
		game.player.place(step - Vector3(0, 0, 0.25), 0)
	same(day.home.child_aboard(), rides, "child at departure")
	same(day.how, "", "no premature decision")
	var departures: Array[String] = []
	day.departed.connect(func(how: String) -> void: departures.append(how))
	_to(day, EIGHT + 40.1)
	_barriers(day, false)
	same(day.how, which, "authored departure")
	same(day.home.travelling, RIDERS[which], "relatives aboard")
	if which == "found":
		check(day.home.apart, "Mother boards a different carriage")
	same(game.player.vehicle == day.train, rides, "child carried by moving train")
	for role in FAMILY:
		same(game.story.person(role).get_parent() == day.train, role in RIDERS[which], role + " travels with train")
	if which == "missed":
		check(game.player.position.z < 52.3, "step cleared before train pulls away")
	else:
		var notes := day.notes_for_home()
		check(not notes.is_empty(), "the journey carries memories of the departure")
		for note in notes:
			check(not str(MorningText.AFTER.get(note, "")).is_empty(), "last-page text resolves for " + note)
	_to(day, EIGHT + 41)
	same(departures, [which], "one departure")
	check(day.train.gone > 0.0, "train departs in the right direction")
