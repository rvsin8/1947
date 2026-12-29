extends Node3D
## One of the new figures, standing in for the old one of a Person. It is added as a child, hides the old surfaces and
## follows the Person's own state. Collider, path, sight, gaze, eye height, timing and captions stay with person.gd.
## Taking this node away brings the old figure back.
##
## Everybody was made twice. The full figure is for a graphics card and a face at arm's length; the compact one, with a
## fifth of the triangles, is what a browser, a telephone and the lightest picture draw, and what strangers wear anywhere.

const Bearing := preload("res://scripts/cast/bearing.gd")
const Looks := preload("res://scripts/cast/looks.gd")
const Settings := preload("res://scripts/core/settings.gd")
const DIR := "res://assets/cast/"
const COMPACT := "res://assets/cast/light/"
## Name and figure of a Person to one of the cast.
const WHO := {
	"Mother/mother": "mother", "Father/father": "father", "Grandfather/elder_up": "grandfather", "Grandfather/elder": "grandfather_sat",
	"Little sister/girl_up": "sister", "Little sister/girl": "sister_sat", "Neighbour/aunt": "neighbour", "Man with the newspaper/reader": "reader",
	"Shopkeeper/keeper": "keeper", "Lampman/lampman": "lampman", "Carter/carter": "carter_sat", "Noor/girl_up": "noor",
	"Naseem/aunt": "naseem", "Leela/aunt": "leela", "Sakina/mother": "sakina", "Bashir/reader": "dyer", "Baldev/keeper": "baldev", "Runner/lampman": "runner",
	"Shanti/mother": "shanti", "Farida/aunt": "farida", "Devki/aunt": "devki", "Bimla/mother": "bimla", "Masi/aunt": "masi",
}
## Somebody without a name wears one person's clothes, in another dye, and another's face: nobody on the road may be taken
## for a neighbour. By figure: [clothes, face, what the dye adds], taken in turn.
const STRANGERS := {
	"reader": [["dyer", "reader", Color(0.10, 0.02, -0.10)], ["dyer", "father", Color(-0.16, -0.08, 0.02)]],
	"mother": [["bimla", "leela", Color(-0.06, 0.02, 0.10)], ["shanti", "naseem", Color(0.10, -0.06, -0.12)]],
	"girl_up": [["noor", "sister", Color(0.14, -0.10, -0.14)], ["noor", "noor", Color(-0.12, 0.02, 0.12)]],
	"keeper": [["keeper", "carter", Color(-0.10, -0.06, 0.06)], ["baldev", "baldev", Color(0.08, 0.02, -0.08)]],
	"aunt": [["devki", "bimla", Color(0.06, -0.10, -0.16)], ["leela", "farida", Color(-0.16, -0.02, 0.12)], ["naseem", "devki", Color(0.12, 0.04, -0.10)]],
	"lampman": [["runner", "lampman", Color(0.08, 0.02, -0.12)], ["lampman", "runner", Color(-0.10, -0.02, 0.06)]],
	"elder_up": [["dyer", "carter", Color(0.04, 0.04, 0.02)]],
	"father": [["keeper", "dyer", Color(-0.06, 0.04, 0.08)]],
}
const NAMELESS: Array[String] = ["Traveller", "Waiting", "Returning"]
const LOOPS: Array[StringName] = [&"idle", &"hold", &"fold"]
## What a face does when nothing is asked of it: [worry, frown, low lids, pressed lips, smile].
const REST := {
	"mother": [0.16, 0.0, 0.12, 0.05, 0.0], "father": [0.06, 0.20, 0.10, 0.14, 0.0], "grandfather": [0.12, 0.0, 0.16, 0.0, 0.10],
	"sister": [0.10, 0.0, 0.0, 0.0, 0.05], "neighbour": [0.0, 0.10, 0.10, 0.12, 0.0], "reader": [0.10, 0.12, 0.16, 0.0, 0.0],
	"keeper": [0.0, 0.10, 0.18, 0.08, 0.06], "lampman": [0.06, 0.04, 0.06, 0.0, 0.05], "carter": [0.08, 0.14, 0.26, 0.10, 0.0], "noor": [0.0, 0.0, 0.0, 0.0, 0.16],
	"naseem": [0.14, 0.0, 0.14, 0.06, 0.04], "leela": [0.12, 0.05, 0.04, 0.12, 0.0], "sakina": [0.20, 0.0, 0.06, 0.05, 0.0], "dyer": [0.05, 0.08, 0.18, 0.0, 0.08],
	"baldev": [0.10, 0.12, 0.10, 0.06, 0.0], "runner": [0.12, 0.0, 0.0, 0.0, 0.0], "shanti": [0.04, 0.0, 0.05, 0.0, 0.10], "farida": [0.02, 0.04, 0.05, 0.0, 0.08],
	"devki": [0.10, 0.0, 0.22, 0.0, 0.12], "bimla": [0.18, 0.0, 0.10, 0.06, 0.0], "masi": [0.06, 0.0, 0.10, 0.0, 0.14],
}
## Beyond this many metres a figure moves at every second frame only, and its face not at all.
const NEAR := 12.0

var person: Node3D
var who := ""
var player: AnimationPlayer
var bearing: SkeletonModifier3D

var _old: Node3D
var _new: Node3D
var _body: MeshInstance3D
var _faces: Array[MeshInstance3D] = []
var _shapes: Array[Dictionary] = []
var _shoes: MeshInstance3D
var _garment: MeshInstance3D
var _skeleton: Skeleton3D
var _asked := &""
var _last := Vector3.ZERO
var _sway := Vector2.ZERO
var _seen: VisibleOnScreenNotifier3D
var _skipped := 0.0
var _compact := false
var _stranger := false
## What the sister's two hands do behind the counter (world/detail/shopkeeper.gd), while she keeps shop.
var _counter: Node3D


func _ready() -> void:
	_fit()


## True if a new figure is showing.
func wearing() -> bool:
	return is_instance_valid(_new)


## Plays one of the authored movements once: "fold", "shawl", "glance". For a glance, `at` is what is looked for.
func perform(movement: StringName, at: Variant = null) -> bool:
	if not wearing() or not player.has_animation(movement) or _carrying() or person.get("walking"):
		return false
	_asked = movement
	bearing.glance = at
	player.play(movement, 0.6)
	return true


func stop() -> void:
	_asked = &""
	bearing.glance = null


func performing() -> StringName:
	return _asked


## A browser, a telephone and the lightest picture draw the compact cast. So does everybody whose name nobody knows.
static func compact(stranger := false) -> bool:
	return stranger or Settings.on_opengl() or Settings.picture == Settings.LIGHTEST


static func _file(called: String, small: bool) -> String:
	var path := (COMPACT if small else DIR) + called + ".glb"
	if ResourceLoader.exists(path):
		return path
	path = (DIR if small else COMPACT) + called + ".glb"
	return path if ResourceLoader.exists(path) else ""


func give_back() -> void:
	if is_instance_valid(_new):
		_new.queue_free()
		_new = null
	if is_instance_valid(_old):
		_old.visible = true


func _fit() -> void:
	give_back()
	_old = person.get("_holder")
	who = WHO.get("%s/%s" % [person.get("role"), person.get("figure")], "")
	_asked = &""
	_counter = null
	var face := ""
	var dye := Color(0, 0, 0)
	var wears: Variant = person.get("clothes")
	if wears is Array and wears.size() == 3:
		who = wears[0]
		face = wears[1]
		dye = wears[2]
	elif who == "" and person.get("role") in NAMELESS and STRANGERS.has(person.get("figure")):
		var all: Array = STRANGERS[person.get("figure")]
		var one: Array = all[person.get_index() % all.size()]
		who = one[0]
		face = one[1]
		dye = one[2]
	_stranger = face != ""
	_compact = compact(_stranger)
	var path := "" if who == "" else _file(who, _compact)
	if path == "":
		return
	_new = (load(path) as PackedScene).instantiate()
	_new.name = "Cast"
	add_child(_new)
	_skeleton = _new.find_children("*", "Skeleton3D", true, false)[0]
	player = _new.find_children("*", "AnimationPlayer", true, false)[0]
	_faces.clear()
	_shapes.clear()
	_shoes = null
	_garment = null
	for part: MeshInstance3D in _new.find_children("*", "MeshInstance3D", true, false):
		if Looks.is_light(part.mesh):
			Looks.dress_light(part, who.trim_suffix("_sat"), face)
			part.set_instance_shader_parameter(&"dyed", Vector3(dye.r, dye.g, dye.b))
		else:
			Looks.dress(part.mesh, who.trim_suffix("_sat"))
		match str(part.name):
			"Face", "Lashes":
				_faces.append(part)
				var places := {}
				for i in part.mesh.get_blend_shape_count():
					places[str(part.mesh.get_blend_shape_name(i))] = i
				_shapes.append(places)
				if part.name == &"Lashes":
					part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"Shoes":
				_shoes = part
			"Garment":
				_garment = part
				part.visible = false
			_:
				_body = part
	for movement in LOOPS:
		if player.has_animation(movement):
			player.get_animation(movement).loop_mode = Animation.LOOP_LINEAR
	# A figure restored mid-journey already has its fingers around the load.
	# Only a pickup during play should blend from idle into the holding pose.
	player.play(&"hold" if _carrying() and player.has_animation(&"hold") else &"idle")
	# Nobody in a family breathes in step.
	player.seek(fposmod(hash(who) * 0.001, player.current_animation_length), true)
	bearing = Bearing.new()
	bearing.name = "Bearing"
	bearing.person = person
	_skeleton.add_child(bearing)
	bearing.prepare(_skeleton, who.trim_suffix("_sat"), who.ends_with("_sat"))
	_seen = VisibleOnScreenNotifier3D.new()
	_seen.aabb = AABB(Vector3(-0.7, -0.1, -0.7), Vector3(1.4, 2.0, 1.6))
	_new.add_child(_seen)
	_old.visible = false
	_last = person.global_position


## With both arms. A lantern hangs from one hand (bearing.gd), and its owner stands and walks as ever.
func _carrying() -> bool:
	var things: Dictionary = person.get("_carried")
	return things.size() > (1 if things.has("lantern") else 0)


func _process(delta: float) -> void:
	if not is_instance_valid(person):
		return
	if person.get("_holder") != _old or (wearing() and _compact != compact(_stranger)):
		_fit()
	if not wearing():
		return
	# The old figure stays the measure of size, of stepping aside and of turning on a seat.
	_new.transform = _old.transform
	var far := false
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		far = camera.global_position.distance_squared_to(person.global_position) > NEAR * NEAR
	var awake := _seen.is_on_screen() or DisplayServer.get_name() == "headless"
	player.active = awake
	bearing.active = awake
	if not awake:
		return
	if far:
		_skipped += delta
		player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		if Engine.get_process_frames() % 2 == 0:
			player.advance(_skipped)
			_skipped = 0.0
	elif player.callback_mode_process != AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE:
		player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	if _counter == null and who == "sister" and _old.has_node(^"AtTheCounter"):
		_counter = _old.get_node(^"AtTheCounter")
	bearing.counter = _counter
	_choose(delta)
	_drape(delta)
	_things()
	if _shoes != null:
		_shoes.visible = person.has_method("wearing_shoes") and person.call("wearing_shoes")
	if not far:
		_face()


func _choose(delta: float) -> void:
	var want := &"idle"
	if _carrying() and player.has_animation(&"hold"):
		want = &"hold"
		_asked = &""
	elif _asked != &"":
		if person.get("walking") or float(person.get("_gait")) > 0.2 or (not _asked in LOOPS and player.current_animation != _asked):
			stop()
		else:
			want = _asked
	bearing.hands_taken = want == &"hold" or (person.get("_arms") != null)
	if player.current_animation != want:
		player.play(want, 0.9)
	if _garment != null:
		_garment.visible = want == &"fold"
	var share := 0.0
	if _asked == &"glance":
		var t := player.current_animation_position
		share = smoothstep(1.0, 2.1, t) * (1.0 - smoothstep(5.2, 6.6, t))
		if t > 5.6:
			bearing.glance = null
	bearing.glancing = share if _asked == &"glance" else move_toward(bearing.glancing, 0.0, delta * 1.5)


## Loose cloth answers a step or a turn a little late.
func _drape(delta: float) -> void:
	var went := person.global_position - _last
	_last = person.global_position
	var speed := _new.global_transform.basis.orthonormalized().inverse() * went / maxf(delta, 0.001)
	var gait: float = person.get("_gait")
	var stride: float = person.get("_stride")
	var want := Vector2(-speed.x, -speed.z).limit_length(2.0) * 0.022 + Vector2(sin(stride) * 0.010, sin(stride * 2.0) * 0.006) * gait
	_sway = _sway.lerp(want, 1.0 - exp(-delta * 5.0))
	_body.set_instance_shader_parameter(&"breath", Vector4(_sway.x, _sway.y, fposmod(hash(who) * 0.01, TAU), 1.0 + gait))


## What is carried goes with the arms that hitch it up.
func _things() -> void:
	if player.current_animation != &"hold":
		return
	var i := _skeleton.find_bone("grip")
	if i < 0:
		return
	var by := _skeleton.get_bone_pose_position(i) - _skeleton.get_bone_rest(i).origin
	for thing: Node3D in (person.get("_carried") as Dictionary).values():
		if is_instance_valid(thing):
			thing.position += by * _new.scale.y


func _face() -> void:
	var now: Vector4 = person.call("_feeling") if person.has_method("_feeling") else person.get("_face").expression
	var rest: Array = REST.get(who.trim_suffix("_sat"), [0, 0, 0, 0, 0])
	var listening: float = bearing.glancing
	var set := {
		"blink_L": now.x, "blink_R": now.x,
		"speak": clampf(now.y, 0.0, 1.0) * 0.85,
		"smile": clampf(maxf(now.z, 0.0) * 0.85 + rest[4], 0.0, 1.0),
		"sorrow": maxf(-now.z, 0.0) * 0.80,
		"worry": clampf(maxf(now.w, 0.0) * 0.75 + rest[0] + 0.35 * listening, 0.0, 1.0),
		"frown": clampf(maxf(-now.w, 0.0) * 0.70 + rest[1], 0.0, 1.0),
		"low": rest[2] * (1.0 - now.x) * (1.0 - listening),
		"wide": 0.55 * listening * (1.0 - now.x),
		"press": rest[3] * (1.0 - clampf(now.y * 3.0, 0.0, 1.0)),
	}
	for k in _faces.size():
		for shape: String in set:
			if _shapes[k].has(shape):
				_faces[k].set_blend_shape_value(_shapes[k][shape], set[shape])
