extends Node3D
## Someone in the story: a dressed figure that can turn its head, walk along a path and see the
## child. What a person looks like comes from AssetFactory; what they say comes from the story.

const FamilyPerformance := preload("res://scripts/world/family/performance.gd")
const AssetFactory := preload("res://scripts/core/asset_factory.gd")
const Solid := preload("res://scripts/world/solid.gd")

signal arrived

## Every adult stands this tall. Some figures were modelled smaller or taller, with these heights.
const ADULT := 1.72
const MODELLED := {"mother": 1.60, "aunt": 1.55, "keeper": 1.70, "lampman": 1.74, "reader": 1.70}
## How far, and how wide to each side, a person notices a child; less so when the child is low.
const SIGHT_FAR := 9.0
const SIGHT_NEAR := 5.0
const SIGHT_WIDE := 52.0
const SIGHT_NARROW := 32.0

var role := ""
var figure := ""
## Height of the eyes above the feet.
var eye := 1.55
var seated := false
var walking := false
## What the head turns to: a Node3D, a Vector3, or null for straight ahead.
var gaze: Variant = null

var _holder: Node3D
var _size := 1.0
var _parts: Array[MeshInstance3D] = []
var _collider: StaticBody3D
var performance := FamilyPerformance.new()
var _look := Vector2.ZERO
var _glance := Vector2.ZERO
var _reply_to: Node3D
# Only the rendered head follows these small stresses. A line of dialogue must
# never change the sight cone used by a child hiding around a corner.
var _stresses := PackedVector2Array()
# Mouth corners, inner brow lift and brow tension, keyed before translation.
const EXPRESSIONS := {
	"Now I’ve found his.": Vector3(0.53, 0.21, 0),
	"You’ve got one little toe that sits on top of the next one.": Vector3(0.64, 0.18, 0),
	"They have named the day. They have not named the line.": Vector3(-0.2, 0.28, 0.6),
	"Nobody will have to move.": Vector3(0.16, -0.12, 0.22),
	"How can you know that?": Vector3(-0.28, 0.76, 0.5),
	"When I was young.": Vector3(0.38, 0.19, 0),
	"You are not young now.": Vector3(-0.1, -0.25, 0.54),
	"Not now. I want to hear this.": Vector3(-0.1, -0.36, 0.72),
	"Is there a man in the radio?": Vector3(0.27, 0.55, 0),
	"When I go down low, nobody sees me. Try it.": Vector3(0.65, 0.15, 0),
	"Look. When I go down low, nobody sees me.": Vector3(0.74, 0.18, 0),
	"Grandfather, where have we gone?": Vector3(0.48, 0.32, 0),
	"I’ve no idea. Somebody’s left two pairs of feet here.": Vector3(0.58, 0.14, 0),
	"Salt. Matches. Good.": Vector3(0.32, 0, 0),
	"You were gone a long time. What does the lane say?": Vector3(-0.2, 0.52, 0.48),
	"Not now, Father. Come.": Vector3(-0.2, -0.2, 0.66),
	"Then I will tell her that we are coming back.": Vector3(0.17, 0.43, 0),
	"Is it a noise, or is it people?": Vector3(-0.34, 0.88, 0.58),
	"Three minutes. Perhaps four.": Vector3(-0.26, 0.34, 0.48),
	"Then now we know how much that is.": Vector3(-0.12, 0.58, 0.25),
	"Your hand is cold.": Vector3(-0.2, 0.68, 0.26),
}
var _expression := Vector3.ZERO
var _pose := Vector3.ZERO
var _pose_time := 0.0
var _pose_end := 0.0
var _elapsed := 0.0
var _speech := Vector2.ZERO
var _voice := Mouth.new()
var _inflection := 0.0
var _blink := 0.0
var _until_blink := 0.0
var _blink_count := 0
var _path: Array[Vector3] = []
var _speed := 1.1
var _stride := 0.0
var _gait := 0.0
var _turn_to: Variant = null
var _goal: Variant = null
var _pace := 0.0
var _carried: Dictionary = {}
## Moved on by the town's clock (go_along), and how far the figure steps out of the child's way.
var _led := false
var _aside := 0.0


func _init(who: String = "", asset: String = "") -> void:
	role = who
	_until_blink = 1.0 + (who.hash() % 3000) * 0.001
	name = who.replace(" ", "")
	_collider = Solid.post(self, Vector3.ZERO, 0.24, 1.6, Solid.Layer.PEOPLE)
	if asset != "":
		wear(asset)


## Changes the figure, for example from sitting to standing.
func wear(asset: String) -> void:
	if asset == figure:
		return
	performance.reset()
	figure = asset
	if _holder != null:
		_holder.queue_free()
	for thing: Node3D in _carried.values():
		thing.queue_free()
	_carried.clear()
	_holder = AssetFactory.create(asset)
	_size = ADULT / float(MODELLED.get(asset, ADULT))
	_holder.scale = Vector3.ONE * _size
	add_child(_holder)
	_parts.clear()
	for part: MeshInstance3D in _holder.find_children("*", "MeshInstance3D", true, false):
		_parts.append(part)
		part.set_instance_shader_parameter(&"expression", _expression)
		part.set_instance_shader_parameter(&"speech", _speech)
		part.set_instance_shader_parameter(&"blink", _blink)
	var neck := _holder.find_child("Neck", true, false) as Node3D
	eye = ((neck.position.y if neck != null else 1.4) + 0.12) * _size
	seated = asset in ["elder", "girl", "carter"]
	_look = Vector2.ZERO
	_glance = Vector2.ZERO
	_show_pose()


## Puts something into a figure's hands. `spot` names a point in the figure, or gives one.
func carry(what: String, spot: Variant, params := {}, turn := Vector3.ZERO) -> Node3D:
	put_down(what)
	var settings := params.duplicate()
	settings["held"] = true
	var thing := AssetFactory.create(what, settings)
	var at := Vector3.ZERO
	if spot is Vector3:
		at = spot
	else:
		var mark := _holder.find_child(str(spot), true, false) as Node3D
		at = mark.position * _size if mark != null else Vector3(0, 1.0, 0.3)
	if what == "bundle":
		performance.grip = at
	thing.position = at
	thing.rotation_degrees = turn
	add_child(thing)
	_carried[what] = thing
	return thing


func lower_paper(progress: float) -> void:
	var angles := Vector2(1.20 * smoothstep(0.04, 0.83, progress), 1.08 * smoothstep(0.34, 1.0, progress))
	for part in _parts:
		part.set_instance_shader_parameter(&"lower_paper", angles)


func has_bundle() -> bool:
	return _carried.has("bundle")


func put_down(what: String) -> void:
	if _carried.has(what):
		(_carried[what] as Node3D).queue_free()
		_carried.erase(what)


func stand(at: Vector3, turn_deg: float) -> void:
	performance.reset()
	walking = false
	_led = false
	_aside = 0.0
	if _holder != null:
		_holder.position = Vector3.ZERO
	_path.clear()
	_turn_to = null
	_goal = null
	_pace = 0.0
	position = at
	rotation = Vector3(0, deg_to_rad(turn_deg), 0)
	_gait = 0.0
	_show_pose()


## Shows or hides the person, collider and all.
func be(here: bool) -> void:
	visible = here
	if not here:
		performance.reset()
		_show_pose()
	_collider.collision_layer = Solid.Layer.PEOPLE if here and not walking and not _led and not seated and _goal == null else 0


func eyes() -> Vector3:
	return global_position + Vector3(0, eye, 0)


## The way the face points on the ground, head turn included.
func facing() -> Vector3:
	var turn := global_rotation.y + _look.x
	return Vector3(sin(turn), 0, cos(turn))


## Walks from point to point, then emits `arrived`.
func walk(points: Array[Vector3], speed := 1.1) -> void:
	_path = points.duplicate()
	_led = false
	_goal = null
	_speed = speed
	walking = not _path.is_empty()
	_turn_to = null
	be(visible)


## Goes `metres` further along `way`, which is used up as it is walked; `seconds` is how long that took.
## For people who go by the town's clock: steps of any length come out at the same place.
func go_along(way: Array[Vector3], metres: float, seconds: float) -> void:
	if not _led:
		_led = true
		walking = false
		_path.clear()
		_goal = null
		_turn_to = null
		be(visible)
	var went := 0.0
	var ahead := Vector3.ZERO
	while metres > went and not way.is_empty():
		ahead = way[0] - position
		var left := ahead.length()
		if left <= metres - went + 0.001:
			position = way.pop_front()
			went += left
		else:
			position += ahead / left * (metres - went)
			went = metres
	if went > 0.0001 and Vector2(ahead.x, ahead.z).length() > 0.001:
		rotation.y = lerp_angle(rotation.y, atan2(ahead.x, ahead.z), 1.0 - exp(-seconds * 6.0))
	_pace = went / maxf(seconds, 0.001)
	_advance_step(went, _pace)


func _advance_step(went: float, speed: float) -> void:
	if figure in ["girl_up", "elder_up", "mother", "father"]:
		_stride += performance.step(figure, went, speed)
	else:
		_stride += went * PI / 0.62 * (1.4 / maxf(eye, 0.6))


## Has arrived, or stops for a moment.
func halt() -> void:
	if not _led:
		return
	_led = false
	_pace = 0.0
	be(visible)


## Makes room for the child on a narrow way: the figure steps to the side, its path stays where it is.
func give_way(to: Vector3, seconds: float) -> void:
	var want := 0.0
	if _led and is_inside_tree():
		var off := global_transform.affine_inverse() * to
		if absf(off.y) < 1.2 and off.z > -0.7 and off.z < 1.9 and absf(off.x) < 0.75:
			want = -0.62 if off.x >= 0.0 else 0.62
	_aside = lerpf(_aside, want, 1.0 - exp(-seconds * 4.0))
	_holder.position.x = _aside


## Turns the whole body, unhurried, to face a point.
func turn_to(at: Vector3) -> void:
	var way := at - global_position
	_turn_to = atan2(way.x, way.z)


## Keeps up with a point that moves along: called every step while following somebody.
func keep_up(at: Vector3) -> void:
	var began := _goal == null
	_goal = at
	if began:
		walking = false
		_led = false
		_path.clear()
		be(visible)


func can_see(point: Vector3, low: bool) -> bool:
	if not visible or not is_inside_tree():
		return false
	var from := eyes()
	var way := point - from
	var far := Vector2(way.x, way.z).length()
	if far > SIGHT_FAR * (0.62 if low else 1.0):
		return false
	var off := rad_to_deg(facing().angle_to(Vector3(way.x, 0, way.z))) if far > 0.05 else 0.0
	if off > (SIGHT_WIDE if far < SIGHT_NEAR else SIGHT_NARROW):
		return false
	var ray := PhysicsRayQueryParameters3D.create(from, point, Solid.SIGHT)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## Each pair holds the time and pitch of one gesture. Leave quiet passages
## between phrases. Questions lift the chin, a completed thought lets it drop.
func phrase(words: String, seconds: float) -> void:
	react(EXPRESSIONS.get(words, Vector3.ZERO), seconds)
	_stresses.clear()
	_elapsed = 0.0
	var span := minf(seconds, 0.6 + words.length() * 0.046)
	_voice.start(words, span)
	if words.is_empty():
		return
	# If a blink is due during the line, move it to a pause in speech.
	if _until_blink > 0.0 and _until_blink < span + 0.35:
		var pause := words.find(",")
		_until_blink = span * (pause + 1) / words.length() if pause > 3 else span
	var strength := 0.085 if role == "sister" else 0.060
	var last := -0.45
	for i in words.length():
		if words[i] not in [",", ".", "?", "!", "…"]:
			continue
		var peak := span * (i + 1) / words.length() - 0.22
		if peak - last < 0.52:
			continue
		var scale_by := -1.3 if words[i] == "?" else (0.55 if words[i] in [",", "…"] else 1.0)
		_stresses.append(Vector2(peak, strength * scale_by))
		last = peak


## A silent articulation guide for the wordless murmur. Key times follow the
## caption, with extra room to close the mouth on stops and punctuation.
class Mouth:
	var shapes := PackedVector3Array()
	var _shape_index := 0

	func start(words: String, span: float) -> void:
		shapes.clear()
		_shape_index = 0
		if words.is_empty() or span <= 0.0:
			return
		shapes.append(Vector3.ZERO)
		var time := 0.0
		for letter in words.to_lower():
			var pose := Vector2(0.23, 0.0)
			var length := 0.8
			if letter in "aāਅਆ":
				pose = Vector2(0.97, 0.0)
				length = 1.55
			elif letter in "ouūōਓਉਊ":
				pose = Vector2(0.62, 0.9)
				length = 1.5
			elif letter in "eiīēy":
				pose = Vector2(0.48, 0.0)
				length = 1.25
			elif letter in "bmp":
				pose = Vector2.ZERO
				length = 1.15
			elif letter in ".!?,…—":
				pose = Vector2.ZERO
				length = 2.8
			elif letter == " ":
				pose = Vector2.ZERO
				length = 0.55
			time += length
			shapes.append(Vector3(time, pose.x, pose.y))
		shapes.append(Vector3(time + 1.0, 0, 0))
		for i in shapes.size():
			shapes[i].x *= span / (time + 1.0)


	func sample(_elapsed: float, delta: float, previous: Vector2) -> Vector2:
		var aim := Vector2.ZERO
		if not shapes.is_empty():
			while _shape_index + 1 < shapes.size() and shapes[_shape_index + 1].x <= _elapsed:
				_shape_index += 1
			if _shape_index + 1 == shapes.size():
				shapes.clear()
			else:
				var a := shapes[_shape_index]
				var b := shapes[_shape_index + 1]
				aim = Vector2(a.y, a.z).lerp(Vector2(b.y, b.z), smoothstep(a.x, b.x, _elapsed))
		var value := previous.lerp(aim, 1.0 - exp(-delta * 32.0))
		return Vector2.ZERO if value.length_squared() < 0.00001 else value


func _mouth(delta: float) -> void:
	_speech = _voice.sample(_elapsed, delta, _speech)
	for part in _parts:
		part.set_instance_shader_parameter(&"speech", _speech)


func _eyes_at_rest(delta: float) -> void:
	_until_blink -= delta
	if _until_blink > 0.0:
		return
	var elapsed := -_until_blink
	_blink = smoothstep(0.0, 0.075, elapsed) * (1.0 - smoothstep(0.10, 0.245, elapsed))
	if elapsed >= 0.245:
		_blink_count += 1
		# Independent of the random choices made by the station and household.
		_until_blink = 2.45 + (hash([role, _blink_count]) % 3600) * 0.001
	for part in _parts:
		part.set_instance_shader_parameter(&"blink", _blink)


func react(pose: Vector3, seconds: float, delay := 0.0) -> void:
	_pose = pose
	_pose_time = -delay
	_pose_end = seconds - delay


func _process(delta: float) -> void:
	if _pose != Vector3.ZERO or _expression != Vector3.ZERO:
		_pose_time += delta
		if _pose_time >= _pose_end:
			_pose = Vector3.ZERO
		var target := _pose if _pose_time > 0.0 else Vector3.ZERO
		var next := _expression.move_toward(target, delta * 2.45)
		if next != _expression:
			_expression = next
			for part in _parts:
				part.set_instance_shader_parameter(&"expression", _expression)

	if visible:
		_eyes_at_rest(delta)
	_elapsed += delta
	if not _voice.shapes.is_empty() or _speech != Vector2.ZERO:
		_mouth(delta)
	if not _stresses.is_empty() or _inflection != 0.0:
		var target := 0.0
		for beat in _stresses:
			var distance := _elapsed - beat.x
			var width := 0.21 if distance < 0.0 else 0.32
			target += beat.y * (1.0 - smoothstep(0.0, width, absf(distance)))
		_inflection = move_toward(_inflection, target, delta * 0.9)
		if not _stresses.is_empty() and _elapsed > _stresses[-1].x + 0.33:
			_stresses.clear()
	if walking:
		_walk_on(delta)
	elif _goal != null:
		_keep_up(delta)
	elif _turn_to != null:
		var left := wrapf(float(_turn_to) - rotation.y, -PI, PI)
		rotation.y += clampf(left, -delta * 2.4, delta * 2.4)
		if absf(left) < 0.02:
			_turn_to = null
	# Family step length already responds to pace. Scaling the same step
	# twice would drag a planted foot along the ground at a slow walk.
	var full_step := walking or (performance.crossing and _pace > 0.02)
	_gait = move_toward(_gait, 1.0 if full_step else clampf(_pace / 1.1, 0.0, 1.0), delta * 3.5)
	var want := Vector2.ZERO
	var at: Variant = gaze
	if at is Node3D and is_instance_valid(at):
		at = (at as Node3D).call("eyes") if (at as Node3D).has_method("eyes") else (at as Node3D).global_position
	if at is Vector3 and is_inside_tree():
		var way: Vector3 = (at as Vector3) - eyes()
		var side := wrapf(atan2(way.x, way.z) - global_rotation.y, -PI, PI)
		if absf(side) < 2.3:
			want = Vector2(clampf(side, -0.95, 0.95), clampf(-atan2(way.y, Vector2(way.x, way.z).length()), -0.35, 0.45))
	_look = _look.lerp(want, 1.0 - exp(-delta * 4.0))
	if visible and is_inside_tree():
		performance.advance(delta, eyes(), global_rotation.y, _look, gaze)
	# Eyes lead the slower turn and compensate for a small nod. They never
	# enter facing(), which is used to decide whether a hiding child is seen.
	var focus := want
	if is_instance_valid(_reply_to):
		var offset: Vector3 = _reply_to.call("eyes") - eyes()
		focus = Vector2(wrapf(atan2(offset.x, offset.z) - global_rotation.y, -PI, PI),
				-atan2(offset.y, Vector2(offset.x, offset.z).length()))
	# A directed glance takes precedence over the conversational partner.
	# Subtract the rotation already applied to the mesh so the pupils settle.
	var rotation_used := _look
	if performance.sight_line != null:
		focus = performance.sight_line
		rotation_used = performance.head + performance.shoulders
	var shift := focus - rotation_used - Vector2(0.0, _inflection)
	_glance = _glance.lerp(shift.clampf(-0.23, 0.23), 1.0 - exp(-delta * 23.0))
	if _glance.length_squared() < 0.000001:
		_glance = Vector2.ZERO
	_show_pose()


func _walk_on(delta: float) -> void:
	var to := _path[0] - position
	to.y = 0.0
	var left := to.length()
	var step := _speed * delta
	if left <= step + 0.02:
		_advance_step(left, _speed)
		position = _path.pop_front()
		if _path.is_empty():
			walking = false
			be(visible)
			arrived.emit()
		return
	var turn := wrapf(atan2(to.x, to.z) - rotation.y, -PI, PI)
	rotation.y += clampf(turn, -delta * 4.5, delta * 4.5)
	# Slows down in tight turns.
	step *= clampf(1.15 - absf(turn) * 0.6, 0.25, 1.0)
	var on := to / left * step
	position += Vector3(on.x, (_path[0].y - position.y) * step / left, on.z)
	_advance_step(step, step / maxf(delta, 0.001))


func _keep_up(delta: float) -> void:
	var to: Vector3 = (_goal as Vector3) - position
	var left := Vector2(to.x, to.z).length()
	# Sets off when the gap has grown, hurries if it is wide, and comes to rest softly.
	var want := 0.0
	if left > (0.12 if _pace > 0.1 else 0.45):
		want = clampf(left * 2.3, 0.5, 2.7)
	_pace = move_toward(_pace, want, delta * 3.0)
	if _pace <= 0.02 or left < 0.01:
		return
	var step := minf(_pace * delta, left)
	position += Vector3(to.x, 0, to.z) / left * step + Vector3(0, to.y * minf(step / left, 1.0), 0)
	var turn := wrapf(atan2(to.x, to.z) - rotation.y, -PI, PI)
	rotation.y += clampf(turn, -delta * 4.0, delta * 4.0)
	_advance_step(step, step / maxf(delta, 0.001))


func _show_pose() -> void:
	if _holder == null:
		return
	_holder.rotation.y = performance.seat_turn
	var pose := performance.posture(figure, _gait, _stride)
	var feet := performance.feet(_stride) * (_gait / _size) if pose.w > 0.0 else Vector4.ZERO
	for part in _parts:
		part.set_instance_shader_parameter(&"glance", _glance)
		part.set_instance_shader_parameter(&"look", performance.head + Vector2(0.0, _inflection))
		if pose.w > 0.0:
			part.set_instance_shader_parameter(&"feet", feet)
		part.set_instance_shader_parameter(&"posture", pose)
		part.set_instance_shader_parameter(&"gait", Vector2(_gait, _stride))
	if _carried.has("bundle"):
		performance.bundle(_carried["bundle"], figure == "mother", _aside, _gait, _stride, pose)
	for thing: Node3D in _carried.values():
		if thing.name == "lantern":
			thing.rotation.x = 0.10 * _gait * sin(_stride)
			thing.rotation.z = 0.05 * _gait * cos(_stride)
