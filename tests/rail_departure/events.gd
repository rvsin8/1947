extends "res://tests/rail_departure/check.gd"
## Two longer runs with only keyboard and relative mouse events. Use a real
## display server. No direct aim, UI focus changes, accelerated waits, injected
## checkpoint or selection of a fact by the test.


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or args[0] not in ["alone", "missed"] or DisplayServer.get_name() == "headless" or resume != "":
		printerr("Use a windowed renderer and one of alone or missed, without a resume option")
		quit(2)
		return
	normal = true
	await super._run()


func _controls() -> void:
	r = Mouse.new(self, game)
	trip.robot = r
	trip.plays = Keys.new(r)


func _save_take() -> void:
	var mouse := r as Mouse
	print("INPUT ", mouse.presses, " key presses, ", mouse.turns, " relative mouse events before the whistle")
	check(mouse.presses > 10 and mouse.turns > 100, "played by keyboard and mouse events")


class Mouse extends Robot:
	var turns := 0
	var presses := 0

	func _send(key: Key, down: bool) -> void:
		if down:
			presses += 1
		super._send(key, down)

	func face(point: Vector3) -> void:
		var d: Vector3 = point - main.player.eyes()
		var yaw := atan2(-d.x, -d.z)
		var pitch := clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.3, 1.3)
		var delta := Vector2(wrapf(main.player.yaw - yaw, -PI, PI), main.player.pitch - pitch)
		if delta.length_squared() < 1e-12:
			return
		var e := InputEventMouseMotion.new()
		e.relative = tree.root.get_final_transform().basis_xform(delta / (0.0025 * Settings.mouse_speed))
		e.screen_relative = e.relative
		Input.parse_input_event(e)
		turns += 1

	func go(way: Array, reach := 0.22) -> bool:
		if not await until(func() -> bool: return main.player.can_move and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED,
				10.0, "mouse captured for walking"):
			return false
		press(KEY_W)
		for point: Vector2 in way:
			var point3 := Vector3(point.x, 0.0, point.y)
			var patience := 3.0 + _far(point3) / 0.55
			while _far(point3) > reach:
				point3.y = main.player.eyes().y
				face(point3)
				await step()
				patience -= STEP
				if patience <= 0.0:
					release(KEY_W)
					trouble("could not reach %s by mouse and keyboard from %s" % [point, at()])
					return false
		release(KEY_W)
		await step()
		return true


class Keys extends Plays:
	func tie(id: String) -> void:
		await r.until(func() -> bool: return not main.story.speaking, 20.0, "finished speaking to Mother")
		await r.tap(KEY_TAB)
		await r.rest(0.2)
		# Mother's address is the last thing heard, already selected by the game.
		var focus := main.get_viewport().gui_get_focus_owner() as Button
		if focus == null or focus.name != id:
			r.trouble("the third door was not selected when the cloth opened")
		else:
			await r.tap(KEY_R)
			await r.rest(0.2)
			if not main.story.knots.is_tied(id):
				r.trouble("the address did not tie")
		await r.tap(KEY_TAB)
		await r.rest(0.2)

	func answer(id: String, limit := 40.0) -> void:
		if not await r.until(func() -> bool: return main.story.reply != null, limit, "the woman's question"):
			return
		await r.rest(0.5)
		await r.tap(KEY_DOWN)
		await r.tap(KEY_DOWN)
		var focus := main.get_viewport().gui_get_focus_owner() as Button
		if focus == null or focus.name != "Say_" + id:
			r.trouble("the arrow keys did not reach the requested answer")
		await r.tap(KEY_E)
		await r.rest(0.2)
