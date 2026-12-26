extends SceneTree
const Review := preload("res://scripts/world/landmarks/review.gd")
const Passage := preload("res://scripts/world/landmarks/passage.gd")
var game := Review.new()
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(condition: bool, detail: String) -> void:
	if not condition:
		failures += 1
		push_error(detail)


func use() -> void:
	var action := InputEventAction.new()
	action.action = "use"
	action.pressed = true
	game._unhandled_input(action)


func walk(x: float, z: float) -> void:
	var target := Vector2(x, z)
	Input.action_press("move_forward")
	for tick in 3200:
		var p := game.child.position
		var distance := target - Vector2(p.x, p.z)
		if distance.length() < 0.15:
			break
		game.child.yaw = atan2(-distance.x, -distance.y)
		await physics_frame
	Input.action_release("move_forward")
	for tick in 24:
		await physics_frame
	var pos := game.child.position
	check(
		Vector2(pos.x, pos.z).distance_to(target) < 0.45 and game.child.is_on_floor(),
		"Blocked at %s toward %s" % [pos, target]
	)


func run() -> void:
	for direction in [true, false]:
		var trip := Passage.new(direction)
		var seen := []
		var gap := false
		for tick in 241:
			trip.advance(0.1)
			var board := trip.passing()
			if seen.size() in [1, 2, 3] and board == "":
				gap = true
			if board != "" and not seen.has(board):
				seen.append(board)
		var expected := ["Atari", "Gurusar Sutlani", "Khasa", "Chheharta"]
		if not direction:
			expected.reverse()
		check(not gap, "Flicker between stations")
		check(seen == expected, "District sequence %s" % [seen])
		trip.coach.free()
		trip.free()
	root.add_child(game)
	# Begin beside the pavilion, without clipping the raised platform.
	game.child.place(Vector3(-12, -3.72, 294.5), 0)
	await walk(-44, 294.5)
	use()
	check(game.confirmed and not game.journey, "Confirm before boarding")
	await walk(-40, 294.5)
	check(not game.confirmed, "Walk away cancels offer")
	await walk(-44, 294.5)
	var clock := game.encounter.clock
	var start := clock.minute
	use()
	use()
	check(game.journey != null, "Travel started")
	if not game.journey:
		quit(1)
		return
	for i in 480:
		await physics_frame
	game.set_menu(true)
	var held := clock.minute
	var pos := game.journey.coach.position
	for i in 45:
		await physics_frame
	check(clock.minute == held and game.journey.coach.position == pos, "Pause suspends travel")
	game.set_menu(false)
	for i in 990:
		await physics_frame
		if not game.journey:
			break
	check(
		(
			game.current == 2
			and game.encounter.clock == clock
			and absf(clock.minute - start - 90) < 0.01
		),
		"Arrival time"
	)
	check(game.child.vehicle == null and game.child.can_move, "Player disembarked")
	await walk(-20.45, 70)
	await walk(1.44, 70)
	await walk(1.44, 7)
	await walk(1.44, 70)
	await walk(-20.45, 70)
	await walk(-21.5, 108)
	start = clock.minute
	use()
	use()
	check(game.journey != null, "Return started")
	use()
	check(
		game.current == 1 and not game.journey and absf(clock.minute - start - 90) < 0.01,
		"Skip preserves elapsed time"
	)
	await walk(-12, 294.5)
	print("Rail round trip failures: ", failures)
	quit(int(failures != 0))
