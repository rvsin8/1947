extends Node3D
## Someone in the story: a dressed figure that can turn its head, walk along a path and see the
## child. What a person looks like comes from AssetFactory; what they say comes from the story.

const Arms := preload("res://scripts/world/arms.gd")
const AssetFactory := preload("res://scripts/core/asset_factory.gd")
const Face := preload("res://scripts/core/face.gd")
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

var paper_reader := false
var _arms: Arms
var _holder: Node3D
var _size := 1.0
var _parts: Array[MeshInstance3D] = []
var _collider: StaticBody3D
var _face := Face.new()
var _following := 0.0
var _rest := Vector2.ZERO
var _look := Vector2.ZERO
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
	figure = asset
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
	var height := neck.position.y if neck != null else 1.4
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


func support(at: Vector3, weight: float) -> void:
	if figure=="mother" and _arms!=null:
		_arms.support(to_local(at)/_size,clampf(weight,.0,1.))


func stand(at: Vector3, turn_deg: float) -> void:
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


func speak_pose(words: String, seconds: float, playing := false) -> void:
	_face.say(words, seconds, playing)


func listen(feeling: String,seconds: float) -> void:
	_face.listen(feeling,seconds)


func fall_quiet() -> void:
	_face.release()


func _process(delta: float) -> void:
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
	_following = lerpf(_following, following, 1.0 - exp(-delta * 4.0))
	if not visible:
		return
	_face.advance(delta)
	if _arms!=null and paper_reader:
		_arms.pose(held("newspaper"),_size,delta,_stride,_gait)
	_look = _look.lerp(want, 1.0 - exp(-delta * 4.0))
	_show_pose()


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


func _show_pose() -> void:
	# A sight test still uses the unmodified head turn in facing().
	var turn := _look - _rest * _following
	turn.y = clampf(turn.y, -0.63, 0.52)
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
		part.set_instance_shader_parameter(&"look", turn)
		part.set_instance_shader_parameter(&"expression", _face.expression)
		part.set_instance_shader_parameter(&"gesture", _face.gesture)
		part.set_instance_shader_parameter(&"gait", Vector2(_gait, _stride))
	for thing: Node3D in _carried.values():
		# The shader moves their shoulders and the mesh gives the child
		# room. A burden goes with the hands through both movements.
		var grip: Vector3 = thing.get_meta("grip")
		var h := grip.y/maxf(eye-0.12*_size,0.1)
		var up := smoothstep(0.34,1.02,h)
		var yaw := -0.064*cos(_stride-0.31)*up
		var along := Vector3(_steps.body.y*_size-grip.z*yaw,_steps.body.x*_size,0.033*up*_size+grip.x*yaw)
		thing.position = grip+along*_gait+Vector3.RIGHT*_aside
		if thing.name == "lantern":
			thing.rotation.x = 0.10 * _gait * sin(_stride)
			thing.rotation.z = 0.05 * _gait * cos(_stride)
