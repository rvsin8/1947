extends SceneTree
const Review := preload("res://scripts/world/landmarks/review.gd")
const Touch := preload("res://scripts/ui/touch_controls.gd")
const Controls := preload("res://scripts/core/controls.gd")
var review := Review.new()


func _initialize() -> void:
	run.call_deferred()


func tap(button: int) -> void:
	for down in [true, false]:
		var e := InputEventScreenTouch.new()
		e.pressed = down
		e.position = root.get_final_transform() * review.touch.middle_of(Touch.BUTTONS[button])
		Input.parse_input_event(e)
		for i in 4:
			await process_frame


func run() -> void:
	root.size = Vector2i(750, 331)
	Controls.pad = Controls.TOUCH
	root.add_child(review)
	for i in 3:
		review.visit(i)
		review.child.place(review.encounter.host.global_position + Vector3.BACK, 0)
		for tick in 5:
			await physics_frame
		if (
			not review.touch.shown()
			or not review.touch.is_lit("use")
			or review.touch.is_offered("handkerchief")
		):
			push_error("Incorrect touch actions")
			quit(1)
			return
		await tap(0)
		if review.encounter.phase != review.Encounter.FIND:
			push_error("Touch failed to start dialogue")
			quit(1)
			return
		await tap(3)
		if not review.menu.visible or review.touch.shown():
			push_error("Pause failed")
			quit(1)
			return
		for button in review.menu.find_children("*", "Button", true, false):
			if not root.get_visible_rect().encloses(button.get_global_rect()):
				push_error("Off screen: " + button.name)
				quit(1)
				return
	print("Use, Pause and menu bounds passed for all visits at 750 x 331.")
	quit()
