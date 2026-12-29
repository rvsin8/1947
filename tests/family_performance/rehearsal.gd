extends SceneTree
## Jump to real chapters and place the child on marks, using the game's interactions.
## Run at --fixed-fps 60. Add --disable-render-loop and FAMILY_FRAMES=/absolute/path
## for stills. FAMILY_CLIPS=1 also writes contiguous sequences at 12 frames a second.

const Checks := preload("res://tests/checks.gd")
const Facts := preload("res://scripts/story/facts.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Text := preload("res://scripts/story/script_text.gd")

var test: Checks
var out := OS.get_environment("FAMILY_FRAMES")
var clips := OS.get_environment("FAMILY_CLIPS").split(",")
var failures := 0
var passed := 0
var traces: Array = []


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> bool:
	if not ok:
		print("FAIL ", label)
		failures += 1
	else:
		passed += 1
	return ok


func _run() -> void:
	test = Checks.new(self)
	if not out.is_empty():
		if DisplayServer.get_name() == "headless" or DirAccess.make_dir_recursive_absolute(out) != OK:
			push_error("FAMILY_FRAMES requires a real renderer and a writable path.")
			quit(2)
			return
		print(RenderingServer.get_current_rendering_method(), " ", RenderingServer.get_video_adapter_name(), " ", root.size)
	var args := OS.get_cmdline_user_args()
	if "cuts" in args:
		await _cuts()
	for part: String in ["left", "packed", "unknown", "known"]:
		if not args.is_empty() and not part in args:
			continue
		print("== ", part)
		await test.start_game()
		await test.jump("bundle" if part in ["left", "packed"] else "train")
		test.main.frame_watch.set_process(false)
		if OS.get_environment("FAMILY_LIGHT") == "1":
			Settings.picture = Settings.LIGHTEST
			Settings.apply(root)
		if await test.robot.until(func() -> bool: return test.main.player.can_move, 80.0, "chapter playable"):
			if part in ["left", "packed"]:
				await _doll(part == "packed")
			else:
				await _shoes(part == "known")
		await test.end_game()
	if traces.is_empty() and not "cuts" in args:
		check(false, "select left, packed, unknown or known")
	print("Gameplay trace ", JSON.stringify(traces).sha256_text())
	print(passed, " checks passed, ", failures, " failed")
	quit(1 if failures else 0)


func _mark(place: Vector3, subject: Vector3, low := false) -> void:
	test.robot.release(KEY_CTRL)
	test.main.player.place(place, 0)
	if low:
		test.robot.press(KEY_CTRL)
	await test.robot.rest(0.45)
	test.robot.face(subject)
	await test.robot.rest(0.08)
	check(absf(test.main.player.eye - (0.9 if low else 1.4)) < 0.004, "child eye line")


func _trace(place: String) -> void:
	var m := test.main
	var state: Array = [place, m.story.beat, m.story.doings.carried.duplicate()]
	for role: String in ["sister", "father", "mother", "grandfather"]:
		var p: Node3D = m.story.person(role)
		state.append([role, p.position, p.facing(), p.can_see(m.player.eyes(), m.player.crouching)])
	if m.story.morning != null:
		var home: RefCounted = m.story.morning.home
		state.append([home.to_save(), home.outcome(), home.sees("father", 20.0)])
	traces.append(state)


func _still(label: String) -> void:
	if out.is_empty():
		return
	var prefix := OS.get_environment("FAMILY_ONLY")
	if not prefix.is_empty() and not label.begins_with(prefix):
		return
	test.main.hud.visible = false
	RenderingServer.force_draw(false, 1.0 / 12.0)
	var image := root.get_texture().get_image()
	check(image != null and image.save_png(out.path_join(label + ".png")) == OK, label)
	test.main.hud.visible = true


func _watch(label: String, seconds: float) -> void:
	_trace(label)
	for i in roundi(seconds * 12):
		if i in [0, 5, 11, 17]:
			_acting(label, i)
		if "1" in clips or label in clips or i in [0, 5, 11, roundi(seconds * 12) - 1]:
			_still("%s_%03d" % [label, i])
		await test.robot.rest(5.0 / 60.0)


func _acting(label: String, frame: int) -> void:
	var m := test.main
	var sister: Node3D = m.story.person("sister")
	if not "performance" in sister:
		return  # Run unchanged against the base revision for the gameplay trace.
	var elder: Node3D = m.story.person("grandfather")
	var actor: RefCounted = sister.performance
	for role: String in ["sister", "grandfather", "mother", "father"]:
		var head: Vector2 = m.story.person(role).performance.head
		check(absf(head.x) <= 0.96 and absf(head.y) <= 0.49, role + " neck limits during " + label)
	if label.begins_with("pickup"):
		if frame == 0:
			check(actor._target == m.story.get_node("Packing")._things["doll"], "follow the actual doll")
		if frame == 11:
			check(actor._target == m.player, "follow through to the child")
	if label == "returned":
		if frame == 5:
			check(actor.head.y > 0.30 and actor.shoulders.y > 0.05, "attention stays low on return")
		if frame == 17:
			check(actor._target == null, "no repeated appeal")
	if frame != 5:
		return
	match label:
		"commit_false":
			check(actor.shoulders.y > 0.14 and actor.head.y > 0.35, "angle toward the left doll")
		"commit_true":
			check(actor._target != null and actor._target.name == "bundle", "settle toward the bundle")
		"reply_false":
			check(elder.performance.head.y > 0.21, "acknowledge the pair")
		"reply_true":
			check(elder.performance._target == m.player, "hold the child's gaze")
		"rise":
			check(elder.performance.shoulders.y > 0.11, "weight forward before standing")
		"walk", "rush":
			var mother: Node3D = m.story.person("mother")
			check(mother.performance.crossing and actor.crossing, "family cadence engaged")
			var knot: Node3D = mother._carried["bundle"]
			check(absf(knot.position.x - mother._holder.position.x) < 0.12, "bundle stays over the arm")


func _doll(packed: bool) -> void:
	var m := test.main
	var pack: Node = m.story.get_node("Packing")
	var sister: Node3D = m.story.person("sister")
	var doll: Node3D = pack._things["doll"]
	var focus := Vector3(2.85, 0.36, 0.37)
	await _mark(Vector3(1.5, 0, 1.15), focus, not packed)
	_still("seated_%s" % packed)
	await test.robot.use("take_doll")
	check(pack.held == "doll" and doll.get_parent() == m.player.camera, "doll held")
	test.robot.face(focus)
	await _watch("pickup_%s" % packed, 2.0)
	await test.robot.until(func() -> bool: return not m.story.speaking, 12, "doll spoken for")
	if not packed:
		await test.robot.use("back_doll")
		test.robot.face(focus)
		check(pack.held == "" and doll.get_parent() == pack, "put back")
		await _watch("returned", 1.5)
		await test.robot.use("take_doll")
	await _mark(Vector3(-1.25, 0, -0.85), Vector3(-2.25, 0.48, -1.6))
	await test.robot.use("lay")
	check(m.story.doings.carried == ["doll"], "packed")
	await test.robot.rest(0.8)
	_still("cloth_%s" % packed)
	if not packed:
		await test.robot.use("out")
		check(pack.held == "doll" and m.story.doings.carried.is_empty(), "removed from bundle")
		await _mark(Vector3(1.5, 0, 1.15), focus, true)
		await test.robot.use("back_doll")
	# Arrange the other possessions directly so we can test both confirmations.
	for id: String in (["key", "papers"] if packed else ["key", "papers", "pot"]):
		pack._hold(id)
		await pack._lay_down()
	await _mark(Vector3(0.60, 0, -0.65), focus)
	await test.robot.use("done")
	test.robot.face(focus)
	if not packed:
		await test.robot.until(func() -> bool: return m.hud.spoken.contains(Text.LEFT_BEHIND["doll"][1]), 40, "sister speaks")
	await _watch("commit_%s" % packed, 2.0)
	check(sister.visible and m.story.doings.carried.has("doll") == packed, "final decision")


func _shoes(known: bool) -> void:
	var m := test.main
	var morning: Node = m.story.morning
	var elder: Node3D = m.story.person("grandfather")
	if known:
		m.story.knots.hear("he_stays", Facts.Part.WHAT, Facts.JULY)
	var spot := Vector3(2.52, 0.20, -1.70)
	await _mark(Vector3(1.08, 0, -0.55), spot)
	if not known:
		_still("search_high")
	await test.robot.use("shoes")
	check(not morning.has_shoes and m.stage.shoes.visible, "shoes need a low search")
	if "_offered" in morning:
		check(not is_instance_valid(morning._offered), "no early view of the offered shoes")
	await _mark(Vector3(1.08, 0, -0.55), spot, true)
	if not known:
		_still("search_low")
	await test.robot.use("shoes")
	check(morning.has_shoes and not m.stage.shoes.visible, "shoes found")
	await test.robot.until(func() -> bool: return not m.story.speaking, 15, "search over")
	await _mark(Vector3(3.90, 0, 0.05), elder.eyes(), not known)
	await test.robot.use("grandfather")
	if not check(m.story.reply != null, "shoe reply available"):
		return
	m.story.reply.said.emit("found")
	await test.robot.until(func() -> bool: return m.hud.spoken.contains("I walk slowly" if known else "So you have"), 30, "Grandfather replies")
	if "_offered" in morning:
		check(morning._offered.get_parent() == m.player.camera and morning._offered.visible, "the found pair in hand")
	await _watch("reply_%s" % known, 2.0)
	if known:
		await test.robot.until(func() -> bool: return m.hud.spoken.contains("who gets tired first"), 35, "rise begins")
		await _watch("rise", 5.0)
	await test.robot.until(func() -> bool: return not m.story.speaking, 12, "reply done")
	check(elder.seated != known, "only rises if understood")
	if "_offered" in morning:
		check(not is_instance_valid(morning._offered) or morning._offered.is_queued_for_deletion(), "offer ends with the reply")
	check(m.story.knots.knows("he_stays", Facts.Part.WHAT) == known, "no knowledge by proximity")
	_trace("after_%s" % known)
	if not known:
		await _walk(morning)


func _walk(morning: Node) -> void:
	# Stage the existing departure actions, then let the unmodified clock and paths run.
	var home: RefCounted = morning.home
	home.tell_father()
	home.begin("father", "ahead")
	home.begin("mother", "goes")
	await _mark(Vector3(-7.8, -0.12, 29.8), Vector3(-8.65, 0.96, 24.0), true)
	morning.clock.rush = 5.0
	await test.robot.until(func() -> bool: return home.people["mother"].position.z > 22.0, 12.0, "road")
	morning.clock.rush = 1.0
	await _watch("walk", 3.0)
	morning.clock.rush = 5.0
	await _watch("rush", 0.65)
	_trace("rush_end")


## Additional interruption checks, run separately from the paired gameplay trace.
func _cuts() -> void:
	await test.start_game()
	await test.jump("train")
	var m := test.main
	var r := test.robot
	await r.until(func() -> bool: return m.player.can_move, 80, "awake")
	await _mark(Vector3(1.08, 0, -0.55), Vector3(2.52, 0.20, -1.70), true)
	await r.use("shoes")
	await r.until(func() -> bool: return not m.story.speaking, 15, "search done")
	var elder: Node3D = m.story.person("grandfather")
	await _mark(Vector3(3.90, 0, 0.05), elder.eyes())
	for cut: String in ["skip", "chapter"]:
		await r.use("grandfather")
		m.story.reply.said.emit("found")
		await r.until(func() -> bool: return m.hud.spoken.contains("So you have"), 15, "answer begins")
		await r.rest(0.35)
		var pair: Node3D = m.story.morning._offered
		check(is_instance_valid(pair) and pair.visible, "pair present before " + cut)
		if cut == "skip":
			await r.tap(KEY_E)
			await r.rest(0.15)
			check(not m.story.speaking and elder.performance._target == null, "skip releases the cue")
		else:
			await test.jump("bundle")
		check(not is_instance_valid(pair), "pair cleared on " + cut)
	await r.until(func() -> bool: return m.player.can_move, 80, "packing")
	var pack: Node = m.story.get_node("Packing")
	var sister: Node3D = m.story.person("sister")
	var doll: Node3D = pack._things["doll"]
	var start := doll.position
	pack._hold("doll")
	await r.rest(0.15)
	var grip: Node3D = pack._grip
	check(grip._hand.visible and m.hud._doll, "keep the seam clear of the line")
	check(grip._lower.global_basis.y.length() < 0.27 and grip._upper.global_basis.y.length() < 0.27,
			"picking up a distant doll does not stretch the arms")
	pack._put_back()
	await r.rest(0.55)
	check(doll.position == start and doll.get_parent() == pack, "mid-lift reversal returns the keepsake")
	check(not grip._hand.visible and not grip.is_processing() and not m.hud._doll,
			"wrist and sleeve leave the doll once it reaches the floor")
	sister.wear("girl_up")
	check(sister.performance.seat_turn == 0.0 and sister.performance._target == null, "swap clears the seated pose")
	pack._hold("doll", true)
	await r.rest(0.15)
	check(grip._hand.visible and grip == pack._grip and grip.transform == Transform3D.IDENTITY,
			"restoring a held doll leaves just one sleeve, with the seam already in sight")
	await test.jump("radio")
	check(not is_instance_valid(doll) and not m.hud._doll, "held doll cleared across chapters")
	await test.end_game()
