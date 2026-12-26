extends SceneTree
const Review := preload("res://scripts/world/landmarks/review.gd")


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var review := Review.new()
	root.add_child(review)
	for i in [0, 1, 2, 0]:
		var key := InputEventKey.new()
		key.keycode = KEY_1 + i
		key.pressed = true
		review._unhandled_input(key)
		await physics_frame
		Input.action_press("move_forward")
		for tick in 120:
			await physics_frame
		Input.action_release("move_forward")
		if (
			review.current != i
			or review.child.position.z > Review.STARTS[i].z - 4
			or not review.child.is_on_floor()
		):
			push_error(
				"Review movement failed at %s: %s" % [Review.NAMES[i], review.child.position]
			)
			quit(1)
			return
	print("All three scenes load and the player walks from each starting point.")
	quit()
