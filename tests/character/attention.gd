extends SceneTree
## godot --headless --path . --fixed-fps 60 --script res://tests/character/attention.gd
## Measure the painted figure's uniforms and the skeletal figure's actual
## modifier. These checks need no screenshot, chapter skip or saved game.

const Person := preload("res://scripts/world/person.gd")
const Cast := preload("res://scripts/cast/cast.gd")
const Face := preload("res://scripts/core/face.gd")

var passed := 0
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL ", label)


func _run() -> void:
	for fps in [30, 60, 120]:
		_response(fps)
	for asset: String in Face.LANDMARKS:
		_painted(asset)
	await _skeleton()
	print(passed, " character checks passed, ", failed, " failed")
	quit(1 if failed else 0)


func _response(fps: int) -> void:
	var face := Face.new()
	face.for_role("Mother")
	face.listen("ache", 3.5)
	var silent := true
	for i in 2 * fps:
		face.advance(1.0 / fps)
		silent = silent and face.expression.y == 0.0
		if i == roundi(0.5 * fps):
			_check(face.glance.y > 0.13 and face.inclination.y < 0.04, "eyes lower first at %s Hz" % fps)
		if i == fps:
			_check(face.inclination.y > 0.12, "chin follows at %s Hz" % fps)
	_check(silent and face.glance.length() < 0.002 and face.inclination.length() < 0.03,
			"listener meets the speaker's eye again, lips still")
	face.say("Your father asks every cart that comes in.", 3.5)
	face.advance(0.9)
	_check(face.glance.y > 0.1, "the speaker also looks down")
	face.release()
	face.advance(0.5)
	_check(face.glance.length() < 0.002 and face.inclination.length() < 0.002 and face.expression.y == 0.0,
			"skip releases both movements and stops the mouth")
	face.say("I’ve no idea. Somebody’s left two pairs of feet here.", 4.0)
	face.advance(1.6)
	_check(face.glance.is_zero_approx(), "Grandfather holds the first part of the joke")
	face.advance(0.95)
	_check(face.glance.y > 0.18 and face.inclination.y > 0.15, "he looks down at the feet")
	face.listen("still", 4.0)
	face.advance(2.55)
	_check(face.glance.is_zero_approx() and face.inclination.is_zero_approx(), "a listener never repeats the joke")
	face.say("I did. I'm the shopkeeper. You're Billo. We've got three cups.", 4.0)
	face.advance(0.9)
	var opening := face.inclination
	face.say("Is the shop open?", 2.0)
	face.advance(0.74)
	_check(opening.y < -0.08 and face.inclination.distance_to(opening * 0.56) < 0.001,
			"same gesture, smaller on the return")


func _painted(asset: String) -> void:
	var actor := Person.new("Test", asset)
	root.add_child(actor)
	actor.stand(Vector3(3, 0, -5), 52.0)
	var eyes := actor.eyes()
	var layer := actor._collider.collision_layer
	actor.gaze = actor.to_global(Vector3(0.0, actor.eye, 2.0))
	actor._process(2.0)
	var before := actor.facing()
	# The cue is to the side, while gameplay sight stays straight ahead.
	var mark := actor.to_global(Vector3(1.3, actor.eye, 1.5))
	actor.performance.cue(mark, 1.3)
	for i in 4:
		actor._process(1.0 / 60.0)
	var early: Vector4 = actor._parts[0].get_instance_shader_parameter(&"gesture")
	_check(early.z > 0.13 and early.z <= 0.331 and absf(early.w) <= 0.241,
			asset + " eyes turn first and stay inside their sockets")
	for i in 95:
		actor._process(1.0 / 60.0)
	_check(actor.performance.focus == null and actor.eyes() == eyes and actor.facing().is_equal_approx(before)
			and actor._collider.collision_layer == layer, asset + " sight and body unchanged after a cue")
	var doll := Node3D.new()
	root.add_child(doll)
	doll.position = mark
	actor.performance.cue(mark, 0.1, 0.0, doll)
	actor._process(0.15)
	_check(actor.performance.focus == mark + Vector3.UP * 0.13, asset + " follows through to the next mark")
	doll.free()
	actor._process(0.05)
	_check(actor.performance.focus == null, asset + " releases the removed object")
	actor.free()


func _skeleton() -> void:
	var actor := Person.new("Little sister", "girl")
	root.add_child(actor)
	var rig := Cast.attach(actor)
	_check(rig.wearing(), "seated skeletal figure attached")
	if rig.wearing():
		actor.gaze = Vector3(0.0, actor.eye, 2.0)
		for i in 60:
			await process_frame
		actor.performance.cue(Vector3(-1.3, actor.eye, 1.5), 1.2)
		for i in 4:
			await process_frame
		var early: Vector2 = rig.bearing._eyes
		_check(early.x < -0.12 and early.x >= -0.501, "skeletal eyes acquire the target")
		_check(actor.facing().is_equal_approx(Vector3.BACK), "the modifier leaves gameplay sight alone")
	actor.free()
