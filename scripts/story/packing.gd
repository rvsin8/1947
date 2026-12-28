extends Node
## Sunday, 10 August 1947: one cloth, room for three things, and a walk through the lane to say
## goodbye without calling it that. What the child knows is worth something to other people here, too;
## and at home Grandfather says something that Father is not meant to hear.

const AssetFactory := preload("res://scripts/core/asset_factory.gd")
const Doings := preload("res://scripts/story/doings.gd")
const Facts := preload("res://scripts/story/facts.gd")
const FamilyPerformance := preload("res://scripts/world/family/performance.gd")
const Measure := preload("res://scripts/story/measure.gd")
const GreenWindow := preload("res://scripts/story/green_window.gd")
const Lane := preload("res://scripts/world/lane.gd")
const Places := preload("res://scripts/story/places.gd")
const RagDoll := preload("res://scripts/world/family/rag_doll.gd")
const ShopHour := preload("res://scripts/story/shop_hour.gd")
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
var phase := "intro"
var live := false
var elapsed := 0.
var roof := ShopHour.Roof.new()
var measure := Measure.new()
var _last_plate := -1
var _last_light := -1.
var alone := false
var _saved := .0
var _next := 0
var _aside := ""
var _who := ""
var _course := ""
var _choice := ""
var _stays := {}
var _home := false
var _fresh := true

var _things: Dictionary = {}
var _cloth: Node3D
var _tied: Node3D
var _lift: Tween
var _spoken_of: Array[String] = []
var _asked: Array[String] = []


func _init(teller: Node) -> void:
	story = teller
	roof.line = GreenWindow.new()


func _exit_tree() -> void:
	if is_instance_valid(story.person("sister")):
		story.person("sister").performance.reset()
	if is_instance_valid(roof.line.toy):
		roof.line.toy.queue_free()
		if is_instance_valid(story):
			story.voices.erase("noor")
	if is_instance_valid(measure.hands):
		measure.hands.queue_free()
	if is_instance_valid(roof.hands):
		roof.hands.queue_free()
	# What is held hangs from the child's eyes, not from this node.
	if held != "" and is_instance_valid(_things[held]):
		(_things[held] as Node3D).queue_free()


## The clock belongs to the house, including time spent in the lane.
func advance(dt: float) -> void:
	elapsed += dt
	if phase=="lane":
		roof.advance(story,dt)
		measure.advance(story,dt)
	if not story._previewing and phase not in ["home","night"]:
		_day()
	if elapsed-_saved>=6.:
		story._keep()


func _day() -> void:
	var minute := mini(floori(elapsed/ShopHour.Clock.PACE),180)
	if elapsed-_last_light>=.45:
		story.stage.season.between("sunday","noon",clampf(elapsed/(180.*ShopHour.Clock.PACE),.0,1.))
		_last_light = elapsed
	var bell := floori(minute/10.)
	if bell!=_last_plate:
		var time := "%d:%02d" % [9+floori(minute/60.),minute%60]
		story.hud.plate(Text.PLATES.bundle+"   ·   "+time+(" AM" if minute<180 else " PM"))
		_last_plate = bell


func record() -> Dictionary:
	_saved = elapsed
	for talk in story.talks:
		if talk.title=="stays":
			_stays = talk.snapshot()
	return {"phase":phase,"elapsed":elapsed,"held":held,"objects":_spoken_of.duplicate(),
		"asked":_asked.duplicate(),"alone":alone,"next":_next,"child":story.player.snapshot(),
		"roof":roof.record(),"line":roof.line.record(),"height":measure.record(),
		"aside":_aside,"who":_who,"course":_course,"choice":_choice,"stays":_stays.duplicate(true)}


static func _number(v: Variant, most: float) -> float:
	return clampf(v,0.,most) if ShopHour._number(v) else .0


func _read(data: Dictionary) -> void:
	var d: Doings = story.doings
	if data.get("phase") not in ["intro","pack","tied","lane","home","night"]:
		d.carried.clear()
		d.told.clear()
		return
	phase = data.phase
	_fresh = false
	elapsed = _number(data.get("elapsed"),86400.)
	_saved = elapsed
	_next = int(_number(data.get("next"),20))
	if phase not in ["intro","pack"] and d.carried.size()!=Doings.ROOM:
		phase = "pack"
		_next = 0
	if phase in ["intro","pack","tied"]:
		d.told.clear()
	if phase=="pack":
		var item: Variant = data.get("held")
		if item is String and SHAPES.has(item) and not item in d.carried:
			held = item
		if data.get("aside")=="item" and held!="":
			_aside = "item"
		if data.get("aside")=="full" and d.carried.size()==Doings.ROOM:
			_aside = "full"
	var objects: Variant = data.get("objects")
	if objects is Array:
		for id in SHAPES:
			if id in objects:
				_spoken_of.append(id)
	if phase in ["lane","home","night"]:
		alone = is_same(data.get("alone"),true) or phase!="lane"
		if data.get("stays") is Dictionary:
			_stays = data.stays
		if data.get("asked") is Array:
			for id in data.asked:
				if id is String and id in Doings.PEOPLE and id not in _asked:
					_asked.append(id)
		for id in Doings.PEOPLE:
			if d.told.has(id) and id not in _asked:
				_asked.append(id)
		if phase=="lane" and data.get("who") is String and data.who in Doings.PEOPLE and data.get("course") in ["margin","secret","ask","choose","reply","short"]:
			_who = data.who
			_course = data.course
			if data.get("choice")=="nothing":
				_choice = "nothing"
			elif d.told.has(_who):
				_choice = d.told[_who].fact
			if _course=="reply" and _choice=="":
				_course = "choose"
			if _course=="margin" and not Text.IN_THE_MARGIN.has(d.fold):
				_course = "ask"
	var at: Variant = data.get("child")
	var in_lane := phase=="lane" and _who==""
	if in_lane:
		roof.read(data.get("roof"))
		if not roof.climbing:
			roof.line.read(data.get("line"))
			if not roof.line.active():
				measure.read(data.get("height"),d.measure)
	if ShopHour.valid_spot(at) and (absf(at[1])<.65 or in_lane):
		story.player.return_to(at)


## All dialogue is selected from the script, never loaded from a save.
## At most the unfinished line is heard again.
func _speak(lines: Array, freeze := true, on_line := Callable()) -> void:
	var could: bool = story.player.can_move
	if freeze:
		story.player.can_move = false
	story.speaking = true
	while _next<lines.size():
		story._keep()
		await story._say_one(lines[_next],on_line)
		_next += 1
	_next = 0
	story.speaking = false
	if freeze:
		story.player.can_move = could


## Which way the sister looks while her things are being chosen.
func _sister() -> FamilyPerformance:
	return story.person("sister").performance


## How a thing lies when it is put back. The doll shows its face.
static func _turn_of(id: String) -> float:
	return Places.THINGS[id][1] + (180.0 if id == "doll" else 0.0)


func play(data := {}) -> void:
	_read(data)
	var d: Doings = story.doings
	var tied := phase not in ["intro","pack"]
	if tied:
		_bundle()
	else:
		_cloth = _put("open_cloth", {}, Places.CLOTH, 2.0)
		# Sit facing the space between the cloth and the doll, on the same spot.
		# Keep the story's sightline, including when she turns back to listen.
		_sister().seat_turn = deg_to_rad(142.0)
	for id: String in Text.THINGS:
		var index := d.carried.find(id)
		if tied and index>=0:
			continue
		var at: Vector3 = Places.THINGS[id][0] if index<0 else Places.CLOTH+Places.IN_CLOTH[index]
		var angle: Vector3 = Vector3(0,_turn_of(id),0) if index<0 else SHAPES[id][2]
		var item := _put(SHAPES[id][0], SHAPES[id][1], at, 0.)
		item.rotation_degrees = angle
		_things[id] = item
	if held!="":
		_hold(held,true)
	live = true
	if phase=="intro":
		await _speak(Text.SCENES["bundle_start"])
		story.look_ahead()
		phase = "pack"
	story._free()
	if phase=="pack":
		await _pack()
	elif phase in ["tied","lane"]:
		story._offer_chats("bundle")
		story.drop_spot("chat_mother")
	if phase=="tied":
		var left: Array = []
		for id: String in Text.LEFT_BEHIND:
			if not (id in d.carried):
				left.append(Text.LEFT_BEHIND[id])
		var lines: Array = left+Text.SCENES["bundle_tied"]
		if elapsed<GreenWindow.SEWING-10.:
			lines.append(["sister","Two taps on the roof. Noor wants you before she goes for her fitting."])
		# What stays behind stays where it was, and somebody says so. She looks at the
		# doll from the first word about it until the talk has moved on.
		_sister().seat_turn = deg_to_rad(142.0)
		if "doll" in d.carried:
			_sister().cue(_tied, 2.2, 0.04)
		await _speak(lines, true, func(_who: String, words: String, _seconds: float) -> void:
			if words == Text.LEFT_BEHIND["doll"][1]:
				_sister().cue(_things["doll"], INF, 0.20)
			elif words == Text.SCENES["bundle_tied"][0][1]:
				_sister().release())
		story.look_ahead()
		phase = "lane"
		_fresh = true
	if phase=="lane":
		await _say_goodbye()
	else:
		story.stage.lane.home_door.swing(true,0.)
		story._bring(Places.LANE_ON_SUNDAY)
		story._bring(Places.HE_STAYS)
	if phase=="home":
		await _speak(Text.SCENES["bundle_end"])
		phase = "night"
		story._keep()


func _bundle() -> Node3D:
	_tied = _put("bundle", {"size": 0.27, "cloth": "madder"}, Places.CLOTH, 30.0)
	return _tied


## What was not taken, for the yard of the following Wednesday, each thing where it stood. Father has the
## key with him, and the papers are in his coat again or in the trunk.
static func left_out(carried: Array[String]) -> Array[Node3D]:
	var left: Array[Node3D] = []
	for id: String in ["seeds", "pot", "blanket", "doll"]:
		if carried.is_empty() or id in carried:
			continue
		var made: Node3D = RagDoll.make() if id == "doll" else AssetFactory.create(SHAPES[id][0], SHAPES[id][1])
		made.name = id.capitalize()
		made.position = Places.THINGS[id][0]
		made.rotation_degrees.y = Places.THINGS[id][1]
		left.append(made)
	return left


func _put(asset: String, params: Dictionary, at: Vector3, turn: float) -> Node3D:
	var settings := params.duplicate()
	settings["held"] = true
	var made := RagDoll.make() if asset == "rag_doll" else AssetFactory.create(asset, settings)
	made.position = at
	made.rotation_degrees.y = turn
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
	if _fresh:
		story.hud.hint(Text.HINTS["pack"], 14.0)
	if _aside!="":
		_remark()
	story._keep()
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
	_bundle()
	phase = "tied"
	story._keep()


func _say_how_many() -> void:
	var n: int = story.doings.carried.size()
	story.hud.aim(Text.AIMS["packed"] if n == Doings.ROOM else Text.AIMS["pack"] % n)


func _hold(id: String, quiet := false) -> void:
	held = id
	var thing: Node3D = _things[id]
	var from := thing.global_position
	thing.reparent(story.player.camera, false)
	thing.position = IN_HAND
	thing.rotation_degrees = Vector3(8, 24, 0)
	if id == "doll":
		thing.rotation_degrees = Vector3(-8, -19, -3)
		if quiet:
			# From a save: it was in the hand already.
			thing.position = RagDoll.IN_HAND
		else:
			# Let the sister follow a continuous lift from the floor or cloth. A
			# quick put-back can interrupt it without ever moving the camera.
			thing.position = story.player.camera.to_local(from)
			_lift = create_tween()
			_lift.tween_property(thing, "position", RagDoll.IN_HAND, 0.40).set_trans(Tween.TRANS_SINE)
			_sister().cue(thing, 0.82, 0.065, story.player)
	_throw_shadow(thing, false)
	if not quiet:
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
		_aside = "item"
		await _remark()
	else:
		story._keep()


func _remark() -> void:
	var item := held
	await _speak([Text.THINGS[item][1]] if _aside=="item" else Text.SCENES["bundle_full"],false)
	if _aside=="item" and item=="doll" and held=="doll":
		_sister().release()
	_aside = ""
	story.look_ahead()
	story._keep()


func _put_back() -> void:
	var doll := held == "doll"
	_let_go(Places.THINGS[held][0], Vector3(0, _turn_of(held), 0))
	if doll:
		_sister().cue(_things["doll"], 1.22, 0.10)
	story._keep()


func _lay_down() -> void:
	var id := held
	story.doings.carried.append(id)
	_let_go(Places.CLOTH + Places.IN_CLOTH[story.doings.carried.size() - 1], SHAPES[id][2])
	if id == "doll":
		_sister().cue(_things[id], 1.1, 0.035)
	_say_how_many()
	if story.doings.carried.size() == Doings.ROOM:
		_aside = "full"
		await _remark()
	else:
		story._keep()


## Always the one that was laid there last, so that the others keep their places.
func _take_out() -> void:
	_hold(story.doings.carried.pop_back())
	_say_how_many()
	story._keep()


# ---------------------------------------------------------------- goodbye, without the word

func _say_goodbye() -> void:
	var player: Node3D = story.player
	story._bring(Places.LANE_ON_SUNDAY)
	if _fresh:
		story._open_home_door()
	else:
		story.stage.lane.home_door.swing(true,.0)
	story.hud.aim(Text.AIMS["go_home"] if _asked.size()==Doings.PEOPLE.size() else Text.AIMS["goodbyes"])
	if _fresh:
		story.hud.hint(Text.HINTS["passing_on"], 16.0)
	for who in Doings.PEOPLE:
		var person := who
		story.add_spot("bye_" + who, "talk to " + story._called(who), story.person(who), func() -> void: _meet(person)).reaching(2.4)
	if alone:
		_private_words()
	else:
		story.add_spot("not_yet", "talk to Mother", story.person("mother"), func() -> void:
			await story.say(Text.SCENES["bundle_not_yet"])
			story.look_ahead()).reaching(2.3)
	roof.begin(story)
	measure.begin(story)
	if _who!="":
		_meet(_who)
	story._keep()
	while not _home:
		if not alone and player.position.x < -5.2 and not _sees_the_yard():
			_private_words()
			story._keep()
		if story.knots.heard.has("he_stays") and not story.knots.is_tied("he_stays"):
			story.hint_once("keep", 14.0)
		await story.ticked
	story.stop_talk("stays")
	phase = "home"
	story._keep()


func _private_words() -> void:
	alone = true
	story.drop_spot("not_yet")
	story.drop_spot("chat_grandfather")
	story._bring(Places.HE_STAYS)
	var talk: Node = story.start_talk("stays")
	if not _stays.is_empty():
		talk.take_up(_stays)
	story.add_spot("home", "tell Mother that I am back", story.person("mother"), func() -> void: _home = true).reaching(2.3)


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
	var d: Doings = story.doings
	if _who=="":
		_who = who
		if d.told.has(who):
			_course = "short"
		elif who=="neighbour" and who not in _asked and d.fold in ["until","lahore"]:
			_course = "margin"
		else:
			_course = "ask"
	if _course=="short":
		await _speak([[who, about["after"]]],false)
	if _course=="margin":
		await _speak(Text.IN_THE_MARGIN[d.fold])
		_course = "ask" if story.knots.knows("quiet_door",Facts.Part.WHAT | Facts.Part.CAUSE) else "secret"
	if _course=="secret":
		# She has told the child about her hinge, but not when she oiled it.
		await _speak(Text.IN_THE_MARGIN.secret)
		story._on_learned("quiet_door",Facts.Part.WHAT | Facts.Part.CAUSE)
		_course = "ask"
	if _course=="ask":
		await _speak(about["asks"] if not (who in _asked) else about["asks"].slice(1))
		if not who in _asked:
			_asked.append(who)
		_course = "choose"
	if _course=="choose":
		var lines: Array = []
		for id in _worth_telling():
			lines.append([id, _what(who, id)])
		lines.append(["nothing", Text.BLANKETS])
		story._keep()
		_choice = await story.ask(lines)
		if _choice!="nothing":
			d.tell(who,_choice,story.knots.knows(_choice,Facts.Part.CAUSE))
		_course = "reply"
	if _course=="reply":
		if _choice=="nothing":
			await _speak([["child", Text.BLANKETS]] + about["nothing"])
		elif _choice in Text.IN_OTHER_WORDS and d.told.has(who):
			var whole: bool = d.told[who].whole
			var words: Array = [["child", _what(who, _choice)]]
			# Nobody asks how the child knows what they told each other.
			if not (_choice in Text.HEARD_BEFORE[who]):
				words.append([who, Text.HOW])
				words.append(["child", Text.IN_OTHER_WORDS[_choice][1]] if whole else Text.SHOWN["no_cause"])
			var answer: Array = Text.PASSED_ON[who][_choice][1] if whole and Text.PASSED_ON[who].has(_choice) else about["half"]
			await _speak(words+answer)
	_who = ""
	_choice = ""
	_course = ""
	story.look_ahead()
	if _asked.size() == Doings.PEOPLE.size():
		story.hud.aim(Text.AIMS["go_home"])
	story._keep()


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
