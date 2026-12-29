extends Node
## The three ways through the night of 14 August: behind the neighbour's quiet door, through the
## dyers' lane behind a lamp, and at home in the dark until first light. No one is hurt, and no way
## is better than another.

const FirstLight := preload("res://scripts/world/family/first_light.gd")
const LittleHands := preload("res://scripts/world/family/little_hands.gd")
const Handclasp := preload("res://scripts/world/family/handclasp.gd")
const Spot := preload("res://scripts/story/spot.gd")
const Journey := preload("res://scripts/story/journey.gd")
const Aftermath := preload("res://scripts/story/aftermath.gd")
const MorningText := preload("res://scripts/story/morning_text.gd")
const TownClock := preload("res://scripts/world/town_clock.gd")
const AssetFactory := preload("res://scripts/core/asset_factory.gd")
const EndingPages := preload("res://scripts/ui/ending_pages.gd")
const Lane := preload("res://scripts/world/lane.gd")
const Person := preload("res://scripts/world/person.gd")
const Places := preload("res://scripts/story/places.gd")
const Procession := preload("res://scripts/story/procession.gd")
const Tea := preload("res://scripts/story/tea.gd")
const Text := preload("res://scripts/story/script_text.gd")

## What the hands reach for in the dark, and what is only felt through the cloth: the first of each that
## is in the bundle has its moment.
const IN_HANDS: Array[String] = ["doll", "blanket", "pot"]
const IN_POCKETS: Array[String] = ["seeds", "key", "papers"]
const FOR_HIM: Array[String] = ["key", "seeds"]

var story: Node  # story.gd, which makes this node.
var open_pages: EndingPages

## Things from the bundle that have already had their moment.
var _spoken_of: Array[String] = []
var _clasp: Handclasp
var _hands: LittleHands
var _hand: Spot
var _reflected: OmniLight3D
var _noise_from := 0.3
var _noise_to := 0.3
var _noise_time := 0.0
var _noise_for := 1.0


func _init(teller: Node) -> void:
	story = teller


func play(which: String) -> void:
	match which:
		"door":
			await _quiet_door()
		"gate":
			await _behind_the_lamp()
		_:
			await _until_dawn()
	story.player.can_move = false
	story.player.can_look = false


## The noise outside comes and goes: never more than a noise.
func _noise(level: float, seconds: float) -> void:
	_noise_from = lerpf(_noise_from, _noise_to, clampf(_noise_time / _noise_for, 0.0, 1.0))
	_noise_to = level
	_noise_time = 0.0
	_noise_for = maxf(seconds, 0.01)


func _physics_process(delta: float) -> void:
	_noise_time += delta
	if is_instance_valid(_clasp):
		_clasp.advance(delta, story.hold_progress(_hand), story.doings.held_hand)
	if story.ambience != null:
		story.ambience.unrest = lerpf(_noise_from, _noise_to, smoothstep(0.0, 1.0, _noise_time / _noise_for))


## Shuts the child's eyes for a moment while everybody finds a place.
func _blink(change: Callable) -> void:
	story.hud.lids.move_to(1.0, 0.7)
	await story.wait(1.0)
	change.call()
	await story.wait(0.5)
	story.hud.lids.move_to(0.0, 1.2)
	await story.wait(1.2)


# ---------------------------------------------------------------- what comes back that night

## What somebody says about one of these things, if it was carried; otherwise nothing.
func _about(things: Array[String]) -> Array:
	var thing: String = story.doings.first_of(things.filter(func(t: String) -> bool: return not (t in _spoken_of)))
	return Text.IN_THE_NIGHT[thing] if thing != "" else []


## The little sister asks what everybody hears. There is no answer that spares her anything.
func _sister_asks() -> void:
	await story.say(Text.SISTER["ask"])
	var said: String = await story.ask(Text.REPLIES["sister"])
	story.doings.answer = said
	await story.say(story._answered_with("sister", said) + Text.SISTER[said])
	story.look_ahead()


## While it is loudest, the child can hold her hand.
func _offer_hand() -> void:
	story.doings.held_hand = false
	story.hud.aim(Text.AIMS["path_hand"])
	_clasp = Handclasp.new()
	add_child(_clasp)
	_clasp.tree_exited.connect(_hands_down, CONNECT_ONE_SHOT)
	_clasp.sit(story.person("sister"), story.player)
	_hand = story.add_spot("hand", "take her hand", story.person("sister"), func() -> void:
		story.doings.held_hand = true
		story.drop_spot("hand")
		story.hud.aim("")
		story.person("sister").gaze = story.player
		_hands.reveal(true)
		if story.ambience != null:
			story.ambience.heartbeat *= 0.4).reaching(2.6).holding(1.5)
	_hand.below_hands = true


func _hands_down() -> void:
	_clasp = null
	_hand = null


## And afterwards she says what she makes of it all.
func _hand_let_go() -> void:
	if is_instance_valid(_clasp):
		_clasp.let_go()
	story.drop_spot("hand")
	story.hud.aim("")
	# The grip stays in the room. Only cut in if the child is still watching.
	if not story.doings.held_hand:
		if story.player.camera.is_position_in_frustum(story.person("sister").eyes()):
			_hands.reveal(false)
		else:
			_hands.queue_free()
	await story.say(Text.SISTER["held" if story.doings.held_hand else "not_held"] + _sister_says())


func _sister_says() -> Array:
	var lines: Array = []
	if story.doings.coin == "chickpeas":
		lines.append_array(Text.SISTER["chickpeas"])
	if story.doings.answer != "":
		lines.append_array(Text.SISTER["after_" + story.doings.answer])
	return lines


func _sit(at: Vector3, towards: Vector3, again := false) -> void:
	var way := towards - at
	# During the blink, frame both her face and the outstretched hand.
	# When the door opens a second time, look up at the reader as before.
	story.player.place(at, rad_to_deg(atan2(-way.x, -way.z)), 2.0 if again else -19.0)
	if at == Places.CHILD_SEAT_IN_ROOM and not again:
		# The flame is behind the girls. A little light comes back off
		# the whitewashed wall behind Kiran, without a second shadow.
		_reflected = OmniLight3D.new()
		add_child(_reflected)
		_reflected.global_position = at + Vector3(0.02, 1.04, -0.4)
		_reflected.light_color = Color(1.0, 0.80, 0.59)
		_reflected.light_energy = 0.44
		_reflected.light_specular = 0.22
		_reflected.omni_range = 1.85
		_reflected.omni_attenuation = 1.0
	if not again:
		# Prepare the close-up behind closed eyelids, never on the input frame.
		_hands = LittleHands.new(story.player.camera, at == Places.CHILD_SEAT_IN_ROOM)
		add_child(_hands)
	story.player.seat_eye = 0.66
	story.player.can_move = false
	story.player.can_look = true


# ---------------------------------------------------------------- the quiet door

func _quiet_door() -> void:
	var lane: Lane = story.stage.lane
	var hud: Node = story.hud
	story.player.can_move = false
	# They may already have been following the child towards the gate.
	story.family = null
	hud.aim("")
	hud.drop_hint()
	_noise(0.45, 20.0)
	await story.wait(1.3)
	# No sound belongs to this.
	lane.light(lane.room_lamp, true)
	lane.neighbour_door.swing(true, 1.9)
	story._bring({"neighbour": Places.NEIGHBOUR_OPENS})
	await story.wait(1.9)
	await story.say(Text.SCENES["door_opens"])
	story.stage.season.change("night", 45.0)
	var neighbour: Person = story.person("neighbour")
	neighbour.gaze = null
	neighbour.walk(Places.NEIGHBOUR_BY_LAMP, 1.1)
	story.player.can_move = true
	hud.aim("Go in.")
	# Nobody walks through a child who has stopped in the doorway: then they are simply all inside.
	if await story.until(func() -> bool: return story.player.global_position.x < -9.0, 25.0):
		var late := 0.0
		for role: String in ["mother", "sister", "grandfather", "father"]:
			_walk_in(role, late)
			late += 1.5
		await story.until(_first_in, 16.0)
	hud.aim("")
	await _blink(func() -> void:
		lane.neighbour_door.swing(false, 0.0)
		story._bring(Places.SITTING_IN_ROOM)
		_put_down_bundle()
		_sit(Places.CHILD_SEAT_IN_ROOM, Vector3(-9.0, 0, 4.9))
		story.look_ahead())
	var lines: Array = Text.SCENES["door_inside"]
	await story.say(lines.slice(0, 3) + _about(IN_HANDS))
	await _sister_asks()
	_noise(1.0, 7.0)
	_offer_hand()
	await story.wait(6.0)
	await story.say(lines.slice(3, 5))
	await story.wait(4.0)
	_noise(0.12, 14.0)
	await story.wait(5.0)
	await _hand_let_go()
	if story.doings.outcome("reader") == "door":
		await _somebody_knocks()
	else:
		await story.say(lines.slice(5, 6))
	await story.say(_about(IN_POCKETS) + lines.slice(6))
	await _close_eyes()


## Somebody else knows how to knock, because the child has told him. If it does not go to the door, the
## neighbour does: nobody is left standing outside.
func _somebody_knocks() -> void:
	var lane: Lane = story.stage.lane
	var door := Lane.NEIGHBOUR_DOOR + Vector3(0.1, 0.6, 0)
	await story.wait(1.5)
	_noise(0.34, 5.0)
	for i in 2:
		story.sounds.play("knock_low", door)
		await story.wait(0.55)
	story._bring({"reader": Places.READER_KNOCKS})
	await story.wait(1.2)
	await story.say(Text.SCENES["door_knock"])
	story.hud.aim(Text.AIMS["path_open"])
	story.player.seat_eye = 0.0
	story.player.can_move = true
	var opened := [false]
	story.add_spot("open", "open the door", Lane.NEIGHBOUR_DOOR + Vector3(-0.15, 1.05, 0), func() -> void: opened[0] = true).reaching(1.9)
	await story.until(func() -> bool: return opened[0], 40.0)
	story.drop_spot("open")
	story.hud.aim("")
	if not opened[0]:
		await story.say(Text.SCENES["door_reader_late"])
	story.player.can_move = false
	# As before, no sound belongs to this.
	lane.neighbour_door.swing(true, 1.9)
	await story.wait(1.7)
	_noise(0.10, 10.0)
	var lines: Array = Text.SCENES["door_reader"]
	await story.say(lines.slice(0, 2))
	await _blink(func() -> void:
		lane.neighbour_door.swing(false, 0.0)
		story._bring({"reader": Places.READER_INSIDE})
		_sit(Places.CHILD_SEAT_IN_ROOM, Vector3(-9.0, 0, 4.9), true)
		story.look_ahead())
	await story.say(lines.slice(2))


## Indoors Father lets go of what he carried here.
func _put_down_bundle() -> void:
	story.person("father").put_down("bundle")
	var bundle := AssetFactory.create("bundle", {"size": 0.17, "cloth": "madder"})
	bundle.position = Places.BUNDLE_IN_ROOM
	add_child(bundle)


func _walk_in(role: String, after: float) -> void:
	await story.wait(after)
	var p: Person = story.person(role)
	var way: Array[Vector3] = []
	# From wherever they stand: the courtyard, or already out in the lane.
	for point in Places.TO_NEIGHBOUR:
		if point.x < p.position.x - 0.3:
			way.append(point)
	way.append(Places.IN_ROOM[role])
	p.walk(way, 1.75)


func _first_in() -> bool:
	for role: String in Places.IN_ROOM:
		if story.person(role).position.x < -8.5:
			return true
	return false


# ---------------------------------------------------------------- behind the lamp

func _behind_the_lamp() -> void:
	var lane: Lane = story.stage.lane
	var hud: Node = story.hud
	story.player.can_move = false
	hud.aim("")
	story.stage.season.change("night", 40.0)
	_noise(0.5, 20.0)
	story.sounds.play("bar", Lane.DYERS_GATE + Vector3(0, 1.1, 0.2))
	var bar := lane.gate_bar
	var lift := create_tween()
	lift.tween_property(bar, "position:y", bar.position.y + 0.30, 0.7).set_trans(Tween.TRANS_SINE)
	lift.tween_property(bar, "position", bar.position + Vector3(-1.05, 0.20, 0.10), 0.8).set_trans(Tween.TRANS_SINE)
	lift.parallel().tween_property(bar, "rotation:z", 1.28, 0.8)
	await story.wait(1.7)
	if story.family == null:
		story.lead_family()
	var family: Procession = story.family
	story.sounds.play("gate", Lane.DYERS_GATE + Vector3(0, 1.1, 0))
	lane.dyers_gate.swing(true, 2.2)
	await story.wait(1.4)
	await story.say(Text.SCENES["gate_lifts"])
	await _sister_asks()
	await _grandfather_stops(family)
	# The lamp goes ahead; the family comes behind.
	var lampman: Person = story.person("lampman")
	story._bring(Places.WAITING_AT_CARTS)
	var elsewhere: bool = story.doings.outcome("reader") in ["door", "sits"]
	if elsewhere:
		# He sits behind a door tonight, with his lamp out.
		story.person("reader").be(false)
	family.add(lampman, -3.4)
	story.player.can_move = true
	hud.aim(Text.AIMS["path_lamp"])
	var gate := family.mark(Lane.DYERS_GATE)
	var words: Array = Text.SCENES["gate_way"]
	var marks: Array[float] = [gate + 5.0, gate + 9.5, gate + 13.5, gate + 20.0]
	for i in words.size():
		await story.until(func() -> bool: return family.come > marks[i])
		if i == 1:
			_noise(0.10, 25.0)
		if i == 2:
			story.stage.season.change("dawn", 30.0)
			if story.ambience != null:
				story.ambience.crickets = 0.1
				story.ambience.birds = 0.45
		await story.say([words[i]])
	# Somebody who stays a few steps behind the lamp has arrived as well.
	await story.until(func() -> bool: return family.come > family.length - 4.2)
	hud.aim("")
	family.remove(lampman)
	var past := _past_the_child()
	for role: String in Places.AT_CARTS:
		var p: Person = story.person(role)
		# Whoever was left behind by a child in a hurry first comes the rest of the way.
		var there := family.on_to(p, Places.BEFORE_CARTS)
		var hurry := there.size() > 1
		there.append_array(past)
		there.append(Places.AT_CARTS[role][0])
		family.remove(p)
		p.walk(there, 2.4 if hurry else 1.5)
	var aside: Array[Vector3] = [Places.LAMPMAN_ASIDE]
	lampman.walk(aside, 1.2)
	await story.until(func() -> bool: return not lampman.walking, 6.0)
	lampman.turn_to(story.player.global_position)
	await story.wait(0.6)
	var lines: Array = Text.SCENES["gate_end"]
	await story.say(lines.slice(0, 2) + (Text.SCENES["gate_sent"] if story.doings.outcome("neighbour") == "sends" else []) + lines.slice(2, 3))
	lampman.gaze = null
	lampman.walk(Places.LAMPMAN_GOES_BACK, 1.3)
	await story.say(lines.slice(3))
	await story.say(_from_the_carts("carter") + ([] if elsewhere else _from_the_carts("reader")))
	await story.say(_about(IN_HANDS) + _sister_says() + _about(IN_POCKETS))
	story.look_ahead()
	await story.wait(5.0)
	await _close_eyes()


## What somebody who waits by the carts makes of what the child told them on Sunday.
func _from_the_carts(who: String) -> Array:
	var says: Dictionary = Text.AT_THE_CARTS[who]
	return says.get(story.doings.outcome(who), says[""])


## At the gate Grandfather says that he will stay behind, unless somebody has already talked to him
## about it. Then the child goes back for him.
func _grandfather_stops(family: Procession) -> void:
	if story.grandfather_settled():
		await story.say(Text.SCENES["gate_he_was_shown" if "he_stays" in story._answered else "gate_he_was_asked"])
		story.look_ahead()
		return
	var old: Person = story.person("grandfather")
	await story.until(func() -> bool: return old.position.distance_to(Lane.DYERS_GATE) < 7.5 and old._pace < 0.1, 30.0)
	family.remove(old)
	old.stand(old.position, old.rotation_degrees.y)
	old.be(true)
	old.turn_to(Lane.DYERS_GATE)
	# The others make way, so that the child sees him standing there.
	var in_line := {}
	for role: String in ["father", "mother", "sister"]:
		in_line[role] = family.step_aside(story.person(role), 1.05 if role == "father" else -1.0)
	await story.say(Text.SCENES["gate_he_stops"])
	story.look_ahead()
	story.player.can_move = true
	story.hud.aim(Text.AIMS["path_grandfather"])
	var taken := [false]
	story.add_spot("grandfather", "take Grandfather's hand", old, func() -> void: taken[0] = true).reaching(2.1).holding(1.2)
	await story.until(func() -> bool: return taken[0], 90.0)
	story.drop_spot("grandfather")
	story.hud.aim("")
	if taken[0]:
		var why: String = story.doings.first_of(FOR_HIM)
		_spoken_of.append(why)
		await story.say(Text.FOR_GRANDFATHER[why] + Text.SCENES["gate_he_comes"], true)
	else:
		await story.say(Text.SCENES["gate_he_is_fetched"], true)
	story.look_ahead()
	for role: String in in_line:
		family.step_aside(story.person(role), in_line[role])
	family.rejoin(old, 4.9)


## The way round the child that leaves more room.
func _past_the_child() -> Array:
	var child := Vector2(story.player.global_position.x, story.player.global_position.z)
	var best: Array = []
	var most := -1.0
	for points: Array in Places.ROUND_THE_CHILD:
		var room := INF
		var from := Places.BEFORE_CARTS
		for to: Vector3 in points + [Places.AT_CARTS["mother"][0]]:
			var near := Geometry2D.get_closest_point_to_segment(child, Vector2(from.x, from.z), Vector2(to.x, to.z))
			room = minf(room, near.distance_to(child))
			from = to
		if room > most:
			most = room
			best = points
	return best


# ---------------------------------------------------------------- until first light

func _until_dawn() -> void:
	var lane: Lane = story.stage.lane
	var hud: Node = story.hud
	story.sounds.play("puff")
	story.stage.light_home_lamp(false)
	hud.drop_hint()
	story.stage.season.change("night_home", 25.0)
	_noise(0.45, 15.0)
	await story.wait(1.0)
	await story.say(Text.SCENES["stay_dark"])
	story.look_ahead()
	hud.aim(Text.AIMS["path_bar"])
	var barred := [false]
	story.add_spot("bar_door", "bar the door", Lane.HOME_DOOR + Vector3(0.1, 1.05, 0), func() -> void: barred[0] = true).reaching(1.9).holding(1.4).only(
			func() -> bool: return story.player.position.x > -4.35 and _all_home())
	var father: Person = story.person("father")
	var by_door: Array[Vector3] = [Places.FATHER_BY_DOOR]
	if story.family != null:
		# They had been following the child towards the gate: everybody comes home again.
		var family: Procession = story.family
		by_door = family.back_to(father, Places.FATHER_BY_DOOR)
		by_door.append(Places.FATHER_BY_DOOR)
		for role: String in ["mother", "sister", "grandfather"]:
			family.send_home(story.person(role), 2.0)
		story.family = null
	father.walk(by_door, 1.2 if by_door.size() < 2 else 2.0)
	await story.until(func() -> bool: return barred[0])
	story.drop_spot("bar_door")
	if lane.home_door.is_open:
		story.sounds.play("door", Lane.HOME_DOOR)
		lane.home_door.swing(false, 1.1)
		await story.wait(1.0)
	story.sounds.play("bar", Lane.HOME_DOOR + Vector3(0.1, 1.1, 0))
	story.stage.home_bar.visible = true
	await story.wait(0.6)
	await story.say(Text.SCENES["stay_barred"])
	story.look_ahead()
	hud.aim(Text.AIMS["path_sit"])
	var sat := [false]
	story.add_spot("sit", "sit down", Places.GRANDFATHERS_PLACE, func() -> void: sat[0] = true).reaching(2.4)
	await story.until(func() -> bool: return sat[0])
	story.drop_spot("sit")
	var reflected := FirstLight.new()
	reflected.visible = false
	add_child(reflected)
	hud.aim("")
	await _blink(func() -> void:
		story._bring(Places.SITTING_STILL)
		reflected.visible = true
		father.stand(Places.FATHER_BY_DOOR, -90.0)
		_sit(Places.CHILD_SEAT_AT_HOME, Lane.HOME_DOOR)
		story.look_ahead())
	hud.hint(Text.HINTS["wait"], 7.0)
	var lines: Array = Text.SCENES["stay_night"]
	await story.say(_about(IN_HANDS))
	await _sister_asks()
	await story.say(lines.slice(0, 1))
	_noise(1.0, 14.0)
	if story.ambience != null:
		story.ambience.heartbeat = 0.55
	_offer_hand()
	await story.wait(13.0)
	await story.say(lines.slice(1, 2))
	await story.wait(5.0)
	_noise(0.0, 16.0)
	if story.ambience != null:
		story.ambience.heartbeat = 0.0
	await story.wait(6.0)
	await story.say(lines.slice(2, 3))
	await _hand_let_go()
	reflected.dawn()
	story.stage.season.change("dawn", 18.0)
	await story.wait(12.0)
	if story.ambience != null:
		story.ambience.crickets = 0.0
		story.ambience.birds = 0.6
	await story.wait(4.0)
	await story.say(_about(IN_POCKETS) + lines.slice(3))
	await story.wait(3.0)
	await _close_eyes()


## Nobody is barred out.
func _all_home() -> bool:
	for role: String in ["father", "mother", "sister", "grandfather"]:
		if not Places.at_home(story.person(role).position):
			return false
	return true


func _close_eyes() -> void:
	story.look_ahead()
	story.hud.lids.move_to(1.0, 3.2)
	if story.ambience != null:
		story.ambience.muffle = 0.8
	await story.wait(3.6)
	if _reflected != null:
		_reflected.queue_free()


# ---------------------------------------------------------------- the last pages

## `from` and `to`: the first page tells of the night, the others of everything after it.
func pages(which: String, from: int, to: int) -> void:
	open_pages = EndingPages.new()
	open_pages.page = from
	open_pages.last = to
	open_pages.words = Text.ENDINGS[which]
	open_pages.after = Aftermath.lines(which, story.doings, story.knots, story.grandfather_settled())
	open_pages.others = Text.OTHER_WAYS if story.seen.size() < Text.ENDINGS.size() else ""
	await _read_pages()


## The last pages for a family that left with the morning train, or a part of it.
func pages_of_morning(how: String) -> void:
	open_pages = EndingPages.new()
	open_pages.words = MorningText.ENDS[how]
	open_pages.last = 0
	await _read_pages()


func journal(j: Journey) -> void:
	open_pages = EndingPages.new()
	open_pages.words = Aftermath.east(j)
	var served: Array = story.doings.tea
	var reply: String = story.doings.tap if story.doings.tap!="" else j.answer
	open_pages.memory = {"first":served[0] if not served.is_empty() else "", "rhythm":Tea.CODE.get(reply,0),
			"route":j.route,"entry":j.entry,"hem":j.hem,"silk":j.silk}
	open_pages.rustle.connect(func(id: String) -> void: story.sounds.play(id,null,-8.0))
	if j.route in Text.ENDINGS:
		open_pages.after = Aftermath.lines(j.route,story.doings,story.knots,story.grandfather_settled())
	else:
		open_pages.after.append_array(Aftermath.unpack(story.doings))
		open_pages.after.append_array(Aftermath.shops(story.doings))
		for id: String in j.train_notes:
			if id != "lost_time":
				open_pages.after.append(MorningText.AFTER[id])
		if j.lost >= 14 and j.route in ["two","found","alone"]:
			open_pages.after.append(MorningText.AFTER.lost_time % str(j.lost))
	if j.watch.first!="":
		open_pages.after.append(j.watch.remember(Tea.CODE.get(story.doings.tap,2),j.separates(),j.board!="blank" or j.copied not in ["","blank"]))
	open_pages.others = Text.OTHER_WAYS
	await _read_pages()


func _read_pages() -> void:
	open_pages.knots = story.knots
	add_child(open_pages)
	# Nobody sees the world behind the pages. Whatever comes next turns it on again.
	get_viewport().disable_3d = true
	if story.ambience != null:
		story.ambience.master = 0.35
	await open_pages.done
	open_pages.queue_free()
	open_pages = null
