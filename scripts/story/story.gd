extends Node
## Plays the story, from any of its parts to the end: July, the errand, the morning train of 13 August,
## the last night, and the way that the family takes through it. The world, the people and the screen are given to it; it says
## who stands where, what is said, and what E does. Runs on the physics clock, so it is the same at
## any frame rate and can be played through without a window.

const Settings := preload("res://scripts/core/settings.gd")
const Controls := preload("res://scripts/core/controls.gd")
const Country := preload("res://scripts/world/country.gd")
const Passage := preload("res://scripts/story/passage.gd")
const Crossing := preload("res://scripts/story/crossing.gd")
const Journey := preload("res://scripts/story/journey.gd")
const Conversation := preload("res://scripts/story/conversation.gd")
const Doings := preload("res://scripts/story/doings.gd")
const Endings := preload("res://scripts/story/endings.gd")
const Facts := preload("res://scripts/story/facts.gd")
const Handkerchief := preload("res://scripts/story/handkerchief.gd")
const HandkerchiefView := preload("res://scripts/ui/handkerchief_view.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const BehindTheSheet := preload("res://scripts/world/detail/behind_the_sheet.gd")
const CoinCorner := preload("res://scripts/world/family/coin_corner.gd")
const LahoreStage := preload("res://scripts/world/lahore_stage.gd")
const Lane := preload("res://scripts/world/lane.gd")
const ShopHour := preload("res://scripts/story/shop_hour.gd")
const Morning := preload("res://scripts/story/morning.gd")
const MorningText := preload("res://scripts/story/morning_text.gd")
const Packing := preload("res://scripts/story/packing.gd")
const Person := preload("res://scripts/world/person.gd")
const Places := preload("res://scripts/story/places.gd")
const Player := preload("res://scripts/world/player.gd")
const Procession := preload("res://scripts/story/procession.gd")
const ProceduralAudio := preload("res://scripts/audio/procedural_audio.gd")
const ReplyView := preload("res://scripts/ui/reply_view.gd")
const Seventeenth := preload("res://scripts/story/seventeenth.gd")
const SaveGame := preload("res://scripts/core/save_game.gd")
const Spot := preload("res://scripts/story/spot.gd")
const SpotSounds := preload("res://scripts/audio/spot_sounds.gd")
const Tea := preload("res://scripts/story/tea.gd")
const Text := preload("res://scripts/story/script_text.gd")

## The last page has been turned.
signal finished
signal beat_began(beat: String)
## Something the story waits for: what, and which.
signal happened(what: String, which: String)
## One step of the story's own clock.
signal ticked(delta: float)
## The child has done something with E: which spot it was. Only looks and gestures listen to this.
signal touched(spot: Spot)

const BEATS: Array[String] = ["radio", "whisper", "handkerchief", "errand_out", "errand_back", "tell", "bundle", "train", "august", "line", "passage", "crossing", "after"]
const ROLES := ["grandfather", "mother", "father", "sister", "neighbour", "keeper", "lampman", "carter", "reader"]

var stage: LahoreStage
var player: Player
var hud: Hud
var ambience: ProceduralAudio
var sounds: SpotSounds

var knots := Handkerchief.new()
var people: Dictionary = {}
var talks: Array[Conversation] = []
var spots: Array[Spot] = []
var beat := ""
var month := Facts.JULY
var _by_day := true
## The one thing that Father was told in July; "" for nothing.
var told := ""
## What the child has carried, passed on and answered.
var doings := Doings.new()
var shops := ShopHour.new()
## Only the courtyard uses this small checkpoint. The afternoon has its own clock.
var counter_step := ""
var _courtyard_place: Array = []
var _borrowing := false
var _post := {}
var _packed := {}
var _packing: Packing
var _sunday: Seventeenth
## The ways through the night that the family has agreed to.
var ways := {"door": false, "gate": false, "stay": false}
## Endings already seen, in any run, and ways in which the morning of the train has gone.
var seen: Array[String] = []
var mornings: Array[String] = []
## The way that the family has taken through the night: "door", "gate" or "dawn".
var way := ""
var save_ok := true
var speaking := false
var kerchief: HandkerchiefView
## Somebody waits for the child's answer.
var reply: ReplyView
## The family, walking behind the child.
var family: Procession
## Somebody wants to be shown a knot.
var asking := false
## 13 August, while it lasts.
var morning: Morning
var crossing: Crossing
var passage: Passage
var land: Country
var journey := Journey.new()
## Where the voices of strangers come from who are not among `people`: who -> Node3D.
var voices: Dictionary = {}
## The child is lost in something, and has no eyes and ears for anything else.
var absorbed := false

var _answered: Array[String] = []
## What was already known of a knot when it was last shown.
var _shown_with: Dictionary = {}
var _use_down := false
var _listening_to: Conversation
var _through_linen: BehindTheSheet
var _use_fresh := false
## E went down in this step.
var _use_now := false
var _held := 0.0
var _held_on: Spot
var _chats: Dictionary = {}
const KNOCK_WINDOW := 5.0
var _knocks := 0
var _since_knock := 99.0
var _hinted: Array[String] = []
var _ending: Endings
var _previewing := false
## May still be present in a version-one save from the original edition.
var _night: Dictionary = {}
## The same for the beginning of the morning of the train, and how far that morning had got.
var _dawn: Dictionary = {}
var _hour: Dictionary = {}
## What the child is about to think, and for how long it has been quiet enough for that.
var _thoughts: Array[String] = []
var _thought: Array[String] = []
var _quiet := 0.0


func setup(world: LahoreStage, child: Player, screen: Hud, air: ProceduralAudio, noises: SpotSounds) -> void:
	stage = world
	player = child
	hud = screen
	ambience = air
	sounds = noises
	for role: String in ROLES:
		var p := Person.new(Text.NAMES[role])
		p.paper_reader = role=="reader"
		people[role] = p
		stage.add_child(p)
		p.be(false)
	player.stepped.connect(_on_step)


func person(role: String) -> Person:
	return people[role]


# ---------------------------------------------------------------- keeping the story

func _keep() -> void:
	var data := {"beat": beat, "told": told, "knots": knots.to_save(), "doings": doings.to_save(), "seen": seen.duplicate(), "mornings": mornings.duplicate()}
	match beat:
		"radio":
			if is_instance_valid(player):
				var here := player.snapshot()
				here[3] = wrapf(here[3], -180.0, 180.0)
				data["counter"] = {"child": here, "step": counter_step}
		"errand_out","errand_back":
			data["shops"] = shops.record(self)
		"bundle":
			data["packing"] = _packing.record() if is_instance_valid(_packing) and _packing.live else _packed
		"train":
			if _dawn.is_empty():
				_dawn = data.duplicate(true)
			data["dawn"] = _dawn
			data["hour"] = morning.to_save() if morning != null else _hour
		"august":
			_night = data.duplicate(true)
		"line":
			data.merge({"way": way, "answered": _answered.duplicate(), "night": _night,
					"post": _sunday.record() if is_instance_valid(_sunday) else _post})
		"passage", "crossing", "after":
			data.merge({"way":way,"answered":_answered.duplicate(),"journey":journey.to_save()})
	save_ok = SaveGame.write(data)
	if not save_ok:
		hud.hint("Couldn’t save. Check free space and write access.", 12.0)


func checkpoint() -> void:
	if beat == "radio":
		_keep()
	if beat in ["errand_out","errand_back"] and shops.live:
		_keep()
	if beat == "line" and is_instance_valid(_sunday):
		_keep()
	if beat=="bundle" and is_instance_valid(_packing) and _packing.live:
		_keep()
	if beat == "train" and morning != null:
		morning.checkpoint()
	if beat == "passage" and passage != null:
		passage.checkpoint()
	if beat == "crossing" and crossing != null:
		crossing.checkpoint()


## Inspect an entry on the cover without changing any live people.
static func playable(data: Dictionary) -> bool:
	var chapter: Variant = data.get("beat")
	if chapter not in BEATS:
		return false
	if chapter in ["passage","crossing","after"]:
		return Journey.new().from_save(data.get("journey"))
	if chapter == "train" and data.has("hour"):
		if not data.hour is Dictionary:
			return false
		return data.hour.is_empty() or Morning.valid_record(data.hour)
	return true


## Takes up a saved story. False if it cannot be used.
func restore(data: Dictionary) -> bool:
	var at: Variant = data.get("beat", "")
	if not (at is String) or not (at in BEATS):
		return false
	knots.from_save(data.get("knots", {}))
	# A mixed or damaged save can put a station fact into July's or
	# Sunday's handkerchief. Those conversations have no reply for it.
	# Preserve all other knots, including their original corners.
	if BEATS.find(at) < BEATS.find("train"):
		for id: String in Facts.OF_THE_MORNING:
			knots.untie(knots.corner_of(id))
			knots.heard.erase(id)
			knots.ever.erase(id)
	var said: Variant = data.get("told", "")
	told = said if said is String and Text.TOLD.has(said) else ""
	doings.from_save(data.get("doings", {}))
	recall_endings(data.get("seen", []))
	recall_mornings(data.get("mornings", []))
	beat = at
	_courtyard_place.clear()
	counter_step = ""
	if beat == "radio" and data.get("counter") is Dictionary:
		var spot: Variant = data.counter.get("child")
		if ShopHour.valid_spot(spot) and spot[5] is bool and absf(spot[1]) < 0.06 \
				and maxf(absf(spot[0]), absf(spot[2])) < LahoreStage.COURT_HALF:
			_courtyard_place = spot.duplicate()
		counter_step = Tea.resume_step(data.counter.get("step"), doings)
	if beat in ["errand_out","errand_back"]:
		shops.read(data.get("shops"))
	_packed = data.packing.duplicate(true) if beat=="bundle" and data.get("packing") is Dictionary else {}
	_post = data.post.duplicate(true) if beat=="line" and data.get("post") is Dictionary else {}
	if beat == "train":
		var first: Variant = data.get("dawn", {})
		_dawn = first if first is Dictionary else {}
		var hour: Variant = data.get("hour", {})
		_hour = hour if hour is Dictionary else {}
	if beat in ["passage", "crossing", "after"]:
		journey = Journey.new()
		if not journey.from_save(data.get("journey")):
			return false
		if beat == "after" and journey.step != "done":
			beat = "crossing"
	if beat in ["line", "passage", "crossing", "after"]:
		_answered.clear()
		var taken: Variant = data.get("way", "")
		way = taken if taken is String and Text.ENDINGS.has(taken) else ""
		var before: Variant = data.get("night", {})
		_night = before if before is Dictionary else {}
		var about: Variant = data.get("answered", [])
		if about is Array:
			_answered.assign(about.filter(func(id: Variant) -> bool: return id is String and Facts.has(id)))
	return true


## Takes over which ways through the night have been seen, leaving out anything unknown.
func recall_endings(before: Variant) -> void:
	seen.clear()
	if before is Array:
		for e: Variant in before:
			if e is String and Text.ENDINGS.has(e) and not (e in seen):
				seen.append(e)


## The same for the morning of the train.
func recall_mornings(before: Variant) -> void:
	mornings.clear()
	if before is Array:
		for how: Variant in before:
			if how is String and how in MorningText.ALL_ENDS and not (how in mornings):
				mornings.append(how)


func _exit_tree() -> void:
	# The people stand in the world, not under this node.
	for p: Person in people.values():
		if is_instance_valid(p):
			p.queue_free()
	people.clear()


## True while something is open that the child chooses from.
func choosing() -> bool:
	return kerchief != null or reply != null


## True while the last pages are open.
func reading() -> bool:
	return _ending != null and _ending.open_pages != null


## F9: shows the same place in the other month, and back again. Only the look changes.
func preview_other_month() -> void:
	if speaking or choosing() or _ending != null or beat in ["train", "line", "passage", "crossing", "after"]:
		return
	_previewing = not _previewing
	var late := (month == Facts.AUGUST) != _previewing
	var bar := stage.lane.gate_bar.transform
	stage.set_month(late, false)
	stage.lane.gate_bar.transform = bar
	stage.season.change("august" if late else ("sunday" if beat == "bundle" and not _previewing else "july"))
	stage.light_home_lamp(late)
	if not _previewing:
		stage.lane.shutter.visible = late or beat == "errand_back" or beat == "tell"
	hud.plate(Text.PLATES["preview_august" if late else "preview_july"] if _previewing else Text.PLATES["august" if late else "july"])


# ---------------------------------------------------------------- the run of the story

## Plays from a part of the story to the end.
func play(from := "radio") -> void:
	if from == "line" and way == "":
		way = seen[-1] if not seen.is_empty() else "door"
	arrange(from)
	var next := from
	while next != "":
		beat = next
		_clear()
		family = null
		_keep()
		beat_began.emit(beat)
		match beat:
			"radio":
				next = await _radio()
			"whisper":
				next = await _whisper()
			"handkerchief":
				next = await _handkerchief()
			"errand_out":
				next = await _errand_out()
			"errand_back":
				next = await _errand_back()
			"tell":
				next = await _tell()
			"bundle":
				next = await _bundle()
			"train":
				next = await _train()
			"line":
				next = await _line()
			"passage":
				if passage == null:
					_make_passage()
				await passage.play()
				next = "crossing"
			"crossing":
				crossing = Crossing.new(self)
				crossing.name = "Crossing"
				add_child(crossing)
				await crossing.play()
				next = "after"
			"after":
				player.can_look = false
				player.can_move = false
				_ending = Endings.new(self)
				add_child(_ending)
				await _ending.journal(journey)
				next = ""
			_:
				next = await _august()
	finished.emit()


## Puts the world, the light, the people and the child where a part of the story begins.
func arrange(b: String) -> void:
	stage.heights.mark(1. if doings.measure=="mark" else .0)
	if b in ["passage","crossing","after"]:
		month = Facts.AUGUST
		_by_day = true
		if journey.route == "":
			journey.route = way if way in Text.ENDINGS else "five"
		for role: String in ROLES:
			person(role).be(false)
		return
	var late := b == "august"
	var away := b == "line" and way == "gate"
	month = Facts.AUGUST if late or b == "line" else Facts.JULY
	_by_day = not late
	_previewing = false
	stage.set_month(late or away)
	stage.season.change("august" if late else str({"errand_back": "july_late", "tell": "july_late", "bundle": "sunday", "train": "morning", "line": "sunday"}.get(b, "july")))
	var lane := stage.lane
	lane.home_door.swing(b in ["handkerchief", "errand_out", "errand_back", "tell", "train", "line"], 0.0)
	lane.neighbour_door.swing(false, 0.0)
	lane.dyers_gate.swing(false, 0.0)
	lane.nailed.visible = b == "line"
	lane.shutter.visible = late or away or b == "errand_back" or b == "tell"
	lane.light(lane.room_lamp, late)
	lane.light(lane.shop_lamp, false)
	stage.light_home_lamp(late)
	stage.sky_turn = LahoreStage.CHILD_SKY_TURN
	for role: String in ROLES:
		person(role).be(false)
	for group: Dictionary in Places.LINE_BY_CARTS if away else Places.CAST[b]:
		_bring(group)
	if b == "train":
		# Grandfather's pair is in the room, behind the water jar.
		for role: String in ["father","mother","sister"]:
			person(role).shod(true)
	elif late or away:
		for role: String in ["father","mother","sister","grandfather"]:
			person(role).shod(true)
	if b == "line":
		_who_is_left(away)
	var c: Array = Places.CHILD_BY_CARTS if away else Places.CHILD[b]
	player.place(c[0], c[1], c[2])
	if b == "radio" and not _courtyard_place.is_empty():
		# Old builds, a damaged record or furniture moved between editions
		# must never leave a child behind the closed door or inside a bed.
		_courtyard_place[1] = 0.001
		player.return_to(_courtyard_place)
		if player.test_move(player.global_transform.translated(Vector3.UP * 0.01), Vector3.ZERO, null, 0.001, true):
			player.place(c[0], c[1], c[2])
		_courtyard_place.clear()
	_air(b)


## 17 August: who has not left the lane, and who is by the carts, after what the child told them.
func _who_is_left(away: bool) -> void:
	var reader := doings.outcome("reader")
	if away and not reader in ["door", "sits"]:
		_bring({"reader": Places.WAITING_AT_CARTS["reader"]})
	elif not away and reader != "gate":
		_bring({"reader": Places.LANE_ON_SUNDAY["reader"]})
	if not away and doings.outcome("carter") == "waits":
		_bring({"carter": Places.LANE_ON_SUNDAY["carter"]})


func _bring(group: Dictionary) -> void:
	for role: String in group:
		var spec: Array = group[role]
		var p := person(role)
		p.wear(spec[0])
		p.stand(spec[1], spec[2])
		p.gaze = null
		p.be(true)
		p.shod(role in ["carter","lampman","reader"])
		_equip(role)


## What people have in their hands.
func _equip(role: String) -> void:
	var p := person(role)
	match role:
		"lampman":
			var lit := month == Facts.AUGUST and not _by_day
			var lamp := p.carry("lantern", "Hand", {"lit": lit}, Vector3(0, 20, 0))
			if lit:
				stage.lane.glow(lamp, 1.9, 6.5, -0.20).visible = true
		"reader":
			if _by_day:
				p.carry("newspaper", Vector3(0.0, 1.02, 0.37), {"wide": 0.46, "tall": 0.33}, Vector3(24, 0, 0))
			else:
				p.put_down("newspaper")
		"father":
			if not _by_day:
				p.carry("bundle", Vector3(0.0, 1.10, 0.27), {"size": 0.17, "cloth": "madder"})


## How the air sounds in each part.
func _air(b: String) -> void:
	if ambience == null:
		return
	ambience.master = 1.0
	ambience.muffle = 0.0
	ambience.heartbeat = 0.0
	ambience.steam = 0.0
	ambience.brush = 0.0
	ambience.courtyard = 0.0
	var at_home := b in ["radio", "whisper", "handkerchief"]
	ambience.breeze = 0.13 if at_home else 0.36
	ambience.city_hum = 0.18 if at_home else 0.34
	ambience.radio = 0.10 if at_home else (0.12 if b == "bundle" else (0.30 if b == "line" and way != "gate" else 0.0))
	ambience.crickets = 0.35 if b == "tell" else (0.45 if b == "august" else 0.0)
	ambience.unrest = 0.30 if b == "august" else 0.0
	ambience.birds = 0.5 if b in ["bundle", "train", "line"] else 0.0


func _clear() -> void:
	_listening_to = null
	for t in talks:
		t.finish()
		t.queue_free()
	talks.clear()
	spots.clear()
	_held_on = null
	asking = false


# ---------------------------------------------------------------- the clock and the keys

func _physics_process(delta: float) -> void:
	if beat == "":
		return
	_use_now = _use_fresh
	_use_fresh = false
	stage.season.advance(delta)
	if shops.live:
		shops.advance(self,delta)
	if beat=="bundle" and is_instance_valid(_packing) and _packing.live:
		_packing.advance(delta)
	_since_knock += delta
	var can_listen := not speaking and not choosing() and _held_on == null
	if not Settings.tap_listen or not can_listen or not player.can_look \
			or not is_instance_valid(_listening_to) or not _listening_to.in_earshot(player):
		_listening_to = null
	var closest := 1.0 if absorbed else 0.0
	for t in talks:
		var listens := t == _listening_to if Settings.tap_listen else _use_down
		t.advance(delta, player, can_listen and listens)
		if t.listening:
			closest = 1.0
	player.attention = move_toward(player.attention, closest, delta * 2.6)
	hud.attend(player.attention)
	if _through_linen != null:
		_through_linen.listen(player.eyes(), player.attention, delta)
	if ambience != null:
		ambience.duck = maxf(player.attention, 0.34 if speaking else 0.0)
		if beat in ["radio", "whisper", "handkerchief"]:
			ambience.courtyard = 1.0
			var distance := stage.radio_pos.distance_to(player.eyes())
			ambience.radio = lerpf(0.28, 0.053, smoothstep(0.85, 5.0, distance))
	if family != null:
		family.advance(player.global_position, delta)
	_offer(delta)
	_think(delta)
	ticked.emit(delta)


func _notification(what: int) -> void:
	# A key that was let go of during a pause would otherwise count as held for good.
	if what == NOTIFICATION_UNPAUSED:
		_use_down = Input.is_action_pressed("use")


func _unhandled_input(event: InputEvent) -> void:
	if beat == "":
		return
	if event.is_action_pressed("use"):
		_use_down = true
		_use_fresh = true
	elif event.is_action_released("use"):
		_use_down = false
	elif event.is_action_pressed("handkerchief") and knots_given() and not speaking and player.can_look:
		get_viewport().set_input_as_handled()
		open_kerchief()


## Two things that were heard meet in the child's head, once it is quiet around it.
func _think(delta: float) -> void:
	if _thoughts.is_empty():
		return
	# Background voices may go on all afternoon. Only words a child
	# can make out take precedence over her own thoughts.
	var reading_caption := hud.spoken!="" and hud.original!=""
	var loud := speaking or choosing() or reading_caption or not player.can_move
	for t in talks:
		loud = loud or t.listening
	_quiet = 0.0 if loud else _quiet + delta
	if _quiet > 0.7:
		_quiet = 0.0
		var words: String = _thoughts.pop_front()
		hud.say("", words, Conversation.reading_time(words) + 1.0)


## The child will think this as soon as it has a moment for it.
func think(words: String) -> void:
	_thoughts.append(words)


func _put_together() -> void:
	for pair: Array in [["two_roads", "station_road", "road_shut"], ["gate_and_lamp", "dyers_gate", "lamp_man"], ["not_for_him", "he_stays", "he_stays"]]:
		if not (pair[0] in _thought) and knots.knows(pair[1], Facts.Part.WHAT) and knots.knows(pair[2], Facts.Part.WHAT | Facts.Part.CAUSE):
			_thought.append(pair[0])
			think(Text.THOUGHTS[pair[0]])


## The handkerchief is Mother's until she gives it.
func knots_given() -> bool:
	return BEATS.find(beat) > BEATS.find("handkerchief") or (beat == "handkerchief" and Handkerchief.COINS in knots.corners)


## The action and the progress bar follow the same uninterrupted hold.
func hold_progress(spot: Spot) -> float:
	if spot.hold <= 0.0:
		return -1.0
	return clampf(_held / spot.hold, 0.0, 1.0) if spot == _held_on else 0.0


## Finds what E would do here, says so, and does it.
func _offer(delta: float) -> void:
	if beat=="crossing" and is_instance_valid(crossing) and journey.paper.phase!="" and crossing._live:
		journey.paper.offer(crossing,delta)
		return
	if beat=="train" and is_instance_valid(morning) and morning.watching:
		morning.offer_attention()
		return
	if beat=="train" and is_instance_valid(morning) and morning.printers and morning.printers.phase!="":
		morning.printers.offer(delta)
		return
	if beat=="bundle" and is_instance_valid(_packing) and _packing.phase=="lane" and not choosing():
		if _packing.measure.phase!="":
			_packing.measure.offer(self)
			return
		if _packing.roof.line.phase in ["hold","slide"]:
			_packing.roof.line.offer(self)
			return
	if shops.live and shops.roof.line.phase=="hold" and not choosing():
		shops.roof.line.offer(self)
		return
	if speaking or choosing() or not player.can_look:
		hud.prompt("")
		_held = 0.0
		_held_on = null
		return
	var best := _best_spot()
	if best == null:
		_held = 0.0
		_held_on = null
		_offer_listening()
		return
	_listening_to = null
	if best.approach != "":
		var offset := best.place() - player.eyes()
		if Vector2(offset.x, offset.z).length() > best.reach:
			_held = 0.0
			_held_on = null
			hud.prompt(best.approach)
			return
	# Looking away or standing up lets go. Progress on one object
	# never carries over to another, including a single-press action.
	if best!=_held_on or (best.low and not player.crouching):
		_held = 0.0
		_held_on = null
	if best.low and not player.crouching:
		hud.prompt("Ctrl or C: go low to " + best.words, -1.0, best.below_hands, best.id == "knock")
		return
	var action := best.words
	if best.id == "knock":
		action = "knock once more" if _knocks == 1 and _since_knock < KNOCK_WINDOW else "knock twice"
	hud.prompt(("Hold E: " if best.hold > 0.0 else "E: ") + action, hold_progress(best), best.below_hands, best.id == "knock")
	if best.hold <= 0.0:
		if _use_now:
			touched.emit(best)
			best.act.call()
		return
	if _use_now:
		_held_on = best
	if _use_down and _held_on == best:
		_held += delta
		if _held >= best.hold:
			_held = 0.0
			_held_on = null
			touched.emit(best)
			best.act.call()
	else:
		_held = 0.0
		_held_on = null


func _offer_listening() -> void:
	if _listening_to != null:
		if _use_now:
			_listening_to = null
		hud.prompt("E: stop listening" if _listening_to != null else "")
		return
	for t in talks:
		if t.open or not t.in_earshot(player):
			continue
		if t.state == Conversation.TALKING:
			if Settings.tap_listen:
				if _use_now:
					_listening_to = t
				hud.prompt("E: stop listening" if _use_now else "E: listen")
			else:
				hud.prompt("" if _use_down else "Hold E: listen")
			return
	hud.prompt("")


func _best_spot() -> Spot:
	var best: Spot = null
	var least := 1e9
	var from := player.eyes()
	var ahead := -player.camera.global_basis.z
	for s in spots:
		if not s.offered():
			continue
		var way := s.place() - from
		var flat := Vector2(way.x, way.z).length()
		var outside := flat > s.reach
		if outside and (s.approach.is_empty() or flat > s.reach + 1.6):
			continue
		if absf(way.y) > maxf(2.6,s.reach):
			continue
		var off := rad_to_deg(ahead.angle_to(way)) if way.length() > 0.01 else 0.0
		# Aiming at Mother mustn't pour the first cup for Grandfather
		# simply because he's closer. Only a deliberate look gets a hint.
		if outside and off > 12.0:
			continue
		# Of somebody right beside the child, a shoulder in the corner of the eye is enough.
		if off > (42.0 if flat > 0.55 else 75.0):
			continue
		# What the child looks at counts for more than what happens to stand closer.
		var cost := off * 1.5 + flat * 6.0
		if cost < least:
			least = cost
			best = s
	return best


func add_spot(id: String, words: String, at: Variant, act: Callable) -> Spot:
	var s := Spot.new(id, words, at, act)
	spots.append(s)
	return s


func drop_spot(id: String) -> void:
	spots = spots.filter(func(s: Spot) -> bool: return s.id != id)


# ---------------------------------------------------------------- waiting and speaking

func wait(seconds: float) -> void:
	var left := seconds
	while left > 0.0:
		left -= await ticked


## Waits until `ask` is true, at most `limit` seconds. False if the time ran out.
func until(ask: Callable, limit := 1e9) -> bool:
	var left := limit
	while left > 0.0:
		if ask.call():
			return true
		left -= await ticked
	return ask.call()


## Lines said openly, one after the other. E goes on to the next.
func say(lines: Array, freeze := false, on_line: Callable = Callable()) -> void:
	var could := player.can_move
	if freeze:
		player.can_move = false
	speaking = true
	for line: Array in lines:
		await _say_one(line,on_line)
	speaking = false
	if freeze:
		player.can_move = could


func _say_one(line: Array, on_line: Callable, elapsed := 0.0) -> void:
	var duration := Conversation.reading_time(line[1])
	if elapsed >= duration + .2:
		return
	var seconds := maxf(.01,duration-elapsed)
	hud.say(Text.NAMES[line[0]], line[1], seconds)
	_attend_to(line[0])
	if on_line.is_valid():
		on_line.call(line[0],line[1],seconds)
	var speaker: Node3D = people.get(line[0], voices.get(line[0]))
	if speaker is Person:
		(speaker as Person).speak_pose(line[1], seconds, beat == "radio" and doings.tap.is_empty())
	if speaker != null:
		sounds.speak(line[0], speaker, seconds, 1.0)
	var sister := person("sister") if line == Text.SCENES.two_hidden[1] else null
	if sister != null:
		sister.react(Vector3(0.93, 0.16, 0), seconds + 0.32, seconds * 0.56)
	var left := duration + .2 - elapsed
	var share_at := duration * 0.59 + 0.2
	while left > 0.0:
		var previous := left
		left -= await ticked
		# Check the child's face just before the joke lands.
		if is_instance_valid(sister) and previous > share_at and left <= share_at:
			sister.gaze = player
		if _use_now and left < duration - 0.15:
			sounds.hush(line[0])
			if is_instance_valid(speaker) and speaker is Person:
				(speaker as Person).fall_quiet()
			if is_instance_valid(sister):
				sister.react(Vector3.ZERO, 0.0)
			break


## The child is asked something. `lines` are the answers it could give, each [name, words]. Returns the
## name of the one that was given.
func ask(lines: Array, on_page: ReplyView = null) -> String:
	var could := [player.can_move, player.can_look]
	player.can_move = false
	player.can_look = false
	reply = ReplyView.new() if on_page == null else on_page
	reply.lines = lines
	reply.said.connect(func(id: String) -> void: happened.emit("said", id))
	add_child(reply)
	hud.hush()
	Controls.hold_mouse(false)
	var said := ""
	while said == "":
		var e: Array = await happened
		if e[0] == "said":
			said = e[1]
	reply.queue_free()
	reply = null
	player.can_move = could[0]
	player.can_look = could[1]
	_use_down = false
	Controls.hold_mouse(true)
	return said


## The words of one of the answers in Text.REPLIES, as the child says them.
func _answered_with(question: String, said: String) -> Array:
	for line: Array in Text.REPLIES[question]:
		if line[0] == said:
			return [["child", line[1]]]
	return []


## Everyone near looks at whoever speaks; whoever speaks looks at the child.
func _attend_to(role: String) -> void:
	var speaker: Node3D = player if role=="child" else people.get(role, voices.get(role))
	if speaker == null:
		return
	for r: String in people:
		var p := person(r)
		if p.visible and p != speaker and p.global_position.distance_to(speaker.global_position) < 7.0:
			p.gaze = speaker
	if speaker is Person:
		(speaker as Person).gaze = player if speaker.global_position.distance_to(player.global_position) < 7.0 else null


func look_ahead() -> void:
	for r: String in people:
		person(r).gaze = null


func hint_once(id: String, seconds := 9.0) -> void:
	if id in _hinted:
		return
	_hinted.append(id)
	hud.hint(Text.HINTS[id], seconds)


# ---------------------------------------------------------------- talk among others

func start_talk(id: String, words: Dictionary = {}) -> Conversation:
	var t := Conversation.new()
	t.name = "Talk_" + id
	add_child(t)
	t.setup(_talk(id) if words.is_empty() else words, people)
	t.title = id
	t.said.connect(_on_said)
	t.learned.connect(_on_learned)
	t.hushed.connect(_on_hushed)
	talks.append(t)
	t.begin()
	return t


## Somebody who was told about the neighbour's door on Sunday does not wonder about the hinge.
func _talk(id: String) -> Dictionary:
	var talk: Dictionary = Text.TALKS[id].duplicate(true)
	if id == "road_today" and way == "gate":
		talk["people"] = ["lampman", "carter"]
		for line: Array in talk["lines"]:
			line[0] = "carter" if line[0] == "keeper" else line[0]
	if id != "doorway" or doings.outcome("reader") != "door":
		return talk
	for line: Array in talk["lines"]:
		if line[1] == "That old hinge?":
			line[1] = "So I have heard."
	return talk


func stop_talk(id: String) -> void:
	for t in talks.duplicate():
		if t.title == id:
			if _listening_to == t:
				_listening_to = null
			t.finish()
			talks.erase(t)
			t.queue_free()


func _on_said(who: String, text: String, seconds: float, clear: bool) -> void:
	person(who).speak_pose(text, seconds)
	sounds.speak(who, person(who), seconds, 1.0 if clear else 0.45)
	if speaking or choosing():
		return
	if shops.live and player.position.y>2.8 and not clear:
		return
	if clear:
		hud.say(Text.NAMES[who], text, seconds)
	else:
		hud.murmur(seconds)
		hint_once("listen")


func _on_learned(id: String, part: int) -> void:
	var again := knots.heard.has(id) and knots.month(id) != month
	if knots.hear(id, part, month):
		hud.show_heard(id, knots.parts(id), again)
		_put_together()


func _on_hushed(_by: String) -> void:
	if beat != "errand_back" and player.position.y<.8:
		hint_once("stay_hidden")


## Walking up to someone and talking.
func _offer_chats(b: String) -> void:
	for role: String in Text.CHATS[b]:
		var r := role
		add_spot("chat_" + r, "talk to " + _called(r), person(r), func() -> void: _chat(b, r)).reaching(1.9)


func _called(role: String) -> String:
	match role:
		"grandfather", "mother", "father":
			return Text.NAMES[role]
		"sister":
			return "my little sister"
	return "the " + str(Text.NAMES[role]).to_lower()


func _chat(b: String, role: String) -> void:
	var lines: Array = Text.CHATS[b][role]
	if b=="bundle" and role=="sister" and doings.measure=="mark":
		lines = Text.AFTER_GAME.sister_mark
	if b in ["errand_out","errand_back","tell"] and role=="sister" and doings.number in ["masi","moon","self"]:
		lines = Text.AFTER_GAME.sister_wire
	var key := b + role
	var n: int = _chats.get(key, 0)
	_chats[key] = n + 1
	await say([[role, lines[mini(n, lines.size() - 1)]]])
	person(role).gaze = null


# ---------------------------------------------------------------- the handkerchief

func open_kerchief(ask := false) -> void:
	if kerchief != null:
		return
	kerchief = HandkerchiefView.new()
	kerchief.knots = knots
	kerchief.impressions = doings.impressions
	kerchief.asking = ask or (asking and _father_near())
	kerchief.may_say_nothing = beat == "tell"
	kerchief.answered = _answered
	kerchief.closed.connect(close_kerchief)
	kerchief.knotted.connect(func(id: String) -> void:
		sounds.play("cloth")
		happened.emit("tied", id))
	kerchief.unknotted.connect(func(_id: String) -> void: sounds.play("cloth"))
	kerchief.shown.connect(func(id: String) -> void:
		close_kerchief()
		happened.emit("shown", id))
	add_child(kerchief)
	player.can_move = false
	player.can_look = false
	hud.remind()
	hud.drop_hint()
	sounds.play("cloth")
	Controls.hold_mouse(false)
	happened.emit("opened", "")


func close_kerchief() -> void:
	if kerchief == null:
		return
	kerchief.queue_free()
	kerchief = null
	player.can_move = true
	player.can_look = true
	_use_down = false
	Controls.hold_mouse(true)
	happened.emit("closed", "")


func _father_near() -> bool:
	var f := person("father")
	return f.visible and f.global_position.distance_to(player.global_position) < 4.5


# ---------------------------------------------------------------- July

func _free() -> void:
	player.can_move = true
	player.can_look = true


func _radio() -> String:
	_free()
	# A continued game may open directly on a question from the shopkeeper.
	if counter_step == "" and doings.tea.is_empty() and doings.tap == "":
		hud.plate(Text.PLATES["july"])
		hint_once("walk", 12.0)
	var tea := Tea.new()
	add_child(tea)
	if doings.tap == "" or counter_step == "signal":
		await tea.play(self)
	hud.aim(Text.AIMS["radio"])
	_offer_chats("radio")
	await wait(3.0)
	var talk := start_talk("radio")
	await talk.ended
	stop_talk("radio")
	var sister := person("sister")
	sister.turn_to(player.global_position)
	sister.gaze = player
	await wait(1.2)
	await until(func() -> bool: return not speaking)
	await say(Text.SCENES["sister_low"])
	if not player.crouching:
		hint_once("crouch", 14.0)
	await until(func() -> bool: return player.crouching, 14.0)
	hud.drop_hint()
	await until(func() -> bool: return not speaking)
	if player.crouching and player.global_position.distance_to(sister.global_position) < 3.4:
		sister.turn_to(player.global_position)
		await say(Text.SCENES["two_hidden"])
	look_ahead()
	sister.turn_to(stage.radio_pos)
	await wait(1.6)
	tea.queue_free()
	return "whisper"


func _whisper() -> String:
	_free()
	var lane := stage.lane
	sounds.play("knock", Lane.HOME_DOOR + Vector3(0, 1.1, 0))
	await wait(0.45)
	sounds.play("knock", Lane.HOME_DOOR + Vector3(0, 1.1, 0))
	await wait(0.8)
	await say(Text.SCENES["knock"])
	look_ahead()
	var mother := person("mother")
	_bring({"neighbour": ["aunt", Vector3(-5.52, -0.03, 3.05), 90.0]})
	mother.walk(Places.MOTHER_TO_DOOR, 1.35)
	await until(func() -> bool: return not mother.walking, 25.0)
	mother.turn_to(Lane.HOME_DOOR)
	sounds.play("door", Lane.HOME_DOOR)
	lane.home_door.swing(true, 1.3)
	await wait(1.4)
	hud.aim(Text.AIMS["whisper"])
	var talk := start_talk("whisper")
	_through_linen = BehindTheSheet.new()
	add_child(_through_linen)
	var neighbour := person("neighbour")
	_through_linen.watch(stage.door_sheet, mother, neighbour)
	var low := Lane.HOME_DOOR + Vector3(0, 0.57, 0)
	talk.said.connect(func(who: String, words: String, duration: float, _clear_words: bool) -> void:
		# She shows Mother how low. When the hinge comes up again,
		# Mother is the one to look down. Neither gives the child away.
		if who == "neighbour" and words == Text.TALKS.whisper.lines[2][1]:
			neighbour.performance.cue(low, minf(duration, 2.05), 0.13, mother)
		elif who == "neighbour" and words == Text.TALKS.whisper.lines[4][1]:
			mother.performance.cue(low, 1.4, 0.08, neighbour))
	var rounds := [0]
	talk.ended.connect(func() -> void: rounds[0] += 1)
	var done := func() -> bool:
		if knots.parts("quiet_door") == Facts.ALL and talk.at_line >= talk.lines.size() - 1:
			return true
		return rounds[0] >= (1 if knots.parts("quiet_door") == Facts.ALL else 2) or talk.times_hushed >= 5
	await until(done, 170.0)
	await wait(1.6)
	stop_talk("whisper")
	_through_linen.queue_free()
	_through_linen = null
	return "handkerchief"


func _handkerchief() -> String:
	_free()
	var mother := person("mother")
	var neighbour := person("neighbour")
	if neighbour.visible:
		neighbour.walk(Places.NEIGHBOUR_HOME, 1.2)
		_let_neighbour_in()
	mother.turn_to(Vector3(0, 0, 2.2))
	var light := CoinCorner.reflected_light(self)
	hud.aim(Text.AIMS["handkerchief"])
	var given := [false]
	add_spot("give", "talk to Mother", mother, func() -> void: given[0] = true).reaching(2.3)
	# Not through the washing: the child has to come round it.
	await until(func() -> bool: return given[0] or (player.global_position.z > 2.3 and player.global_position.distance_to(mother.global_position) < 1.35))
	drop_spot("give")
	hud.aim("")
	player.can_move = false
	var corner := CoinCorner.new(player.camera)
	add_child(corner)
	await say(Text.SCENES["give"], true, func(_who: String, words: String, seconds: float) -> void:
		corner.next_line(seconds)
		if words == Text.SCENES.give[0][1]:
			var hands := player.eyes().lerp(mother.eyes(), 0.21) + Vector3.DOWN * 0.25
			mother.performance.cue(hands, seconds * 0.67, 0.11, player))
	corner.visible = false
	corner.queue_free()
	mother.performance.release()
	sounds.play("coins")
	knots.put_coins(0)
	player.can_move = true
	hud.aim(Text.AIMS["knot"])
	hud.hint(Text.HINTS["open"], 60.0)
	var used := [false]
	var watch := func(what: String, _which: String) -> void:
		if what == "closed":
			used[0] = true
	happened.connect(watch)
	await until(func() -> bool: return used[0], 60.0)
	happened.disconnect(watch)
	hud.drop_hint()
	CoinCorner.let_go(light)
	var aside: Array[Vector3] = [Vector3(-3.05, 0.0, 3.72)]
	mother.walk(aside, 1.0)
	await say(Text.SCENES["give_after"])
	mother.turn_to(Vector3(-3.05, 0, 0))
	look_ahead()
	return "errand_out"


## Her door opens and shuts without a sound.
func _let_neighbour_in() -> void:
	var door := stage.lane.neighbour_door
	var neighbour := person("neighbour")
	await until(func() -> bool: return neighbour.global_position.x < -7.0, 12.0)
	door.swing(true, 1.0)
	await until(func() -> bool: return not neighbour.walking, 12.0)
	door.swing(false, 1.4)
	await wait(1.6)
	if beat != "august" and not _borrowing:
		neighbour.be(false)


func _errand_out() -> String:
	_air("errand_out")
	_free()
	_bring(Places.LANE_IN_JULY)
	hud.aim(Text.AIMS["errand_out"])
	_offer_chats("errand_out")
	start_talk("shelter")
	var shop := start_talk("shop")
	shops.begin(self)
	add_spot("buy", "buy salt and matches", person("keeper"), _buy_in_time).reaching(2.6).only(
			func() -> bool: return not player.crouching and not shops.closed() and shops.sale=="")
	while shops.sale=="" and not shops.closed():
		var near := player.global_position.distance_to(Vector3(7.3, player.global_position.y, -12.2))
		if near < 2.4 and not player.crouching and is_instance_valid(shop) and shop.state == Conversation.TALKING:
			shop.alarm = 1.0
		if near < 6.0 and shops.lamp_at_counter() and absf(player.position.y)<.6:
			hint_once("counter")
		await ticked
	spots.clear()
	# He will serve the last customer to reach him before the shutter falls.
	# A visit to the handkerchief does not stop the clock.
	await until(func() -> bool: return not speaking and not choosing())
	if shops.closed():
		doings.errand = "shut"
		doings.coin = ""
		think("I could hear him counting the coins behind the shutter." if player.position.distance_to(Lane.COUNTER)<4.0 else "Half past. I still had Mother's coins.")
	else:
		await _last_customer()
	shops.finish(self)
	return "errand_back"


func _buy_in_time() -> void:
	shops.sale = "serve"
	doings.errand = "bought"
	stop_talk("shop")
	_keep()


func _last_customer() -> void:
	if shops.sale=="serve":
		await say(Text.SCENES["buy"].slice(0, 2), true)
		sounds.play("coins")
		knots.spend_coins()
		shops.sale = "change"
		_keep()
	if shops.sale=="change":
		await say(Text.SCENES["buy"].slice(2), true)
		doings.coin = await ask(Text.REPLIES["coin"])
		shops.sale = "leave"
		_keep()
	await say(_answered_with("coin", doings.coin) + (Text.SCENES["buy_chickpeas"] if doings.coin == "chickpeas" else Text.SCENES["buy_coin"]), true)
	if shops.elapsed >= ShopHour.SHUT:
		await say(Text.SCENES["buy_after"])
	else:
		await say(Text.SCENES["buy_early"])
	look_ahead()


func _errand_back() -> String:
	_free()
	var short := doings.errand=="shut"
	var empty := doings.errand=="empty"
	hud.aim("Return the coins to Mother." if empty else Text.AIMS["borrow" if short else "errand_back"])
	# The lane keeps its appointments, even for an early sale.
	if shops.elapsed>=ShopHour.SHUT and shops.sale!="":
		sounds.play("shutter", Lane.COUNTER)
	var home: Dictionary = Places.CAST["errand_back"][-1]
	if not short:
		_bring(home)
	else:
		# Someone who was still in the courtyard at half past should see
		# her parents cross it, never see them change places in an instant.
		for who: String in ["mother","father"]:
			var p := person(who)
			if p.position.distance_to(home[who][1])>.15:
				if who=="mother":
					p.walk([Vector3(-.85,0,2.99),home[who][1]],1.08)
				else:
					p.walk([Vector3(2.1,0,1.44),home[who][1]],1.03)
		await until(func() -> bool: return not person("mother").walking and not person("father").walking, 7.0)
		person("mother").turn_to(person("father").position)
		person("father").turn_to(person("mother").position)
	_offer_chats("errand_back")
	start_talk("evening")
	if shops.paper_is_out() and doings.errand=="bought":
		start_talk("shelter")
	shops.begin(self)
	var given := [false]
	var deliver := add_spot("deliver", "return the coins" if short or empty else "give Mother the salt and the matches", person("mother"), func() -> void: given[0] = true)
	deliver.reaching(2.3)
	if short:
		add_spot("borrow", "ask next door for salt and matches", Lane.NEIGHBOUR_DOOR + Vector3.UP, _borrow.bind(deliver)).reaching(2.2).only(func() -> bool: return not _borrowing)
	while not given[0]:
		await ticked
	spots.clear()
	stop_talk("evening")
	var lines: Array = Text.SCENES["deliver"]
	var brought: Array = []
	if doings.errand in ["shut","empty","borrowed"]:
		knots.spend_coins()
		if doings.errand=="shut":
			doings.errand = "empty"
		_keep()
		var first: Array = Text.SCENES["deliver_borrowed"] if doings.errand=="borrowed" else Text.SCENES["deliver_empty"]
		await say(first+lines.slice(1),true)
	else:
		match doings.coin:
			"chickpeas":
				brought = Text.SCENES["deliver_chickpeas"]
			"coin":
				brought = Text.SCENES["deliver_coin"]
		await say(lines.slice(0, 1) + brought + lines.slice(1), true)
	shops.finish(self)
	return "tell"


func _borrow(deliver: Spot) -> void:
	_borrowing = true
	var low := knots.knows("quiet_door",Facts.Part.WHAT)
	var at := Lane.NEIGHBOUR_DOOR + Vector3.UP*(.48 if low else 1.15)
	player.can_move = false
	speaking = true
	sounds.play("knock_low" if low else "knock",at)
	await wait(.39)
	if low:
		sounds.play("knock_low",at)
	else:
		await say([["child","It's Kiran. The shop's shut."]])
	speaking = true
	_bring({"neighbour":["aunt",Vector3(-9.12,Lane.ROOM_FLOOR,4.40),90.0]})
	var door := stage.lane.neighbour_door
	door.swing(true,.95)
	await wait(1.05)
	await say(Text.SCENES["neighbour_salt"].slice(0 if low else 1))
	doings.errand = "borrowed"
	hud.aim(Text.AIMS.errand_back)
	deliver.words = "take the borrowed salt and matches to Mother"
	drop_spot("borrow")
	speaking = true
	door.swing(false,.87)
	await wait(1.0)
	person("neighbour").be(false)
	look_ahead()
	_borrowing = false
	speaking = false
	player.can_move = true
	_keep()


func _tell() -> String:
	_air("tell")
	_free()
	hud.aim(Text.AIMS["tell"])
	hud.hint(Text.HINTS["show"], 20.0)
	_offer_chats("tell")
	asking = true
	add_spot("show", "answer Father", person("father"), func() -> void: open_kerchief(true)).reaching(3.0)
	open_kerchief(true)
	var id: String = await _shown()
	asking = false
	told = id
	if id == "":
		await say(Text.SCENES["tell_nothing"], true)
	elif id=="line_known" and doings.past_the_fold():
		var report: Array = Text.SCENES.tell_paper.duplicate()
		if not knots.knows(id,Facts.Part.WHAT):
			report[0] = ["child","I couldn't hear him. So I read it myself."]
		await say(report,true)
	elif not knots.knows(id,Facts.Part.WHAT):
		# A source or a date alone cannot put the missing claim in
		# Father's mouth on the night of 14 August.
		told = ""
		await say(Text.SHOWN.no_what,true)
	else:
		await say([["child", Facts.words(id, Facts.Part.WHAT, month)]], true)
		await say(Text.TOLD[id], true)
	hud.aim("")
	spots.clear()
	await say(Text.SCENES["july_end"].slice(0, 1), true)
	player.can_move = false
	player.can_look = false
	hud.lids.move_to(1.0, 2.6)
	if ambience != null:
		ambience.muffle = 1.0
	await wait(3.0)
	await say(Text.SCENES["july_end"].slice(1))
	await wait(0.8)
	knots.let_time_pass()
	arrange("bundle")
	return "bundle"


# ---------------------------------------------------------------- 10 August

func _bundle() -> String:
	player.can_look = true
	player.can_move = false
	hud.plate(Text.PLATES["bundle"])
	if _packed.is_empty():
		hud.lids.closure = 1.0
		await wait(0.8)
		hud.lids.move_to(0.0, 2.6)
		await wait(2.2)
	else:
		hud.lids.closure = 0.
	_packing = Packing.new(self)
	_packing.name = "Packing"
	add_child(_packing)
	await _packing.play(_packed)
	hud.aim("")
	hud.drop_hint()
	spots.clear()
	player.can_move = false
	player.can_look = false
	hud.lids.move_to(1.0, 2.4)
	if ambience != null:
		ambience.muffle = 1.0
	await wait(2.8)
	await say(Text.SCENES["bundle_night"])
	await wait(0.6)
	_packing.queue_free()
	_packing = null
	_packed = {}
	knots.let_time_pass()
	_hour = {}
	_dawn = {}
	arrange("train")
	return "train"


## Waits until a knot, or nothing, has been held out.
func _shown() -> String:
	while true:
		var e: Array = await happened
		if e[0] == "shown":
			return e[1]
	return ""


# ---------------------------------------------------------------- 13 August

## The morning goes its own way. Only if all of them are still here in the evening does the last night
## follow; whoever has left with the train is spared it, or has to live through it without the others.
func prepare_land() -> void:
	if land != null:
		return
	land = Country.new()
	add_child(land)
	await land.prepare()


func _make_passage() -> void:
	passage = Passage.new(self)
	passage.name = "Passage"
	add_child(passage)


func _train() -> String:
	player.can_look = false
	player.can_move = false
	doings.missed = ""
	morning = Morning.new(self)
	morning.name = "Morning"
	add_child(morning)
	await morning.play(_hour)
	_hour = {}
	var how := morning.how
	if not (how in mornings):
		mornings.append(how)
	hud.aim("")
	hud.drop_hint()
	_clear()
	voices = {}
	absorbed = false
	if how == "missed":
		doings.missed = morning.cause
		_drop_morning()
		knots.let_time_pass()
		arrange("august")
		return "august"
	journey.from_train(how, morning.notes_for_home(), morning.lost)
	_make_passage()
	if journey.by_rail():
		morning.hands_over = true
		passage.inherit_train(morning.station)
	_drop_morning()
	return "passage"


func _drop_morning() -> void:
	# Carriage occupants travelled as children of the moving train.
	for p: Person in people.values():
		if p.get_parent() != stage and not morning.hands_over:
			p.reparent(stage)
	morning.queue_free()
	remove_child(morning)
	morning = null


# ---------------------------------------------------------------- 14 August

func _august() -> String:
	player.can_look = true
	player.can_move = false
	_answered.clear()
	_shown_with.clear()
	ways = {"door": false, "gate": false, "stay": false}
	hud.lids.closure = 1.0
	hud.plate(Text.PLATES["august"])
	await wait(0.8)
	hud.lids.move_to(0.0, 3.0)
	await wait(2.6)
	if doings.missed != "":
		await say(MorningText.AUGUST[doings.missed], true)
	await say(Text.SCENES[Text.AUGUST_BEGINS.get(told, "august_start")], true)
	look_ahead()
	_free()
	_offer_chats("august")
	asking = true
	add_spot("show", "show Father a knot", person("father"), func() -> void: open_kerchief(true)).reaching(3.0)
	if _left_to_show():
		hud.aim(Text.AIMS["show"])
		hud.hint(Text.HINTS["show"], 20.0)
	else:
		await _send_out()
	while true:
		var e: Array = await happened
		match e[0]:
			"shown":
				await _answer(e[1])
			"knocked":
				return await _go("door")
			"lifted":
				return await _go("gate")
			"lamp":
				return await _go("dawn")
	return ""


## One of the three ways through the night, to its last page.
func _go(which: String) -> String:
	_clear()
	_ending = Endings.new(self)
	add_child(_ending)
	await _ending.play(which)
	if not (which in seen):
		seen.append(which)
	way = which
	beat = "line"
	_keep()
	beat = "august"
	await _ending.pages(which, 0, 0)
	_ending.queue_free()
	_ending = null
	get_viewport().disable_3d = false
	arrange("line")
	return "line"


# ---------------------------------------------------------------- 17 August

func _line() -> String:
	player.can_look = true
	player.can_move = false
	hud.lids.closure = 1.0
	hud.plate(Text.PLATES["line"])
	await wait(0.8)
	hud.lids.move_to(0.0, 2.6)
	await wait(2.2)
	_sunday = Seventeenth.new(self)
	_sunday.name = "Seventeenth"
	add_child(_sunday)
	await _sunday.play(_post)
	hud.drop_hint()
	spots.clear()
	player.can_move = false
	player.can_look = false
	hud.lids.move_to(1.0, 2.8)
	if ambience != null:
		ambience.muffle = 0.8
	await wait(3.0)
	await say(Text.SCENES["line_end_carts" if way == "gate" else "line_end_home"])
	await wait(0.8)
	_sunday.queue_free()
	_sunday = null
	_post.clear()
	journey.route = way
	arrange("passage")
	return "passage"


## True while a knot is tied that has not been talked about as it now stands.
func _left_to_show() -> bool:
	for id in knots.tied():
		if not (id in _answered) and int(_shown_with.get(id, -1)) != _worth(id):
			return true
	return false


## What is known of a knot, counting what it needs from another one.
func _worth(id: String) -> int:
	var n := knots.parts(id)
	if id == "dyers_gate":
		n += 8 * int(_known_to_father("lamp_man"))
	elif id == "lamp_man":
		n += 8 * int(_known_to_father("dyers_gate"))
	return n


## Tied, and with what was said and how they know it.
func _sound(id: String) -> bool:
	return knots.is_tied(id) and knots.knows(id, Facts.Part.WHAT | Facts.Part.CAUSE)


## Tied and sound, or told to Father in July: he has kept it since then.
func _known_to_father(id: String) -> bool:
	return told == id or _sound(id)


## Somebody has already talked Grandfather out of staying behind.
func grandfather_settled() -> bool:
	return "he_stays" in _answered or doings.outcome("neighbour") == "asks_him"


## The child lays one knot open, and the family weighs it: who says so, how they know, and when.
func _answer(id: String) -> void:
	if id == "":
		return
	_shown_with[id] = _worth(id)
	var m := knots.month(id)
	var s := Text.SHOWN
	if id in Facts.OF_THE_MORNING:
		await _of_yesterday(id)
	elif not knots.knows(id, Facts.Part.WHAT):
		await say(s["no_what"], true)
	else:
		await say([["child", Facts.words(id, Facts.Part.WHAT, m)], s["ask_cause"]], true)
		if not knots.knows(id, Facts.Part.CAUSE):
			if doings.missed == "half" and not "half" in _thought:
				# He has sent the child away for half a thing once.
				_thought.append("half")
				await say([s["no_cause"], MorningText.HALF_WILL_DO], true)
				await _weigh(id)
			else:
				await say([s["no_cause"]] + s["half"], true)
		else:
			await say([["child", Facts.words(id, Facts.Part.CAUSE, m)], s["ask_time"]], true)
			await say([["child", Facts.words(id, Facts.Part.TIME, m)] if knots.knows(id, Facts.Part.TIME) else s["no_time"]], true)
			await _weigh(id)
	look_ahead()
	if not _any_way() and not _left_to_show():
		await _send_out()


## What was tied for the morning of the train. A time that has passed comes undone; a house stays.
func _of_yesterday(id: String) -> void:
	await say(MorningText.STILL_TIED[id], true)
	_answered.append(id)
	if id != "aunt_house":
		_undo(id)


func _undo(id: String) -> void:
	knots.untie(knots.corner_of(id))
	knots.heard.erase(id)
	knots.changed.emit()
	sounds.play("cloth")


func _weigh(id: String) -> void:
	match id:
		"quiet_door":
			await say(Text.ANSWERS["quiet_door"], true)
			_open_way("door", id)
		"noise_passes":
			await say(Text.ANSWERS["noise_passes"], true)
			_open_way("stay", id)
		"dyers_gate", "lamp_man":
			var other := "lamp_man" if id == "dyers_gate" else "dyers_gate"
			if _known_to_father(other):
				var first: Array = [["child", Facts.words(other, Facts.Part.WHAT, knots.month(other))]]
				if not _sound(other):
					first = Text.ANSWERS[other + "_told"]
				await say(first + Text.ANSWERS["both"], true)
				_answered.append(other)
				_open_way("gate", id)
			else:
				await say(Text.ANSWERS[id + "_alone"], true)
		"line_known":
			await say(Text.SCENES.old_paper if doings.past_the_fold() else Text.ANSWERS.line_known,true)
			_undo(id)
			_answered.append(id)
		"he_stays":
			await say(Text.ANSWERS["he_stays"], true)
			_answered.append(id)
		_:
			# It was true once, or never, or it leads nowhere. The knot comes undone, and the corner is free.
			await say(Text.ANSWERS["station_road_told_shut" if id == "station_road" and told == "road_shut" else id], true)
			_undo(id)
			_answered.append(id)


func _any_way() -> bool:
	return ways["door"] or ways["gate"] or ways["stay"]


func _open_way(way: String, id: String) -> void:
	ways[way] = true
	_answered.append(id)
	for talk: String in ["march", "doorway", "shutter"]:
		stop_talk(talk)
	match way:
		"door":
			hud.aim(Text.AIMS["path_door"])
			hint_once("knock", 14.0)
			person("neighbour").be(false)
			person("reader").be(false)
			_open_home_door()
			drop_spot("knock")
			var at := Lane.NEIGHBOUR_DOOR + Vector3(0.45, 0.85, 0.0)
			var s := add_spot("knock", "knock", at, _knock).reaching(1.7)
			s.low = true
		"gate":
			hud.aim(Text.AIMS["path_gate"])
			_bring({"lampman": Places.LAMPMAN_AT_GATE})
			_open_home_door()
			lead_family()
			drop_spot("bar")
			add_spot("bar", "lift the bar", Lane.DYERS_GATE + Vector3(0, 1.05, 0.2), func() -> void: happened.emit("lifted", "")).reaching(1.9).holding(1.6)
		"stay":
			hud.aim(Text.AIMS["path_stay"])
			drop_spot("lamp")
			add_spot("lamp", "put out the lamp", stage.home_lamp_lit, func() -> void: happened.emit("lamp", "")).reaching(1.8)


## The family falls in behind the child, one after the other.
func lead_family() -> void:
	family = Procession.new(Places.BEHIND_THE_LAMP, Lane.HOME_DOOR, Places.at_home)
	family.add(person("father"), 2.3, 0.0)
	family.add(person("mother"), 3.5, -0.28)
	family.add(person("sister"), 3.6, 0.36)
	family.add(person("grandfather"), 4.9, 0.0)
	family.begin(player.global_position)


func _open_home_door() -> void:
	if not stage.lane.home_door.is_open:
		sounds.play("door", Lane.HOME_DOOR)
		stage.lane.home_door.swing(true, 1.6)


## Low, and twice.
func _knock() -> void:
	sounds.play("knock_low", Lane.NEIGHBOUR_DOOR + Vector3(0.1, 0.6, 0))
	_knocks = _knocks + 1 if _since_knock < KNOCK_WINDOW else 1
	_since_knock = 0.0
	if _knocks >= 2:
		_knocks = 0
		happened.emit("knocked", "")


## Nothing in the handkerchief helps: the child goes out to listen once more.
func _send_out() -> void:
	await say(Text.SCENES["nothing_left"], true)
	look_ahead()
	hud.aim(Text.AIMS["listen_again"])
	if talks.is_empty():
		_bring(Places.LANE_IN_AUGUST)
		var keeper := person("keeper")
		keeper.wear("keeper")
		keeper.stand(Vector3(8.35, 0.10, -12.2), -90.0)
		keeper.be(true)
		start_talk("doorway")
		start_talk("shutter")
		_talk_at_home()
	_open_home_door()


## Once the child has gone out, Mother and Father move into the far corner and talk there.
func _talk_at_home() -> void:
	await until(func() -> bool: return player.global_position.x < -4.9 or _any_way() or _ending != null)
	if _any_way() or _ending != null:
		return
	for role: String in Places.MARCH:
		var way: Array[Vector3] = []
		way.assign(Places.MARCH[role][0])
		person(role).walk(way, 1.3)
	await until(func() -> bool: return not person("father").walking and not person("mother").walking, 20.0)
	if _any_way() or _ending != null:
		return
	for role: String in Places.MARCH:
		person(role).turn_to(Places.MARCH[role][1])
	start_talk("march")


# ---------------------------------------------------------------- small things

func _on_step(hurrying: bool) -> void:
	sounds.step(player.global_position, hurrying, crossing.underfoot() if is_instance_valid(crossing) else "")
