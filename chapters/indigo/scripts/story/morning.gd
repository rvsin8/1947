extends Node
## Wednesday, 13 August 1947, from seven o'clock on. The family wants to take the train to Mother's
## sister, and Father has the wrong time for it. The town goes by its clock: people walk, talk, open
## and shut, and at twenty to nine the train leaves, whoever is on it. Where the child goes meanwhile
## is its own affair. What it hears, whom it tells, and when it comes back decide how the day ends.
##
## Who does what at which minute stands in household.gd. This script gives the child its part in it.

const AssetFactory := preload("res://scripts/core/asset_factory.gd")
const Packing := preload("res://scripts/story/packing.gd")
const Arrival := preload("res://scripts/world/rail/arrival.gd")
const Sketch := preload("res://scripts/world/rail/lane_sketch.gd")
const Craft := preload("res://scripts/world/detail/craft.gd")
const Things := preload("res://scripts/world/detail/things.gd")
const Conversation := preload("res://scripts/story/conversation.gd")
const Facts := preload("res://scripts/story/facts.gd")
const Household := preload("res://scripts/story/household.gd")
const Lane := preload("res://scripts/world/lane.gd")
const Person := preload("res://scripts/world/person.gd")
const Places := preload("res://scripts/story/places.gd")
const Shapes := preload("res://scripts/world/rail/train_shapes.gd")
const Solid := preload("res://scripts/world/solid.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Station := preload("res://scripts/world/rail/station.gd")
const Text := preload("res://scripts/story/script_text.gd")
const TownClock := preload("res://scripts/world/town_clock.gd")
const Train := preload("res://scripts/world/rail/train.gd")
const Ways := preload("res://scripts/world/ways.gd")
const Words := preload("res://scripts/story/morning_text.gd")

const W := Facts.Part.WHAT
const C := Facts.Part.CAUSE
const T := Facts.Part.TIME
const SEVEN := 7 * 60
const LEAVES := Train.LEAVES

## How far a word carries that is not meant for the child alone, in metres.
const CARRIES := {
	"look_out": 32.0, "time": 34.0, "time_again": 34.0, "calls_child": 30.0, "hurry": 28.0, "found": 22.0, "stay_in": 16.0,
	"no_room": 12.0, "waits_for_him": 16.0, "sets_out": 12.0, "hears_it_go": 12.0, "father_in": 6.0, "mother_in": 6.5, "grandfather_in": 6.5,
}
const VOICE := 9.0
const BELL := 260.0
## The reader's watch loses so many minutes.
const WATCH_LOSES := 12.0
## Places the child can investigate.
const SHOE_SPOT := Vector3(2.52, 0.20, -1.70)
const VAT := Vector3(3.6, 0.45, -24.05)
const BENCHES: Array = [[Vector3(-19.6, 0.78, 47.10), 180.0], [Vector3(-15.0, 0.78, 47.10), 180.0], [Vector3(6.4, 0.78, 47.10), 180.0], [Vector3(16.8, 0.78, 47.75), 180.0]]
const OWN_BED := [Vector3(-1.72, 0.0, 0.80), -90.0]
const SHUTTER := Vector3(-13.6, 1.9, 43.7)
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
var train: Train
var home: Household
## What has become of the family; "" until the train leaves.
var how := ""
## Why nobody got away: a name from Words.AUGUST.
var cause := ""

## What Mother has told: "meeting", "aunt_house".
var from_mother: Array[String] = []
## Keep the shopkeeper's account even after hearing the time first-hand.
var heard_keeper := false
var from_keeper := false
var told_half := false
var has_shoes := false
var bread := false
var request_home := ""
var guava := ""
var closes := 0
var _sorting := false
var waited_under_clock := false
var stayed_under_clock := false
## Only while the child can choose where to wait after departure.
var search_route := ""
## Minutes that went by without the child noticing.
var lost := 0.0

var _aloud: Array = []  # [role, words, how far it carries, what the child learns from it]
var _aloud_left := 0.0
var _said_once: Array[String] = []
var _chats := {}
var _marks := {}  # Where a stranger's voice comes from.
var _shown_minute := -1.0
var _aboard_alone := 0.0
var _whistle_turn := 0.0
var _watch_time := 0.0
var _waiting_with := false
var _talking_with := false
var _counting_hand: Node3D
var _count_time := 0.0
var _building := false
var _busy := false  # The child is lost in something.
var _sits := false
var _spun := -1.0
var _strokes := 0
var _next_stroke := 0.0
var _rides := false
var crossing := ""
var heard_riddle := false
var _at_bolt := false
var _asked_next := false
var arrival: Arrival
var arrival_result := ""
var keepsake := ""
var stitch := ""
var wake_sound := ""
var lane_game := ""
var _held_object: Node3D
var _met_sister := false
var _water_seen := false
var _shirt_seen := false
var _shirt_lifted := false
const FAMILY_HERE := {
	"father": Vector3(-1.92, 0, 2.37), "mother": Vector3(2.02, 0, 2.2),
	"sister": Vector3(1.49, 0, 1.29), "grandfather": Vector3(-2.62, 0, 2.78),
}
var _jumped := false
var _people_wait := 0.0
var _over := false


func _init(teller: Node) -> void:
	story = teller


func play(kept: Dictionary) -> void:
	var hud: Node = story.hud
	hud.lids.closure = 1.0
	if not kept.has("arrival") and not kept.has("halt"):
		hud.plate(Text.PLATES["train"])
	if kept.is_empty():
		story.say(Words.SCENES["night_before"])
	closes = closing_time(story.world_seed)
	# The closed eyelids cover the world. Keep captions live while the station
	# is assembled without rendering its unfinished meshes on every frame.
	get_viewport().disable_3d = true
	_building = true
	story.player_steps.emit(false)
	station = Station.new()
	await station.build(story.stage)
	await story.until(func() -> bool: return not story.speaking)
	_building = false
	story.player_steps.emit(true)
	get_viewport().disable_3d = false
	train = station.train
	train.puffed.connect(_on_puff)
	home = Household.new(clock, story.people, story.player, train)
	home.said.connect(_on_said)
	home.shelter_line.connect(_shelter_line)
	home.began.connect(_on_began)
	clock.struck.connect(_on_struck)
	clock.passed.connect(_on_minute)
	for role: String in ["woman", "teaman", "driver", "porter", "seller"]:
		_marks[role] = _mark(role)
	story.voices = _marks
	_open_the_ways()
	story.ticked.connect(_tick)
	if kept.has("halt") and _restore_halt(kept):
		var hand := train.hand_at_window(story.player.global_position)
		Train.pose_hand(hand, 1.0)
		hud.lids.move_to(0.0, 0.65)
		await story.wait(0.7)
		await _decide_at_window(hand, true)
		return
	if kept.has("arrival") and _restore_arrival(kept):
		await _arrive({} if kept.get("approach") == true else kept)
		return
	if kept.is_empty() or kept.has("arrival") or not _take_up(kept):
		await _wake()
	else:
		hud.lids.move_to(0.0, 2.0)
	_lay_breakfast()
	_lay_shelter_tea()
	_offer_everything()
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
		"seller":
			mark.position = station.sellers.get_meta("each")[0]["at"]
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
	# The player may leave through Pause before the platform is assembled.
	if _building and is_instance_valid(story.player) and story.player.is_inside_tree():
		story.player_steps.emit(true)
	if is_instance_valid(_held_object):
		_held_object.queue_free()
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
	if station != null and is_instance_valid(station):
		station.clear()


# ---------------------------------------------------------------- the clock

func _tick(delta: float) -> void:
	if _over:
		return
	if _counting_hand != null and _count_time < 1.72:
		_count_time += delta
		Train.count_two(_counting_hand, _count_time)
	if _whistle_turn > 0.0:
		_whistle_turn -= delta
		if _whistle_turn <= 0.0 and how == "" and home.sees("sister", 3.5, 115.0):
			# Remember where the child was, without following through a wall.
			story.person("sister").performance.cue(story.player.eyes(), 1.12, 0.04)
	var seconds := clock.advance(delta)
	if seconds > 0.0:
		train.stand_at(clock.minute)
		home.tick(seconds)
		station.open_doorway(train.standing)
		if how == "" and clock.minute >= LEAVES:
			_leave()
		# Close only the trunk passenger's question, without inventing an answer.
		if _waiting_with and story.reply != null and (how != "" or _adult_aboard()):
			story.reply.said.emit("interrupted")
	_show_hour()
	_strike(delta)
	_say_aloud(delta)
	_let_people_in(delta)
	if station.has_boarded(Station.WOMAN):
		var listening := _talking_with or (how == "" and home.held == "woman")
		var watching := how == "" and "woman_watch" in _said_once and not "woman_points" in _said_once
		station.watch_door(delta, story.player.eyes(), listening, watching, how == "alone")
	_sound_of_station()
	_mind_gate()
	if how == "":
		_watch_other_door(delta)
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
	_market_time()
	if _roti != null and clock.minute >= CLEAR_TABLE and not _eating:
		_roti.visible = false
	var m := clock.minute
	if m < 9 * 60:
		story.stage.season.between("morning", "forenoon", clampf((m - SEVEN) / 120.0, 0.0, 1.0))
	elif m < 12 * 60:
		story.stage.season.between("forenoon", "noon", (m - 9 * 60) / 180.0)
	else:
		story.stage.season.between("noon", "evening", clampf((m - 12 * 60) / 400.0, 0.0, 1.0))
	story.stage.breakfast_light(-story.stage.sun.rotation_degrees.x)


func _on_struck(minute: int) -> void:
	_strokes = TownClock.strokes(minute)
	_next_stroke = 0.0
	_station_caption(Words.HEARD["strikes_once"] if _strokes == 1 else Words.HEARD["strikes"] % TownClock.NUMBERS[_strokes])
	checkpoint_if_free()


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
			story.sounds.play("whistle", train.global_position + Vector3(Train.FRONT, 4, 0), 3.0, 320.0)
			_hear("train_comes")
		8 * 60 + 8:
			story.sounds.play("hiss", train.global_position + Vector3(Train.FRONT - 1, 1, 0), 2.0, 90.0)
			station.free_line(false)
		8 * 60 + 35:
			story.sounds.play("handbell", Vector3(-8.6, 2.2, 49.0), 2.0, 170.0)
			station.free_line(true)
			_hear("handbell")
		8 * 60 + 39:
			story.sounds.play("whistle", train.global_position + Vector3(Train.FRONT, 4, 0), 3.0, 320.0)
			_hear("whistle")
			var sister: Person = story.person("sister")
			if home.near("sister", 7.0) and sister.global_position.distance_to(Train.door(Train.OURS, 1)) < 16.0:
				_whistle_turn = 0.82
				sister.performance.cue(train.global_position + Vector3(Train.FRONT, 4, 0), _whistle_turn, -0.06)
				sister.react(Vector3(-0.15, 0.78, 0.25), 1.36)


func _hear(what: String) -> void:
	_station_caption(Words.HEARD[what])


func _station_caption(words: String) -> void:
	story.hud.station_sound(words)
	story.remember_caption(Text.NAMES.narrator, words)


func _on_puff(at: Vector3, speed: float) -> void:
	story.sounds.play("chuff", at, 1.0 - speed * 0.6, 170.0)


## Closer to the station there are more people, and steam.
func _sound_of_station() -> void:
	var air: Node = story.ambience
	if air == null:
		return
	var p: Vector3 = story.player.global_position
	var crowd := clampf(1.0 - (p.distance_to(Vector3(-8, 0, 47)) - 8.0) / 34.0, 0.0, 1.0)
	air.city_hum = lerpf(0.42, 0.95, crowd)
	var together := home.near("mother", 4.0) or home.near("father", 4.0) or home.near("grandfather", 4.0) or home.near("sister", 3.0)
	air.heartbeat = 0.0 if together else (0.34 if _rides or how in ["found", "two"] else crowd * 0.23)
	air.birds = 0.5 * (1.0 - crowd)
	var engine := train.global_position + Vector3(Train.FRONT - 3.0, 1.5, -1.0)
	air.steam = clampf(1.0 - p.distance_to(engine) / 26.0, 0.0, 1.0) * 0.55 if train.standing else 0.0


## The strangers get in and out where the child is not looking.
func _let_people_in(delta: float) -> void:
	_people_wait -= delta
	if _people_wait > 0.0 or not train.standing:
		return
	_people_wait = 0.5
	station.move_people(clock.minute, _is_seen)
	if station.has_boarded(Station.WOMAN):
		_seat_passenger()


## Her voice and any murmur already playing travel with her carriage.
func _seat_passenger() -> void:
	var voice: Node3D = _marks["woman"]
	if voice.get_parent() != train:
		voice.reparent(train, false)
		voice.global_position = station.passenger_position()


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
	return _clear_view(camera, head)


func _clear_view(camera: Camera3D, target: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(camera.global_position, target, Solid.Layer.WORLD)
	return camera.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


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

func _shelter_line(line: Array, span: float) -> void:
	var speaker: Person = story.person(line[0])
	var listener: Person = story.person("lampman" if line[0] == "father" else "father")
	speaker.performance.cue(listener, span)
	listener.performance.cue(speaker, span)
	if not home.near(line[0], VOICE) or story.speaking or story.choosing() or _busy or _aloud_left > 0.0:
		return
	if line == Words.SCENES.father_asks.back():
		# The last answer repeats the time as well as giving its date.
		from_keeper = false
		story._on_learned("train_lamp", W)
	# Never queue a missed line to be heard later on the walk home.
	_aloud.push_front([line[0], line[1], VOICE] + line.slice(2))


func _on_said(role: String, what: String) -> void:
	var lines: Array = Words.SCENES[what] if Words.SCENES.has(what) else _call(what)
	if what == "clock_reunion" and home.heard_signal:
		lines = [["sister", "Mother said one more minute. I knew you’d heard me."], ["mother", "One minute. That’s all I said. Come."]]
	elif what == "father_in" and home.child_aboard():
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
		"clock_reunion":
			story.hud.aim(Words.AIMS["alongside"])
		"no_room", "come":
			story.hud.aim(Words.AIMS["run" if what == "no_room" else "train"])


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
	story.caption(Text.NAMES[role], line[1], seconds)
	_aloud_left = seconds + 0.25
	if who != null:
		story._attend_to(role)
		if who is Person:
			(who as Person).phrase(line[1], seconds)
		story.sounds.speak(role, who, seconds, 1.0)
	if line.size() > 4:
		story._on_learned(line[3], line[4])


# ---------------------------------------------------------------- waking up

func _wake() -> void:
	clock.set_to(SEVEN)
	train.stand_at(SEVEN)
	home.begin("lampman", "comes")
	var player: Node = story.player
	var steady := Settings.steady_view
	player.place(OWN_BED[0], OWN_BED[1], -3.0 if steady else 52.0)
	player.seat_eye = 1.06 if steady else 0.66
	player.eye = player.seat_eye
	player.can_look = false
	player.can_move = false
	await story.wait(0.4)
	story.hud.lids.move_to(0.0, 2.4)
	await story.wait(1.8)
	# From lying on the back to sitting up.
	var up := 0.0
	while up < 1.0:
		up = minf(up + await story.ticked / 2.2, 1.0)
		var u := 1.0 if steady else smoothstep(0.0, 1.0, up)
		player.seat_eye = lerpf(0.66, 1.06, u)
		player.eye = player.seat_eye
		player.pitch = deg_to_rad(lerpf(52.0, -3.0, u))
	player.can_look = true
	story.hint_once("next_line", 4.5)
	await _scene("wake")
	story.look_ahead()
	player.place(BEFORE_BED, rad_to_deg(player.yaw), rad_to_deg(player.pitch))
	# The opening is narrated. Every child gets the same morning, whether
	# the player advances the captions or reads every word.
	clock.going = true
	story._free()
	story.hud.aim(Words.AIMS["mother_first"])
	story.hint_once("hour", 14.0)
	# Once on our feet, leaving during the first conversation need not replay the wake-up.
	story._keep()


## Lines said openly, one after the other, with what the child learns from them.
func _scene(name: String, freeze := true, put_in: Array = []) -> void:
	if name in ["missed_late", "missed_at_home"]:
		await _parents_after_train(name)
		return
	for line: Array in Words.SCENES[name]:
		if name == "wake" and line in [Words.SCENES.wake[1], Words.SCENES.wake[2]]:
			await _train_question(line)
		else:
			await story.say([[line[0], line[1] % put_in if not put_in.is_empty() and "%" in line[1] else line[1]]], freeze)
		if line.size() > 2:
			story._on_learned(line[2], line[3])


## Father answers the little one first, then gives the time to both children.
func _train_question(line: Array) -> void:
	var father: Person = story.person("father")
	var sister: Person = story.person("sister")
	var span := Conversation.reading_time(line[1])
	sister.performance.cue(father, span + 0.25)
	if line[0] == "sister":
		father.performance.cue(sister, span + 0.25)
	else:
		father.performance.cue(sister, span * 0.46, 0.0, story.player)
	await story.say([line], true)
	father.performance.release()
	sister.performance.release()


## They are answering each other. Keep the child's position and the
## household's sight checks independent of the performance.
func _parents_after_train(scene: String) -> void:
	var father: Person = story.person("father")
	var mother: Person = story.person("mother")
	for line: Array in Words.SCENES[scene]:
		var together := father.visible and mother.visible and father.global_position.distance_to(mother.global_position) < 7.0
		if together:
			var span := Conversation.reading_time(line[1]) + 0.25
			mother.performance.cue(father, span)
			if scene == "missed_late" and line == Words.SCENES.missed_late[2]:
				var between := father.global_position.lerp(mother.global_position, 0.35)
				father.performance.cue(between, span * 0.62, 0.12, mother)
			else:
				father.performance.cue(mother, span)
		await story.say([line], true)
		if together:
			father.performance.release()
			mother.performance.release()


func _answer(name: String, put_in := "") -> void:
	var line: Array = Words.ANSWERS[name]
	await story.say([[line[0], line[1] % put_in if put_in != "" else line[1]]], true)


# ---------------------------------------------------------------- what the child can do

func _offer_everything() -> void:
	var s: Node = story
	s.add_spot("mother", "talk to Mother", s.person("mother"), _talk_to_mother).reaching(2.3)
	s.add_spot("father", "talk to Father", s.person("father"), _talk_to_father).reaching(2.3).only(func() -> bool: return home.doing.father != "asks_him")
	s.add_spot("grandfather", "talk to Grandfather", s.person("grandfather"), _talk_to_grandfather).reaching(2.1)
	s.add_spot("breakfast", "eat with my sister", BREAKFAST, _eat_together).reaching(1.6).only(func() -> bool: return _roti.visible and not _eating and home.doing["sister"] == "plays")
	s.add_spot("sister", "talk to my little sister", s.person("sister"), _sister).reaching(1.9)
	s.add_spot("fruit", "look at the baskets", Station.FRUIT, _fruit).reaching(2.1).only(func() -> bool: return how == "" and s.player.position.z > 22.0)
	s.add_spot("roof", "watch the railway", Station.PARAPET, _roof).reaching(2.0).only(func() -> bool: return how == "" and s.player.position.y > 2.6)
	s.add_spot("pump", "wash my hands", Station.PUMP, func() -> void:
		await s.say([["narrator", "The water ran warm, then cold. I cupped my hands until it spilled down both sleeves."]], true)).reaching(1.6)
	s.add_spot("neighbour", "talk to the neighbour", s.person("neighbour"), _talk_to_neighbour).reaching(2.1)
	s.add_spot("carter", "talk to the carter", s.person("carter"), func() -> void: await _chat("carter")).reaching(1.9)
	s.add_spot("reader", "talk to the man with the newspaper", s.person("reader"), _talk_to_reader).reaching(1.9)
	s.add_spot("keeper", "talk to the shopkeeper", s.person("keeper"), _talk_to_keeper).reaching(2.6)
	s.add_spot("lampman", "talk to the lampman", s.person("lampman"), _talk_to_lampman).reaching(2.0).only(func() -> bool: return home.doing.father != "asks_him")
	s.add_spot("teaman", "talk to the tea seller", _marks["teaman"].position + Vector3(0.3, 1.3, 0), _talk_to_teaman).reaching(2.6)
	s.add_spot("woman", "talk to the woman with the trunk", _marks["woman"], _talk_to_woman).reaching(2.2).only(func() -> bool: return not _rides and train.visible or not station.has_boarded(Station.WOMAN))
	s.add_spot("board", "read the board", Station.BOARD - Vector3(0, 0.3, 0.1), _read_board).reaching(4.6).only(func() -> bool: return s.player.global_position.z < 45.6)
	s.add_spot("window", "knock at the shutter", SHUTTER, _shutter).reaching(1.7)
	s.add_spot("top", "spin the top", Vector3(0.44, 0.06, 3.62), _spin_top).reaching(1.5).only(func() -> bool: return _spun < 0.0 and how == "")
	s.add_spot("engine", "look at the engine", _marks["driver"], _look_at_engine).reaching(3.2).only(func() -> bool: return train.standing and how == "")
	s.add_spot("vat", "look into the vat", VAT, _look_into_vat).reaching(1.9)
	if not has_shoes:
		s.add_spot("shoes", "look under the bed", SHOE_SPOT, _find_shoes).reaching(2.1).low = true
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
func _choose(lines: Array, reminder := "") -> String:
	var said: String = await story.ask(lines, reminder)
	for line: Array in lines:
		if line[0] == said:
			await story.say([["child", line[1]]], true)
	return said


## The lampman and the shopkeeper have a good deal to talk about.
func _start_talk() -> void:
	if home.doing["lampman"] == "talks" and how == "":
		var talk: Conversation = story.start_talk("morning_train", Words.TALKS["morning_train"])
		talk.learned.connect(_overheard_time)


func _overheard_time(id: String, part: int) -> void:
	if id == "train_lamp" and part == W:
		from_keeper = false


func _on_began(role: String, what: String) -> void:
	if role == "father" and story.person(role).has_bundle():
		story.stage.indigo_parcel.hide()
	if role == "lampman" and what == "rests" and _tea_cup != null:
		_tea_cup.show()
	if role == "lampman" and what == "talks":
		_start_talk()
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


## The two times belong to the child’s memory. Never consult the actual
## departure or the live position of a witness when opening the notebook.
func train_notes() -> Array:
	var k: RefCounted = story.knots
	if not k.knows("train_late", W) or _knows_time() == "":
		return []
	var old := "Father said twenty past nine."
	if k.knows("train_late", C):
		old += " The clerk told him at the window."
	if k.knows("train_late", T):
		old += " That was last Wednesday."
	if "shelter_empty" in _said_once:
		old += " Father found the shelter empty."
	var pages := [["Father", 560, "9:20   ·   Father", old]]
	if "shelter_confirmed" in _said_once:
		pages[0] = ["Earlier", 560, "9:20   ·   Father’s first answer", old]
		pages.push_front(["Father", 520, "8:40   ·   Father after the shelter",
			"Father told me the lampman said twenty to nine, since Monday. He said the lampman hung the lamp himself."])
	if k.knows("train_lamp", W):
		if heard_keeper or from_keeper:
			var shop := "The shopkeeper said the lampman told him twenty to nine."
			if from_keeper and k.knows("train_lamp", C):
				shop += " I heard the lampman say he hung the lamp himself."
			if from_keeper and k.knows("train_lamp", T):
				shop += " I heard him say since Monday."
			pages.append(["Shop", 520, "8:40   ·   Shop", shop])
		if not from_keeper:
			var account := "I heard the lampman say twenty to nine."
			if k.knows("train_lamp", C):
				account += " He hung the lamp on the last carriage himself."
			if k.knows("train_lamp", T):
				account += " Since Monday."
			pages.append(["Lampman", 520, "8:40   ·   Lampman", account])
	if k.knows("train_board", W):
		pages.append(["Board", 520, "8:40   ·   Station hall", "I read Amritsar on the board. Under the new time I could still see 9:20."])
	return pages


func _talk_to_father() -> void:
	var visit := "shelter_" + home.shelter_result
	var ask: bool = home.shelter_result != "" and visit not in _said_once and home.doing.father in ["back", "ties"] and how == ""
	if (home.knows() and not ask) or how != "":
		await _chat("father", "father_goes" if home.doing["father"] in ["searches", "brings", "last_look", "door"] else "father_knows")
		return
	home.held = "father"
	var lines: Array = []
	if ask:
		lines.append(Words.REPLIES.shelter[0])
	for line: Array in Words.REPLIES["father"]:
		if home.knows() and line[0] != "nothing":
			continue
		if line[0] == "train" and _knows_time() == "":
			continue
		if line[0] == "when" and story.knots.knows("train_late", T):
			continue
		lines.append(line)
	if lines.size() == 1:
		await _answer("father_nothing")
	else:
		match await _choose(lines):
			"shelter":
				var shared := visit == "shelter_empty" and "tea_skin" in _said_once
				await _scene("shelter_shared" if shared else visit)
				if shared:
					_said_once.append("tea_shared")
				_said_once.append(visit)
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
	var dated: bool = story.knots.knows("train_lamp", T)
	if dated and from in ["keeper", "unsure"]:
		await _scene("date_keeper" if from == "keeper" else "date_lampman")
		await _scene("missing_reason")
	elif told_half and from in ["keeper", "unsure"]:
		await _scene("half_again")
	else:
		# The child has said the first of these lines already.
		await story.say(Words.SCENES["tell"].slice(1).map(func(l: Array) -> Array: return l.slice(0, 2)), true)
		if from == "lampman" and from_keeper:
			await _scene("tell_both")
		else:
			await _scene({"board": "tell_board", "lampman": "tell_lampman", "keeper": "tell_keeper", "unsure": "tell_unsure"}[from])
	var whole := from == "board"
	if from == "board":
		await _scene("since_board")
	elif from == "lampman":
		whole = dated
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
	story._keep()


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
			if not knows:
				await story.say(scene.slice(1), true)
			else:
				await story.say(scene, true)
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
	if home.doing["grandfather"] == "sits":
		var request := await _choose([["burnt", "Save him the burnt piece if he stays."],
				["lamp", "If he stays, leave a lamp in your doorway."], ["bye", "I’ll go and ask him."]])
		if request != "bye":
			request_home = request
			var words := "He likes it black on one side. Who do you think taught me?" if request == "burnt" else "He’ll come across to tell me I’m wasting oil."
			await story.say([["neighbour", words]], true)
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
		heard_keeper = true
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
			await _lose(18.0, 9.0, story.person("reader").global_position + Vector3(0, 1.05, 0))
			await _scene("read_paper_end")
		_:
			await _answer("reader_bye")
	story.look_ahead()


## E sets it going. As long as it spins, the child sees nothing else.
func _spin_top() -> void:
	var top: Node3D = story.stage.top
	top.position = Vector3(0.62, 0.073, 3.34)
	_spun = 0.0
	story.sounds.play("cloth")
	await _lose(5.0, 6.0, top.position)
	_spun = -1.0
	story.stage.lay_top()
	if not "top" in _said_once:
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
	await _lose(4.0, 5.0, VAT)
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


## The same morning always has the same cart to catch. Waiting in front of the stall
## can hold the figures in view, but cannot extend the time for helping.
static func closing_time(world_seed: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed
	return 8 * 60 + rng.randi_range(6, 24)


func _market_time() -> void:
	if clock.minute < closes or not station.produce.visible or _sorting:
		return
	if not _is_seen(Station.FRUIT) and not _is_seen(Station.FRUIT + Vector3.RIGHT * 2.8) and not _is_seen(Station.FRUIT - Vector3.RIGHT * 2.8):
		station.close_market()


func _fruit() -> void:
	if clock.minute >= closes:
		if station.produce.visible:
			await story.say([["seller", "The cart is coming. Leave the last basket for me."]], true)
		else:
			await story.say([["narrator", "Three rows of empty baskets. I could still smell the fruit."]], true)
		return
	if guava != "":
		await story.say([["seller", "Go on. Your hands will smell of guavas all day."]], true)
		return
	_sorting = true
	await story.say([["seller", "My girl used to sort them by size. Now she puts the bruised ones where I cannot see them."],
			["child", "Those are the sweetest ones."]], true)
	var said := await _choose([["help", "I can wrap them for the journey."], ["way", "Which way to the trains?"]])
	if said == "way":
		await story.say([["seller", "Out past the pump. Keep the long wall on your left. There is a slope up to the platform."]], true)
	elif clock.minute >= closes:
		await story.say([["seller", "There is our cart already. Hold the basket steady a moment."]], true)
	else:
		story.sounds.play("cloth", Station.FRUIT)
		await _lose(minf(6.0, closes - clock.minute), 4.5, Station.FRUIT)
		guava = "kept"
		await story.say([["seller", "This one split right down the middle. Who will you give the other half to?"],
				["child", "My sister. She will want to choose first."]], true)
	_sorting = false
	checkpoint_if_free()


## The lampman leaves his tea on the woven bed. The saucer follows its sag.
var _tea_cup: Node3D
var _tea_skin: Node3D


func _lay_shelter_tea() -> void:
	var kit := Craft.new(481)
	Things.plate(kit, 0.104)
	var clay := Color("bc623d")
	kit.turned("matt", Craft.place(0, 0.006, 0), [[0,0], [0.034,0], [0.036,0.012], [0.052,0.089], [0.054,0.093], [0.051,0.096], [0.047,0.095], [0.041,0.065], [0,0.065]], 28, clay)
	kit.ring("matt", Vector3(0, 0.083, 0), Vector3.UP, 0.050, 0.002, Color("f1ad68"))
	kit.lump("matt", Vector3(0, 0.088, 0), Vector3(0.092, 0.003, 0.092), Color("99512b"), 24)
	_tea_cup = kit.hang(station, "ShelterTea", 16.0)
	_tea_cup.position = Lane.SHELTER + Vector3(-0.04, 0.38, 0.46)
	_tea_cup.visible = home.doing.lampman in ["rests", "leaves", "gone"]
	var skin := Craft.new(482)
	skin.lump("matt", Vector3.ZERO, Vector3(0.080, 0.002, 0.075), Color("daa468"), 20)
	for i in range(-1, 2):
		skin.wire("matt", [Vector3(-0.028, 0.001, i * 0.013), Vector3(0, 0.002, i * 0.013 + 0.006), Vector3(0.028, 0.001, i * 0.013)], 0.001, Color("f4d89d"))
	_tea_skin = skin.hang(_tea_cup, "Cream", 5.0, false)
	_tea_skin.position.y = 0.090
	story.add_spot("shelter_tea", "look at the tea", _tea_cup, _look_at_tea).reaching(1.65).only(func() -> bool:
		return home.doing.lampman in ["leaves", "gone"] and how == "")


## A later look at the cup cannot change which conversation took place.
func tea_memory() -> String:
	if "tea_skin" not in _said_once:
		return ""
	return "shared" if "tea_shared" in _said_once else "saw"


func _look_at_tea() -> void:
	if not "tea_skin" in _said_once:
		_said_once.append("tea_skin")
	var wind := _tea_skin.create_tween()
	wind.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for width in [0.80, 0.97, 0.88, 1.0]:
		wind.tween_property(_tea_skin, "scale:x", width, 0.48)
	await _scene("tea_skin")


## Two cups, a plate and the last roti. The cups remain after the meal.
const BREAKFAST := Vector3(-0.43, 0.045, -1.06)
const CLEAR_TABLE := 7 * 60 + 41
var _roti: Node3D
var _eating := false
var _cups: Array[Node3D] = []
var _blister: Node3D


func _lay_breakfast() -> void:
	var kit := Craft.new(1936)
	Things.plate(kit, 0.19)
	for side: float in [-1.0, 1.0]:
		var brass := Craft.new(1936)
		Things.tumbler(brass)
		var cup := brass.hang(station, "MyCup" if side < 0 else "HerCup", 18.0)
		cup.position = BREAKFAST + Vector3(side * 0.23, 0, -0.12)
		_cups.append(cup)
	kit.set_at(Craft.place(0.01, 0, -0.31), func() -> void:
		Things.bowl(kit, 0.09)
		kit.lump("matt", Vector3(0, 0.044, 0), Vector3(0.144, 0.012, 0.144), Color(0.93, 0.88, 0.75)))
	kit.hang(station, "Breakfast", 18.0).position = BREAKFAST
	var food := Craft.new(1947)
	food.lump("matt", Vector3(0, 0.013, 0), Vector3(0.31, 0.017, 0.30), Color(0.82, 0.55, 0.27), 28, 0.045)
	# The two dark eyes and raised nose that she sees in the bread.
	for side: float in [-1.0, 1.0]:
		food.lump("matt", Vector3(side * 0.043, 0.021, -0.035), Vector3(0.028, 0.005, 0.024), Color(0.28, 0.11, 0.04), 9)
	for i in range(10, 26):
		var a := i * 2.399
		var r := 0.134 * sqrt(i / 26.0)
		var d := food.rng.randf_range(0.008, 0.027)
		var y := 0.013 + 0.0085 * sqrt(1.0 - r * r / 0.0225)
		food.lump("matt", Vector3(r * cos(a), y, r * sin(a)), Vector3(d, 0.003, d * 0.78), Color(0.34, 0.15, 0.05) * food.vary(0.4), 7)
	_roti = food.hang(station, "Roti", 14.0)
	_roti.position = BREAKFAST
	var bubble := Craft.new(1947)
	bubble.lump("matt", Vector3(0, 0.021, 0.009), Vector3(0.045, 0.034, 0.042), Color(0.71, 0.40, 0.14), 10)
	_blister = bubble.hang(_roti, "Nose", 14.0)
	_roti.visible = story.doings.signal_game == "" and clock.minute < CLEAR_TABLE


func _eat_together() -> void:
	_eating = true
	story.hud.drop_hint()
	var player: Node = story.player
	player.can_move = false
	player.seat_eye = 0.78
	player.can_look = false
	# Follow the plate as the child sits, even when approached from the side.
	var start := Vector2(player.yaw, player.pitch)
	var sister: Person = story.person("sister")
	var offset: Vector3 = BREAKFAST.lerp(sister.eyes(), 0.45) - player.global_position
	var reach := Vector2(offset.x, offset.z).length()
	var turn := atan2(-offset.x, -offset.z) if reach > 0.12 else start.x
	var elapsed := 0.0
	while elapsed < 0.48:
		elapsed += await story.ticked
		var weight := smoothstep(0.0, 0.48, elapsed)
		player.yaw = lerp_angle(start.x, turn, weight)
		player.pitch = lerpf(start.y, atan2(offset.y - 0.68, reach), weight)
	var scene: Array = Words.SCENES["breakfast"]
	await story.say(scene.slice(0, 2))
	_blister.visible = false
	await story.say(scene.slice(2))
	var game: String = await story.ask(Words.REPLIES["breakfast"])
	if game == "ours":
		await _make_signal()
	# The world keeps going even if the child takes a long time to answer.
	if home.doing["sister"] == "plays" and how == "":
		story.doings.signal_game = game
		if game != "ours":
			await story.say([["child", Words.SIGNALS[game].callout]])
			await _tap_signal(_cups[0].global_position, "cup_tap", _cups[0])
		await story.say([["sister", "Again. Let me do it."]])
		await _tap_signal(_cups[1].global_position, "cup_tap", _cups[1])
		_roti.visible = false
		await story.say(Words.SCENES["crumbs"])
	else:
		await story.say([["narrator", "When I looked up she had gone. Her cup was still warm."]])
	player.seat_eye = 0.0
	player.can_move = true
	player.can_look = true
	_eating = false
	story.look_ahead()
	checkpoint_if_free()


## The sibling answers the child's own rhythm. Keep gaps short enough that the
## response still fits the scene. Pausing the game stops the count as well.
func _make_signal() -> void:
	var taps: Array[float] = []
	var gap := 0.0
	# Let go of the key that selected the reply before listening for a new press.
	await story.ticked
	while taps.size() < 4 and home.doing["sister"] == "plays" and how == "":
		story.tap_prompt = "E: tap the cup   %d / 4" % taps.size()
		gap += await story.ticked
		if story._use_now and (taps.is_empty() or gap >= 0.1):
			taps.append(0.0 if taps.is_empty() else minf(gap, 2.0))
			gap = 0.0
			_strike_cup(_cups[0])
	story.tap_prompt = ""
	story.hud.prompt("")
	if taps.size() == 4:
		story.doings.taps = taps


func _strike_cup(cup: Node3D) -> void:
	var side := 1.0 if cup == _cups[0] else -1.0
	var rock := cup.create_tween()
	rock.tween_property(cup, "rotation:z", side * 0.115, 0.025)
	rock.tween_property(cup, "rotation:z", -side * 0.048, 0.035)
	rock.tween_property(cup, "rotation:z", 0.0, 0.039)
	story.sounds.play("cup_tap", cup.global_position, -7.0, 12.0)


func _tap_signal(at: Vector3, sound: String, cup: Node3D = null, source: Person = null) -> void:
	var pattern: Array = story.doings.signal_delays()
	var count := 0
	for delay: float in pattern:
		if delay > 0:
			await story.wait(delay)
		count += 1
		# Leave a visible trace of each strike, including when sound is disabled.
		var cue := "(brass)  " if sound == "cup_tap" else "(wood)  "
		if source != null:
			at = source.eyes()
			var way: Vector3 = at - story.player.eyes()
			var ahead: Vector3 = story.player.forward()
			var side := ahead.cross(Vector3.UP).dot(way.normalized())
			var direction := "ahead" if ahead.dot(way) >= 0.0 else "behind"
			if absf(side) > 0.5:
				direction = "left" if side < 0.0 else "right"
			cue = "(answer · %s)  " % direction
		story.hud.say("", cue + "tap  ".repeat(count).strip_edges(), 0.65)
		if cup != null:
			_strike_cup(cup)
		else:
			story.sounds.play(sound, at, -7.0 if source == null else -1.0, 12.0 if source == null else 24.0)
	await story.wait(0.44)


func _remember_breakfast() -> void:
	var game: String = story.doings.signal_game
	if game == "":
		return
	var near_sister := how in ["five", "four"] and not home.apart
	var at: Vector3 = story.player.eyes() + Vector3(0.2, -0.42, 0)
	await story.say([["narrator", Words.SIGNALS[game].seat]])
	await _tap_signal(at, "knock_low")
	if near_sister:
		await story.wait(0.35)
		await _tap_signal(story.person("sister").eyes(), "knock_low")
		await story.say([["sister", Words.SIGNALS[game].answer]])
	else:
		await story.say([["narrator", "I left her enough time to do it twice."]])


func _sister() -> void:
	if guava == "kept":
		guava = "shared"
		await story.say([["child", "Pehlan tu. You choose first."],
				["sister", "That one. No, that one."],
				["narrator", "She pushed the two halves together again."],
				["sister", "Look. You can hardly tell."]], true)
		checkpoint_if_free()
		return
	if story.doings.hid_together and how == "":
		var beside_bed: bool = home.doing["sister"] == "plays" and home.doing["grandfather"] == "sits"
		if beside_bed and not has_shoes and not "point_shoes" in _said_once:
			if story.player.crouching:
				await _point_out_shoes()
				return
			if not "hide_again" in _said_once:
				story.person("sister").turn_to(story.player.global_position)
				_said_once.append("hide_again")
				await _scene("hide_again", false)
				story.look_ahead()
				return
		if not home.apart and home.doing["sister"] == "aboard" and home.child_aboard() and not "feet_aboard" in _said_once:
			story.person("sister").turn_to(story.player.global_position)
			_said_once.append("feet_aboard")
			await _scene("feet_aboard", false)
			story.look_ahead()
			if how == "":
				checkpoint_if_free()
			return
	await _chat("sister" if "doll" in story.doings.carried or story.doings.carried.is_empty() else "sister_no_doll", "sister_goes" if home.doing["sister"] == "goes" else "")


func _point_out_shoes() -> void:
	var sister: Person = story.person("sister")
	home.held = "sister"
	sister.turn_to(story.player.global_position)
	# She checks the child's feet before sharing the joke, then shows the hiding place.
	sister.performance.cue(story.player.global_position, 1.05, 0.16, story.player)
	await _scene("feet_again", false)
	sister.turn_to(SHOE_SPOT)
	sister.performance.cue(SHOE_SPOT, 2.4, 0.15, story.player)
	await _scene("point_shoes", false)
	home.held = ""
	story.look_ahead()
	_said_once.append("point_shoes")
	if how == "":
		checkpoint_if_free()


func _roof() -> void:
	await _lose(4.0, 4.5, Vector3(37, 3.0, Train.TRACK))
	if how != "":
		return
	var line := "I could see the rails. Each time they shone I thought it was the engine."
	if train.standing:
		line = "The engine stood so still. From up here it was the smoke that went to Amritsar."
	elif clock.minute > Train.COMES - 3.0:
		line = "The smoke came first. Then I felt the plaster under my hands begin to shake."
	await story.say([["narrator", line]], true)


func _shutter() -> void:
	if how == "" and story.doings.signal_game != "":
		var answer: String = await story.ask([["signal", "(Tap our four taps for my sister.)"], ["clerk", "(Knock for the clerk.)"]])
		if answer == "signal":
			await _call_sister(SHUTTER, "knock")
			return
	story.sounds.play("knock", SHUTTER, -6.0)
	await _scene("window_shut")


## While the child listens the clock and the walkers keep going. Test earshot
## after the final tap, and let the returning sound move with the little girl.
func _call_sister(at: Vector3, sound: String) -> void:
	if how != "" or story.doings.signal_game == "":
		return
	story.speaking = true
	story.player.can_move = false
	await _tap_signal(at, sound)
	var sister: Person = story.person("sister")
	var reply := how == "" and sister.visible and sister.eyes().distance_to(at) <= 14.0 and not home.aboard("sister")
	if reply:
		if home.doing.mother in ["to_clock", "at_clock"]:
			home.heard_signal = true
		await story.wait(0.25)
		await _tap_signal(sister.eyes(), "knock_low", null, sister)
	story.speaking = false
	story.player.can_move = true
	if how != "":
		return
	if not reply:
		await story.say([["narrator", "I waited through the spaces again. Nothing I could pick out."]], true)
	else:
		var where := "from the road"
		var pos := sister.global_position
		if home.doing.mother == "at_clock":
			where = "from under the clock"
			story.hud.aim(Words.AIMS["clock"])
		elif pos.z > 46.0:
			where = "from the platform"
		elif pos.z > 37.0:
			where = "from the hall"
		elif pos.z > 32.0:
			where = "from the station steps"
		await story.say([["narrator", "Four taps, %s. She’d left exactly the right gap." % where]], true)
	checkpoint_if_free()


func _talk_to_teaman() -> void:
	var options: Array = Words.REPLIES["teaman"].duplicate()
	if how == "":
		if story.doings.middle in ["sister", "grandfather"]:
			options.push_front(["parcel", "Did a man pass with a blue bundle?"])
		options.insert(0, ["family", "Have you seen my mother and a little girl?"])
		if story.doings.signal_game != "":
			options.insert(1, ["signal", "May I tap on a cup for my sister?"])
	match await _choose(options):
		"parcel":
			await _ask_after_parcel()
			checkpoint_if_free()
		"signal":
			await _call_sister(_marks["teaman"].position + Vector3(0.3, 1.1, 0), "cup_tap")
		"family":
			await _ask_after_family()
			checkpoint_if_free()
		"time":
			await _answer("teaman_time", TownClock.words(clock.minute))
		"train":
			await _answer("teaman_train")
		_:
			await _answer("teaman_bye")


func _ask_after_parcel() -> void:
	await story.say([["teaman", "Half the bundles here are blue. What else?"],
			["child", "A patch with five red stitches."]], true)
	var middle := "My sister’s the middle one." if story.doings.middle == "sister" else "Grandfather’s the middle one."
	await story.say([["child", middle]], true)
	if home.parcel_passed < 0.0:
		await story.say([["teaman", "I haven’t seen that patch. I can only see this side of the steps."]], true)
		return
	var seen := int(home.parcel_passed)
	story.knots.record_sighting(seen, int(clock.minute), "blue_parcel")
	story.hud.show_heard("blue_parcel", Facts.ALL, false)
	await story.say([["teaman", "Five. Yes. He went towards the steps about %s." % TownClock.words(seen)],
			["teaman", "From here I can’t tell you if he got on."]], true)


func _ask_after_family() -> void:
	if home.passed_stall < 0.0 and how == "":
		if home.message_at >= 0.0:
			await story.say([["teaman", "I remember. The little girl and the checked bundle. I am watching."]], true)
			return
		await story.say([["teaman", "What should I tell them if they come this way?"]], true)
		var options: Array = [["hall", "I will look in the hall."]]
		if story.knots.knows("meeting", W):
			options.push_front(["clock", "Ask them to wait under the clock."])
		else:
			options.push_front(["clock", "Where could they wait for me?"])
		var answer: String = await story.ask(options)
		# A reply can stay open for as long as the player wants. Check the road again.
		if home.passed_stall < 0.0 and how == "":
			if answer == "hall":
				await story.say([["child", "I will look in the hall."]], true)
				return
			home.message_at = clock.minute
			await story.say([["child", "My sister holds the end of a checked bundle."],
					["teaman", "Under the clock, then. I will ask them to wait there a little."]], true)
			story.hud.aim(Words.AIMS["clock"])
			return
	if home.passed_stall < 0.0:
		await story.say([["teaman", "I haven't seen them."]], true)
		return
	var seen := int(home.passed_stall)
	var knots: RefCounted = story.knots
	knots.record_sighting(seen, int(clock.minute))
	story.hud.show_heard("tea_sighting", Facts.ALL, false)
	await story.say([["teaman", "The little one was counting my cups. They passed here about %s." % TownClock.words(seen)]], true)
	if how != "":
		return
	if home.message_at >= 0.0 and home.message_at <= home.passed_stall and not home.reunited and not knots.sighting_old(clock.minute):
		await story.say([["teaman", "I told them about the clock. Look there first."]], true)
		story.hud.aim(Words.AIMS["clock"])
	else:
		await story.say([["teaman", "They went towards the station. I couldn't see beyond the steps."]], true)
		story.hud.aim(Words.AIMS["trail"])


func _talk_to_woman() -> void:
	await _chat("woman")


func _look_at_engine() -> void:
	if not "engine" in _said_once:
		_said_once.append("engine")
		await _scene("engine")
	await _lose(8.0, 7.0, Vector3(Train.FRONT - 5.4, 0.95, Train.TRACK - 0.9))
	if how == "":
		await _scene("engine_end")


## The woman watches door 1. A glance toward the opposite step counts only
## after the agreement, while the child can actually look around.
func _watch_other_door(delta: float) -> void:
	if not "woman_watch" in _said_once or "other_door" in _said_once:
		return
	if "woman_points" in _said_once or not home.child_aboard() or not story.player.can_look or story.hud.lids.closure > 0.1:
		_watch_time = 0.0
		return
	var camera: Camera3D = story.player.camera
	# Sight along the inside of the frame. A ray to the outer edge would
	# catch the wall beside the opening when looking down the aisle.
	var step := Train.door(Train.OURS, 0) + Vector3(0, 1.15, 0.14)
	var toward := camera.global_position.direction_to(step)
	if -camera.global_basis.z.dot(toward) < 0.72 or not camera.is_position_in_frustum(step) or not _clear_view(camera, step):
		_watch_time = 0.0
		return
	_watch_time += delta
	if _watch_time >= 0.45:
		_said_once.append("other_door")
		checkpoint_if_free()


## The first time that the train comes into sight, and what has been heard about it.
func _notice_train() -> void:
	if not "two_times" in _said_once and not home.knows() and story.knots.knows("train_late", W) and story.knots.knows("train_lamp", W) and not story.speaking:
		_note_time("two_times")
	if train.standing and not "train_in" in _said_once and story.player.global_position.z > 44.0 and _is_seen(Vector3(-13.2, 1.5, 53.0)):
		_said_once.append("train_in")
		story.think(Words.THOUGHTS["train_in"])
	if home.child_aboard():
		var family := _adult_aboard() or home.aboard("sister")
		if story.hud.aim_text != Words.AIMS["get_off"] or home.aboard("father"):
			var aim := "aboard" if family else "alone_aboard"
			if not family and "woman_watch" in _said_once and not "woman_points" in _said_once:
				aim = "watch_door" if "other_door" not in _said_once else "watching"
			story.hud.aim(Words.AIMS[aim])
	elif story.hud.aim_text in [Words.AIMS["aboard"], Words.AIMS["alone_aboard"], Words.AIMS["watch_door"], Words.AIMS["watching"], Words.AIMS["get_off"]]:
		story.hud.aim(Words.AIMS["train" if home.knows() else ("tell" if _knows_time() != "" else "goodbyes")])


func _adult_aboard() -> bool:
	return home.aboard("father") or home.aboard("mother") or home.aboard("grandfather")


## If the family arrives, the woman can see the answer for herself.
func _ask_with_whom(delta: float) -> void:
	if story.speaking or story.choosing() or _busy or not home.child_aboard() or not station.has_boarded(Station.WOMAN):
		_aboard_alone = 0.0
		return
	if "woman_watch" in _said_once and not "woman_points" in _said_once and _adult_aboard():
		_said_once.append("woman_points")
		_talking_with = true
		await story.say([Words.ANSWERS.woman_points])
		_talking_with = false
		checkpoint_if_free()
		return
	if "woman_asks" in _said_once or _adult_aboard():
		_aboard_alone = 0.0
		return
	_aboard_alone += delta
	if _aboard_alone < 4.0:
		return
	_said_once.append("woman_asks")
	_talking_with = true
	await _scene("woman_asks")
	if how == "" and not _adult_aboard():
		var replies: Array = Words.REPLIES["who_with"].duplicate()
		if home.aboard("sister"):
			replies[2] = ["sister", "My little sister. She’s with me."]
		story.hud.in_exchange = true
		_waiting_with = true
		var answer := await _choose(replies)
		_waiting_with = false
		story.hud.in_exchange = false
		if answer != "interrupted" and how == "" and not _adult_aboard():
			if answer == "watch":
				_said_once.append("woman_watch")
				_talking_with = false
			await _answer("woman_" + answer)
	_talking_with = false
	checkpoint_if_free()


# ---------------------------------------------------------------- losing track of the time

## The child is lost in something: `minutes` go by in a few `seconds`, and it notices none of them.
func _lose(minutes: float, seconds: float, at: Vector3) -> void:
	var player: Node = story.player
	_busy = true
	player.can_move = false
	player.can_look = false
	story.absorbed = true
	var until := clock.minute + minutes
	if how == "":
		until = minf(until, LEAVES + 0.2)
	lost += maxf(until - clock.minute, 0.0)
	clock.rush = minutes * clock.pace / seconds
	var from := Vector2(player.yaw, player.pitch)
	var way: Vector3 = at - player.eyes()
	var to := Vector2(atan2(-way.x, -way.z), atan2(way.y, Vector2(way.x, way.z).length()))
	to.x = from.x + wrapf(to.x - from.x, -PI, PI)
	var turned := 0.0
	while clock.minute < until:
		turned = minf(turned + await story.ticked / 0.9, 1.0)
		var u := smoothstep(0.0, 1.0, turned)
		player.yaw = lerpf(from.x, to.x, u)
		player.pitch = lerpf(from.y, to.y, u)
	clock.rush = 1.0
	story.absorbed = false
	_busy = false
	if not _rides:
		player.can_move = true
	player.can_look = true


## Sits down and lets the time go by until it gets up again. The people go on about their business.
func _sit(at: Vector3, turn: float) -> void:
	var player: Node = story.player
	var stood: Vector3 = player.position
	_sits = true
	player.can_move = false
	player.position = at
	player.seat_eye = 1.02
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
		player.position = stood
		player.can_move = true


# ---------------------------------------------------------------- twenty to nine

## The train starts to move. From now on it is settled who is on it.
func _leave() -> void:
	# A checkpoint can resume less than one crowd update before departure.
	if station.has_boarded(Station.WOMAN):
		_seat_passenger()
	story.hud.aim("")
	home.finish_entering()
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
		train.riding = true
		player.can_move = false
		player.position.z = maxf(player.position.z, Train.TRACK - Shapes.HALF + 0.55)
		player.position.y = 1.0
		player.ride(train)
	elif player.position.z > 52.3 and absf(player.position.x - Train.door(Train.OURS, 1).x) < 7.0:
		# With one foot on the step: back it goes.
		player.position.z = 52.2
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
			await _halt()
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
	story.hud.aim("")
	story.hud.drop_hint()
	story.player.can_move = false
	story.player.can_look = false
	story.hud.lids.move_to(1.0, seconds)
	if story.ambience != null:
		story.ambience.muffle = 1.0
	await story.wait(seconds + 0.2)


func _reach(hand: Node3D, start: float, finish: float, seconds: float) -> void:
	var elapsed := 0.0
	while elapsed < seconds:
		elapsed += await story.ticked
		Train.pose_hand(hand, lerpf(start, finish, minf(elapsed / seconds, 1.0)))


## The child can hear the next compartment, but cannot see who is knocking.
func _halt() -> void:
	story.spots.clear()
	story.hud.aim("")
	await _remember_breakfast()
	await story.until(func() -> bool: return clock.minute >= LEAVES + Train.HALT / Train.SECONDS)
	var hand := train.hand_at_window(story.player.global_position)
	var at := hand.global_position
	await _reach(hand, 0.0, 0.76, 0.53)
	story.sounds.play("knock_low", at)
	await _reach(hand, 0.76, 0.55, 0.21)
	await _reach(hand, 0.55, 0.76, 0.24)
	story.sounds.play("knock", at)
	await _reach(hand, 0.76, 1.0, 0.19)
	await story.say([
		Words.WINDOW_LINES.stop,
		["outside", Words.WINDOW_REQUEST],
		Words.WINDOW_LINES.platform,
	])
	if home.apart and how in ["four", "five"]:
		await story.say([Words.WINDOW_LINES.mother])
	elif how == "alone":
		await story.say([Words.WINDOW_LINES.father])
	else:
		await story.say([Words.WINDOW_LINES.fingers])
	await _decide_at_window(hand)


func _decide_at_window(hand: Node3D, resuming := false) -> void:
	var at := hand.global_position
	var apart := home.apart and how in ["four", "five"]
	var choice := ""
	while choice == "":
		_at_bolt = true
		story._keep()
		_at_bolt = false
		var replies := halt_replies(apart and not _asked_next, heard_riddle)
		var answer := await _choose(replies, Words.WINDOW_REQUEST if resuming else "")
		resuming = false
		match answer:
			"next":
				_asked_next = true
				await story.say([Words.WINDOW_LINES.hand,
						Words.WINDOW_LINES.carriage,
						Words.WINDOW_LINES.voice])
			"riddle":
				heard_riddle = true
				await story.say([Words.WINDOW_LINES.question,
						Words.WINDOW_LINES.engine])
				_count_time = 0.0
				_counting_hand = hand
				await story.say([Words.WINDOW_LINES.buffaloes])
				_counting_hand = null
				Train.count_two(hand, 2.0)
			"open":
				choice = "open"
			"closed":
				choice = "closed"
	if choice == "closed":
		await story.say([Words.WINDOW_LINES.name, Words.WINDOW_LINES.bittu])
	await _reach(hand, 1.0, 0.0, 0.52 if choice == "open" else 0.92)
	hand.queue_free()
	crossing = next_stop(choice, apart, story.knots.is_tied("aunt_house"))
	if choice == "open":
		story.sounds.play("door", at)
		await story.say([Words.WINDOW_LINES.crowd,
				Words.WINDOW_LINES.boat])
	else:
		await story.say([Words.WINDOW_LINES.windows])
	train.resumed_at = (clock.minute - LEAVES) * Train.SECONDS
	story._keep()
	await story.say([Words.WINDOW_LINES.moving])
	await _shut_eyes()
	await _arrive()


static func halt_replies(ask_next: bool, heard: bool) -> Array:
	var replies := [["open", "Help me lift the bolt."], ["closed", "Leave it. We can talk through here."]]
	if not heard:
		replies.append(["riddle", "How will he know you sent me?"])
	if ask_next:
		replies.append(["next", "Can you see a little girl in the next carriage?"])
	return replies


## The train and its passengers have finished moving. Keep the Lahore timetable
## intact for the last pages, but move the camera and train to a separate platform.
func _arrive(kept: Dictionary = {}) -> void:
	_over = true
	clock.going = false
	_rides = false
	train.riding = false
	train.stand_at(Train.COMES)
	train.set_process(false)
	train.speed = 0.0
	train.position = Arrival.ORIGIN + Vector3(-Train.middle(Train.OURS), Train.RAIL - Station.FLOOR, 5.55)
	arrival = Arrival.new()
	station.add_child(arrival)
	arrival.build()
	arrival.tie_strip(stitch)
	story.voices["clerk"] = arrival.clerk
	story.voices["carrier"] = arrival.carrier
	story.voices["tailor"] = arrival.tailor
	story.voices["daughter"] = arrival.daughter
	story.stage.season.change("evening")
	if kept.is_empty():
		story.player.place(Arrival.ORIGIN + Vector3(0, 0.02, 2.61), 0, -4)
	else:
		var at: Array = kept.child
		story.player.place(Vector3(at[0], 0.02, at[2]), at[3], at[4])
	for role: String in home.travelling:
		var relative: Person = story.person(role)
		relative.reparent(arrival)
		relative.stand(FAMILY_HERE[role], 0.0 if role == "sister" else 145.0)
		relative.be(true)
		relative.gaze = story.player
	if story.ambience != null:
		story.ambience.muffle = 0.0
		story.ambience.steam = 0.24
		story.ambience.city_hum = 0.81
		story.ambience.heartbeat = 0.22 if how == "alone" else 0.0
	story.hud.lids.move_to(0.0, 1.35)
	if kept.is_empty():
		story.hud.plate("AMRITSAR  ·  13 AUGUST 1947")
		await story.wait(1.4)
		await story.say([["narrator", Words.CROSSING[crossing]], ["clerk", "One at a time. Who are you looking for?"]])
	story.add_spot("tailor", "talk to the tailor", arrival.tailor, _tailor).reaching(2.15)
	story.add_spot("water_here", "ask at the water jars", Arrival.ORIGIN + Arrival.WATER, _water_here).reaching(2.15)
	arrival.thread.visible = not _shirt_seen
	story.add_spot("shirt", "look at the blue shirt", Arrival.ORIGIN + Arrival.BENCH, _shirt).reaching(2.1)
	story.add_spot("register", "speak to the clerk", Arrival.ORIGIN + Arrival.BOOK, _register).reaching(2.35)
	if "father" in home.travelling and not story.doings.carried.is_empty() and keepsake == "":
		story.add_spot("unwrap", "open the bundle with Father", story.person("father"), _unwrap).reaching(2.1)
	if "mother" in home.travelling and story.doings.coin != "" and lane_game == "":
		story.add_spot("sketch", "look at Mother’s drawing", story.person("mother"), _sketch).reaching(1.85)
	if "sister" in home.travelling and not _met_sister:
		story.add_spot("together", "talk to my sister", story.person("sister"), _together).reaching(1.8)
	if "grandfather" in home.travelling:
		story.add_spot("watch", "stand with Grandfather", story.person("grandfather"), _watch).reaching(1.95)
	_arrival_aim()
	story._free()
	story._keep()
	await story.until(func() -> bool: return arrival_result != "")
	await _shut_eyes(1.9)


func _tailor() -> void:
	if stitch != "":
		await _her_morning()
		return
	await story.say([["daughter", "Did you come from Lahore? We’re trying to get there."],
			["child", "We’ve just come the other way."],
			["tailor", "My brother’s looking for a cart. Here, can you hold this end?"]], true)
	_show_strip()
	await story.say([["daughter", "It’s our kitchen door. In Amritsar."],
			["tailor", "Every birthday I marked her height on the wood. This morning I copied the marks onto cloth."]], true)
	var choice := await _choose([["height", "How tall are you today?"], ["door", "What’s that crooked mark?"], ["later", "I have to find someone."]])
	if choice == "later":
		_held_object.queue_free()
		_held_object = null
		return
	_sew(choice)
	if choice == "height":
		await story.say([["narrator", Words.STITCH.height[0]], ["daughter", Words.DAUGHTER.height]], true)
		var second := Craft.new()
		second.steady = true
		second.rod("cloth", Vector3(0.148, -0.015, 0.004), Vector3(0.148, 0.015, 0.004), 0.0024, Color("c2241b"))
		second.hang(_held_object, "Barefoot", 0.0, false)
		story.sounds.play("cloth")
		await story.say([["tailor", "Stand still. There. One for each."]], true)
	else:
		await story.say([["daughter", Words.DAUGHTER.door],
				["narrator", Words.STITCH.door[0]]], true)
	await story.say([["daughter", "Now when we get a door in Lahore you start from here. The floor."],
			["tailor", "You’ll have to show me again when we get there."]], true)
	_held_object.queue_free()
	_held_object = null
	stitch = choice
	arrival.tie_strip(stitch)
	story._keep()


func _her_morning() -> void:
	if wake_sound != "":
		await story.say([["daughter", Words.WAKE_SOUND[wake_sound][1]]], true)
		return
	await story.say([["daughter", "I’m keeping it round my wrist till we get there."],
			["daughter", "What wakes you up in Lahore?"]], true)
	var answer := await _choose([["bell", Words.WAKE_SOUND.bell[0]], ["feet", Words.WAKE_SOUND.feet[0]], ["later", "I have to find someone."]])
	if answer == "later":
		return
	story.player.can_look = false
	story.player.can_move = false
	var cue := "handbell" if answer == "bell" else "step_1"
	story.sounds.play(cue)
	await story.wait(0.55 if answer == "bell" else 0.27)
	story.sounds.play(cue if answer == "bell" else "step_2")
	await story.say([["daughter", Words.WAKE_SOUND[answer][1]]], true)
	if answer == "bell":
		story.sounds.play("handbell")
		await story.wait(1.3)
		story.sounds.play("handbell")
	else:
		await story.wait(1.3)
	wake_sound = answer
	story._free()
	story._keep()


func _show_strip() -> void:
	var kit := Craft.new(1947)
	kit.steady = true
	kit.box("cloth", Vector3.ZERO, Vector3(0.78, 0.048, 0.003), Color("ffdf99"))
	for side: float in [-0.019, 0.019]:
		kit.rod("cloth", Vector3(-0.39, side, 0.002), Vector3(0.39, side, 0.002), 0.001, Color("8f6129"))
	for x: float in [-0.32, -0.19, -0.08, 0.01, 0.09]:
		kit.rod("cloth", Vector3(x, -0.015, 0.003), Vector3(x + 0.002, 0.014, 0.003), 0.002, Color("284261"))
	kit.wire("cloth", [Vector3(0.03, 0.016, 0.003), Vector3(0.048, 0.002, 0.003), Vector3(0.04, -0.004, 0.003), Vector3(0.057, -0.017, 0.003)], 0.0018, Color("462820"))
	_held_object = kit.hang(story.player.camera, "DoorMarks", 0.0, false)
	_held_object.position = Vector3(-0.05, -0.32, -0.48)
	_held_object.rotation_degrees.z = 13
	_held_object.create_tween().set_trans(Tween.TRANS_SINE).tween_property(_held_object, "position:y", -0.117, 0.45)
	story.sounds.play("cloth")


func _sew(choice: String) -> void:
	var kit := Craft.new()
	kit.steady = true
	var red := Color("c2241b")
	if choice == "height":
		kit.rod("cloth", Vector3(0.172, -0.015, 0.004), Vector3(0.172, 0.015, 0.004), 0.0024, red)
	else:
		for direction: float in [-1.0, 1.0]:
			var dx := direction * 0.012
			kit.rod("cloth", Vector3(0.044 - dx, -0.015, 0.004), Vector3(0.044 + dx, 0.015, 0.004), 0.0024, red)
	kit.hang(_held_object, "NewStitch", 0.0, false)


func _watch() -> void:
	if _shirt_seen and _water_seen:
		await story.say([["child", "What if I’ve got the wrong boy?"],
				["grandfather", "Tell the clerk what you saw. Let his mother tell him the rest."]], true)
	elif _water_seen:
		await story.say([["child", "She washed his shirt. How will I know which one it is?"],
				["grandfather", "Bring your eyes down a bit. Look along the bench."]], true)
	elif _shirt_seen:
		await story.say([["child", "Who’d leave a wet shirt there?"],
				["grandfather", "See the woman at the jars? She was wringing something out."]], true)
	else:
		await story.say([["child", "If I go looking, how will I find you again?"],
				["grandfather", "See my shoes?"]], true)
		var answer := await _choose([["stay", "Promise you won’t move."], ["boy", "Did you see a little boy on his own?"]])
		if answer == "stay":
			await story.say([["grandfather", "I’ll keep one foot on this crack. The other one can do as it likes."]], true)
		else:
			await story.say([["grandfather", "I saw a woman carrying a little shirt from the water jars. Ask her."]], true)


func _water_here() -> void:
	if _water_seen:
		await story.say([["carrier", "Bittu. He said it twice so I would remember."]], true)
		return
	arrival.carrier.gaze = story.player
	await story.say([["carrier", "Have a drink. Hold the bottom. The rim is bent."],
			["child", "Did a boy come here by himself?"],
			["carrier", "Bittu? I washed his shirt. He spilt the whole cup down it."],
			["carrier", "It’s drying on that bench. He’s with my brother at the front."]], true)
	if heard_riddle:
		await story.say([["carrier", "He wanted a second cup. For the animals, he said."],
				["child", "Which animals?"],
				["carrier", "I didn’t ask."]], true)
	_water_seen = true
	_arrival_aim()
	story._keep()


func _lift_shirt() -> void:
	_held_object = arrival.shirt
	_held_object.reparent(story.player.camera, false)
	var fill := OmniLight3D.new()
	fill.name = "ReflectedDaylight"
	fill.position = Vector3(0.025, 0.44, -0.07)
	fill.omni_range = 0.65
	fill.light_energy = 0.85
	fill.light_color = Color(0.86, 0.93, 1.0)
	_held_object.add_child(fill)
	_held_object.rotation_degrees = Vector3(78, 0, -6)
	_held_object.position = Vector3(-0.055, -0.45, -0.65)
	story.sounds.play("cloth")
	_held_object.create_tween().set_trans(Tween.TRANS_SINE).tween_property(_held_object, "position:y", -0.013, 0.48)


func _shirt() -> void:
	var resting := arrival.shirt.transform
	_lift_shirt()
	await story.wait(0.55)
	if _shirt_seen:
		await story.say([["narrator", "I could see where the needle had gone in and come out."]], true)
	else:
		await story.say([["narrator", "The shirt was still damp under the arms."]], true)
		var action: String = await story.ask([["pocket", "Look closely at the pocket."], ["leave", "Put it back to dry."]])
		if action == "pocket":
			var closer := _held_object.create_tween().set_trans(Tween.TRANS_SINE)
			closer.tween_property(_held_object, "position", Vector3(-0.078, -0.018, -0.42), 0.46)
			await story.wait(0.52)
			await story.say([["narrator", "A little boat. A loose red thread hung from its sail."]], true)
			arrival.thread.create_tween().tween_property(arrival.thread, "scale", Vector3.ONE * 0.01, 0.4)
			story.sounds.play("cloth")
			await story.wait(0.45)
			arrival.thread.hide()
			await story.say([["narrator", "I tucked it inside."]], true)
			_shirt_seen = true
	_held_object.create_tween().tween_property(_held_object, "position:y", -0.55, 0.32)
	await story.wait(0.36)
	_held_object.get_node("ReflectedDaylight").queue_free()
	_held_object.reparent(arrival, false)
	_held_object.transform = resting
	_shirt_lifted = true
	_held_object = null
	_arrival_aim()
	story._keep()


func _arrival_aim() -> void:
	if _shirt_seen and _water_seen:
		story.hud.aim("Tell the clerk what you found.")
	elif _shirt_seen:
		story.hud.aim("Ask at the water jars or speak to the clerk.")
	elif _water_seen:
		story.hud.aim("Look on the bench or speak to the clerk.")
	elif "father" in home.travelling and not story.doings.carried.is_empty() and keepsake == "":
		story.hud.aim("Find Father by the carriage or speak to the clerk.")
	elif "mother" in home.travelling and story.doings.coin != "" and lane_game == "":
		story.hud.aim("See Mother’s drawing by the carriage or speak to the clerk.")
	else:
		story.hud.aim("Look around or speak to the clerk at the desk.")


# At the child's eye height, keep small objects above the subtitle band.
const HELD_AT := {
	"papers": [Vector3(0.19, -0.16, -0.52), Vector3(32, -16, -7)],
	"blanket": [Vector3(0.24, -0.32, -0.67), Vector3(10, -14, -5)],
	"key": [Vector3(0.15, -0.20, -0.39), Vector3(6, -12, 16)],
	"seeds": [Vector3(0.13, -0.13, -0.34), Vector3(14, -4, -6)],
	"doll": [Vector3(0.17, -0.21, -0.42), Vector3(-4, -22, 12)],
	"pot": [Vector3(0.21, -0.28, -0.58), Vector3(12, -14, -8)],
}


func _lift(item: String) -> void:
	var shape: Array = Packing.SHAPES[item]
	var params: Dictionary = shape[1].duplicate()
	params["held"] = true
	_held_object = AssetFactory.create(shape[0], params)
	story.player.camera.add_child(_held_object)
	var at: Vector3 = HELD_AT[item][0]
	_held_object.position = at - Vector3.UP * 0.36
	_held_object.rotation_degrees = HELD_AT[item][1]
	var lift := _held_object.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	lift.tween_property(_held_object, "position", at, 0.38)
	for part: MeshInstance3D in _held_object.find_children("*", "MeshInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	story.sounds.play("cloth")


func _find_each_other() -> void:
	if "father_open" in _said_once or not story.knots.heard.has("blue_parcel"):
		return
	if "father_knock" in _said_once and story.doings.signal_game != "":
		story.player.can_move = false
		await _tap_signal(story.person("father").eyes(), "knock_low", null, story.person("father"))
		story.player.can_move = true
		await story.say([["father", "Was the gap long enough?"]], true)
		return
	if "father_sleeve" in _said_once:
		await story.say([["narrator", "He still had two fingers in the fold of my sleeve."]], true)
		return
	await story.say([["child", "The tea seller in Lahore knew your bundle. I told him about the five stitches."],
			["father", "And what would I tell him to look for, if I lost you?"]], true)
	var options := [["sleeve", "Hold on to my sleeve."]]
	if story.doings.signal_game != "":
		options.push_front(["knock", "Listen. I’ll show you our knock."])
	options.append(["open", "Let’s just open it."])
	match await _choose(options):
		"knock":
			story.player.can_move = false
			await _tap_signal(story.player.eyes(), "knock")
			await story.wait(0.35)
			await _tap_signal(story.person("father").eyes(), "knock_low", null, story.person("father"))
			story.player.can_move = true
			await story.say([["father", "I nearly came in too soon."]], true)
			_said_once.append("father_knock")
		"sleeve":
			await story.say([["father", "Like this?"], ["child", "A little looser. I need that hand."]], true)
			_said_once.append("father_sleeve")
		"open":
			_said_once.append("father_open")
		_:
			return
	story._keep()


func _unwrap() -> void:
	await _find_each_other()
	await story.say([["father", "I’ve tied it too tight. Get your finger under there."],
			["father", "What shall we take out first?"]], true)
	var choices := []
	for item: String in story.doings.carried:
		choices.append([item, Words.UNWRAP[item][0]])
	choices.append(["later", "Leave it tied for now."])
	var chosen := await _choose(choices)
	if chosen == "later":
		return
	story.drop_spot("unwrap")
	_lift(chosen)
	var memory: Array = Words.UNWRAP[chosen]
	await story.say([["narrator", memory[1]], ["father", memory[2]]], true)
	_held_object.queue_free()
	_held_object = null
	keepsake = chosen
	_arrival_aim()
	story._keep()


func _sketch() -> void:
	var coin: bool = story.doings.coin == "coin"
	await story.say([["mother", "Look what I found in the seam of my bag."],
			["child", "The change from the shop?" if coin else "One of her chickpeas!"],
			["mother", "Here. The clerk lent me a pencil."]], true)
	_held_object = Sketch.lift(story.player.camera, coin)
	story.sounds.play("coins" if coin else "cloth")
	await story.say([["narrator", "On a scrap of paper Mother had drawn our lane. Even the strings of the bed."],
			["mother", "You’re coming home with the salt and matches. Where do you go first?"]], true)
	var place := await _choose([["door", "I stop at our door."], ["tree", "Behind the wall, to the tree."], ["later", "Keep it for me."]])
	if place != "later":
		Sketch.place(_held_object, place == "tree")
		await story.wait(1.06)
		var memory: String = story.doings.coin + "_" + place
		if memory == "coin_door":
			for sound in ["coins", "knock_low"]:
				story.sounds.play(sound)
				await story.wait(0.48)
		await story.say([["narrator", Words.LANE_GAME[memory]], ["mother", "There. You made it home before dark."]], true)
		lane_game = memory
		story.drop_spot("sketch")
		_arrival_aim()
	_held_object.queue_free()
	_held_object = null
	story._keep()


func _together() -> void:
	story.drop_spot("together")
	story.player.can_move = false
	story.player.can_look = false
	if story.doings.signal_game != "":
		await story.say([["sister", "Close your eyes. See if you know who it is."]])
		story.hud.lids.move_to(1.0, 0.45)
		await story.wait(0.5)
		await story.wrist_signal(story.person("sister").eyes(), -6.0)
		story.hud.lids.move_to(0.0, 0.48)
		await story.say([["narrator", "Four taps on my arm. I kept my eyes shut a little longer."],
				["child", "Grandfather?"], ["sister", "You knew. You knew on the first one."]])
	elif not story.doings.hid_together:
		await story.say([["sister", "I could see your head the whole time."],
				["child", "Through all those people?"], ["sister", "I could see where it ought to be."]])
	if story.doings.hid_together:
		var sister: Person = story.person("sister")
		sister.performance.cue(story.player.global_position, 1.2, 0.14, story.player)
		await story.say(Words.SCENES.platform_feet)
		_said_once.append("platform_feet")
	if story.doings.middle != "":
		await _count_fingers()
	_met_sister = true
	story._free()
	story._keep()


func _count_fingers() -> void:
	var hands := preload("res://scripts/world/rail/fingers.gd").new()
	_held_object = hands
	hands.raise_hand(story.player.camera)
	var middle := "I’m this one. Just like on the patch." if story.doings.middle == "sister" else "This long one’s Grandfather. Like on the patch."
	await story.say([["sister", "Give me your hand. Spread them out."]])
	await hands.take_middle()
	await story.say([["narrator", "She took my middle finger."], ["sister", middle]])
	await hands.release_middle()
	if "grandfather" not in home.travelling:
		await story.say([["child", "There’s only four of us here."],
				["sister", "I know. Keep your hand open."]])
	await story.say([["sister", "Which one are you?"]])
	var finger := await _choose([["thumb", "The thumb. I can reach everybody."],
			["little", "This little one on the end."]])
	hands.answer(finger)
	if finger == "thumb":
		await story.say([["narrator", "She bent my thumb across my palm."],
				["sister", "Go on then. Say goodnight to each of us."]])
		await hands.goodnight()
	else:
		await story.say([["sister", "That one’s mine when we make a promise."],
				["narrator", "She hooked her little finger through mine."]])
	await hands.lower()
	_held_object = null
	_said_once.append("finger_" + finger)


## A partial entry can come from the carriage alone or one platform witness.
func report_source() -> String:
	if arrival_result != "message" or (_shirt_seen and _water_seen):
		return ""
	if _shirt_seen:
		return "bench"
	return "jars" if _water_seen else "train"


## Reading this page never sets an evidence flag. A damp shirt alone
## cannot establish a link to the woman on the train.
func platform_notes() -> Array:
	var opened := crossing in ["boat", "search"]
	var mother := "She said she’d sewn a boat on a blue shirt." if opened else "She asked me to call out Bittu. She said she was going to the front."
	if heard_riddle:
		mother += " She said he’d tell me two buffaloes pull the train."
	var notes := [["Train", "bars", "What his mother told me", mother]]
	if _water_seen:
		var witness := "She said she washed Bittu’s shirt and left it on the bench. She said he was with her brother at the front."
		if heard_riddle:
			witness += " He wanted water for the animals."
		notes.append(["Jars", "jars", "What the woman at the jars said", witness])
	if _shirt_seen:
		notes.append(["Bench", "pocket", "What I saw", "A boat on the pocket of a blue shirt. I tucked the loose red thread inside. I didn’t see who wore it."])
	elif _shirt_lifted:
		notes.append(["Bench", "bench", "What I felt", "The blue shirt was damp under the arms. I put it back without looking closely at the pocket."])
	return notes


func report_words() -> String:
	var opened := crossing in ["boat", "search"]
	var report := "His mother stitched a boat on his pocket." if opened else "His mother called him Bittu. She said she was going to the front."
	if _water_seen and _shirt_seen:
		report = "Bittu. A blue shirt with a boat. Ask the woman by the jars."
	elif _shirt_seen and opened:
		report = "The boat his mother described is on a shirt on that bench."
	elif _water_seen and not opened:
		report = "The woman at the jars knows a Bittu. His mother was calling that name."
	elif _water_seen and opened:
		report = "The woman at the jars told me about a Bittu. I don’t know if it’s him."
	elif _shirt_seen and not opened:
		report = "His mother called him Bittu. I saw a shirt on the bench. I don’t know if it’s his."
	return report


func _register() -> void:
	arrival.clear_register()
	var report := report_words()
	await story.say([["clerk", "Tell me what you know for certain. I’ll put it in the book."]], true)
	arrival.open_book()
	var mine := "Write down where I came from."
	if story.knots.is_tied("aunt_house"):
		mine = "Write down my aunt’s address."
	var replies := [["report", report], ["mine", mine], ["look", "Let me look again."]]
	if heard_riddle and _water_seen:
		replies.insert(1, ["riddle", "Ask the boy at the front who pulls the train."])
	var reply := await _choose(replies)
	if reply == "look":
		return
	story.spots.clear()
	story.hud.aim("")
	story.player.can_move = false
	var result := "message"
	if reply == "mine":
		arrival.enter_report("mine")
		result = "lane" if story.knots.is_tied("aunt_house") else "home"
		if lane_game != "":
			await story.say([["clerk", "Where in Lahore?"], ["child", "Here. Mother drew it."],
					["narrator", "He put a finger on our door. I moved it across the lane."],
					["child", "If you hear from that house, tell us too."]])
		else:
			await story.say([["clerk", "Where in Lahore?"], ["child", "I can draw it. Have you got a pencil?"],
					["narrator", "I started with our door. I drew the one across the lane too."]])
	elif reply == "riddle":
		result = "buffaloes"
		arrival.ask_at_front()
		await story.say([["clerk", "What shall I tell him if he asks who wants to know?"],
				["child", "Just ask. Don’t give him the answer."]])
		await story.until(func() -> bool: return not arrival.carrier.walking)
		arrival.bring_word(story.player)
		await story.say([["narrator", "The woman from the jars went to the front. I waited by the book."]])
		await story.until(func() -> bool: return not arrival.carrier.walking)
		await story.wait(0.46)
		await story.say([["carrier", "Two buffaloes, he says. We’d have been here yesterday if one hadn’t stopped for grass."],
				["child", "His mother told me the same thing. Has she been here?"]])
		arrival.enter_report("buffaloes")
		arrival.carrier.gaze = arrival.clerk
		await story.say([["clerk", "She’s asking at the other end. Come with me."]])
	elif _water_seen and _shirt_seen:
		arrival.enter_report("sail")
		result = "sail"
		await story.say([["clerk", "Wait. There’s a woman here who drew me that very boat."],
				["narrator", "The woman at the jars led her to the front. I stood on the bench to see over the heads."],
				["narrator", "When she knelt down, a small bare arm went round her neck."]])
	else:
		arrival.enter_report("message")
		await story.say([["clerk", "I’ll leave room beside it. Somebody might know the rest."],
				["narrator", "He drew a line down the middle of the page and left one side empty."]])
	arrival_result = result


static func next_stop(choice: String, apart: bool, address: bool) -> String:
	if choice == "open":
		return "search" if apart else "boat"
	return "window" if apart else ("address" if address else "call")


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
	await _halt()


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
		await _jump_down()
		return
	_talking_with = true
	story.hud.aim("")
	if "woman_watch" in _said_once and not "woman_points" in _said_once:
		var exchange: Array = Words.SCENES.watched_both_ends.duplicate()
		if "other_door" not in _said_once:
			exchange[1] = Words.WATCH_REPLY
		await story.say(exchange)
		_said_once.append("watched_both_ends")
		var place := await _choose(Words.REPLIES.trunk_seat)
		_said_once.append("trunk_" + place)
		if place == "sit":
			await _sit_by_window()
		await _answer("woman_" + place)
	else:
		await story.say([Words.SCENES["leaves_alone"][1]])
	var knots: RefCounted = story.knots
	await _scene("knows_house" if knots.is_tied("aunt_house") else ("half_knows_house" if knots.knows("aunt_house", W) else "no_house"), false)
	_talking_with = false
	await story.wait(1.5)
	await _halt()


func _sit_by_window() -> void:
	story.hud.lids.move_to(1.0, 0.22)
	await story.wait(0.25)
	_place_trunk()
	story.hud.lids.move_to(0.0, 0.32)


func _place_trunk() -> void:
	var trunk := AssetFactory.create("trunk")
	trunk.name = "PassengerTrunk"
	train.add_child(trunk)
	trunk.position = Vector3(Train.middle(Train.OURS) + 0.59, Shapes.FLOOR, -0.55)
	var child: Node = story.player
	child.global_position = trunk.global_position
	child.ride(train)
	child.seat_eye = 1.14
	child.yaw = 0.0
	child.pitch = 0.0


func _jump_down() -> void:
	train.riding = false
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
		search_route = "platform"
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
	search_route = ""
	father.gaze = story.player
	await _scene("left_two_beside" if beside else "left_two")
	await _left_house()
	await story.wait(0.8)
	await _shut_eyes()


## Which of them knows the way to those who have gone on.
func _left_house() -> void:
	if not story.knots.is_tied("aunt_house"):
		await _scene("left_house_half" if story.knots.knows("aunt_house", W) else "left_house_never")
		return
	await _scene("ask_house")
	var choice: String = await story.ask([["hand", "Put the knot in his hand."], ["tell", "Tell him the way."]])
	if choice == "hand":
		var shown := [false]
		var moving: bool = story.player.can_move
		var looking: bool = story.player.can_look
		story.open_kerchief(true, "aunt_house")
		story.kerchief.note("Find Mother’s directions, or close to tell him aloud.")
		story.kerchief.shown.connect(func(id: String) -> void: shown[0] = id == "aunt_house")
		while story.kerchief != null:
			await story.ticked
		story.player.can_move = moving
		story.player.can_look = looking
		if shown[0]:
			await _scene("hand_house")
			return
	await _scene("left_house_known")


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
	search_route = "clock" if remembers or home.message_at >= 0 else "platform"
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
	search_route = ""
	story.drop_spot("stand")
	clock.rush = 1.0
	await story.until(func() -> bool: return not _busy and not _sits, 3.0)
	var p: Vector3 = story.player.global_position
	var near_clock := Vector2(p.x, p.z).distance_to(Vector2(Station.UNDER_CLOCK.x, Station.UNDER_CLOCK.z)) < 3.8
	if late:
		await _scene("found_evening")
	elif stayed_under_clock or near_clock:
		await _scene("found_clock")
		await _scene("kept_waiting" if stayed_under_clock else ("left_clock" if waited_under_clock else "passing_clock"))
		await _scene("father_counted")
	elif Places.at_home(p):
		await _scene("found_home")
		await _scene("left_clock" if waited_under_clock else "came_home")
		await _scene("father_thirsty")
	else:
		await _scene("found_street")
		if waited_under_clock:
			await _scene("left_clock")
	await _left_house()
	await story.wait(0.8)
	await _shut_eyes()


func _wait_under_clock() -> void:
	waited_under_clock = true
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
	stayed_under_clock = home.met and not up[0]
	story.drop_spot("get_up")
	_busy = false
	player.can_move = true


## Nobody got away. They come to an empty platform, or hear of it at home.
func _missed() -> void:
	var here := func(role: String) -> bool: return home.near(role, 7.5) and home.sees(role, 10.0, 180.0)
	story.hud.aim(Words.AIMS["gone"])
	if not home.knows() and not home.near("father", 60.0):
		pass
	elif not home.knows() and home.near("father", 9.0):
		_aloud.append(Words.CALLS["hears_it_go"] + [12.0])
	# The parents go on with what they had in mind, until they stand on the platform.
	var stands := func() -> bool: return home.doing["father"] in ["sets_out", "stays", "door", "last_look", "stands", "down"] and (home.walkers["father"] as Object).there() \
			and home.doing["mother"] in ["sets_out", "stands", "goes"] and (home.walkers["mother"] as Object).there()
	while clock.minute < 9 * 60 + 4 and not (stands.call() and (here.call("father") or here.call("mother"))):
		await story.ticked
		if clock.minute > LEAVES + 14.0:
			_hurry_clock()
	if stands.call() and (here.call("father") or here.call("mother")):
		await story.wait(0.6)
		if home.knows():
			await _scene("missed_late")
		else:
			await _scene("missed")
			if cause != "nobody":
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
	story.stage.indigo_parcel.show()
	for role: String in ["father", "mother", "sister", "grandfather"]:
		var p: Person = story.person(role)
		p.halt()
		p.put_down("bundle")
	var stayed: bool = home.doing["grandfather"] == "sits"
	story._bring({"father": ["father", Vector3(0.95, 0, 2.55), 206.0], "mother": ["mother", Vector3(-0.55, 0, 0.10), 64.0], "sister": ["girl_up", Vector3(0.05, 0, -0.55), 60.0]})
	if stayed:
		story._bring({"grandfather": Places.FAMILY_AT_RADIO["grandfather"]})
	else:
		story._bring({"grandfather": ["elder_up", Vector3(1.85, 0, -0.15), 240.0]})
	# Stand clear of the hanging sheet, with both parents in view.
	story.player.place(Vector3(2.6, 0, 0.5), 112.0, 0.0)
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

func grandfather_news() -> String:
	if how not in ["alone", "four"]:
		return ""
	if home.doing["grandfather"] != "sits":
		return "road"
	if not bread:
		return "returned"
	return request_home if request_home != "" else "letter"


func house_memory() -> String:
	if story.knots.is_tied("aunt_house"):
		return "tied"
	return "loose" if "aunt_house" in from_mother else "never"


## How it went on for everybody.
func lines_after() -> Array[String]:
	var out: Array[String] = []
	if arrival_result != "":
		if lane_game != "" and arrival_result in ["home", "lane"]:
			out.append("The clerk wrote my aunt’s address beside Mother’s drawing." if arrival_result == "lane" else "The clerk kept Mother’s drawing. Both doors were open.")
		else:
			out.append(Words.REGISTER[arrival_result])
	elif crossing != "":
		out.append(Words.CROSSING[crossing])
	if home.reunited:
		out.append("Long afterwards, when we went past a tea stall, my sister would count the cups out loud so I could find her.")
	if guava == "shared":
		out.append("For years afterwards my sister would hold the halves of a guava together and wait for me to smile.")
	elif guava == "kept":
		out.append("I found the guava in my pocket that night. The paper had gone soft.")
	var house := house_memory()
	var heard := house != "never"
	var stayed: bool = home.doing["grandfather"] == "sits"
	var ids: Array[String] = []
	match how:
		"five", "four":
			ids = ["house_told" if heard else "house_never", "clerk"]
		"two":
			ids = ["left_house_" + house]
		"found":
			ids = ["left_house_" + house, "clock" if stayed_under_clock else ("walked_on" if waited_under_clock else "last_halt")]
		"alone":
			ids = ["alone_" + house, "alone_family"]
		"with_him":
			ids = ["him_house_" + house, "him_family", "walked"]
	if how == "five":
		ids.append("walked")
	elif how != "with_him":
		if stayed and request_home != "":
			ids.append(request_home)
		else:
			ids.append(("stayed_seen" if bread else "stayed_unseen") if stayed else "nearly")
	if bread:
		ids.append({"alone": "bread_alone", "with_him": "bread_pair", "two": "bread_left", "found": "bread_left"}.get(how, "bread"))
	for id in ids:
		out.append(Words.NEWS[id] if Words.NEWS.has(id) else Words.AFTER[id])
	if lost >= 14.0 and how in ["two", "found", "alone"]:
		out.append(Words.AFTER["lost_time"] % TownClock.NUMBERS[mini(int(lost), 20)].capitalize() if lost < 20.5 else Words.AFTER["lost_time"] % ("%d" % int(lost)))
	return out


# ---------------------------------------------------------------- keeping the story

## Avoid saving a seated pose or an unfinished exchange as free movement.
func checkpoint_if_free() -> void:
	var exploring := (clock.going and how == "") or (arrival != null and arrival_result == "")
	if home != null and exploring and not _busy and not _sits and story.player.can_move and not story.speaking and not story.choosing():
		story._keep()


func to_save() -> Dictionary:
	if home == null or (how != "" and crossing == "" and not _at_bolt) or arrival_result != "":
		return {}
	var p: Node = story.player
	var data := {"recent": story.recent.duplicate(true), "minute": clock.minute, "child": [p.position.x, p.position.y, p.position.z, rad_to_deg(p.yaw), rad_to_deg(p.pitch)], "house": home.to_save(),
			"from_mother": from_mother.duplicate(), "from_keeper": from_keeper, "heard_keeper": heard_keeper, "told_half": told_half, "has_shoes": has_shoes, "bread": bread, "request_home": request_home, "guava": guava, "lost": lost,
			"said_once": _said_once.duplicate(), "gate": story.stage.lane.dyers_gate.is_open, "aim": story.hud.aim_text}
	if _at_bolt:
		var seat := train.to_local(p.global_position)
		data["child"] = [seat.x, seat.y, seat.z, rad_to_deg(p.yaw), rad_to_deg(p.pitch)]
		data.merge({"halt": how, "heard_riddle": heard_riddle, "asked_next": _asked_next})
	elif crossing != "":
		if arrival == null:
			# Resume at the platform entrance. The moving carriage has no fixed world position.
			data["approach"] = true
			data["child"] = [Arrival.ORIGIN.x, 0.02, 2.61, 0, -4]
		data["heard_riddle"] = heard_riddle
		data.merge({"arrival": how, "crossing": crossing, "water": _water_seen, "shirt": _shirt_seen, "lifted": _shirt_lifted, "sister": _met_sister, "keepsake": keepsake, "stitch": stitch, "wake_sound": wake_sound, "lane_game": lane_game})
	return data


## The passengers and child are saved relative to the carriage at the halt.
func _restore_halt(kept: Dictionary) -> bool:
	var seat: Variant = kept.get("child")
	var minute: Variant = kept.get("minute")
	if not kept.halt in ["alone", "with_him", "four", "five"] or not (minute is int or minute is float) or not is_finite(minute) or minute < LEAVES + Train.HALT / Train.SECONDS:
		return false
	if not seat is Array or seat.size() != 5 or not seat.all(func(v: Variant) -> bool: return (v is float or v is int) and is_finite(v)):
		return false
	if absf(seat[0] - Train.middle(Train.OURS)) > Shapes.LONG * 0.5 or absf(seat[2]) > Shapes.HALF or absf(seat[1] - Shapes.FLOOR) > 0.35:
		return false
	clock.set_to(minute)
	if not home.from_save(kept.get("house")):
		clock.set_to(SEVEN)
		return false
	how = kept.halt
	heard_riddle = kept.get("heard_riddle") == true
	_asked_next = kept.get("asked_next") == true
	_restore_memories(kept)
	train.stand_at(LEAVES)
	station.move_people(LEAVES, func(_at: Vector3) -> bool: return false)
	_seat_passenger()
	station.let_go()
	for role: String in FAMILY_HERE:
		if home.aboard(role):
			home.travelling.append(role)
			var relative: Person = story.person(role)
			relative.halt()
			relative.reparent(train, false)
	_rides = true
	train.riding = true
	train.stand_at(clock.minute)
	var child: Node = story.player
	child.place(train.to_global(Vector3(seat[0], seat[1], seat[2])), seat[3], seat[4])
	child.ride(train)
	if how == "alone" and "trunk_sit" in _said_once:
		_place_trunk()
		child.yaw = deg_to_rad(seat[3])
		child.pitch = deg_to_rad(seat[4])
	child.can_move = false
	child.can_look = true
	clock.going = true
	return true


func _restore_arrival(kept: Dictionary) -> bool:
	var at: Variant = kept.get("child")
	if not kept.get("arrival") in ["alone", "with_him", "four", "five"] or not Words.CROSSING.has(kept.get("crossing")):
		return false
	if not at is Array or at.size() != 5 or not at.all(func(v: Variant) -> bool: return (v is float or v is int) and is_finite(v)):
		return false
	if absf(at[0] - Arrival.ORIGIN.x) > 7.2 or absf(at[2]) > 3.9 or not home.from_save(kept.get("house")):
		return false
	how = kept.arrival
	crossing = kept.crossing
	heard_riddle = kept.get("heard_riddle") == true
	_water_seen = kept.get("water") == true
	_shirt_seen = kept.get("shirt") == true
	_shirt_lifted = _shirt_seen or kept.get("lifted") == true
	_met_sister = kept.get("sister") == true
	if Words.STITCH.has(kept.get("stitch")):
		stitch = kept.stitch
		if Words.WAKE_SOUND.has(kept.get("wake_sound")):
			wake_sound = kept.wake_sound
	if kept.get("keepsake") in story.doings.carried:
		keepsake = kept.keepsake
	for role: String in FAMILY_HERE:
		if home.aboard(role):
			home.travelling.append(role)
	if "mother" in home.travelling and Words.LANE_GAME.has(kept.get("lane_game")) and kept.lane_game.begins_with(story.doings.coin + "_"):
		lane_game = kept.lane_game
	_restore_memories(kept)
	station.let_go()
	return true


## Goes on where the story was kept. False if it cannot be used: then the morning begins anew.
func _take_up(kept: Dictionary) -> bool:
	var minute: Variant = kept.get("minute")
	var at: Variant = kept.get("child")
	if not (minute is float or minute is int) or float(minute) < SEVEN or float(minute) >= LEAVES or not (at is Array) or at.size() != 5 \
			or not at.all(func(x: Variant) -> bool: return x is float or x is int):
		return false
	clock.set_to(float(minute))
	train.stand_at(clock.minute)
	station.open_doorway(train.standing)
	if not home.from_save(kept.get("house")):
		clock.set_to(SEVEN)
		train.stand_at(SEVEN)
		story.arrange("train")
		return false
	_restore_memories(kept)
	if clock.minute >= closes:
		station.close_market()
	story.stage.shoes.visible = not has_shoes
	if kept.get("gate") == true:
		_open_dyers_gate()
	station.move_people(clock.minute, func(_at: Vector3) -> bool: return false)
	story.player.place(Vector3(at[0], at[1], at[2]), at[3], at[4])
	story._free()
	var aim: Variant = kept.get("aim", "")
	story.hud.aim(aim if aim is String and aim in Words.AIMS.values() else Words.AIMS["goodbyes"])
	clock.going = true
	return true


func _restore_memories(kept: Dictionary) -> void:
	story.restore_recent(kept.get("recent"))
	story.stage.indigo_parcel.visible = not story.person("father").has_bundle()
	for id: Variant in kept.get("from_mother", []):
		if id is String and id in ["meeting", "aunt_house"]:
			from_mother.append(id)
	for id: Variant in kept.get("said_once", []):
		if id is String:
			_said_once.append(id)
	from_keeper = kept.get("from_keeper") == true
	heard_keeper = from_keeper or kept.get("heard_keeper") == true
	told_half = kept.get("told_half") == true
	has_shoes = kept.get("has_shoes") == true
	bread = kept.get("bread") == true
	request_home = kept.request_home if bread and kept.get("request_home") in ["burnt", "lamp"] else ""
	if kept.get("guava") in ["kept", "shared"]:
		guava = kept.guava
	lost = float(kept.get("lost", 0.0)) if kept.get("lost") is float or kept.get("lost") is int else 0.0
