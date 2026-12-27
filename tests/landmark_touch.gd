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
	root.size = Vector2i(640, 360) if "narrow" in OS.get_cmdline_user_args() else Vector2i(750, 331)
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
		var bounds := review.subtitle.get_global_rect()
		var low := review.touch.middle_of(Touch.BUTTONS[1])
		if (
			not root.get_visible_rect().encloses(bounds)
			or bounds.intersects(review.caption.get_global_rect())
			or bounds.end.x >= low.x - Touch.BUTTONS[1][4] * review.Lettering.grow
			or review.Lettering.grow < 1.4
		):
			push_error("Dialogue layout failed at %s with bounds %s" % [root.size, bounds])
			quit(1)
			return
		if "capture" in OS.get_cmdline_user_args():
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("/tmp/visit-%d.png" % i)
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
	review.set_menu(false)
	review.child.place(review.Passage.AMRITSAR + Vector3(2.5, 0.02, 0), 90)
	for i in 4:
		await physics_frame
	await tap(0)
	if not review.confirmed or review.journey:
		push_error("First tap must leave the child at the cart")
		quit(1)
		return
	await tap(0)
	if not review.journey or not review.touch.is_lit("use"):
		push_error("Second tap must start the journey")
		quit(1)
		return
	await tap(3)
	if not review.menu.visible or review.departures[0].visible:
		push_error("Transit pause should hide destination shortcuts")
		quit(1)
		return
	review.set_menu(false)
	for i in 4:
		await process_frame
	await tap(0)
	if review.journey or review.current != 1 or not review.child.can_move:
		push_error("Skip did not disembark in Lahore")
		quit(1)
		return
	print("Use, Pause, menu bounds and train controls passed at %s." % root.size)
	quit()
