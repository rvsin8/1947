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
var _address := false
var address_memory := ""
var _asked: Array[String] = []


func _init(teller: Node) -> void:
	story = teller


func play() -> void:
	away = story.way == "gate"
	story.doings.card = {}
	story.doings.claimed = false
	await story.say(Text.SCENES["line_carts" if away else "line_home"] + Text.SCENES["line_card"], true)
	story.look_ahead()
	story._free()
	story._offer_chats("line")
	story.drop_spot("chat_father")
	story.add_spot("chat_father", "ask Father about the line", story.person("father"), _ask_father)
	_offer_looks()
	var talk: Conversation = story.start_talk("road_today")
	talk.said.connect(func(_who: String, words: String, _seconds: float, _clear: bool) -> void:
		if words == Text.TALKS["road_today"]["lines"][HE_WALKED][1] and talk.in_earshot(story.player):
			heard_road = true)
	var ready := [false]
	story.add_spot("write", "write the card", story.person("mother"), func() -> void: ready[0] = true).reaching(2.4)
	story.hud.aim(Text.AIMS["card"])
	await story.until(func() -> bool: return ready[0])
	story.stop_talk("road_today")
	for id: String in ["write", "look_gate", "look_door"]:
		story.drop_spot(id)
	story.hud.aim("")
	await _write()
	await story.say(Text.SCENES["kerchief_empty" if story.knots.tied().is_empty() else "kerchief_knots"], true)
	story.look_ahead()
	await _give()


## The two questions can be asked in either order, or skipped altogether.
func _ask_father() -> void:
	var father: Node3D = story.person("father")
	var back := father.global_position + father.global_basis.z
	father.turn_to(story.player.global_position)
	if _asked.is_empty():
		await story.say([["father", Text.CHATS.line.father[0]]], true)
	var options: Array = Text.REPLIES.address.filter(func(line: Array) -> bool: return line[0] not in _asked)
	var answer: String = await story.ask(options)
	if answer != "later":
		_asked.append(answer)
		_address = true
		var lines: Array = Text.SCENES["address_cities"] if answer == "cities" else Text.SCENES["address_district"]
		await story.say(story._answered_with("address", answer) + lines, true)
		if _asked.size() == 2:
			story.drop_spot("chat_father")
	story.look_ahead()
	father.turn_to(back)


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


func _choose_line(what: String, row: String) -> String:
	var options: Array[String] = ["seen" if row == "how" else "today", "none"]
	if row == "how" and Text.CARD.how.has(what):
		options.insert(1, what)
	elif row == "when" and what in ["gate", "door", "still"]:
		options.insert(1, "thursday" if _that_night(what) else "before")
	return _or_nothing(await story.ask(_lines(row, options)))


## Mother still has the pencil. Keep the address on the reverse intact.
func _review() -> void:
	var card: Dictionary = story.doings.card
	_view = CardView.new()
	add_child(_view)
	for i in 3:
		var row: String = ["what", "how", "when"][i]
		if card[row] != "":
			_view.write(i, Text.CARD[row][card[row]])
	var choices := [["when", "Let me change the date."], ["done", "It can go like this."]]
	if card.what != "well":
		choices.push_front(["how", "Let me change the second line."])
	while true:
		var edit: String = await story.ask(choices)
		if edit == "done":
			break
		await story.say(Text.SCENES["card_how"] if edit == "how" else Text.SCENES["card_when"], true)
		var value := await _choose_line(card.what, edit)
		if value == card[edit]:
			continue
		card[edit] = value
		_view.write(1 if edit == "how" else 2, Text.CARD[edit].get(value, ""))
		story.sounds.play("cloth")
		if edit == "how":
			story.doings.claimed = value == "seen" and not _seen(card.what)
			if story.doings.claimed:
				await story.say(Text.SCENES.card_you_saw, true)
	_view.put_away()
	story.look_ahead()


func _write() -> void:
	_view = CardView.new()
	add_child(_view)
	await story.say(Text.SCENES["card_what"], true)
	var what: String = await story.ask(_could_say())
	_view.write(0, Text.CARD["what"][what])
	story.sounds.play("cloth")
	# Who is well needs no witness: she knows the hand that wrote it.
	var how := ""
	if what != "well":
		await story.say(Text.SCENES["card_how"], true)
		how = await _choose_line(what, "how")
		if how != "":
			_view.write(1, Text.CARD["how"][how])
			story.sounds.play("cloth")
		if how == "seen" and not _seen(what):
			story.doings.claimed = true
			await story.say(Text.SCENES["card_you_saw"], true)
	await story.say(Text.SCENES["card_when"], true)
	var day := await _choose_line(what, "when")
	if day != "":
		_view.write(2, Text.CARD["when"][day])
		story.sounds.play("cloth")
	story.doings.card = {"what": what, "how": how, "when": day}
	await story.say(Text.SCENES["card_short" if day == "" or (how == "" and what != "well") else "card_full"], true)
	if _address:
		await _address_card()
	_view.put_away()


## The address goes on the other face. It never consumes a message line.
func _address_card() -> void:
	story.sounds.play("cloth")
	_view.turn_over()
	_view.write(0, Text.ADDRESS[0])
	var known: bool = story.knots.is_tied("aunt_house")
	await story.say(Text.SCENES["address_known" if known else "address_told"], true)
	_view.write(1, Text.ADDRESS[1])
	await story.say(Text.SCENES.address_city, true)
	_view.write(2, Text.ADDRESS[2])
	await story.say(Text.SCENES.address_country, true)
	address_memory = "known" if known else "told"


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
		lampman.walk(Places.LAMPMAN_TO_DOOR, 1.35)
	story.hud.aim(Text.AIMS["card_give"])
	story.add_spot("review_card", "read the card again with Mother", story.person("mother"), _review).reaching(2.4)
	var given := [false]
	story.add_spot("give_card", "give the lampman the card", lampman, func() -> void: given[0] = true).reaching(2.4)
	var stands := away
	while not given[0]:
		if not stands and not lampman.walking:
			stands = true
			lampman.turn_to(Vector3(0, 0, 3.0))
		await story.ticked
	story.drop_spot("give_card")
	story.drop_spot("review_card")
	story.hud.aim("")
	var letter: int = story.knots.ever.get("station_road", 0)
	await story.say(Text.SCENES["card_given"] + (Text.SCENES["card_as_old"] if letter & Facts.Part.TIME else []), true)
	story.look_ahead()
