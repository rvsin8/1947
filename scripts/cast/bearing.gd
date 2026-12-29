extends SkeletonModifier3D
## Lays what the game decides over the authored movement: where somebody looks, how they lean, where their feet and a
## stick come down, what their hands have to reach. It only reads the Person. Everything is in the figure's own metres.

const Palm := preload("res://scripts/cast/palm.gd")
const YAW := Vector3.UP
const PITCH := Vector3.RIGHT
const ROLL := Vector3.BACK
## How far an eye turns before the head has to follow, in radians.
const EYE_WIDE := 0.50
const EYE_HIGH := 0.30

var person: Node3D
## True while an authored movement needs both hands, or while something is carried.
var hands_taken := false
## A point the eyes go to first, set for a glance; null leaves it to the Person.
var glance: Variant = null
## 0..1, how much of the head's turn toward `glance` is given.
var glancing := 0.0
## Behind the counter two hands have work of their own: world/detail/shopkeeper.gd says where, in the old figure's metres.
var counter: Node3D
## Where a hand goes to give something or to be taken, in the world; null for nowhere. give_hand() sets it, and it lets go by itself.
var hand_at: Variant = null

## Seconds that a hand stays out, and how fast it comes and goes.
const OFFER_TIME := 1.9
const RISE := 2.6
const FALL := 1.7
## Who talks with a hand. Those who stand with their hands laid together, or on a stick, talk with head and shoulders.
const TALKS := {"father": 1.0, "reader": 0.7, "keeper": 0.9, "lampman": 1.1, "runner": 1.2, "dyer": 0.8, "baldev": 0.7, "noor": 1.0, "sister": 0.8}

var _bones := {}
var _arm_bones: PackedInt32Array = []
var _eyes := Vector2.ZERO
var _glance_turn := Vector2.ZERO
var _swing := 0.0
var _seated := false
var _palms: Array[Palm] = []
var _contact := -1.0
var _offered: Palm
var _stick_top := Vector3.ZERO
var _stick_foot := Vector3.ZERO
var _stick_wrist := Vector3.ZERO
var _who := ""
var _open := {}  ## For either hand: the way of the fingers and that of the palm, in the bone's own frame.
var _out := 0.0
var _out_left := 0.0
var _out_side := "R"
var _out_at := Vector3.ZERO
var _talk := 0.0
var _clock := 0.0
var _mood := Vector2.ZERO
var _was_gait := 0.0
var _start := 0.0


func prepare(skeleton: Skeleton3D, who: String, seated := false) -> void:
	_seated = seated
	_who = who
	_clock = fposmod(hash(who) * 0.013, 60.0)
	_swing = {"father": 0.30, "reader": 0.26, "sister": 0.40, "neighbour": 0.12, "mother": 0.14, "grandfather": 0.16, "keeper": 0.22, "lampman": 0.30, "runner": 0.36,
			"dyer": 0.24, "baldev": 0.20, "noor": 0.38, "sakina": 0.14, "shanti": 0.18, "farida": 0.18, "bimla": 0.12, "naseem": 0.14, "leela": 0.18, "devki": 0.09, "masi": 0.14}.get(who, 0.2)
	if who == "sister" and seated:
		_offered = Palm.new(skeleton, ".L")
	if who in ["mother", "father", "reader"]:
		_palms = [Palm.new(skeleton, ".R"), Palm.new(skeleton, ".L")]
	for i in skeleton.get_bone_count():
		var called := skeleton.get_bone_name(i)
		_bones[called] = i
		if called.begins_with("clavicle") or called.begins_with("upperarm") or called.begins_with("forearm") or called.begins_with("twist") \
				or called.begins_with("hand") or (called.begins_with("f") and called.length() == 5 and called.substr(1, 2).is_valid_int()):
			_arm_bones.append(i)
	for side: String in ["R", "L"]:
		# In a hanging hand the palm looks at the thigh. Which way that is in the bone's own frame does for every other pose.
		var hand := skeleton.get_bone_global_rest(_bones["hand." + side])
		var along := _along(skeleton, side, true)
		var inward := Vector3(1.0 if side == "R" else -1.0, 0, 0)
		_open[side] = [hand.basis.inverse() * along, hand.basis.inverse() * (inward - along * inward.dot(along)).normalized()]
	if _bones.has("stick"):
		var rest := skeleton.get_bone_global_rest(_bones["stick"])
		_stick_top = rest.origin
		_stick_foot = Vector3(_stick_top.x - 0.035, 0.0, _stick_top.z + 0.075)
		_stick_wrist = skeleton.get_bone_global_rest(_bones["hand.R"]).origin


## From the wrist to the knuckles. The compact figures have a hand in one piece.
func _along(s: Skeleton3D, side: String, resting := false) -> Vector3:
	var hand: int = _bones["hand." + side]
	var pose := s.get_bone_global_rest(hand) if resting else s.get_bone_global_pose(hand)
	if _bones.has("f31." + side):
		var knuckle: int = _bones["f31." + side]
		return ((s.get_bone_global_rest(knuckle) if resting else s.get_bone_global_pose(knuckle)).origin - pose.origin).normalized()
	return pose.basis.y.normalized()


func _palm_length(s: Skeleton3D, side: String) -> float:
	if _bones.has("f31." + side):
		return s.get_bone_global_rest(_bones["f31." + side]).origin.distance_to(s.get_bone_global_rest(_bones["hand." + side]).origin)
	return 0.088


## A hand goes out to a place in the world, stays there a moment and comes back.
func give_hand(at: Vector3, seconds := OFFER_TIME) -> void:
	hand_at = at
	_out_left = seconds
	var here := person.to_local(at)
	# The nearer hand, but never the one that holds the stick or the lantern.
	if _out < 0.05:
		_out_side = "L" if here.x > 0.0 or _bones.has("stick") or _lantern() != null else "R"


func withdraw() -> void:
	_out_left = 0.0


func _process_modification_with_delta(delta: float) -> void:
	var s := get_skeleton()
	if s == null or not is_instance_valid(person) or _bones.is_empty():
		return
	var gait: float = person.get("_gait")
	var steps: Object = person.get("_steps")
	var face: Object = person.get("_face")
	var acts: Variant = person.get("performance")
	var look: Vector2 = acts.head if acts != null else person.get("_look")
	var posture: Vector2 = acts.posture(person.get("figure"), gait) if acts != null else Vector2.ZERO
	var gesture: Vector4 = face.gesture
	_clock += delta
	_feel(face, gait, delta)
	if gait > 0.001:
		_step(s, steps, gait)
	# With a load or an open sheet at arm's length nobody throws the back about.
	_lean(s, posture + Vector2(0.0, _mood.x + _start * (1.0 - 0.55 * maxf(_contact, 0.0))), gesture, gait)
	_shoulders(s)
	_head(s, look + face.inclination, gesture, delta)
	_look_at(s, acts, face, delta)
	var arms: Variant = person.get("_arms")
	if not _palms.is_empty() and _holding(s, delta):
		_out = 0.0
		return
	if is_instance_valid(counter):
		_at_counter(s)
	elif arms != null and not person.get("paper_reader"):
		_reach_for(s, arms)
	elif _offered != null and acts != null and acts.reaching > 0.0:
		_offer(s, acts.offered, acts.reaching, acts.squeeze)
	elif _seated:
		_keep_hands(s)
	elif _bones.has("stick"):
		_stick(s, steps, gait)
	elif _lantern() != null:
		_hang(s, _lantern())
	elif not hands_taken and gait < 0.5:
		_speak_with_a_hand(s, 1.0 - gait * 2.0)
	_give(s, delta, arms != null or hands_taken or is_instance_valid(counter) or gait > 0.35)


## What somebody feels sits in the back before it is said: grief lets the breast sink, worry draws the shoulders up, a smile
## straightens. And nobody goes or stops upright: the body falls into the first step and leans back against the last.
func _feel(face: Object, gait: float, delta: float) -> void:
	var now: Vector4 = face.expression
	var want := Vector2(maxf(-now.z, 0.0) * 0.075 + maxf(now.w, 0.0) * 0.030 - maxf(now.z, 0.0) * 0.022, maxf(now.w, 0.0) * 0.075 + maxf(-now.w, 0.0) * 0.030 - maxf(-now.z, 0.0) * 0.035)
	_mood = _mood.lerp(want, 1.0 - exp(-delta * 1.8))
	var change := (gait - _was_gait) / maxf(delta, 0.001)
	_was_gait = gait
	_start = lerpf(_start, clampf(change * 0.016, -0.055, 0.060), 1.0 - exp(-delta * 7.0))
	_talk = lerpf(_talk, 1.0 if now.y > 0.03 else 0.0, 1.0 - exp(-delta * (3.2 if now.y > 0.03 else 1.3)))


func _shoulders(s: Skeleton3D) -> void:
	if absf(_mood.y) < 0.002 or not _bones.has("clavicle.L"):
		return
	_turn(s, "clavicle.L", Basis(ROLL, _mood.y))
	_turn(s, "clavicle.R", Basis(ROLL, -_mood.y))


## One forearm comes up while its owner speaks, and falls a little on the words that matter. The lines have no sound to take
## the beat from, so it goes by three slow waves that never meet twice.
func _speak_with_a_hand(s: Skeleton3D, free: float) -> void:
	var much: float = float(TALKS.get(_who, 0.0)) * _talk * free * (1.0 - _out)
	if much < 0.01:
		return
	var beat := 0.55 + 0.25 * sin(_clock * 2.7) + 0.20 * sin(_clock * 4.3 + 1.0)
	var side := "R" if sin(_clock * 0.21) > -0.35 else "L"
	var out := 1.0 if side == "L" else -1.0
	var lift := smoothstep(0.0, 0.8, much * absf(sin(_clock * 0.21) + 0.35))
	_turn(s, "upperarm." + side, Basis(PITCH, -0.16 * lift) * Basis(ROLL, out * 0.05 * lift))
	_turn(s, "forearm." + side, Basis(PITCH, -(0.62 + 0.26 * beat) * lift) * Basis(YAW, -out * 0.22 * lift))
	_turn(s, "hand." + side, Basis(PITCH, 0.20 * (beat - 0.5) * lift))


## Giving and taking: the palm goes out to where the child's hands are, open and upward, and the shoulder goes with it.
func _give(s: Skeleton3D, delta: float, taken: bool) -> void:
	_out_left -= delta
	var wanted := hand_at != null and _out_left > 0.0 and not taken
	_out = move_toward(_out, 1.0 if wanted else 0.0, delta * (RISE if wanted else FALL))
	if _out <= 0.0:
		hand_at = null
		return
	var here := s.global_transform.affine_inverse() * (hand_at as Vector3) if hand_at != null else _out_at
	_out_at = here if _out_at == Vector3.ZERO or _out < 0.06 else _out_at.lerp(here, 1.0 - exp(-delta * 9.0))
	var share := smoothstep(0.0, 1.0, _out)
	_turn(s, "ribs", Basis(YAW, clampf(atan2(_out_at.x, _out_at.z), -0.35, 0.35) * 0.30 * share) * Basis(PITCH, 0.07 * share))
	var upper: int = _bones["upperarm." + _out_side]
	var hand: int = _bones["hand." + _out_side]
	var before := s.get_bone_global_pose(hand)
	var shoulder := s.get_bone_global_pose(upper).origin
	var arm := shoulder.distance_to(s.get_bone_global_pose(_bones["forearm." + _out_side]).origin) + s.get_bone_global_pose(_bones["forearm." + _out_side]).origin.distance_to(before.origin)
	var way := _out_at - shoulder
	# Never quite a straight arm.
	var goal := shoulder + way.limit_length(arm * 0.90 + _palm_length(s, _out_side)) - way.normalized() * _palm_length(s, _out_side)
	_two_links(s, upper, _bones["forearm." + _out_side], hand, before.origin.lerp(goal, share), Vector3(0.6 if _out_side == "L" else -0.6, -1.0, -0.5))
	var pose := s.get_bone_global_pose(hand)
	var along := Vector3(way.x, 0.10, way.z).normalized()
	var up := (Vector3.UP - along * along.y).normalized()
	var own: Array = _open[_out_side]
	var from := Basis(own[0], own[1], (own[0] as Vector3).cross(own[1])).orthonormalized()
	var open := Basis(along, up, along.cross(up)).orthonormalized() * from.inverse()
	pose.basis = Basis(before.basis.orthonormalized().get_rotation_quaternion().slerp(open.get_rotation_quaternion(), share)).scaled(before.basis.get_scale())
	s.set_bone_global_pose(hand, pose)


func _turn(s: Skeleton3D, bone: String, by: Basis) -> void:
	# The compact figures have no fingers to bend.
	if not _bones.has(bone):
		return
	var i: int = _bones[bone]
	var pose := s.get_bone_global_pose(i)
	pose.basis = by * pose.basis
	s.set_bone_global_pose(i, pose)


func _lean(s: Skeleton3D, posture: Vector2, gesture: Vector4, gait: float) -> void:
	var stride: float = person.get("_stride")
	var forward := posture.y + gesture.y + 0.028 * gait
	var turn := posture.x - 0.075 * gait * cos(stride - 0.31)
	if absf(forward) + absf(turn) < 0.0005:
		return
	for part: Array in [["spine", 0.38, 0.25], ["chest", 0.34, 0.35], ["ribs", 0.28, 0.40]]:
		_turn(s, part[0], Basis(YAW, turn * part[2]) * Basis(PITCH, forward * part[1]))
	# The head keeps its own direction while the shoulders go.
	_turn(s, "neck", Basis(PITCH, -forward * 0.45))


func _head(s: Skeleton3D, look: Vector2, gesture: Vector4, delta: float) -> void:
	var yaw := look.x
	var pitch := clampf(look.y, -0.55, 0.52)
	if glance is Vector3 or glancing > 0.001:
		var want := _glance_turn
		if glance is Vector3:
			var at: Vector3 = person.to_local(glance) - Vector3(0, person.get("eye"), 0)
			want = Vector2(clampf(atan2(at.x, at.z), -1.05, 1.05), clampf(-atan2(at.y, Vector2(at.x, at.z).length()), -0.35, 0.35))
		_glance_turn = _glance_turn.lerp(want, 1.0 - exp(-delta * 5.0))
		yaw = lerpf(yaw, _glance_turn.x, glancing)
		pitch = lerpf(pitch, _glance_turn.y, glancing)
	var beyond := clampf(absf(yaw) - 0.45, 0.0, 0.6) * signf(yaw)
	if beyond != 0.0:
		_turn(s, "ribs", Basis(YAW, beyond * 0.35))
		yaw -= beyond * 0.35
	var cant := gesture.x
	_turn(s, "neck", Basis(YAW, yaw * 0.36) * Basis(PITCH, pitch * 0.38) * Basis(ROLL, cant * 0.35))
	_turn(s, "head", Basis(YAW, yaw * 0.64) * Basis(PITCH, pitch * 0.62) * Basis(ROLL, cant * 0.65))


## What the eyes are on. They get there first, stay a little, and slip off for a moment as eyes do.
func _look_at(s: Skeleton3D, acts: Variant, face: Object, delta: float) -> void:
	var gesture: Vector4 = face.gesture
	var lid: float = face.expression.x
	var at: Variant = glance
	if at == null and acts != null and acts.attending:
		at = acts.focus
	if at == null:
		at = person.get("gaze")
	if at is Node3D and is_instance_valid(at):
		at = (at as Node3D).call("eyes") if (at as Node3D).has_method("eyes") else (at as Node3D).global_position
	var head: int = _bones["head"]
	var turned := s.get_bone_global_pose(head).basis.orthonormalized() * s.get_bone_global_rest(head).basis.orthonormalized().inverse()
	var want := Vector2(gesture.z, gesture.w) * 0.8
	if at is Vector3 and s.is_inside_tree():
		var from := (s.get_bone_global_pose(_bones["eye.L"]).origin + s.get_bone_global_pose(_bones["eye.R"]).origin) * 0.5
		var way: Vector3 = turned.inverse() * (s.global_transform.affine_inverse() * (at as Vector3) - from)
		var side := atan2(way.x, way.z)
		if absf(side) < 1.25:
			want = Vector2(side, -atan2(way.y, Vector2(way.x, way.z).length())) + Vector2(gesture.z, gesture.w) * 0.32
	# Keep authored glances (for instance, towards the station) in charge.
	if glance == null:
		want += face.glance
	var limit := Vector2(EYE_WIDE, EYE_HIGH)
	_eyes = _eyes.lerp(want.clamp(-limit, limit), 1.0 - exp(-delta * 22.0))
	for eye: String in ["eye.L", "eye.R"]:
		var i: int = _bones[eye]
		var pose := s.get_bone_global_pose(i)
		pose.basis = turned * (Basis(YAW, _eyes.x) * Basis(PITCH, _eyes.y + 0.10 * lid)) * turned.inverse() * pose.basis
		# The closing lid is given room.
		pose.origin -= turned.z * 0.0009 * lid
		s.set_bone_global_pose(i, pose)


## The feet come down where Stride says, so that the ground under them stands still.
func _step(s: Skeleton3D, steps: Object, gait: float) -> void:
	var stride: float = person.get("_stride")
	if not hands_taken:
		for i in _arm_bones:
			s.set_bone_pose_rotation(i, s.get_bone_pose_rotation(i).slerp(s.get_bone_rest(i).basis.get_rotation_quaternion(), gait * 0.92))
		var way := sin(stride - 0.43) * _swing * gait
		_turn(s, "upperarm.L", Basis(PITCH, -way))
		_turn(s, "upperarm.R", Basis(PITCH, way))
		_turn(s, "forearm.L", Basis(PITCH, -maxf(way, 0.0) * 0.55))
		_turn(s, "forearm.R", Basis(PITCH, -maxf(-way, 0.0) * 0.55))
	var hips: int = _bones["hips"]
	var rest_l := s.get_bone_global_rest(_bones["foot.L"])
	var rest_r := s.get_bone_global_rest(_bones["foot.R"])
	var pose := s.get_bone_global_pose(hips)
	var base := s.get_bone_global_rest(hips)
	pose.origin = pose.origin.lerp(base.origin, gait) + Vector3(steps.body.y, steps.body.x - 0.004, 0.012) * gait
	pose.basis = Basis(YAW, 0.060 * gait * cos(stride - 0.10)) * Basis(ROLL, 0.022 * gait * sin(stride)) * pose.basis
	s.set_bone_global_pose(hips, pose)
	# Stride's left is the side of -X, which is the right foot of somebody who faces +Z.
	_leg(s, "R", rest_r, steps.left, steps.body.z, steps.stance.x, gait)
	_leg(s, "L", rest_l, steps.right, steps.body.w, steps.stance.y, gait)


func _leg(s: Skeleton3D, side: String, rest: Transform3D, plant: Vector4, curl: float, stance: float, gait: float) -> void:
	var thigh: int = _bones["thigh." + side]
	var shin: int = _bones["shin." + side]
	var foot: int = _bones["foot." + side]
	var goal := Vector3(rest.origin.x * (1.0 - 0.28 * gait), rest.origin.y + plant.y * gait, lerpf(rest.origin.z, stance + plant.x, gait))
	_two_links(s, thigh, shin, foot, goal, Vector3(rest.origin.x * 0.6, 0.0, 1.0))
	var pose := s.get_bone_global_pose(foot)
	pose.basis = Basis(PITCH, curl * gait) * rest.basis
	s.set_bone_global_pose(foot, pose)
	_turn(s, "toes." + side, Basis(PITCH, -curl * 0.85 * gait))


func _two_links(s: Skeleton3D, upper: int, lower: int, end: int, goal: Vector3, pole: Vector3) -> void:
	var a := s.get_bone_global_pose(upper)
	var b := s.get_bone_global_pose(lower).origin
	var c := s.get_bone_global_pose(end).origin
	var la := a.origin.distance_to(b)
	var lb := b.distance_to(c)
	var way := goal - a.origin
	var d := clampf(way.length(), absf(la - lb) + 0.004, (la + lb) * 0.9992)
	way = way.normalized()
	var out := pole.slide(way)
	if out.length_squared() < 0.0001:
		return
	var along := (la * la - lb * lb + d * d) / (2.0 * d)
	var joint := a.origin + way * along + out.normalized() * sqrt(maxf(la * la - along * along, 0.0))
	a.basis = Basis(Quaternion((b - a.origin).normalized(), (joint - a.origin).normalized())) * a.basis
	s.set_bone_global_pose(upper, a)
	var m := s.get_bone_global_pose(lower)
	c = s.get_bone_global_pose(end).origin
	m.basis = Basis(Quaternion((c - m.origin).normalized(), (a.origin + way * d - m.origin).normalized())) * m.basis
	s.set_bone_global_pose(lower, m)


func _lantern() -> Node3D:
	return (person.get("_carried") as Dictionary).get("lantern")


## A lantern hangs from four fingers of the right hand, a little in front of its owner. person.gd says where, and swings it.
func _hang(s: Skeleton3D, lamp: Node3D) -> void:
	var bail := s.global_transform.affine_inverse() * lamp.global_position
	var along := Vector3(0.10, -0.52, 0.85).normalized()
	var palm := Vector3.RIGHT.slide(along).normalized()
	var hand: int = _bones["hand.R"]
	_two_links(s, _bones["upperarm.R"], _bones["forearm.R"], hand, bail - along * (_palm_length(s, "R") - 0.012) - palm * 0.022, Vector3(-0.35, -0.6, -1.0))
	var own: Array = _open["R"]
	var from := Basis(own[0], own[1], (own[0] as Vector3).cross(own[1])).orthonormalized()
	var pose := s.get_bone_global_pose(hand)
	pose.basis = (Basis(along, palm, along.cross(palm)) * from.inverse()).scaled(pose.basis.get_scale())
	s.set_bone_global_pose(hand, pose)
	for finger in range(2, 6):
		_turn(s, "f%d1.R" % finger, Basis(along.cross(palm), 0.30))
		_turn(s, "f%d2.R" % finger, Basis(along.cross(palm), 0.45))


## Work after the stride, the speaker's lean and the little hitch of a bundle.
## Person owns the prop. Reading its final transform also accounts for stepping aside.
func _holding(s: Skeleton3D, delta: float) -> bool:
	var things: Dictionary = person.get("_carried")
	var held := ""
	if things.has("bundle"):
		held = "bundle"
	elif things.has("folded_blanket"):
		held = "folded_blanket"
	elif things.has("newspaper"):
		held = "newspaper"
	# At first sight (also when continuing a save) the load can already be in hand.
	var want := 0.0 if held.is_empty() else 1.0
	_contact = want if _contact < 0.0 else move_toward(_contact, want, delta / 0.46)
	if _contact <= 0.0:
		return false
	var fold := 0.0
	var crease := Vector3.UP
	if want > 0.0:
		var thing: Node3D = things[held]
		var here := s.global_transform.affine_inverse() * thing.global_transform
		# In the fifth house the sheet folds to half its width. Follow its
		# position and tilt without scaling the hands along with the paper.
		if held == "newspaper":
			fold = clampf(2.0 * (1.0 - thing.scale.x), 0.0, 1.0)
			here.basis = here.basis.scaled_local(thing.scale.inverse())
			crease = here.basis.y.normalized()
		var radius := 0.24
		if held == "bundle" and thing.has_meta("made_of"):
			var made: Array = thing.get_meta("made_of")
			radius = made[1].get("size", radius)
		for palm in _palms:
			var grip: Transform3D
			match held:
				"bundle":
					grip = palm.on_bundle(radius)
				"folded_blanket":
					grip = palm.under_blanket()
				"newspaper":
					grip = palm.on_page(fold)
			palm.last = palm.target(here * grip)
	var amount := smoothstep(0.0, 1.0, _contact)
	for palm in _palms:
		var pole := Vector3(0.65 * palm.side, -0.55, -0.72)
		_place_hand(s, palm, palm.last, pole, amount)
	if held == "newspaper":
		# Keep each thumb behind the curved page and close the grip as it flattens.
		var opening := 0.105 * (1.0 - fold) * amount
		_turn(s, "f11.R", Basis(crease, opening))
		_turn(s, "f11.L", Basis(crease, -opening))
	return true


## Blend in joint space to keep the bones at full length during pickup and release.
func _place_hand(s: Skeleton3D, palm: Palm, goal: Transform3D, pole: Vector3, amount: float) -> void:
	if amount >= 1.0:
		_two_links(s, palm.upper, palm.forearm, palm.wrist, goal.origin, pole)
		palm.turn(s, goal.basis, _seated)
		return
	var joints := [palm.upper, palm.forearm, palm.twist, palm.wrist]
	var before: Array[Quaternion] = []
	for joint: int in joints:
		before.append(s.get_bone_pose_rotation(joint))
	_two_links(s, palm.upper, palm.forearm, palm.wrist, goal.origin, pole)
	palm.turn(s, goal.basis, _seated)
	for i in joints.size():
		var joint: int = joints[i]
		s.set_bone_pose_rotation(joint, before[i].slerp(s.get_bone_pose_rotation(joint), amount))


## The younger child opens the fingers that normally curl into her lap.
## They close a little later than the wrist, once Kiran has reached her.
func _offer(s: Skeleton3D, at: Transform3D, amount: float, squeeze: float) -> void:
	var frame := Palm.frame(at.origin, at.basis.z, at.basis.y)
	_place_hand(s, _offered, _offered.target(frame), Vector3(0.72, -0.85, -0.18), amount)
	var spread := amount * (1.0 - squeeze * 0.54)
	for i in range(2, 6):
		_turn(s, "f%d1.L" % i, Basis(at.basis.x, spread * (0.48 + 0.035 * (i - 2))))
		_turn(s, "f%d2.L" % i, Basis(at.basis.x, spread * 0.21))
	_turn(s, "f11.L", Basis(at.basis.x, -amount * (1.08 - 0.12 * squeeze)))
	_turn(s, "f12.L", Basis(at.basis.x, amount * 0.23 * squeeze))


## The game already works out where the hands hold the tin or a printing block (arms.gd).
func _reach_for(s: Skeleton3D, arms: Object) -> void:
	for one: Array in [["R", arms.left], ["L", arms.right]]:
		var arm: Object = one[1]
		var hand: int = _bones["hand." + one[0]]
		var pose := s.get_bone_global_pose(hand)
		var palm := _along(s, one[0]) * _palm_length(s, one[0])
		var goal: Vector3 = arm.hand - palm * 1.15
		var pole: Vector3 = arm.pole
		_two_links(s, _bones["upperarm." + one[0]], _bones["forearm." + one[0]], hand, goal, pole)
		var after := s.get_bone_global_pose(hand)
		after.basis = pose.basis
		s.set_bone_global_pose(hand, after)


## The little sister keeps shop: each palm goes where the game puts it, on the wood, at the cup or in the air between.
func _at_counter(s: Skeleton3D) -> void:
	var hands: Array = counter.get("hands")
	for i in 2:
		var side: String = ["R", "L"][i]
		var hand: int = _bones["hand." + side]
		var place := (hands[i] as Node3D).transform
		_two_links(s, _bones["upperarm." + side], _bones["forearm." + side], hand, place.origin, Vector3(-0.8 if i == 0 else 0.8, -0.9, -0.6))
		var pose := s.get_bone_global_pose(hand)
		var along := _along(s, side)
		pose.basis = Basis(Quaternion(along, place.basis.z.normalized())) * pose.basis
		s.set_bone_global_pose(hand, pose)


## Both hands of somebody sitting stay on the stick, or in the lap, when the shoulders turn to another.
func _keep_hands(s: Skeleton3D) -> void:
	if not _bones.has("stick"):
		return
	for side: String in ["R", "L"]:
		var hand: int = _bones["hand." + side]
		var held := s.get_bone_global_pose(hand)
		var rest := s.get_bone_global_rest(hand)
		_two_links(s, _bones["upperarm." + side], _bones["forearm." + side], hand, rest.origin, Vector3(-0.9 if side == "R" else 0.9, -0.5, -0.5))
		held.origin = s.get_bone_global_pose(hand).origin
		held.basis = rest.basis
		s.set_bone_global_pose(hand, held)


## Grandfather's hand stays on his stick, and the stick's end stays on the ground until he lifts it.
func _stick(s: Skeleton3D, steps: Object, gait: float) -> void:
	var top := _stick_top + Vector3(0, steps.body.x * 0.6, 0.02) * gait
	var foot := _stick_foot + Vector3(-0.05, steps.staff.y, steps.staff.x) * gait
	var was := (_stick_foot - _stick_top).normalized()
	var i: int = _bones["stick"]
	var pose := s.get_bone_global_rest(i)
	pose.basis = Basis(Quaternion(was, (foot - top).normalized())) * pose.basis
	pose.origin = top
	s.set_bone_global_pose(i, pose)
	var hand: int = _bones["hand.R"]
	var before := s.get_bone_global_rest(hand).basis
	_two_links(s, _bones["upperarm.R"], _bones["forearm.R"], hand, top + _stick_wrist - _stick_top, Vector3(-0.5, 0.0, -1.0))
	var held := s.get_bone_global_pose(hand)
	held.basis = before
	s.set_bone_global_pose(hand, held)
