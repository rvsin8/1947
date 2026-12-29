extends Node3D
## Someone in the story: a dressed figure that can turn its head, walk along a path and see the
## child. What a person looks like comes from AssetFactory; what they say comes from the story.

const Arms := preload("res://scripts/world/arms.gd")
const AssetFactory := preload("res://scripts/core/asset_factory.gd")
const Face := preload("res://scripts/core/face.gd")
const FamilyPerformance := preload("res://scripts/world/family/performance.gd")
const Shoes := preload("res://scripts/world/shoes.gd")
const Stride := preload("res://scripts/world/stride.gd")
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
var performance := FamilyPerformance.new()

var paper_reader := false
var _arms: Arms
## A reach from the lap. The seated girl presents her right hand.
var hand_offer := 0.0
var _offered: Arms.Arm
var _holder: Node3D
var _size := 1.0
# Mouth corners, inner brow lift and brow tension, keyed before translation.
const EXPRESSIONS := {
	"They have named the day.": Vector3(-0.2, 0.28, 0.6),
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
	"Your hand is cold.": Vector3(-0.2, 0.68, 0.26),
}
var _expression := Vector3.ZERO
var _pose := Vector3.ZERO
var _pose_time := 0.0
var _pose_end := 0.0

var _parts: Array[MeshInstance3D] = []
var _collider: StaticBody3D
var _face := Face.new()
var _following := 0.0
var _rest := Vector2.ZERO
var _look := Vector2.ZERO
var _neck := Vector3.ZERO
var _iris := Vector2.ZERO
var _path: Array[Vector3] = []
var _speed := 1.1
var _stride := 0.0
var _steps := Stride.new()
var _gait := 0.0
var _turn_to: Variant = null
var _goal: Variant = null
var _pace := 0.0
var _carried: Dictionary = {}
var _pair: MeshInstance3D
## Moved on by the town's clock (go_along), and how far the figure steps out of the child's way.
var _led := false
var _aside := 0.0


func _init(who: String = "", asset: String = "") -> void:
	role = who
	_face.for_role(who)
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
	hand_offer = 0.0
	_arms = Arms.new() if paper_reader and figure=="reader" else null
	_rest = Face.resting(asset)
	if _holder != null:
		_holder.queue_free()
	for thing: Node3D in _carried.values():
		thing.queue_free()
	_carried.clear()
	_pair = null
	_holder = AssetFactory.create(asset)
	_size = ADULT / float(MODELLED.get(asset, ADULT))
	_holder.scale = Vector3.ONE * _size
	add_child(_holder)
	_parts.clear()
	for part: MeshInstance3D in _holder.find_children("*", "MeshInstance3D", true, false):
		_parts.append(part)
		_face.dress(part, role)
	var neck := _holder.find_child("Neck", true, false) as Node3D
	_neck = neck.position if neck != null else Vector3(0, 1.4, 0)
	_iris = Vector2.ZERO
	var height := _neck.y
	_steps.fit(asset,height)
	eye = (height + 0.12) * _size
	seated = asset in ["elder", "girl", "carter"]
	_look = Vector2.ZERO
	_show_pose()


## Shoes stay with the figure through the whole journey. A change of
## figure (standing up or sitting) requires the other pair of lasts.
func shod(on: bool) -> void:
	if on and _pair==null and _holder!=null:
		_pair = Shoes.pair(figure,eye/_size-0.12)
		if _pair!=null:
			_holder.add_child(_pair)
			_parts.append(_pair)
			_show_pose()
	if _pair!=null and _pair.visible!=on:
		_pair.visible = on


func wearing_shoes() -> bool:
	return _pair!=null and _pair.visible


## Puts something into a figure's hands. `spot` names a point in the figure, or gives one.
func carry(what: String, spot: Variant, params := {}, turn := Vector3.ZERO) -> Node3D:
	var settings := params.duplicate()
	settings["held"] = true
	var thing := AssetFactory.create(what, settings)
	var at := Vector3.ZERO
	if spot is Vector3:
		at = spot
	else:
		var mark := _holder.find_child(str(spot), true, false) as Node3D
		at = mark.position * _size if mark != null else Vector3(0, 1.0, 0.3)
	return carry_piece(what,thing,at,turn)


## A piece made in the lane can travel with its owner.
func carry_piece(what: String, thing: Node3D, at: Vector3, turn := Vector3.ZERO) -> Node3D:
	put_down(what)
	thing.position = at
	thing.set_meta("grip",at)
	thing.rotation_degrees = turn
	if thing.get_parent()!=null:
		thing.reparent(self,false)
	else:
		add_child(thing)
	_carried[what] = thing
	return thing


func held(what: String) -> Node3D:
	return _carried.get(what)


## A handover keeps the original object. Only its new owner should move
## it with her steps, or remove it when she changes her clothes.
func hand_over(what: String) -> Node3D:
	var piece := held(what)
	_carried.erase(what)
	return piece


func move_grip(what: String, at: Vector3) -> void:
	var piece := held(what)
	piece.set_meta("grip",at)
	piece.position = at+Vector3.RIGHT*_aside


func put_down(what: String) -> void:
	if _carried.has(what):
		(_carried[what] as Node3D).queue_free()
		_carried.erase(what)


## Both hands around the tin. Its centre is measured in her own frame.
func take_tin(at: Vector3, lift: float) -> void:
	if figure!="girl_up":
		return
	if _arms==null:
		_arms = Arms.new()
		_arms.for_child()
	_arms.clasp(at,lift)


func handle_block(at: Vector3, reach: float, lift := .0) -> void:
	if _arms==null:
		if reach==0. or figure not in ["mother","aunt"]:
			return
		_arms = Arms.new()
		_arms.for_printer(figure=="mother")
	_arms.print_at(to_local(at)/_size,reach,lift)


## Keep both the forearm and the fingertips on their arcs. At rest
## use precisely the authored pose, including in a new game.
func offer_hand(amount: float) -> void:
	if figure != "girl":
		return
	hand_offer = amount
	if _offered == null:
		_offered = Arms.Arm.new(Vector3(-.112,.400,.032), Vector3(-.158,.241,.093), Vector3(-.026,.116,.228))
		_offered.pole = Vector3(-0.62,-1.0,-0.12)
		_offered.reach(Vector3(-.046,.365,.401))
		# Turn the palm down without lifting the shoulder.
		var axis := _offered.elbow.direction_to(_offered.hand)
		_offered.lower = Quaternion(axis,1.94) * _offered.lower
	var upper := Quaternion.IDENTITY.slerp(_offered.upper,amount)
	var lower := Quaternion.IDENTITY.slerp(_offered.lower,amount)
	for part in _parts:
		part.set_instance_shader_parameter(&"arm_l", Vector4(upper.x,upper.y,upper.z,upper.w))
		part.set_instance_shader_parameter(&"wrist_l", Vector4(lower.x,lower.y,lower.z,lower.w))


func support(at: Vector3, weight: float) -> void:
	if figure=="mother" and _arms!=null:
		_arms.support(to_local(at)/_size,clampf(weight,.0,1.))


func stand(at: Vector3, turn_deg: float) -> void:
	performance.reset()
	if hand_offer > 0.0:
		offer_hand(0.0)
	_iris = Vector2.ZERO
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
	_stride += went * PI / (_size*_steps.span)
	performance.crossing = figure in ["girl_up", "elder_up", "mother", "father"]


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
	# Someone talking to a customer at street level cannot also be
	# watching the parapets. A deliberate upward glance restores sight.
	if way.y>1.80 and absf(atan2(way.y,far)+_look.y)>deg_to_rad(17.):
		return false
	var off := rad_to_deg(facing().angle_to(Vector3(way.x, 0, way.z))) if far > 0.05 else 0.0
	if off > (SIGHT_WIDE if far < SIGHT_NEAR else SIGHT_NARROW):
		return false
	var ray := PhysicsRayQueryParameters3D.create(from, point, Solid.SIGHT)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## A line is spoken: the mouth and lids move with it, and a line that has its own look gets it.
func speak_pose(words: String, seconds: float, playing := false) -> void:
	_face.say(words, seconds, playing)
	phrase(words, seconds)


func listen(feeling: String,seconds: float) -> void:
	_face.listen(feeling,seconds)


func fall_quiet() -> void:
	_face.release()
	phrase("", 0.0)


func phrase(words: String, seconds: float) -> void:
	react(EXPRESSIONS.get(words, Vector3.ZERO), seconds)


## Mouth corners, inner brow lift and brow tension, until `seconds` have passed. Above three
## quarters of a smile the shoulders begin to laugh.
func react(pose: Vector3, seconds: float, delay := 0.0) -> void:
	_pose = pose
	_pose_time = -delay
	_pose_end = seconds - delay


## What is written for a line comes before what its punctuation suggests. Lids and lips stay alive.
func _feeling() -> Vector4:
	var own := smoothstep(0.0, 0.22, _expression.length())
	var feeling := _face.expression
	feeling.z = lerpf(feeling.z, _expression.x, own)
	feeling.w = lerpf(feeling.w, _expression.y - 0.5 * _expression.z, own)
	return feeling


func _process(delta: float) -> void:
	if _pose != Vector3.ZERO or _expression != Vector3.ZERO:
		_pose_time += delta
		if _pose_time >= _pose_end:
			_pose = Vector3.ZERO
		_expression = _expression.move_toward(_pose if _pose_time > 0.0 else Vector3.ZERO, delta * 2.45)
	if not _led and absf(_aside)>0.002 and _holder!=null:
		_aside = lerpf(_aside,0.0,1.0-exp(-delta*5.0))
		_holder.position.x = _aside
	if walking:
		_walk_on(delta)
	elif _goal != null:
		_keep_up(delta)
	elif _turn_to != null:
		var left := wrapf(float(_turn_to) - rotation.y, -PI, PI)
		rotation.y += clampf(left, -delta * 2.4, delta * 2.4)
		if absf(left) < 0.02:
			_turn_to = null
	_gait = move_toward(_gait, 1.0 if walking else smoothstep(0.0,0.45,_pace), delta * 4.75)
	var want := Vector2.ZERO
	var following := 0.0
	var at: Variant = gaze
	if at is Node3D and is_instance_valid(at):
		at = (at as Node3D).call("eyes") if (at as Node3D).has_method("eyes") else (at as Node3D).global_position
	if at is Vector3 and is_inside_tree():
		var way: Vector3 = (at as Vector3) - eyes()
		var side := wrapf(atan2(way.x, way.z) - global_rotation.y, -PI, PI)
		if absf(side) < 2.3:
			following = 1.0
			want = Vector2(clampf(side, -0.95, 0.95), clampf(-atan2(way.y, Vector2(way.x, way.z).length()), -0.35, 0.45))
	if visible:
		_look = _look.lerp(want, 1.0 - exp(-delta * 4.0))
		performance.advance(delta, eyes(), global_rotation.y, _look, gaze)
		if performance.attending:
			following = 1.0
	_following = lerpf(_following, following, 1.0 - exp(-delta * 4.0))
	if not visible:
		return
	_face.advance(delta)
	if _arms!=null and paper_reader:
		_arms.pose(held("newspaper"),_size,delta,_stride,_gait)
	_show_pose(delta, at if following > 0.0 else null)


func _walk_on(delta: float) -> void:
	var to := _path[0] - position
	to.y = 0.0
	var left := to.length()
	var step := _speed * delta
	if left <= step + 0.02:
		_stride += left * PI / (_size*_steps.span)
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
	_stride += step * PI / (_size*_steps.span)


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
	_stride += step * PI / (_size*_steps.span)


## The painted mesh turns around its neck, several centimetres behind
## the eyes. Resolve the remaining angle in the moving face's own axes.
## This also lets the eyes arrive before the head on a change of speaker.
func _fixation(point: Vector3, bearing: Vector4) -> Vector2:
	var marks: Array = Face.LANDMARKS[figure]
	var right: Vector3 = marks[1]
	var front: Vector3 = marks[2]
	var local := _holder.to_local(point)
	var waist := Vector3.UP * _neck.y * 0.58
	# Undo the rotations in folk.gdshader, starting at the shoulders.
	local = waist + (local - waist).rotated(Vector3.RIGHT, -bearing.w).rotated(Vector3.UP, -bearing.z)
	var hip := Vector3.UP * _neck.y * 0.62
	local = hip + (local - hip).rotated(Vector3.RIGHT, -_face.gesture.y)
	var way := (local - _neck).rotated(Vector3.RIGHT, -bearing.y).rotated(Vector3.UP, -bearing.x)
	way = _neck + way.rotated(Vector3.BACK, -_face.gesture.x) - (marks[0] as Vector3)
	way = Vector3(way.dot(right), way.dot(front.cross(right)), way.dot(front))
	if way.z <= 0.01:
		return Vector2.ZERO
	return Vector2(atan2(way.x, way.z), -atan2(way.y, Vector2(way.x, way.z).length()))


func _show_pose(delta := 0.0, at: Variant = null) -> void:
	if _holder == null:
		return
	_holder.rotation.y = performance.seat_turn
	# A sight test still uses the unmodified head turn in facing().
	var turn := performance.head - _rest * _following + _face.inclination
	var pose := performance.posture(figure, _gait)
	var bearing := Vector4(turn.x, clampf(turn.y, -0.63, 0.52), pose.x, pose.y)
	var step := Vector4(_gait, _stride, smoothstep(0.75, 0.93, _expression.x), FamilyPerformance.holds(figure))
	var feeling := _feeling()
	var gesture := _face.gesture
	if delta > 0.0 and _holder.visible:
		if performance.attending:
			at = performance.focus
		var aim := Vector2(gesture.z, gesture.w)
		if at is Vector3 and Face.LANDMARKS.has(figure):
			aim = _fixation(at, bearing) + aim * 0.32
		aim += _face.glance
		# The painted sockets are shallower than those of the skeletal rig.
		aim = aim.clamp(Vector2(-0.33, -0.24), Vector2(0.33, 0.24))
		_iris = _iris.lerp(aim, 1.0 - exp(-delta * 23.0))
	gesture.z = _iris.x
	gesture.w = _iris.y
	if _gait > 0.001:
		_steps.pose(_stride)
	for part in _parts:
		if _gait > 0.001:
			part.set_instance_shader_parameter(&"plant_l",_steps.left)
			part.set_instance_shader_parameter(&"plant_r",_steps.right)
			part.set_instance_shader_parameter(&"pelvis",_steps.body)
			if figure=="elder_up":
				part.set_instance_shader_parameter(&"staff",_steps.staff)
		if _arms!=null:
			_arms.apply(part)
		part.set_instance_shader_parameter(&"look", bearing)
		part.set_instance_shader_parameter(&"expression", feeling)
		part.set_instance_shader_parameter(&"gesture", gesture)
		part.set_instance_shader_parameter(&"gait", step)
	for thing: Node3D in _carried.values():
		# The shader moves their shoulders and the mesh gives the child
		# room. A burden goes with the hands through both movements.
		var grip: Vector3 = thing.get_meta("grip")
		var h := grip.y/maxf(eye-0.12*_size,0.1)
		var up := smoothstep(0.34,1.02,h)
		var yaw := -0.064*cos(_stride-0.31)*up
		var along := Vector3(_steps.body.y*_size-grip.z*yaw,_steps.body.x*_size,0.033*up*_size+grip.x*yaw)
		thing.position = grip+along*_gait+Vector3.RIGHT*_aside
		if figure == "mother" and thing.name == "bundle":
			FamilyPerformance.cradle(thing, _gait, _stride)
		if thing.name == "lantern":
			thing.rotation.x = 0.10 * _gait * sin(_stride)
			thing.rotation.z = 0.05 * _gait * cos(_stride)
