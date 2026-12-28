extends Node
## Sunday, 17 August 1947: the line is made public. Mother's sister lives on the other side of it, and
## there is one card, with room for three lines: what, how we know it, and when that was. This time
## somebody else will have to go by what the child says. What was so on Thursday may no longer be so,
## and only a child that goes and looks finds that out.

const CardView := preload("res://scripts/ui/card_view.gd")
const Conversation := preload("res://scripts/story/conversation.gd")
const Facts := preload("res://scripts/story/facts.gd")
const Lane := preload("res://scripts/world/lane.gd")
const Places := preload("res://scripts/story/places.gd")
const Text := preload("res://scripts/story/script_text.gd")

## The line with which the lampman says how he knows about the road.
const HE_WALKED := 2

var story: Node  # story.gd, which makes this node.
## The family has left the lane, and waits by the carts.
var away := false
## What the child has seen with its own eyes today.
var looked: Array[String] = []
var heard_road := false

var _view: CardView
var _stage := ""
var _draft := {}
var _lamp := -1.0


## An empty line with a key has been deliberately left blank. A line
## without a key still belongs to the child. Preserve that distinction.
func record() -> Dictionary:
	var p: Node = story.player
	var at: Vector3 = p.position
	var state := {"stage":_stage, "writing":_draft.duplicate(), "looked":looked.duplicate(), "heard":heard_road,
			"at":[at.x,at.y,at.z,rad_to_deg(p.yaw),rad_to_deg(p.pitch)]}
	if not away and _stage in ["give","sent"]:
		var man: Node3D = story.person("lampman")
		var path := Places.LAMPMAN_TO_DOOR
		var start: Vector3 = Places.LAMPMAN_COMES[1]
		var along := start.distance_to(path[0])
		state.lamp = start.distance_to(man.position) if man.position.z<path[0].z else along+path[0].distance_to(man.position)
	return state


func _ink(step: String) -> void:
	_stage = step
	story._keep()


static func _number(x: Variant) -> bool:
	return (x is int or x is float) and is_finite(x)


func _restore(saved: Dictionary) -> void:
	if saved.get("stage") not in ["look","write","give","sent"]:
		return
	_stage = "look"
	if saved.get("looked") is Array:
		for thing: Variant in saved.looked:
			if thing is String and thing in ["door","gate"] and not thing in looked and (not away or thing=="gate"):
				looked.append(thing)
	heard_road = is_same(saved.get("heard"),true)
	var at: Variant = saved.get("at")
	if at is Array and at.size()==5 and at.all(_number) and absf(at[1])<1.0:
		var safe := Rect2(-11.8,-25.6,41.0,36.0) if away else Rect2(-13.0,-17.4,26.0,30.7)
		if safe.has_point(Vector2(at[0],at[2])):
			story.player.place(Vector3(at[0],clampf(at[1],-0.12,0.18),at[2]),wrapf(at[3],-180,180),clampf(at[4],-75,75))
	if saved.stage=="look":
		return
	_stage = "write"
	var draft: Variant = saved.get("writing")
	if not draft is Dictionary or not draft.get("what") is String:
		return
	var id: String = draft.what
	if not _could_say().any(func(line: Array) -> bool: return line[0]==id):
		return
	_draft.what = id
	if id=="well":
		_draft.how = ""
	elif draft.get("how") is String and (draft.how in ["","seen"] or (draft.how==id and Text.CARD.how.has(id))):
		_draft.how = draft.how
	else:
		return
	if draft.get("when") is String and draft.when in ["","today","before","thursday"]:
		_draft.when = draft.when
		_finish()
	else:
		return
	if saved.stage in ["give","sent"]:
		_stage = saved.stage
		if _number(saved.get("lamp")):
			_lamp = clampf(saved.lamp,0.0,6.0)


func _finish() -> void:
	story.doings.card = _draft.duplicate()
	story.doings.claimed = _draft.how=="seen" and not _seen(_draft.what)


func _init(teller: Node) -> void:
	story = teller


func play(saved := {}) -> void:
	away = story.way == "gate"
	story.doings.card = {}
	story.doings.claimed = false
	_restore(saved)
	if _stage=="":
		await story.say(Text.SCENES["line_carts" if away else "line_home"] + Text.SCENES["line_card"], true)
		story.look_ahead()
		_ink("look")
	story._free()
	if _stage=="look":
		await _round()
		_ink("write")
	if _stage=="write":
		await _write()
		await story.say(Text.SCENES["kerchief_empty" if story.knots.tied().is_empty() else "kerchief_knots"], true)
		story.look_ahead()
	await _give()


func _round() -> void:
	story._offer_chats("line")
	_offer_looks()
	var talk: Conversation = story.start_talk("road_today")
	talk.said.connect(func(_who: String, words: String, _seconds: float, _clear: bool) -> void:
		if words == Text.TALKS["road_today"]["lines"][HE_WALKED][1] and talk.in_earshot(story.player):
			if not heard_road:
				heard_road = true
				story._keep())
	var ready := [false]
	story.add_spot("write", "write the card", story.person("mother"), func() -> void: ready[0] = true).reaching(2.4)
	story.hud.aim(Text.AIMS["card"])
	await story.until(func() -> bool: return ready[0])
	story.stop_talk("road_today")
	for id: String in ["write", "look_gate", "look_door"]:
		story.drop_spot(id)
	story.hud.aim("")


# ---------------------------------------------------------------- looking

func _offer_looks() -> void:
	var gate := Lane.DYERS_GATE + Vector3(0, 1.1, -0.1 if away else 0.25)
	story.add_spot("look_gate", "look at the gate" if away else "look at the bar", gate, func() -> void:
		await _look("gate", "gate_behind" if away else ("gate_known" if story.knots.ever.has("dyers_gate") else "gate"))).reaching(2.2)
	if not away:
		story.add_spot("look_door", "push the neighbour's door", Lane.NEIGHBOUR_DOOR + Vector3(0.2, 1.1, 0.0), func() -> void:
			await _look("door", "door")).reaching(1.8)


func _look(what: String, words: String) -> void:
	if not (what in looked):
		looked.append(what)
		story._keep()
	await story.say([["narrator", Text.LOOKS[words]]])


# ---------------------------------------------------------------- three lines

## What the child could write: only what it has heard of, or has seen.
func _could_say() -> Array:
	var out: Array[String] = []
	if "gate" in looked:
		out.append("shut")
	elif _knows("dyers_gate") or away:
		out.append("gate")
	if _knows("quiet_door") or story.way == "door" or "door" in looked:
		out.append("door")
	if heard_road:
		out.append("road")
	if _knows("noise_passes") or story.way == "dawn":
		out.append("still")
	out.append("well")
	return _lines("what", out)


func _knows(id: String) -> bool:
	return story.knots.ever.get(id, 0) & Facts.Part.WHAT != 0


func _lines(row: String, ids: Array[String]) -> Array:
	var out: Array = []
	for id in ids:
		out.append([id, Text.CARD[row][id] if id != "none" else Text.LEAVE_OUT])
	return out


## The child was there, or has looked.
func _seen(what: String) -> bool:
	match what:
		"gate":
			return away
		"shut":
			return true
		"door":
			return story.way == "door" or "door" in looked
		"still":
			return story.way == "dawn"
	return false


func _write() -> void:
	_view = CardView.new()
	add_child(_view)
	# Dry ink is visible immediately. Only a new line runs across the page.
	if _draft.has("what"):
		_view.write(0,Text.CARD.what[_draft.what],true)
	else:
		await story.say(Text.SCENES["card_what"], true)
		_draft.what = await story.ask(_could_say())
		_view.write(0,Text.CARD.what[_draft.what])
		story.sounds.play("pencil")
		story._keep()
	var what: String = _draft.what
	if what=="well":
		_draft.how = ""
	elif _draft.has("how"):
		if _draft.how!="":
			_view.write(1,Text.CARD.how[_draft.how],true)
	else:
		await story.say(Text.SCENES["card_how"], true)
		var ways: Array[String] = ["seen", "none"]
		if Text.CARD.how.has(what):
			ways.insert(1, what)
		_draft.how = _or_nothing(await story.ask(_lines("how", ways)))
		if _draft.how!="":
			_view.write(1,Text.CARD.how[_draft.how])
			story.sounds.play("pencil")
		story._keep()
		if _draft.how=="seen" and not _seen(what):
			await story.say(Text.SCENES["card_you_saw"], true)
	if _draft.has("when"):
		if _draft.when!="":
			_view.write(2,Text.CARD.when[_draft.when],true)
	else:
		await story.say(Text.SCENES["card_when"], true)
		var days: Array[String] = ["today", "none"]
		if what in ["gate", "door", "still"]:
			days.insert(1, "thursday" if _that_night(what) else "before")
		_draft.when = _or_nothing(await story.ask(_lines("when", days)))
		if _draft.when!="":
			_view.write(2,Text.CARD.when[_draft.when])
			story.sounds.play("pencil")
		_finish()
		story._keep()
	var empty: bool = _draft.when=="" or (_draft.how=="" and what!="well")
	await story.say(Text.SCENES["card_short" if empty else "card_full"], true)
	_view.put_away()


func _or_nothing(said: String) -> String:
	return "" if said == "none" else said


## This is what the family did on Thursday night.
func _that_night(what: String) -> bool:
	return {"gate": "gate", "door": "door", "still": "dawn"}[what] == story.way


# ---------------------------------------------------------------- and off it goes

## The lampman takes it to the station. He comes to the door for it, if there is one.
func _give() -> void:
	var lampman: Node3D = story.person("lampman")
	if not away:
		story._bring({"lampman": Places.LAMPMAN_COMES})
		var remaining: Array[Vector3] = Places.LAMPMAN_TO_DOOR.duplicate()
		# Follow the same two segments after closing the game on his way in.
		var left := _lamp
		while left>0.0 and not remaining.is_empty():
			var span := lampman.position.distance_to(remaining[0])
			lampman.position = lampman.position.move_toward(remaining[0],left)
			if span<=left+0.002:
				remaining.pop_front()
			left -= span
		if remaining.is_empty():
			lampman.turn_to(story.player.global_position)
		else:
			lampman.walk(remaining, 1.35)
	if _stage!="sent":
		_ink("give")
		story.hud.aim(Text.AIMS["card_give"])
		var given := [false]
		story.add_spot("give_card", "give the lampman the card", lampman, func() -> void: given[0] = true).reaching(2.4)
		var stands := away
		while not given[0]:
			if not stands and not lampman.walking:
				stands = true
				lampman.turn_to(Vector3(0, 0, 3.0))
			await story.ticked
		story.drop_spot("give_card")
		story.hud.aim("")
		_ink("sent")
	var letter: int = story.knots.ever.get("station_road", 0)
	await story.say(Text.SCENES["card_given"] + (Text.SCENES["card_as_old"] if letter & Facts.Part.TIME else []), true)
	story.look_ahead()
