extends SceneTree
const Review := preload("res://scripts/world/landmarks/review.gd")
const Encounter := preload("res://scripts/world/landmarks/encounter.gd")
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, detail: String) -> void:
	if not ok:
		push_error(detail)
		failures += 1


func run() -> void:
	var review := Review.new()
	root.add_child(review)
	for i in 3:
		review.visit(i)
		var event := review.encounter
		var first := event.host.global_position + Vector3.BACK
		var second := event.neighbour.global_position + Vector3.BACK
		check(event.prompt(second) == "", "Starting beside the wrong person")
		event.use(first)
		check(
			event.line == (Encounter.OPENING[i] if event.clock.minute < 485 else Encounter.LATE[i]),
			"Morning dialogue"
		)
		event.use(second)
		check(event.phase == Encounter.WALK, "Deliver message")
		review.set_menu(true)
		var stopped := event.clock.minute
		var standing := event.neighbour.global_position
		for tick in 6:
			await physics_frame
		check(
			event.clock.minute == stopped and event.neighbour.global_position == standing, "Pause"
		)
		review.set_menu(false)
		for tick in 900:
			await physics_frame
			if event.phase == Encounter.TOGETHER:
				break
		check(event.phase == Encounter.TOGETHER, "Arrival")
		event.use(first)
		check(event.line == Encounter.ENDING[i], "Reunion")
		var before := event.clock.minute
		event.use(first)
		event.use(first)
		check(is_equal_approx(event.clock.minute, before + 5), "Rest should cost five minutes once")
		var later := Encounter.new(i)
		root.add_child(later)
		later.advance(40)
		later.use(later.host.global_position + Vector3.BACK)
		check(later.line == Encounter.LATE[i], "Late greeting")
		later.free()
	for i in 3:
		review.visit(i)
		check(review.encounter.rested, "Visit lost progress")
	print("Encounter failures: ", failures)
	quit(int(failures != 0))
