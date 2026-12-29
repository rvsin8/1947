extends Node
## Wednesday, 13 August 1947, from seven o'clock on. The family wants to take the train to Mother's
## sister, and Father has the wrong time for it. The town goes by its clock: people walk, talk, open
## and shut, and at twenty to nine the train leaves, whoever is on it. Where the child goes meanwhile
## is its own affair. What it hears, whom it tells, and when it comes back decide how the day ends.
##
## Who does what at which minute stands in household.gd. This script gives the child its part in it.

const Mill := preload("res://scripts/story/mill.gd")
const Conversation := preload("res://scripts/story/conversation.gd")
const Facts := preload("res://scripts/story/facts.gd")
const Household := preload("res://scripts/story/household.gd")
const Lane := preload("res://scripts/world/lane.gd")
const Leaving := preload("res://scripts/world/detail/leaving.gd")
const Packing := preload("res://scripts/story/packing.gd")
const Person := preload("res://scripts/world/person.gd")
const PlatformShade := preload("res://scripts/world/rail/platform_shade.gd")
const Places := preload("res://scripts/story/places.gd")
const Shapes := preload("res://scripts/world/rail/train_shapes.gd")
const Solid := preload("res://scripts/world/solid.gd")
const Station := preload("res://scripts/world/rail/station.gd")
const Text := preload("res://scripts/story/script_text.gd")
const TownClock := preload("res://scripts/world/town_clock.gd")
const Train := preload("res://scripts/world/rail/train.gd")
const Ways := preload("res://scripts/world/ways.gd")
const Printers := preload("res://scripts/story/printers.gd")
const Words := preload("res://scripts/story/morning_text.gd")

const W := Facts.Part.WHAT
const C := Facts.Part.CAUSE
const T := Facts.Part.TIME
const SEVEN := 7 * 60
## The light changes by itself up to this minute. See Season.LOOKS.
const SUN_UP := 8 * 60 + 50.0
const LEAVES := Train.LEAVES
const CLEAR_LINE := LEAVES - 5

## How far a word carries that is not meant for the child alone, in metres.
const CARRIES := {
	"look_out": 32.0, "time": 34.0, "time_again": 34.0, "calls_child": 30.0, "hurry": 28.0, "found": 22.0, "stay_in": 16.0,
	"no_room": 12.0, "waits_for_him": 16.0, "sets_out": 12.0, "ran_ahead": 16.0, "hears_it_go": 12.0, "father_in": 6.0, "mother_in": 6.5, "grandfather_in": 6.5,
}
const VOICE := 9.0
const BELL := 260.0
## The reader's watch loses so many minutes.
const WATCH_LOSES := 12.0
## The dyer's vat that one can look into, and the benches on which one can wait.
const VAT := Vector3(3.6, 0.45, -24.05)
const BENCHES: Array = [[Vector3(-19.6, 0.78, 47.10), 180.0], [Vector3(-15.0, 0.78, 47.10), -136.0], [Vector3(6.4, 0.78, 47.10), 180.0], [Vector3(16.8, 0.78, 47.75), 180.0]]
const OWN_BED := [Vector3(-1.72, 0.0, 0.80), -90.0]
const BEFORE_BED := Vector3(-1.02, 0.0, 0.84)
## Father walks back along the line and comes up the ramp at about this minute.
const FATHER_BACK := 10 * 60 + 52

## The child has got up, or has taken up a kept story.
signal awake
## The train has left. What has become of the family is one of Words.ENDS.
signal departed(how: String)

var story: Node  # story.gd, which makes this node.
var clock := TownClock.new()
var station: Station
var leaving: Leaving
var train: Train
var home: Household
## What has become of the family; "" until the train leaves.
var how := ""
## Why nobody got away: a name from Words.AUGUST.
var cause := ""

## What Mother has told: "meeting", "aunt_house".
var from_mother: Array[String] = []
var from_keeper := false
var told_half := false
var has_shoes := false
var bread := false
var sat_under_clock := false
## Minutes that went by without the child noticing.
var lost := 0.0

var _aloud: Array = []  # [role, words, how far it carries, what the child learns from it]
var _aloud_left := 0.0
var _said_once: Array[String] = []
var _chats := {}
var _marks := {}  # Where a stranger's voice comes from.
var printers: Printers
var _shown_minute := -1.0
var _aboard_alone := 0.0
var _asked_with := false
var _busy := false  # The child is lost in something.
var watching := false
var _look_away := false
var _sits := false
var _standing_place := Vector3.ZERO
var _ready_to_save := false
var _last_saved := -1.0
var _departure := {}
var _spun := -1.0
var _offered: Node3D
var _strokes := 0
var _next_stroke := 0.0
var _rides := false
var hands_over := false
var _jumped := false
var _over := false


func _init(teller: Node) -> void:
	story = teller


func play(kept: Dictionary) -> void:
	var hud: Node = story.hud
	hud.lids.closure = 1.0
	if kept.is_empty():
		hud.plate(Text.PLATES.train + ", " + Text.morning_time(SEVEN))
		story.say(Words.SCENES["night_before"])
	station = Station.new()
	await station.build(story.stage,true)
	story.prepare_land()
	await story.until(func() -> bool: return not story.speaking)
	train = station.train
	leaving = Leaving.new()
	leaving.build(story.stage, train, Packing.left_out(story.doings.carried))
	train.puffed.connect(_on_puff)
	add_child(PlatformShade.new(story.people))
	home = Household.new(clock, story.people, story.player, train)
	home.said.connect(_on_said)
	home.began.connect(_on_began)
	home.works.connect(_on_work)
	clock.struck.connect(_on_struck)
	clock.passed.connect(_on_minute)
	for role: String in ["woman", "teaman", "driver", "porter"]:
		_marks[role] = _mark(role)
	story.voices = _marks
	_open_the_ways()
	story.ticked.connect(_tick)
	var restored := not kept.is_empty() and _take_up(kept)
	leaving.show_house(home)
	if not kept.is_empty():
		hud.plate(Text.PLATES.train + ", " + Text.morning_time(clock.minute if restored else SEVEN))
	if restored:
		_show_hour()
		hud.lids.move_to(0.0, 2.0)
	else:
		await _wake()
	_offer_everything()
	printers = Printers.new()
	add_child(printers)
	printers.begin(self,kept.get("printers",{}) if restored else {})
	_ready_to_save = true
	if is_same(kept.get("departed"), true) and clock.minute >= LEAVES:
		# The station clock has already struck. Never give a player another step
		# between resuming and the family being counted.
		story.hud.lids.closure = 0.0
		_leave()
	awake.emit()
	await story.until(func() -> bool: return how != "")
	await story.until(func() -> bool: return not story.speaking and not story.choosing())
	await _afterwards()
	_over = true
	clock.going = false


## Somebody whose figure belongs to a crowd still has a place for the voice.
func _mark(role: String) -> Node3D:
	var mark := Node3D.new()
	mark.name = "Voice_" + role
	story.stage.add_child(mark)
	match role:
		"woman":
			mark.position = station.waiting.get_meta("each")[Station.WOMAN]["at"]
		"teaman":
			mark.position = Vector3(-12.7, Station.STREET, 30.9)
		"driver":
			mark.position = station.waiting.get_meta("each")[Station.DRIVER]["at"]
		"porter":
			mark.position = station.waiting.get_meta("each")[Station.PORTER]["at"]
	return mark


## By day the way to the station is open, and so is the cart road.
func _open_the_ways() -> void:
	var lane: Lane = story.stage.lane
	lane.south_gate.swing(true, 0.0)
	lane.south_bar.visible = false
	lane.cart_road_edge.collision_layer = 0
	story.stage.shoes.visible = not has_shoes


func _exit_tree() -> void:
	if is_instance_valid(_offered):
		_offered.queue_free()
	if is_instance_valid(leaving):
		leaving.queue_free()
	if home != null:
		for role: String in ["mother", "father", "grandfather", "sister"]:
			if is_instance_valid(home.people[role]):
				(home.people[role] as Person).performance.reset()
	for mark: Node3D in _marks.values():
		if is_instance_valid(mark):
			mark.queue_free()
	if is_instance_valid(story.stage) and not story.stage.is_queued_for_deletion():
		story.stage.lane.cart_road_edge.collision_layer = Solid.Layer.EDGE
		story.stage.shoes.visible = false
		story.stage.lay_top()
	if is_instance_valid(story.player):
		story.player.vehicle = null
		story.player.seat_eye = 0.0
	if not hands_over and station != null and is_instance_valid(station):
		station.clear()


# ---------------------------------------------------------------- the clock

func _tick(delta: float) -> void:
	if _over:
		return
	station.byway.approach(story.player.global_position)
	var seconds := clock.advance(delta)
	if seconds > 0.0:
		var rail_minute := clock.minute
		if _rides and not _jumped:
			# The first stretch bends slowly out of the station. Long
			# conversations cannot make the coach jump past the halt.
			var rolling := maxf(0,(clock.minute-LEAVES)*Train.SECONDS)
			if rolling>16:
				rail_minute = LEAVES+(16.0+8.0*(1-exp(-(rolling-16.0)/8.0)))/Train.SECONDS
		train.stand_at(rail_minute)
		home.tick(seconds)
		station.open_doorway(train.standing)
		if how == "" and clock.minute >= LEAVES:
			_leave()
		elif clock.minute - _last_saved >= 1.0 and not story.speaking and not story.choosing() and not _busy:
			checkpoint()
	if printers:
		printers.advance(delta)
	_show_hour()
	leaving.show_house(home)
	_old_clock()
	_strike(delta)
	_say_aloud(delta)
	_let_people_in()
	_sound_of_station()
	_mind_gate()
	if how == "":
		_notice_train()
		_ask_with_whom(delta)
	if _spun >= 0.0:
		_turn_top(delta)


## The light and the hands of the clocks go with the minute.
func _show_hour() -> void:
	if absf(clock.minute - _shown_minute) < 0.24:
		return
	_shown_minute = clock.minute
	station.show_time(clock.minute)
	var m := clock.minute
	if m < SUN_UP:
		story.stage.season.between("first_sun", "departure", maxf((m - SEVEN) / (SUN_UP - SEVEN), 0.0))
	elif m < 12 * 60:
		story.stage.season.between("departure", "noon", (m - SUN_UP) / (12 * 60 - SUN_UP))
	else:
		story.stage.season.between("noon", "evening", clampf((m - 12 * 60) / 400.0, 0.0, 1.0))


func _on_struck(minute: int) -> void:
	_strokes = TownClock.strokes(minute)
	_next_stroke = 0.0
	if not _busy:
		var words: String = Words.HEARD["strikes_once"] if _strokes == 1 else Words.HEARD["strikes"] % TownClock.NUMBERS[_strokes]
		_aloud.push_front(["narrator", words, INF])



func _strike(delta: float) -> void:
	if _strokes <= 0:
		return
	_next_stroke -= delta
	if _next_stroke <= 0.0:
		_next_stroke = 1.9
		_strokes -= 1
		story.sounds.play("stroke", Station.CLOCK, 4.0, BELL)


func _on_minute(minute: int) -> void:
	match minute:
		8 * 60 + 5:
			story.sounds.play("whistle", train.global_position + Train.WHISTLE, 3.0, 320.0)
			_hear("train_comes")
		8 * 60 + 8:
			story.sounds.play("hiss", train.global_position + Train.DRAIN, 2.0, 90.0)
			station.free_line(false)
		CLEAR_LINE:
			story.sounds.play("handbell", Vector3(-8.6, 2.2, 49.0), 2.0, 170.0)
			station.free_line(true)
			_hear("handbell")
		8 * 60 + 39:
			story.sounds.play("whistle", train.global_position + Train.WHISTLE, 3.0, 320.0)
			_hear("whistle")


func _hear(what: String) -> void:
	if not _busy:
		_aloud.append(["narrator", Words.HEARD[what], INF])


## Mother folds cotton, and it can be heard across the yard.
func _on_work(role: String) -> void:
	if role == "mother":
		story.sounds.play("cloth", Leaving.PILE + Vector3(0, 0.2, 0), 1.0, 15.0)


func _on_puff(at: Vector3, speed: float) -> void:
	story.sounds.play("chuff", at, 1.0 - speed * 0.6, 170.0)


## Closer to the station there are more people, and steam.
func _sound_of_station() -> void:
	var air: Node = story.ambience
	if air == null:
		return
	var p: Vector3 = story.player.global_position
	var crowd := clampf(1.0 - (p.distance_to(Vector3(-8, 0, 47)) - 8.0) / 34.0, 0.0, 1.0)
	# At seven there are more birds than people. An hour later it is the other way round.
	var awake_town := smoothstep(SEVEN, SEVEN + 70.0, clock.minute)
	air.city_hum = lerpf(lerpf(0.26, 0.44, awake_town), 0.95, crowd)
	air.birds = lerpf(0.78, 0.44, awake_town) * (1.0 - crowd)
	var engine := train.global_position + Train.DRAIN
	air.steam = clampf(1.0 - p.distance_to(engine) / 26.0, 0.0, 1.0) * 0.55 if train.standing else 0.0


## Follow the woman herself, including the few steps between platform and carriage.
func _let_people_in() -> void:
	if train.standing:
		station.move_people(clock.minute,story.player.global_position)
	if station.has_boarded(Station.WOMAN) or train.standing:
		(_marks["woman"] as Node3D).position = station.boarding.woman_position(train)


## The child could see something at this place just now.
func _is_seen(at: Vector3) -> bool:
	if story.hud.lids.closure > 0.9:
		return false
	var camera: Camera3D = story.player.camera
	var head := at + Vector3(0, 1.3, 0)
	if head.distance_to(camera.global_position) < 2.5:
		return true
	if not camera.is_position_in_frustum(head) and not camera.is_position_in_frustum(at + Vector3(0, 0.3, 0)):
		return false
	var ray := PhysicsRayQueryParameters3D.create(camera.global_position, head, Solid.Layer.WORLD)
	return camera.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## Grandfather tells the time by the light, once, with the bare bed before his eyes. The sun keeps his word:
## see the group `packed_house` in tests/checks.gd.
func _old_clock() -> void:
	if "sun_on_bed" in _said_once or not home.took_blanket or home.doing["grandfather"] != "sits" or clock.minute > 8 * 60 + 20:
		return
	if home.near("grandfather", 3.6) and _aloud.is_empty() and not story.speaking and not story.choosing():
		_said_once.append("sun_on_bed")
		_on_said("grandfather", "sun_on_bed")


## The lampman goes home through the dyers' gate, and nobody bars it again behind him.
func _mind_gate() -> void:
	if home.doing["lampman"] == "leaves" and not story.stage.lane.dyers_gate.is_open:
		if story.person("lampman").global_position.distance_to(Lane.DYERS_GATE) < 2.4:
			_open_dyers_gate()


func _open_dyers_gate() -> void:
	var lane: Lane = story.stage.lane
	story.sounds.play("bar", Lane.DYERS_GATE + Vector3(0, 1, 0))
	lane.gate_bar.position = Lane.DYERS_GATE + Vector3(-0.75, 0.05, 0.42)
	lane.gate_bar.rotation_degrees = Vector3(0, 24, 0)
	lane.dyers_gate.swing(true, 1.6)
	story.drop_spot("bar")


# ---------------------------------------------------------------- words that are not meant for the child alone

func _on_said(role: String, what: String) -> void:
	var lines: Array = Words.SCENES[what] if Words.SCENES.has(what) else _call(what)
	if what == "father_in" and home.child_aboard():
		lines = Words.SCENES["father_in_child"]
	elif what == "mother_in" and home.doing["father"] == "searches":
		lines = Words.SCENES["father_looks"]
	var far: float = CARRIES.get(what, VOICE)
	if not home.near(role, far):
		return
	for line: Array in lines:
		_aloud.append([line[0], line[1], far] + line.slice(2))
	match what:
		"behind":
			# She knows it since Sunday.
			_aloud.append([Words.CALLS["silent"][0], Words.CALLS["silent"][1], far])
		"found":
			story.hud.aim(Words.AIMS["run"])
		"father_off":
			story.hud.aim(Words.AIMS["get_off"])
		"no_room", "come":
			story.hud.aim(Words.AIMS["run" if what == "no_room" else "train"])
		"sets_out":
			story.hud.aim(Words.AIMS["go_along"])


## One of several ways to say the same thing, each in its turn.
func _call(what: String) -> Array:
	var call: Array = Words.CALLS[what]
	var n: int = _chats.get(what, 0)
	_chats[what] = n + 1
	return [[call[0], call[1 + n % (call.size() - 1)]]]


## Says what has been waiting to be said, one line after the other, while nobody talks to the child.
func _say_aloud(delta: float) -> void:
	_aloud_left -= delta
	if _aloud.is_empty() or _aloud_left > 0.0 or story.speaking or story.choosing() or _busy:
		return
	var line: Array = _aloud.pop_front()
	var role: String = line[0]
	var who: Node3D = story.people.get(role, _marks.get(role))
	if who != null and who.global_position.distance_to(story.player.global_position) > float(line[2]) + 6.0:
		return
	var seconds := Conversation.reading_time(line[1])
	story.hud.say(Text.NAMES[role], line[1], seconds)
	_aloud_left = seconds + 0.25
	if who != null:
		story._attend_to(role)
		if who is Person:
			(who as Person).speak_pose(line[1], seconds)
		story.sounds.speak(role, who, seconds, 1.0)
	if line.size() > 4:
		story._on_learned(line[3], line[4])


# ---------------------------------------------------------------- waking up

func _wake() -> void:
	clock.set_to(SEVEN)
	train.stand_at(SEVEN)
	home.begin("lampman", "comes")
	var player: Node = story.player
	player.place(OWN_BED[0], OWN_BED[1], 52.0)
	player.seat_eye = 0.66
	player.eye = 0.66
	player.can_look = false
	player.can_move = false
	clock.going = true
	await story.wait(0.4)
	story.hud.lids.move_to(0.0, 2.4)
	await story.wait(1.8)
	# From lying on the back to sitting up.
	var up := 0.0
	while up < 1.0:
		up = minf(up + await story.ticked / 2.2, 1.0)
		var u := smoothstep(0.0, 1.0, up)
		player.seat_eye = lerpf(0.66, 1.06, u)
		player.eye = player.seat_eye
		player.pitch = deg_to_rad(lerpf(52.0, -3.0, u))
	player.can_look = true
	await _scene("wake")
	story.look_ahead()
	player.place(BEFORE_BED, rad_to_deg(player.yaw), rad_to_deg(player.pitch))
	story._free()
	story.hud.aim(Words.AIMS["mother_first"])
	story.hint_once("hour", 14.0)


## Lines said openly, one after the other, with what the child learns from them.
func _scene(name: String, freeze := true, put_in: Array = []) -> void:
	for line: Array in Words.SCENES[name]:
		await story.say([[line[0], line[1] % put_in if not put_in.is_empty() and "%" in line[1] else line[1]]], freeze)
		if line.size() > 2:
			story._on_learned(line[2], line[3])


func _answer(name: String, put_in := "") -> void:
	var line: Array = Words.ANSWERS[name]
	await story.say([[line[0], line[1] % put_in if put_in != "" else line[1]]], true)


# ---------------------------------------------------------------- what the child can do

func _offer_everything() -> void:
	var s: Node = story
	s.add_spot("mother", "talk to Mother", s.person("mother"), _talk_to_mother).reaching(2.3)
	s.add_spot("father", "talk to Father", s.person("father"), _talk_to_father).reaching(2.3)
	s.add_spot("grandfather", "talk to Grandfather", s.person("grandfather"), _talk_to_grandfather).reaching(2.1)
	s.add_spot("sister", "talk to my little sister", s.person("sister"), func() -> void:
		await _chat("sister" if "doll" in s.doings.carried or s.doings.carried.is_empty() else "sister_no_doll", "sister_goes" if home.doing["sister"] == "goes" else "")).reaching(1.9)
	s.add_spot("neighbour", "talk to the neighbour", s.person("neighbour"), _talk_to_neighbour).reaching(2.1)
	s.add_spot("carter", "talk to the carter", s.person("carter"), func() -> void: await _chat("carter")).reaching(1.9)
	s.add_spot("reader", "talk to the man with the newspaper", s.person("reader"), _talk_to_reader).reaching(1.9)
	s.add_spot("keeper", "talk to the shopkeeper", s.person("keeper"), _talk_to_keeper).reaching(2.6)
	s.add_spot("lampman", "talk to the lampman", s.person("lampman"), _talk_to_lampman).reaching(2.0)
	s.add_spot("teaman", "talk to the tea seller", _marks["teaman"].position + Vector3(0.3, 1.3, 0), _talk_to_teaman).reaching(2.6)
	s.add_spot("woman", "talk to the woman with the trunk", _marks["woman"], _talk_to_woman).reaching(2.2).only(func() -> bool: return not _rides and train.visible or not station.has_boarded(Station.WOMAN))
	s.add_spot("board", "read the board", Station.BOARD - Vector3(0, 0.3, 0.1), _read_board).reaching(4.6).only(func() -> bool: return s.player.global_position.z < 45.6)
	s.add_spot("window", "knock at the shutter", Vector3(-13.6, 1.9, 43.7), func() -> void:
		s.sounds.play("knock", Vector3(-13.6, 1.9, 43.7), -6.0)
		await _scene("window_shut")).reaching(1.7)
	Mill.new().offer(s,s.stage.mill)
	s.add_spot("top", "spin the top", Vector3(0.44, 0.06, 3.62), _spin_top).reaching(1.5).only(func() -> bool: return _spun < 0.0 and how == "")
	s.add_spot("engine", "look at the engine", Train.BEARING, _look_at_engine).reaching(4.046).only(func() -> bool: return train.standing and how == "")
	s.add_spot("vat", "look into the vat", VAT, _look_into_vat).reaching(1.9)
	if not has_shoes:
		s.add_spot("shoes", "look under the bed", Vector3(2.52, 0.20, -1.70), _find_shoes).reaching(2.1).low = true
	if not s.stage.lane.dyers_gate.is_open:
		s.add_spot("bar", "lift the bar", Lane.DYERS_GATE + Vector3(0, 1.05, 0.2), _open_dyers_gate).reaching(1.9).holding(1.6).only(func() -> bool: return s.knots.knows("dyers_gate", W))
	var places: Array = BENCHES + [OWN_BED]
	for i in places.size():
		var place: Array = places[i]
		s.add_spot("sit_%d" % i, "sit down and wait", place[0] + Vector3(0, 0.45, 0), func() -> void: _sit(place[0], place[1])).reaching(1.25).only(func() -> bool: return not _sits and clock.minute > SEVEN + 12)
	_start_talk()


## Says one of the lines for which nothing has to be asked.
func _chat(who: String, instead := "") -> void:
	var name := who if instead == "" else instead
	var lines: Array = Words.CHATS[name]
	var n: int = _chats.get(name, 0)
	_chats[name] = n + 1
	var role := who.get_slice("_", 0)
	home.held = role
	await story.say([[role, lines[mini(n, lines.size() - 1)]]])
	home.held = ""
	story.look_ahead()


## The child is asked, or asks: puts the lines up and says the one that was chosen.
func _choose(lines: Array) -> String:
	var said: String = await story.ask(lines)
	await _say_choice(lines, said)
	return said


func _say_choice(lines: Array, said: String) -> void:
	for line: Array in lines:
		if line[0] == said:
			await story.say([["child", line[1]]], true)
			return


## The lampman and the shopkeeper have a good deal to talk about.
func _start_talk() -> void:
	if home.doing["lampman"] == "talks" and how == "":
		story.start_talk("morning_train", Words.TALKS["morning_train"])


func _on_began(role: String, what: String) -> void:
	if role == "lampman" and what == "talks":
		story.start_talk("morning_train", Words.TALKS["morning_train"])
	elif role == "lampman" and what == "crosses":
		story.stop_talk("morning_train")


# ---------------------------------------------------------------- Mother and Father

func _talk_to_mother() -> void:
	home.held = "mother"
	var next := ""
	for id: String in ["meeting", "aunt_house"]:
		if next == "" and not id in from_mother:
			next = id
	if next != "" and how == "":
		await _scene(next)
		from_mother.append(next)
		if story.hud.aim_text in [Words.AIMS["mother_first"], Words.AIMS["mother_second"]]:
			story.hud.aim(Words.AIMS["mother_second" if next == "meeting" else "goodbyes"])
		if next == "aunt_house":
			story.hint_once("tie_in", 12.0)
	elif _knows_time() != "" and not home.knows() and how == "":
		await _scene("tell_mother")
	else:
		home.held = ""
		await _chat("mother", "mother_goes" if home.doing["mother"] == "goes" else ("mother_knows" if home.knows() else ""))
	home.held = ""
	story.look_ahead()


## What the child knows about the train: from the board, from the lampman himself, or only by half.
func _knows_time() -> String:
	var k: Node = null
	var knots: RefCounted = story.knots
	if knots.knows("train_board", W):
		return "board"
	if knots.knows("train_lamp", W | C):
		return "lampman"
	if knots.knows("train_lamp", W):
		return "keeper" if from_keeper else "unsure"
	return ""


func _talk_to_father() -> void:
	if home.knows() or how != "":
		await _chat("father", "father_goes" if home.doing["father"] in ["searches", "brings", "last_look", "door"] else "father_knows")
		return
	home.held = "father"
	var lines: Array = []
	for line: Array in Words.REPLIES["father"]:
		if line[0] == "train" and _knows_time() == "":
			continue
		if line[0] == "when" and story.knots.knows("train_late", T):
			continue
		lines.append(line)
	if lines.size() == 1:
		await _answer("father_nothing")
	else:
		match await _choose(lines):
			"train":
				await _tell_father()
			"when":
				await _scene("father_when")
			_:
				await _answer("father_nothing")
	home.held = ""
	story.look_ahead()


## Father weighs it as he weighs every knot: who says so, how they know it, and since when.
func _tell_father() -> void:
	var from := _knows_time()
	if told_half and from in ["keeper", "unsure"]:
		await _scene("half_again")
	else:
		# The child has said the first of these lines already.
		await story.say(Words.SCENES["tell"].slice(1).map(func(l: Array) -> Array: return l.slice(0, 2)), true)
		await _scene({"board": "tell_board", "lampman": "tell_lampman", "keeper": "tell_keeper", "unsure": "tell_unsure"}[from])
	var whole := from == "board"
	if from == "board":
		await _scene("since_board")
	elif from == "lampman":
		whole = story.knots.knows("train_lamp", T)
		await _scene("since" if whole else "since_unknown")
	if whole:
		await _believed(from)
		return
	if not told_half or from == "lampman":
		await _scene("half")
	told_half = true
	var lines: Array = Words.REPLIES["half"].filter(func(l: Array) -> bool: return l[0] != "ask_him" or _lampman_was_there())
	if await _choose(lines) == "ask_him":
		await _scene("asks_him")
		home.begin("father", "asks")
	else:
		await _scene("finds_out")
		story.hud.aim(Words.AIMS["find_out"])


## The child may well believe that the lampman is still sitting there.
func _lampman_was_there() -> bool:
	return clock.minute > Household.LAMPMAN_REACHES_SHELTER and clock.minute < Household.LAMPMAN_GOES_HOME + 14.0


func _believed(from: String) -> void:
	await _scene("believed_board" if from == "board" else "believed")
	if clock.minute < 8 * 60 + 14:
		await _scene("goes_ahead")
		home.said_with = await _choose(Words.REPLIES["with_whom"])
		await _scene("with_" + home.said_with)
	else:
		await _scene("goes_now" if clock.minute < 8 * 60 + 33 else "too_late_told")
	home.tell_father()
	story.hud.aim(Words.AIMS["train"])
	checkpoint()


# ---------------------------------------------------------------- Grandfather

func _find_shoes() -> void:
	has_shoes = true
	story.stage.shoes.visible = false
	story.sounds.play("cloth")
	story.drop_spot("shoes")
	await _scene("shoes_found")
	if story.knots.knows("he_stays", W) and not "he_stays" in _said_once:
		_said_once.append("he_stays")
		story.think(Words.THOUGHTS["he_stays"])


## Only the "found" reply shows the pair in the child's hands. Leave the original
## under the bed, with its visibility and persistence owned by the search.
func _offer_pair() -> void:
	_offered = story.stage.shoes.duplicate(0)
	story.player.camera.add_child(_offered)
	_offered.position = Vector3(0.285, -0.205, -0.615)
	_offered.rotation_degrees = Vector3(19, 62, 5)
	for part: MeshInstance3D in _offered.get_children():
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_offered.show()


func _talk_to_grandfather() -> void:
	if home.doing["grandfather"] != "sits":
		await _chat("grandfather", "grandfather_walks")
		return
	if how == "found" and not "he_is_there" in _said_once:
		_said_once.append("he_is_there")
		await _scene("he_is_there")
		return
	if how != "":
		await _chat("grandfather", "grandfather_left")
		return
	var knows: bool = story.knots.knows("he_stays", W)
	var lines: Array = []
	if has_shoes:
		lines.append(Words.SHOES_REPLY)
	for line: Array in Words.REPLIES["grandfather"]:
		if (line[0] == "stay" and not knows) or (line[0] == "shoes" and has_shoes):
			continue
		lines.append(line)
	match await _choose(lines):
		"found":
			# The child has said the first line already.
			var scene: Array = Words.SCENES["shoes_known" if knows else "shoes"]
			var elder: Person = story.person("grandfather")
			_offer_pair()
			if not knows:
				elder.performance.cue(_offered.global_position, 0.96, 0.055)
				await story.say(scene.slice(1), true)
				elder.performance.release()
				_offered.queue_free()
			else:
				elder.performance.cue(story.player, INF)
				await story.say(scene, true)
				_offered.queue_free()
				elder.performance.cue(story.player, INF, 0.16)
				await _scene("rises")
				home.begin("grandfather", "rises")
				story.hud.aim(Words.AIMS["grandfather"])
		"stay":
			await story.say(Words.SCENES["why_stays"].slice(1), true)
		"shoes":
			await _answer("grandfather_shoes")
		_:
			await _answer("grandfather_nothing")
	story.look_ahead()


# ---------------------------------------------------------------- the lane

func _talk_to_neighbour() -> void:
	if bread:
		await _chat("neighbour")
		return
	bread = true
	await _scene("goodbye_neighbour")
	story.look_ahead()


func _talk_to_lampman() -> void:
	if home.doing["lampman"] in ["comes", "crosses", "leaves"]:
		await _chat("lampman", "lampman_walks")
		return
	var talking: bool = home.doing["lampman"] == "talks"
	story.stop_talk("morning_train")
	home.held = "lampman"
	if await _choose(Words.REPLIES["lampman"]) == "bye":
		await _answer("lampman_bye")
	else:
		await _answer("lampman_train")
		from_keeper = false
		story._on_learned("train_lamp", W)
		var asked: Array[String] = []
		while asked.size() < 2:
			var said := await _choose(Words.REPLIES["lampman_more"].filter(func(l: Array) -> bool: return not l[0] in asked))
			if said == "thanks":
				await _answer("lampman_thanks")
				break
			asked.append(said)
			await _answer("lampman_" + said)
			story._on_learned("train_lamp", C if said == "how" else T)
	home.held = ""
	story.look_ahead()
	if talking:
		_start_talk()


func _talk_to_keeper() -> void:
	var talking: bool = home.doing["lampman"] == "talks"
	story.stop_talk("morning_train")
	if await _choose(Words.REPLIES["keeper"]) == "bye":
		await _answer("keeper_bye")
	elif clock.minute < SEVEN + 6:
		await _answer("keeper_unknown")
	else:
		await _answer("keeper_train")
		if not story.knots.knows("train_lamp", W):
			from_keeper = true
		story._on_learned("train_lamp", W)
		if not talking and not story.knots.knows("train_lamp", C):
			await _answer("keeper_ask" if clock.minute < Household.LAMPMAN_GOES_HOME else "keeper_gone")
	story.look_ahead()
	if talking:
		_start_talk()


func _talk_to_reader() -> void:
	var late := clock.minute > 8 * 60 + 18
	match await _choose(Words.REPLIES["reader"].filter(func(l: Array) -> bool: return l[0] != "read" or not (late or "paper" in _said_once))):
		"time":
			await _answer("reader_time", TownClock.words(clock.minute - WATCH_LOSES))
		"train":
			await _answer("reader_train")
		"read":
			_said_once.append("paper")
			await _scene("read_paper")
			if await _lose(18.0, 9.0, story.person("reader").global_position + Vector3(0, 1.05, 0)):
				await _scene("read_paper_end")
		_:
			await _answer("reader_bye")
	story.look_ahead()


## E sets it going. Kiran can break her concentration early.
func _spin_top() -> void:
	var top: Node3D = story.stage.top
	top.position = Vector3(0.62, 0.073, 3.34)
	_spun = 0.0
	story.sounds.play("cloth")
	var stayed := await _lose(5.0, 6.0, top.position)
	_spun = -1.0
	story.stage.lay_top()
	if stayed and not "top" in _said_once:
		_said_once.append("top")
		await _scene("top_end")


## Fast and upright, then slower and in wider and wider rounds.
func _turn_top(delta: float) -> void:
	_spun += delta
	var u := clampf(_spun / 6.0, 0.0, 1.0)
	var top: Node3D = story.stage.top
	var lean := deg_to_rad(lerpf(3.0, 26.0, u * u * u))
	var round_and_round := _spun * lerpf(3.0, 6.5, u)
	top.transform = Transform3D((Basis(Vector3.UP, round_and_round) * Basis(Vector3.RIGHT, lean) * Basis(Vector3.UP, _spun * lerpf(48.0, 18.0, u))).scaled(Vector3.ONE * 1.2),
			Vector3(0.62 + 0.05 * u * sin(round_and_round * 0.4), 0.073 - 0.010 * u * u, 3.34 + 0.05 * u * cos(round_and_round * 0.4)))


func _look_into_vat() -> void:
	if await _lose(4.0, 5.0, VAT):
		await _scene("vats_end")


# ---------------------------------------------------------------- the station

func _read_board() -> void:
	var new: bool = not story.knots.knows("train_board", W)
	await _scene("board")
	if new:
		story._on_learned("train_board", C)
		story._on_learned("train_board", T)
	if new and not home.knows():
		_note_time("board_time")


## The child has two times for one train.
func _note_time(thought: String) -> void:
	if home.knows() or "two_times" in _said_once or not story.knots.knows("train_late", W):
		return
	_said_once.append("two_times")
	story.think(Words.THOUGHTS[thought])
	story.hud.aim(Words.AIMS["tell"])


func _talk_to_teaman() -> void:
	match await _choose(Words.REPLIES["teaman"]):
		"time":
			await _answer("teaman_time", TownClock.words(clock.minute))
		"train":
			await _answer("teaman_train")
		_:
			await _answer("teaman_bye")


func _talk_to_woman() -> void:
	await _chat("woman")


func _look_at_engine() -> void:
	var voice := "engine" if station.driver_here() else "engine_quiet"
	if voice not in _said_once:
		_said_once.append(voice)
		await _scene(voice)
	var stayed := await _lose(8.0, 7.0, Train.BEARING-Vector3.UP*.166)
	if stayed and how == "":
		await _scene("engine_end")


## The first time that the train comes into sight, and what has been heard about it.
func _notice_train() -> void:
	if not "two_times" in _said_once and not home.knows() and story.knots.knows("train_late", W) and story.knots.knows("train_lamp", W) and not story.speaking:
		_note_time("two_times")
	# Don't start reading “standing there” in the last seconds before the whistle.
	if train.standing and not "train_in" in _said_once and clock.minute < LEAVES - 0.75 \
			and story.player.global_position.z > 44.0 and _is_seen(Vector3(-13.2, 1.5, 53.0)):
		_said_once.append("train_in")
		story.think(Words.THOUGHTS["train_in"])
	if home.child_aboard():
		var family: bool = home.aboard("father") or home.aboard("mother")
		if story.hud.aim_text != Words.AIMS["get_off"] or home.aboard("father"):
			story.hud.aim(Words.AIMS["aboard" if family else "alone_aboard"])
	elif story.hud.aim_text in [Words.AIMS["aboard"], Words.AIMS["alone_aboard"], Words.AIMS["get_off"]]:
		story.hud.aim(Words.AIMS["train" if home.knows() else ("tell" if _knows_time() != "" else "goodbyes")])


## A child by itself in a carriage does not stay by itself for long.
func _ask_with_whom(delta: float) -> void:
	if _asked_with or story.speaking or story.choosing() or _busy or not home.child_aboard() or not station.has_boarded(Station.WOMAN) \
			or home.aboard("father") or home.aboard("mother") or home.aboard("grandfather"):
		_aboard_alone = 0.0
		return
	_aboard_alone += delta
	if _aboard_alone < 4.0:
		return
	await _scene("woman_asks")
	# A pause or a focus change can save the game while the choices are
	# still open. Only close this conversation once the child has replied.
	var lines: Array = Words.REPLIES["who_with"]
	var said: String = await story.ask(lines)
	_asked_with = true
	checkpoint()
	await _say_choice(lines, said)
	await _answer("woman_" + said)


# ---------------------------------------------------------------- losing track of the time

## Use the same action on touch, controller and keyboard to look away.
## This is offered during the gaze, when normal looking is disabled.
func offer_attention() -> void:
	story.hud.prompt("E: look away")
	if story._use_now:
		_look_away = true


## A child can lose track of the time and still come to herself.
## Count only the minutes she really spent. Keep every intervening event.
func _lose(minutes: float, seconds: float, at: Vector3) -> bool:
	var player: Node = story.player
	_busy = true
	player.can_move = false
	player.can_look = false
	story.absorbed = true
	var until := clock.minute + minutes
	if how == "":
		until = minf(until, LEAVES + 0.2)
	var start := clock.minute
	_look_away = false
	watching = true
	clock.rush = minutes * clock.pace / seconds
	var from := Vector2(player.yaw, player.pitch)
	var way: Vector3 = at - player.eyes()
	var to := Vector2(atan2(-way.x, -way.z), atan2(way.y, Vector2(way.x, way.z).length()))
	to.x = from.x + wrapf(to.x - from.x, -PI, PI)
	var turned := 0.0
	while clock.minute < until and not _look_away:
		turned = minf(turned + await story.ticked / 0.9, 1.0)
		var u := smoothstep(0.0, 1.0, turned)
		player.yaw = lerpf(from.x, to.x, u)
		player.pitch = lerpf(from.y, to.y, u)
	watching = false
	story.hud.prompt("")
	lost += maxf(.0, clock.minute - start)
	clock.rush = 1.0
	story.absorbed = false
	_busy = false
	if not _rides:
		player.can_move = true
	player.can_look = true
	return clock.minute >= start+minutes-.001


## Sits down and lets the time go by until it gets up again. The people go on about their business.
func _sit(at: Vector3, turn: float) -> void:
	var player: Node = story.player
	_standing_place = player.position
	_sits = true
	player.can_move = false
	player.position = at
	player.seat_eye = 1.02
	# The look that chose the seat is aimed at the floor. Lift it once on
	# sitting down. The child can still turn freely and watch the family arrive.
	if player.pitch < -0.35:
		player.pitch = -0.04
	if absf(wrapf(rad_to_deg(player.yaw) - turn, -180.0, 180.0)) > 70.0:
		player.yaw = deg_to_rad(turn)
	clock.rush = 5.0
	var up := [false]
	story.add_spot("get_up", "get up", player, func() -> void: up[0] = true).reaching(3.0)
	var before := how
	await story.wait(0.6)
	while not up[0] and how == before and not home.near("father", 2.6) and not (home.near("mother", 3.0) and home.doing["mother"] == "goes"):
		await story.ticked
	story.drop_spot("get_up")
	clock.rush = 1.0
	_sits = false
	if not _rides:
		player.seat_eye = 0.0
		player.position = _standing_place
		player.can_move = true


# ---------------------------------------------------------------- twenty to nine

## The train starts to move. From now on it is settled who is on it.
func _leave() -> void:
	home.finish_entering()
	_departure = to_save()
	_departure["minute"] = float(LEAVES)
	_departure["departed"] = true
	_departure["jumped"] = _jumped
	story._keep()
	how = home.outcome()
	var aboard: Array[String] = []
	for role: String in ["father", "mother", "sister", "grandfather"]:
		if home.aboard(role):
			aboard.append(role)
	home.travelling = aboard
	for role in aboard:
		var p: Person = story.person(role)
		p.halt()
		p.reparent(train)
	station.let_go()
	var player: Node = story.player
	if home.child_aboard():
		_rides = true
		player.can_move = false
		player.position.z = maxf(player.position.z, Train.TRACK - Shapes.HALF + 0.55)
		player.position.y = 1.0
		player.ride(train)
	elif player.position.z > 52.3 and absf(player.position.x - Train.door(Train.OURS, 1).x) < 7.0:
		# With one foot on the step: back it goes.
		player.position.z = 52.2
	# Waiting, listening or reading can leave a thought queued for minutes.
	story._thoughts.erase(Words.THOUGHTS["train_in"])
	story.hud.aim("")
	_hear("leaves")
	cause = _why()
	departed.emit(how)


## Why nobody got away, as far as it is anybody's doing.
func _why() -> String:
	if home.knows():
		return "late"
	if told_half:
		return "half"
	return "knew" if _knows_time() != "" else "nobody"


func _afterwards() -> void:
	story.hud.drop_hint()
	match how:
		"five", "four":
			await _on_the_train()
		"with_him":
			await story.wait(2.0)
			await _scene("leaves_with_him", false)
			await story.wait(3.0)
			await _shut_eyes()
		"alone":
			await _alone_on_the_train()
			if _jumped:
				how = "missed"
				await _missed()
		"two":
			await _two_and_two()
		"found":
			await _left_behind()
		_:
			await _missed()


func _shut_eyes(seconds := 2.8) -> void:
	story.spots.clear()
	if _rides and not _jumped:
		return
	story.hud.aim("")
	story.hud.drop_hint()
	story.player.can_move = false
	story.player.can_look = false
	story.hud.lids.move_to(1.0, seconds)
	if story.ambience != null:
		story.ambience.muffle = 1.0
	await story.wait(seconds + 0.2)


func _on_the_train() -> void:
	story.hud.aim("")
	await story.wait(2.2)
	story.look_ahead()
	var scene := "leaves_apart" if home.apart else ("leaves_five" if how == "five" else "leaves_four")
	if home.apart and how == "four":
		scene = "leaves_apart_four"
	await _scene(scene, false)
	story.look_ahead()
	await story.wait(4.0)
	await _shut_eyes()


## For a few seconds the platform is still near enough.
func _alone_on_the_train() -> void:
	var door := Node3D.new()
	train.add_child(door)
	door.position = Vector3(Train.door(Train.OURS, 1).x, Shapes.FLOOR + 0.9, -Shapes.HALF)
	story.add_spot("jump", "jump down", door, func() -> void: _jumped = true).reaching(2.6)
	_aloud.append(Words.SCENES["leaves_alone"][0] + [INF])
	await story.until(func() -> bool: return _jumped or train.speed > 2.4)
	story.drop_spot("jump")
	if _jumped:
		_departure["jumped"] = true
		story._keep()
		await _jump_down()
		return
	await story.say([Words.SCENES["leaves_alone"][1]])
	var knots: RefCounted = story.knots
	await _scene("knows_house" if knots.is_tied("aunt_house") else ("half_knows_house" if knots.knows("aunt_house", W) else "no_house"), false)
	await story.wait(1.5)
	await _shut_eyes()


func _jump_down() -> void:
	var player: Node = story.player
	story.hud.lids.move_to(1.0, 0.16)
	await story.wait(0.22)
	var x: float = clampf(player.position.x, -20.0, 18.0)
	_rides = false
	player.place(Vector3(x, Station.FLOOR, 51.7), 0.0, -24.0)
	story.sounds.play("step_2", player.position, 4.0)
	story.hud.lids.move_to(0.0, 0.5)
	await story.wait(0.5)
	await _scene("jumped", true)
	story._free()


# ---------------------------------------------------------------- those who are still here

## The time goes on faster once the train is out of sight. People walk as they always do.
func _hurry_clock() -> void:
	if not train.visible:
		clock.pace = 1.6


## Father and the child are left, and Father is the one who stayed for it.
func _two_and_two() -> void:
	var father: Person = story.person("father")
	var beside: bool = home.near("father", 7.0) and home.sees("father", 9.0, 180.0)
	if not beside:
		story.hud.aim(Words.AIMS["father"])
		await story.until(func() -> bool: return not train.visible or (home.near("father", 6.0) and home.sees("father", 8.0, 180.0)))
		beside = home.near("father", 6.0)
	else:
		await story.until(func() -> bool: return not train.visible or train.gone > 60.0)
	if not beside:
		home.begin("father", "looks_on")
		var waited := [0.0]
		while not home.met and waited[0] < 170.0:
			waited[0] += await story.ticked
			_hurry_clock()
		if not home.met:
			await _bring_father()
	father.gaze = story.player
	await _scene("left_two_beside" if beside else "left_two")
	await _left_house()
	await story.wait(0.8)
	await _shut_eyes()


## Which of them knows the way to those who have gone on.
func _left_house() -> void:
	var knots: RefCounted = story.knots
	await _scene("left_house_known" if knots.is_tied("aunt_house") else ("left_house_half" if knots.knows("aunt_house", W) else "left_house_never"))


## Night falls before they have found each other. Then he stands there all the same.
func _bring_father() -> void:
	story.hud.lids.move_to(1.0, 1.2)
	await story.wait(1.4)
	clock.minute = 18 * 60 + 20
	_shown_minute = -1.0
	var father: Person = story.person("father")
	var player: Node = story.player
	father.halt()
	var there: Vector3 = player.position + player.forward() * 1.7
	father.stand(Vector3(there.x, player.position.y, there.z), rad_to_deg(player.yaw))
	father.be(true)
	home.met = true
	story.hud.lids.move_to(0.0, 1.6)
	await story.wait(1.4)


## All of them are on the train, and each believes that the child is with somebody else.
func _left_behind() -> void:
	var saw: bool = story.player.global_position.z > 34.0
	await story.until(func() -> bool: return not train.visible or train.gone > 90.0)
	await _scene("alone_after" if saw else "alone_away")
	var told: bool = "meeting" in from_mother
	var remembers: bool = told and (story.knots.is_tied("meeting") or saw)
	story.hud.aim(Words.AIMS["clock" if remembers else "lost"])
	if told and not remembers:
		await _scene("clock_forgotten")
	story.add_spot("stand", "stand still under the clock and wait", Station.UNDER_CLOCK + Vector3(0, 1.0, 0), _wait_under_clock).reaching(3.6).only(func() -> bool: return not _sits and not _busy)
	var father: Person = story.person("father")
	await story.until(func() -> bool: return not train.visible)
	# He got off at the first halt and has been walking since.
	while clock.minute < FATHER_BACK:
		await story.ticked
		_hurry_clock()
	home.travelling.erase("father")
	father.reparent(story.stage)
	father.put_down("bundle")
	father.stand(Ways.at("ramp_foot"), -90.0)
	father.be(true)
	home.begin("father", "looks_on")
	var waited := [0.0]
	while not home.met and waited[0] < 200.0:
		waited[0] += await story.ticked
	var late := not home.met
	if late:
		await _bring_father()
	father.gaze = story.player
	story.drop_spot("stand")
	clock.rush = 1.0
	await story.until(func() -> bool: return not _busy and not _sits, 3.0)
	var p: Vector3 = story.player.global_position
	var scene := "found_street"
	if late:
		scene = "found_evening"
	elif Vector2(p.x, p.z).distance_to(Vector2(Station.UNDER_CLOCK.x, Station.UNDER_CLOCK.z)) < 7.0:
		scene = "found_clock"
		sat_under_clock = true
	elif Places.at_home(p):
		scene = "found_home"
	await _scene(scene)
	await _left_house()
	await story.wait(0.8)
	await _shut_eyes()


func _wait_under_clock() -> void:
	var player: Node = story.player
	_busy = true
	player.can_move = false
	story.absorbed = false
	clock.rush = 5.0
	var up := [false]
	story.add_spot("get_up", "go on", player, func() -> void: up[0] = true).reaching(3.0)
	await story.wait(0.6)
	while not up[0] and not home.met and not (home.doing["father"] == "looks_on" and home.near("father", 30.0)):
		await story.ticked
	clock.rush = 1.0
	while not up[0] and not home.met:
		await story.ticked
	story.drop_spot("get_up")
	_busy = false
	player.can_move = true


## Nobody got away. They come to an empty platform, or hear of it at home.
func _missed() -> void:
	var here := func(role: String) -> bool: return home.near(role, 7.5) and home.sees(role, 10.0, 180.0)
	story.hud.aim("")
	if not home.knows() and not home.near("father", 60.0):
		pass
	elif not home.knows() and home.near("father", 9.0):
		_aloud.append(Words.CALLS["hears_it_go"] + [12.0])
	# The parents go on with what they had in mind, until they stand on the platform.
	var stands := func() -> bool: return home.doing["father"] in ["sets_out", "stays", "door", "last_look", "stands", "down"] and (home.walkers["father"] as Object).there() \
			and home.doing["mother"] in ["sets_out", "stands", "goes"] and (home.walkers["mother"] as Object).there()
	while clock.minute < 9 * 60 + 4 and not (stands.call() and (here.call("father") or here.call("mother"))):
		await story.ticked
		# Let the carriages pass without a second verdict over “It is leaving.”
		# Sitting is optional and advances the clock. Walking remains in real time.
		if _sits:
			story.hud.aim("")
		elif clock.minute > LEAVES + 0.6 and story.hud.aim_text != Words.AIMS["go_along"]:
			var nearby: bool = story.player.global_position.z > 44.0
			story.hud.aim(Words.AIMS["wait_nearby" if nearby else "find_family"])
		if clock.minute > LEAVES + 14.0:
			_hurry_clock()
	clock.rush = 1.0
	story.hud.aim("")
	if stands.call() and (here.call("father") or here.call("mother")):
		await story.wait(0.6)
		if home.knows():
			await _scene("missed_late")
		else:
			story.person("father").turn_to(_marks["porter"].global_position)
			await _scene("missed")
			if cause != "nobody":
				story.person("mother").turn_to(story.player.global_position)
				await _scene("missed_" + cause)
		await story.wait(0.6)
		await _shut_eyes(2.0)
	else:
		await _shut_eyes(1.6)
		await _at_home_again()
	await story.wait(0.4)
	await _scene("missed_night", false)
	await story.wait(0.4)


## Back in the courtyard, the bundles on the ground.
func _at_home_again() -> void:
	clock.minute = 9 * 60 + 35
	_shown_minute = -1.0
	clock.going = false
	for role: String in ["father", "mother", "sister", "grandfather"]:
		var p: Person = story.person(role)
		p.halt()
		p.put_down("bundle")
	leaving.back_home()
	var stayed: bool = home.doing["grandfather"] == "sits"
	story._bring({"father": ["father", Vector3(0.95, 0, 2.55), 206.0], "mother": ["mother", Vector3(-0.55, 0, 0.10), 64.0], "sister": ["girl_up", Vector3(0.05, 0, -0.55), 60.0]})
	if stayed:
		story._bring({"grandfather": Places.FAMILY_AT_RADIO["grandfather"]})
	else:
		story._bring({"grandfather": ["elder_up", Vector3(1.85, 0, -0.15), 240.0]})
	story.player.place(Vector3(0.35, 0, 1.25), 78.0, -2.0)
	story.player.can_move = false
	story.player.can_look = true
	if story.ambience != null:
		story.ambience.muffle = 0.0
	story.hud.lids.move_to(0.0, 1.4)
	await story.wait(1.2)
	await _scene("missed_at_home" if not home.knows() else "missed_late")
	if cause in ["knew", "half"]:
		await _scene("missed_" + cause)
	if stayed:
		await _scene("missed_grandfather")
	await story.wait(0.5)
	await _shut_eyes(2.0)


# ---------------------------------------------------------------- the last page

## Carry only what happened in Lahore. Finding the door happens in play.
func notes_for_home() -> Array[String]:
	var stayed: bool = home.doing["grandfather"] == "sits"
	var ids: Array[String] = []
	match how:
		"five", "four":
			ids.append("clerk")
		"found":
			ids.append("clock" if sat_under_clock else "last_halt")
		"alone":
			ids.append("alone_family")
		"with_him":
			ids.append("him_family")
	if how in ["five","with_him"]:
		ids.append("walked")
	elif stayed:
		ids.append("stayed_seen" if bread else "stayed_unseen")
	else:
		ids.append("nearly")
	if bread:
		ids.append("bread" if how in ["five","four"] else ("bread_apart" if how in ["alone","with_him"] else "bread_left"))
	return ids


# ---------------------------------------------------------------- keeping the story

func checkpoint() -> void:
	if _ready_to_save and how == "" and clock.minute < LEAVES:
		_last_saved = clock.minute
		story._keep()


func to_save() -> Dictionary:
	if not _departure.is_empty():
		return _departure
	if home == null or how != "":
		return {}
	var p: Node = story.player
	var pos: Vector3 = _standing_place if _sits else p.position
	return {"minute": clock.minute, "printers":printers.record() if printers else {}, "asked_with": _asked_with, "child": [pos.x, pos.y, pos.z, rad_to_deg(p.yaw), rad_to_deg(p.pitch)], "house": home.to_save(),
			"from_mother": from_mother.duplicate(), "from_keeper": from_keeper, "told_half": told_half, "has_shoes": has_shoes, "bread": bread, "lost": lost,
			"said_once": _said_once.duplicate(), "gate": story.stage.lane.dyers_gate.is_open, "aim": story.hud.aim_text}


## Goes on where the story was kept. False if it cannot be used: then the morning begins anew.
static func valid_record(kept: Variant) -> bool:
	if not kept is Dictionary:
		return false
	var minute: Variant = kept.get("minute")
	var at: Variant = kept.get("child")
	if not (minute is float or minute is int) or not is_finite(minute) or float(minute) < SEVEN or float(minute) > LEAVES or (float(minute) == LEAVES and not is_same(kept.get("departed"), true)) or not (at is Array) or at.size() != 5 \
			or not at.all(func(x: Variant) -> bool: return (x is float or x is int) and is_finite(x)):
		return false
	if not kept.get("from_mother", []) is Array or not kept.get("said_once", []) is Array:
		return false
	if absf(at[3]) > 100000.0 or absf(at[4]) > 90.0:
		return false
	if absf(at[0]) > 55 or at[2] < -27 or at[2] > 57 or absf(at[1]) > 4:
		if not Station.Byway.valid(Vector3(at[0],at[1],at[2])):
			return false
	return Household.valid_record(kept.get("house"))


func _take_up(kept: Dictionary) -> bool:
	if not valid_record(kept):
		return false
	var minute: float = kept.minute
	var at: Array = kept.child
	clock.set_to(float(minute))
	train.stand_at(clock.minute)
	station.open_doorway(train.standing)
	if not home.from_save(kept.get("house")):
		clock.set_to(SEVEN)
		train.stand_at(SEVEN)
		story.arrange("train")
		home = Household.new(clock, story.people, story.player, train)
		home.said.connect(_on_said)
		home.began.connect(_on_began)
		home.works.connect(_on_work)
		_open_the_ways()
		return false
	# Continue restores the signal without replaying the handbell or its dialogue.
	station.free_line(clock.minute >= CLEAR_LINE and train.standing)
	for id: Variant in kept.get("from_mother", []):
		if id is String and id in ["meeting", "aunt_house"]:
			from_mother.append(id)
	for id: Variant in kept.get("said_once", []):
		if id is String:
			_said_once.append(id)
	_asked_with = is_same(kept.get("asked_with"), true)
	_jumped = is_same(kept.get("jumped"), true)
	from_keeper = is_same(kept.get("from_keeper"), true)
	told_half = is_same(kept.get("told_half"), true)
	has_shoes = is_same(kept.get("has_shoes"), true)
	bread = is_same(kept.get("bread"), true)
	var away: Variant = kept.get("lost")
	lost = clampf(away,0,LEAVES-SEVEN) if (away is float or away is int) and is_finite(away) else 0.0
	story.stage.shoes.visible = not has_shoes
	if is_same(kept.get("gate"), true):
		_open_dyers_gate()
	_let_people_in()
	station.byway.approach(Vector3(at[0],at[1],at[2]),true)
	story.player.place(Vector3(at[0], at[1], at[2]), at[3], at[4])
	story._free()
	var aim: Variant = kept.get("aim", "")
	story.hud.aim(aim if aim is String and aim in Words.AIMS.values() else Words.AIMS["goodbyes"])
	clock.going = true
	return true
