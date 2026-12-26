extends Node
## Sunday, 10 August 1947: one cloth, room for three things, and a walk through the lane to say
## goodbye without calling it that. What the child knows is worth something to other people here, too;
## and at home Grandfather says something that Father is not meant to hear.

const AssetFactory := preload("res://scripts/core/asset_factory.gd")
const Doings := preload("res://scripts/story/doings.gd")
const Facts := preload("res://scripts/story/facts.gd")
const FamilyPerformance := preload("res://scripts/world/family/performance.gd")
const Lane := preload("res://scripts/world/lane.gd")
const Places := preload("res://scripts/story/places.gd")
const RagDoll := preload("res://scripts/world/family/rag_doll.gd")
const Text := preload("res://scripts/story/script_text.gd")

## Each thing's shape, and how it lies in the cloth.
const SHAPES := {
	"key": ["house_key", {}, Vector3(-84, 40, 0)],
	"seeds": ["seed_twist", {}, Vector3.ZERO],
	"pot": ["ghara", {"stuff": "brass", "scale": 0.52}, Vector3.ZERO],
	"blanket": ["folded_blanket", {}, Vector3(0, 14, 0)],
	"papers": ["tied_papers", {}, Vector3(0, -22, 0)],
	"doll": ["rag_doll", {}, Vector3(-74, 24, 0)],
}
## Where the child holds what it carries, seen from its eyes.
const IN_HAND := Vector3(0.21, -0.33, -0.56)
## Nobody listens to a longer list than this.
const MOST_WORDS := 5

var story: Node  # story.gd, which makes this node.
## The thing in the child's hands, or "".
var held := ""

var _things: Dictionary = {}
var _cloth: Node3D
var _lift: Tween
var _spoken_of: Array[String] = []
var _asked: Array[String] = []


func _init(teller: Node) -> void:
	story = teller


func _exit_tree() -> void:
	if is_instance_valid(story.person("sister")):
		story.person("sister").performance.reset()
	# What is held hangs from the child's eyes, not from this node.
	if held != "" and is_instance_valid(_things[held]):
		(_things[held] as Node3D).queue_free()


func play() -> void:
	# Sit facing the space between the cloth and the doll, on the same spot.
	# Keep the story's sightline, including when she turns back to listen.
	story.person("sister").performance.seat_turn = deg_to_rad(142.0)
	_cloth = _put("open_cloth", {}, Places.CLOTH, 2.0)
	for id: String in Text.THINGS:
		_things[id] = _put(SHAPES[id][0], SHAPES[id][1], Places.THINGS[id][0], Places.THINGS[id][1])
	await story.say(Text.SCENES["bundle_start"], true)
	story.look_ahead()
	story._free()
	await _pack()
	await _say_goodbye()


func _put(asset: String, params: Dictionary, at: Vector3, turn: float) -> Node3D:
	var settings := params.duplicate()
	settings["held"] = true
	var made := RagDoll.make() if asset == "rag_doll" else AssetFactory.create(asset, settings)
	made.position = at
	made.rotation_degrees.y = turn + (180.0 if asset == "rag_doll" else 0.0)
	add_child(made)
	return made


# ---------------------------------------------------------------- three things

func _pack() -> void:
	var doings: Doings = story.doings
	for id: String in Text.THINGS:
		var thing := id
		var words: String = Text.THINGS[id][0]
		var at: Vector3 = Places.THINGS[id][0] + Vector3(0, 0.08, 0)
		story.add_spot("take_" + id, "take " + words, at, func() -> void: _pick_up(thing)).reaching(2.0).only(
				func() -> bool: return held == "" and not (thing in doings.carried))
		story.add_spot("back_" + id, "put %s back" % words, at, func() -> void: _put_back()).reaching(2.0).only(
				func() -> bool: return held == thing)
	var cloth := Places.CLOTH + Vector3(0, 0.05, 0)
	var lay: RefCounted = story.add_spot("lay", "", cloth, _lay_down).reaching(2.1).only(
			func() -> bool: return held != "" and doings.carried.size() < Doings.ROOM)
	var out: RefCounted = story.add_spot("out", "", cloth, _take_out).reaching(2.1).only(
			func() -> bool: return held == "" and not doings.carried.is_empty())
	var done := [false]
	story.add_spot("done", "tell Mother that this is all", story.person("mother"), func() -> void: done[0] = true).reaching(2.3).only(
			func() -> bool: return held == "" and doings.carried.size() == Doings.ROOM)
	story._offer_chats("bundle")
	_say_how_many()
	story.hud.hint(Text.HINTS["pack"], 14.0)
	while not done[0]:
		if held != "":
			lay.words = "lay %s in the cloth" % Text.THINGS[held][0]
		if not doings.carried.is_empty():
			out.words = "take %s out of the cloth again" % Text.THINGS[doings.carried[-1]][0]
		await story.ticked
	for id: String in Text.THINGS:
		story.drop_spot("take_" + id)
		story.drop_spot("back_" + id)
	for id: String in ["lay", "out", "done", "chat_mother"]:
		story.drop_spot(id)
	story.hud.aim("")
	story.hud.drop_hint()
	story.sounds.play("cloth")
	for id in doings.carried:
		(_things[id] as Node3D).queue_free()
	_cloth.queue_free()
	var tied := _put("bundle", {"size": 0.27, "cloth": "madder"}, Places.CLOTH, 30.0)
	# What stays behind stays where it was, and somebody says so.
	var sister: FamilyPerformance = story.person("sister").performance
	var left: Array = []
	for id: String in Text.LEFT_BEHIND:
		if not (id in doings.carried):
			left.append(Text.LEFT_BEHIND[id])
	if "doll" in doings.carried:
		sister.cue(tied, 2.2, 0.04)
		await story.say(left, true)
	else:
		# The doll is the last line. A fast reader still gets the turn at its start.
		await story.say(left.slice(0, -1), true)
		sister.cue(_things["doll"], INF, 0.20)
		await story.say(left.slice(-1), true)
	sister.release()
	await story.say(Text.SCENES["bundle_tied"], true)
	story.look_ahead()


func _say_how_many() -> void:
	var n: int = story.doings.carried.size()
	story.hud.aim(Text.AIMS["packed"] if n == Doings.ROOM else Text.AIMS["pack"] % n)


func _hold(id: String) -> void:
	held = id
	var thing: Node3D = _things[id]
	var from := thing.global_position
	thing.reparent(story.player.camera, false)
	thing.position = IN_HAND
	thing.rotation_degrees = Vector3(8, 24, 0)
	if id == "doll":
		# Let the sister follow a continuous lift from the floor or cloth. A
		# quick put-back can interrupt it without ever moving the camera.
		thing.position = story.player.camera.to_local(from)
		_lift = create_tween()
		_lift.tween_property(thing, "position", RagDoll.IN_HAND, 0.40).set_trans(Tween.TRANS_SINE)
		thing.rotation_degrees = Vector3(-8, -19, -3)
		story.person("sister").performance.cue(thing, 0.82, 0.065, story.player)
	_throw_shadow(thing, false)
	story.sounds.play("cloth")


func _let_go(at: Vector3, turn: Vector3) -> void:
	if _lift != null:
		_lift.kill()
		_lift = null
	var thing: Node3D = _things[held]
	thing.reparent(self, false)
	thing.position = at
	thing.rotation_degrees = turn
	_throw_shadow(thing, true)
	held = ""
	story.sounds.play("cloth")


func _throw_shadow(thing: Node3D, on: bool) -> void:
	for part: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _pick_up(id: String) -> void:
	_hold(id)
	if not (id in _spoken_of):
		_spoken_of.append(id)
		await story.say([Text.THINGS[id][1]])
		if id == "doll" and held == "doll":
			story.person("sister").performance.release()
		story.look_ahead()


func _put_back() -> void:
	var doll := held == "doll"
	_let_go(Places.THINGS[held][0], Vector3(0, Places.THINGS[held][1] + (180.0 if doll else 0.0), 0))
	if doll:
		story.person("sister").performance.cue(_things["doll"], 1.22, 0.10)


func _lay_down() -> void:
	var id := held
	story.doings.carried.append(id)
	_let_go(Places.CLOTH + Places.IN_CLOTH[story.doings.carried.size() - 1], SHAPES[id][2])
	if id == "doll":
		story.person("sister").performance.cue(_things[id], 1.1, 0.035)
	_say_how_many()
	if story.doings.carried.size() == Doings.ROOM:
		await story.say(Text.SCENES["bundle_full"])
		story.look_ahead()


## Always the one that was laid there last, so that the others keep their places.
func _take_out() -> void:
	_hold(story.doings.carried.pop_back())
	_say_how_many()


# ---------------------------------------------------------------- goodbye, without the word

func _say_goodbye() -> void:
	var player: Node3D = story.player
	story._bring(Places.LANE_ON_SUNDAY)
	story._open_home_door()
	story.hud.aim(Text.AIMS["goodbyes"])
	story.hud.hint(Text.HINTS["passing_on"], 16.0)
	for who in Doings.PEOPLE:
		var person := who
		story.add_spot("bye_" + who, "talk to " + story._called(who), story.person(who), func() -> void: _meet(person)).reaching(2.4)
	story.add_spot("not_yet", "talk to Mother", story.person("mother"), func() -> void:
		await story.say(Text.SCENES["bundle_not_yet"])
		story.look_ahead()).reaching(2.3)
	var home := [false]
	var alone := false
	while not home[0]:
		if not alone and player.position.x < -5.2 and not _sees_the_yard():
			alone = true
			story.drop_spot("not_yet")
			story.drop_spot("chat_grandfather")
			story._bring(Places.HE_STAYS)
			story.start_talk("stays")
			story.add_spot("home", "tell Mother that I am back", story.person("mother"), func() -> void: home[0] = true).reaching(2.3)
		if story.knots.heard.has("he_stays") and not story.knots.is_tied("he_stays"):
			story.hint_once("keep", 14.0)
		await story.ticked
	story.stop_talk("stays")
	await story.say(Text.SCENES["bundle_end"], true)


## Mother and Grandfather only ever change places behind the child's back.
func _sees_the_yard() -> bool:
	var eyes: Camera3D = story.player.camera
	for role: String in Places.HE_STAYS:
		for at: Vector3 in [Places.HE_STAYS[role][1], story.person(role).position]:
			if eyes.is_position_in_frustum(at + Vector3(0, 1.0, 0)):
				return true
	return false


## Somebody wants to know something, and the child has one thing to give, or the blankets.
func _meet(who: String) -> void:
	var about: Dictionary = Text.GOODBYES[who]
	var doings: Doings = story.doings
	if doings.told.has(who):
		await story.say([[who, about["after"]]])
		story.look_ahead()
		return
	await story.say(about["asks"] if not (who in _asked) else about["asks"].slice(1), true)
	if not (who in _asked):
		_asked.append(who)
	var lines: Array = []
	for id in _worth_telling():
		lines.append([id, _what(who, id)])
	lines.append(["nothing", Text.BLANKETS])
	var said: String = await story.ask(lines)
	if said == "nothing":
		await story.say([["child", Text.BLANKETS]] + about["nothing"], true)
	else:
		var whole: bool = story.knots.knows(said, Facts.Part.CAUSE)
		doings.tell(who, said, whole)
		var words: Array = [["child", _what(who, said)]]
		# Nobody asks how the child knows what they told each other.
		if not (said in Text.HEARD_BEFORE[who]):
			words.append([who, Text.HOW])
			words.append(["child", Text.IN_OTHER_WORDS[said][1]] if whole else Text.SHOWN["no_cause"])
		await story.say(words + (Text.PASSED_ON[who][said][1] if whole else about["half"]), true)
	story.look_ahead()
	if _asked.size() == Doings.PEOPLE.size():
		story.hud.aim(Text.AIMS["go_home"])


func _what(who: String, id: String) -> String:
	return Text.TO_HER_FACE if who == "neighbour" and id == "quiet_door" else Text.IN_OTHER_WORDS[id][0]


## What the child could tell: the knots first, then what it heard last.
func _worth_telling() -> Array[String]:
	var out: Array[String] = []
	var loose: Array[String] = story.knots.loose()
	loose.reverse()
	for id: String in story.knots.tied() + loose:
		if story.knots.knows(id, Facts.Part.WHAT) and out.size() < MOST_WORDS:
			out.append(id)
	return out
