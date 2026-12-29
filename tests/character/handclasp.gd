extends "res://tests/run_tests.gd"
## Play the two nights from a save through the sister's answer. Run at 60 physics
## steps per second, with and without --rendering-method gl_compatibility.
const Clasp := preload("res://scripts/world/family/handclasp.gd")
const Figure := preload("res://scripts/cast/figure.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Text := preload("res://scripts/story/script_text.gd")


func _run() -> void:
	await process_frame
	RenderingServer.render_loop_enabled = false
	for home in [false, true]:
		_group = "home" if home else "door"
		_steps = 0
		var c: RefCounted = load(CHECKS).new(self)
		var key := "noise_passes" if home else "quiet_door"
		await c.start_game(c.night_with([key]))
		Settings.steady_view = home
		await c.robot.rest(2.4)
		await c.robot.tap(KEY_ENTER)
		await c.robot.until(func() -> bool: return c.main.at == c.PLAY, 5.0, "the night")
		await c.plays.father_asks()
		await c.plays.show(key)
		if home:
			await c.plays.until_dawn()
		else:
			await c.plays.quiet_door()
		await c.plays.answer("unknown", 140.0)
		await _sisters(c, not home)
		await c.end_game()
		_engine_errors()
	for i in 6:
		await process_frame
	_report()


func _sisters(c: RefCounted, accept: bool) -> void:
	var r: RefCounted = c.robot
	var s: Node = c.main.story
	var player: Node3D = s.player
	if not await r.until(func() -> bool: return s._ending._clasp != null, 60.0, "the offered hand"):
		return
	var clasp: Clasp = s._ending._clasp
	var acts := clasp.sister.performance
	var direction: Vector2 = Vector2(player.yaw, player.pitch)
	await r.rest(1.2)
	same(Vector2(player.yaw, player.pitch), direction, "no camera pull")
	check(not player.can_move and player.can_look, "free to look around while seated")
	check(c.main.hud.prompt_text.contains(s._ending._hand.words), "hold from the seated view")
	var camera: Camera3D = player.camera
	var prompt: Rect2 = c.main.hud._prompt.get_global_rect()
	for point: Vector3 in [clasp.sister.eyes(), clasp.to_global(acts.offered.origin)]:
		check(camera.is_position_in_frustum(point), "her face and hand start in view")
		check(not prompt.grow(12).has_point(camera.unproject_position(point)), "the prompt leaves them clear")
	near(acts.reaching, 1.0, .001, "the sleeve is raised")
	check(not clasp.hand.visible and not s.doings.held_hand, "the invitation waits for the player")
	await _contact(clasp, false)
	if accept:
		# The player can stop midway, or turn away before a hold completes.
		r.press(KEY_E)
		await r.rest(.76)
		near(clasp.reach, .5, .04, "a half-completed reach")
		check(clasp.hand.visible and not s.doings.held_hand, "a reach is not a reply")
		r.release(KEY_E)
		await r.rest(.52)
		check(not clasp.hand.visible and not s.doings.held_hand, "release early")
		r.press(KEY_E)
		await r.rest(.47)
		r.face(player.eyes() + player.camera.global_basis.z)
		await r.rest(.55)
		r.release(KEY_E)
		check(clasp.reach == 0 and not s.doings.held_hand, "looking away cancels a reach")
		r.face(clasp.to_global(acts.offered.origin))
		await r.rest(.15)
		check(c.main.hud.prompt_text.contains(s._ending._hand.words), "can aim at her fingers")
		r.press(KEY_E)
		await r.rest(1.40)
		check(not s.doings.held_hand, "no progress carried over")
		await r.rest(.26)
		r.release(KEY_E)
		check(s.doings.held_hand and clasp.hand.visible, "the original hold completes")
		check(acts.squeeze > .8, "she squeezes back")
		await _contact(clasp, true)
		await r.rest(1.55)
		var at := clasp.hand.global_position
		await r.tap(KEY_ESCAPE)
		var age := clasp._age
		await r.rest(.50)
		check(paused and is_equal_approx(age, clasp._age), "the gesture pauses with the story")
		await r.tap(KEY_ESCAPE)
		r.face(player.eyes() + player.camera.global_basis.z)
		await r.rest(.4)
		check(not paused and at.distance_to(clasp.hand.global_position) < .008, "the grip stays in the room")
		r.face(clasp.sister.eyes())
		await r.rest(.1)
		await _contact(clasp, true)
	if not await r.until(func() -> bool: return clasp._leaving >= .0, 85.0, "the noise recedes"):
		return
	if not accept:
		await r.rest(.49)
		check(clasp.hand.visible and clasp.reach < .05, "she reaches for Kiran's resting hand")
		await r.rest(.41)
		check(clasp.hand.position.distance_to(Clasp.LAP) < .001, "the two hands meet lower")
		await _contact(clasp, true)
		check(not s.doings.held_hand, "no reply credited")
	await r.rest(2.4)
	check(not is_instance_valid(clasp) and s._ending._clasp == null, "the sleeve and the hand are put away")
	check(acts.reaching == 0.0 and acts.squeeze == 0.0, "the seated pose is restored")
	same(s.doings.held_hand, accept, "the choice survives release")
	var words: String = Text.SISTER["held" if accept else "not_held"][0][1]
	check("\n".join(r.heard).contains(words), "the right line was spoken")


func _contact(clasp: Clasp, together: bool) -> void:
	var person := clasp.sister
	var at := person.performance.offered.origin
	if together:
		check(clasp.hand.visible and clasp.hand.position.distance_to(at) < .002, "Kiran's hand meets the offered palm")
	if person._holder.visible:
		var elbow := clasp._arm.elbow
		var wrist := clasp._arm.hand
		var finger: Vector4 = person._parts[0].get_instance_shader_parameter(&"wrist_l")
		var knuckle := wrist + Quaternion(finger.x, finger.y, finger.z, finger.w) * (Clasp.KNUCKLE - Clasp.WRIST)
		check(elbow.is_finite() and knuckle.distance_to(at) < .008, "the painted fingers reach")
		return
	for child in person.get_children():
		if child is Figure and child.wearing():
			var s: Skeleton3D = child._skeleton
			await child.bearing.modification_processed
			var knuckle := s.get_bone_global_pose(s.find_bone("f31.L")).origin
			check(person.to_local(s.to_global(knuckle)).distance_to(at) < .008, "the skinned fingers reach")
			return
	check(false, "the sister has a figure")
