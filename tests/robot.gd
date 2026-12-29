extends RefCounted
## Plays the game for the tests: presses real keys and walks the child through the real collisions.
## Only the mouse is replaced, by turning the child's eyes, because there is no mouse without a window.

const Captions := preload("res://scripts/core/caption_display.gd")
const Controls := preload("res://scripts/core/controls.gd")
const Reply := preload("res://scripts/ui/reply_view.gd")
const Solid := preload("res://scripts/world/solid.gd")

const STEP := 1.0 / 60.0

var tree: SceneTree
var main: Node
## What went wrong, in words.
var troubles: Array[String] = []
## Every caption shown, in order.
var heard: Array[String] = []

var _last := ""
var _last_question := 0
var _steps := 0
## Who has already been noted for walking through something.
var _ghosts: Array[String] = []
var _below_ground := false


func _init(t: SceneTree, m: Node) -> void:
	tree = t
	main = m


func trouble(words: String) -> void:
	troubles.append(words)
	print("    TROUBLE: ", words)


## Lets the game run on for some seconds of its own time.
func rest(seconds: float) -> void:
	for i in ceili(seconds / STEP):
		await step()


func step() -> void:
	await tree.physics_frame
	if main.hud != null and main.hud.spoken != _last:
		_last = main.hud.spoken
		if _last != "":
			heard.append(_last)
			if main.hud._speaker != "" and main.hud.original != "":
				_check_reading(main.hud.original)
	if main.story != null and is_instance_valid(main.story.reply):
		var answer: Reply = main.story.reply
		if answer.get_instance_id() != _last_question:
			_last_question = answer.get_instance_id()
			# The letter, needlework and account book have their own views.
			if answer.get_script() == Reply:
				for option: Array in answer.lines:
					_check_reading(option[1])
	_steps += 1
	if _steps % 6 == 0:
		_look_for_ghosts()


## Also catch words assembled by the story itself, even if the static
## reading list does not yet know how the new scene is put together.
func _check_reading(words: String) -> void:
	if not Captions.Punjabi.LINES.has(words) and Captions.ClockSpeech.readings(words).is_empty():
		trouble("missing Punjabi reading for " + words)


## Nobody walks through a wall, whatever the child does.
func _look_for_ghosts() -> void:
	if main.story == null or not main.player.is_inside_tree():
		return
	if at().y < -0.48 and not _below_ground:
		_below_ground = true
		trouble("the child fell below ground at "+str(at())+" during "+main.story.beat)
	var space: PhysicsDirectSpaceState3D = main.player.get_world_3d().direct_space_state
	for role: String in main.story.people:
		var who: Node3D = main.story.person(role)
		if not who.visible or role in _ghosts:
			continue
		var spot := PhysicsPointQueryParameters3D.new()
		spot.position = who.global_position + Vector3(0, 1.0, 0)
		spot.collision_mask = Solid.Layer.WORLD
		if not space.intersect_point(spot, 1).is_empty():
			_ghosts.append(role)
			trouble("%s stands inside a wall at (%.2f, %.2f) in the part “%s”" % [role, who.global_position.x, who.global_position.z, main.story.beat])


## Waits for something, at most `limit` seconds of the game's time.
func until(ask: Callable, limit: float, what: String) -> bool:
	for i in ceili(limit / STEP):
		if ask.call():
			return true
		await step()
	if ask.call():
		return true
	trouble("waited %.0f s in vain: %s" % [limit, what])
	return false


func press(key: Key) -> void:
	_send(key, true)


func release(key: Key) -> void:
	_send(key, false)


func tap(key: Key) -> void:
	press(key)
	await step()
	await step()
	release(key)
	await step()
	await step()


## The web page reserves Ctrl. Use the actual toggle there and the
## hold binding on desktop. Repeated calls should never stand the child
## up just as she reaches the person she came to listen to.
func go_low(down: bool) -> void:
	if Controls.in_browser:
		if main.player.crouching != down:
			await tap(KEY_C)
	elif down:
		press(KEY_CTRL)
	else:
		release(KEY_CTRL)


func _send(key: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = key
	e.physical_keycode = key
	e.pressed = down
	Input.parse_input_event(e)


## Presses and lets go of a button on a gamepad.
func button(index: JoyButton) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = index
		e.pressed = down
		Input.parse_input_event(e)
		await step()
		await step()


## Pushes a stick; 0 lets it go.
func stick(axis: JoyAxis, push: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = push
	Input.parse_input_event(e)


## Puts a finger down on the window, or lifts it. Places are those of the interface.
func finger(index: int, place: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = tree.root.get_final_transform() * place
	e.pressed = down
	Input.parse_input_event(e)


func slide(index: int, from: Vector2, to: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = tree.root.get_final_transform() * to
	e.relative = tree.root.get_final_transform().basis_xform(to - from)
	Input.parse_input_event(e)


func touch(place: Vector2) -> void:
	for down: bool in [true, false]:
		finger(0 if not down or main.touch._walker != 0 else 3, place, down)
		await step()
		await step()


func touch_on(what: Control) -> void:
	if what != null:
		await touch(what.get_global_rect().get_center())


func at() -> Vector3:
	return main.player.global_position


func face(point: Vector3) -> void:
	var way: Vector3 = point - main.player.eyes()
	main.player.yaw = atan2(-way.x, -way.z)
	main.player.pitch = clampf(atan2(way.y, Vector2(way.x, way.z).length()), -1.3, 1.3)


## Walks from point to point (x, z). `false`, with a note of where, if the way is blocked.
func go(way: Array, reach := 0.22) -> bool:
	var fine := true
	press(KEY_W)
	for p: Vector2 in way:
		var left := Vector2(at().x, at().z).distance_to(p)
		var patience := 3.0 + left / 0.55
		while left > reach:
			if not main.player.can_move:
				release(KEY_W)
				await until(func() -> bool: return main.player.can_move, 60.0, "being able to walk again")
				press(KEY_W)
			main.player.yaw = atan2(-(p.x - at().x), -(p.y - at().z))
			main.player.pitch = 0.0
			await step()
			patience -= STEP
			left = Vector2(at().x, at().z).distance_to(p)
			if patience <= 0.0:
				trouble("cannot walk to (%.1f, %.1f): stuck at (%.2f, %.2f)" % [p.x, p.y, at().x, at().z])
				fine = false
				break
	release(KEY_W)
	await step()
	return fine


## Stays two to three metres behind somebody, on the same path, until `over` says so.
func follow(who: Node3D, over: Callable, limit: float, what: String) -> bool:
	var trail: Array[Vector3] = [who.global_position]
	var walks := false
	for i in ceili(limit / STEP):
		if over.call():
			release(KEY_W)
			return true
		if trail[-1].distance_to(who.global_position) > 0.3:
			trail.append(who.global_position)
		while trail.size() > 1 and _far(trail[0]) < 0.4:
			trail.remove_at(0)
		main.player.yaw = atan2(-(trail[0].x - at().x), -(trail[0].z - at().z))
		main.player.pitch = 0.0
		var goes := _far(who.global_position) > (2.3 if walks else 2.9)
		if goes != walks:
			walks = goes
			_send(KEY_W, walks)
		await step()
	release(KEY_W)
	trouble("followed for %.0f s in vain: %s" % [limit, what])
	return false


func _far(point: Vector3) -> float:
	return Vector2(point.x - at().x, point.z - at().z).length()


## Looks at a spot until the game offers it, then presses or holds E until it is done.
func use(id: String, limit := 12.0) -> bool:
	var left := limit
	var found := func() -> RefCounted:
		for s: RefCounted in main.story.spots:
			if s.id == id:
				return s
		return null
	while left > 0.0:
		var spot: RefCounted = found.call()
		if spot == null:
			return true
		face(spot.place())
		await step()
		await step()
		if main.hud.prompt_text.contains(spot.words) and (not spot.low or main.player.crouching):
			press(KEY_E)
			await rest(spot.hold + 0.2 if spot.hold > 0.0 else 0.05)
			release(KEY_E)
			await rest(0.1)
			return true
		left -= STEP * 2.0
	trouble("the game never offered “%s” at (%.1f, %.1f); it said “%s”" % [id, at().x, at().z, main.hud.prompt_text])
	return false
