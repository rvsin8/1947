extends Node
## Plays the story, from any of its parts to the end: July, the errand, the morning train of 13 August,
## the last night, and the way that the family takes through it. The world, the people and the screen are given to it; it says
## who stands where, what is said, and what E does. Runs on the physics clock, so it is the same at
## any frame rate and can be played through without a window.

const Controls := preload("res://scripts/core/controls.gd")
const Conversation := preload("res://scripts/story/conversation.gd")
const Doings := preload("res://scripts/story/doings.gd")
const Endings := preload("res://scripts/story/endings.gd")
const Facts := preload("res://scripts/story/facts.gd")
const Handkerchief := preload("res://scripts/story/handkerchief.gd")
const HandkerchiefView := preload("res://scripts/ui/handkerchief_view.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const LahoreStage := preload("res://scripts/world/lahore_stage.gd")
const Lane := preload("res://scripts/world/lane.gd")
const Morning := preload("res://scripts/story/morning.gd")
const MorningText := preload("res://scripts/story/morning_text.gd")
const Postcard := preload("res://scripts/story/postcard.gd")
const Packing := preload("res://scripts/story/packing.gd")
const Person := preload("res://scripts/world/person.gd")
const Places := preload("res://scripts/story/places.gd")
const Player := preload("res://scripts/world/player.gd")
const Procession := preload("res://scripts/story/procession.gd")
const ProceduralAudio := preload("res://scripts/audio/procedural_audio.gd")
const ReplyView := preload("res://scripts/ui/reply_view.gd")
const Seventeenth := preload("res://scripts/story/seventeenth.gd")
const SaveGame := preload("res://scripts/core/save_game.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Spot := preload("res://scripts/story/spot.gd")
const SpotSounds := preload("res://scripts/audio/spot_sounds.gd")
const Text := preload("res://scripts/story/script_text.gd")

## The last page has been turned.
signal finished
signal player_steps(active: bool)
signal beat_began(beat: String)
## Something the story waits for: what, and which.
signal happened(what: String, which: String)
## One step of the story's own clock.
signal ticked(delta: float)

const BEATS: Array[String] = ["radio", "whisper", "handkerchief", "errand_out", "errand_back", "tell", "bundle", "train", "august", "line"]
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
## This session only. Murmurs, tap prompts and unheard lines never enter this list.
var recent: Array[Dictionary] = []
const RECENT_LIMIT := 36
var month := Facts.JULY
var _by_day := true
## The one thing that Father was told in July; "" for nothing.
var told := ""
## What the child has carried, passed on and answered.
var doings := Doings.new()
## The ways through the night that the family has agreed to.
var ways := {"door": false, "gate": false, "stay": false}
## Endings already seen, in any run, and ways in which the morning of the train has gone.
var seen: Array[String] = []
var mornings: Array[String] = []
## Last completed crossing, separate from the replay checkpoint at dawn.
var last_crossing := {}
## Just this ending. Never reopen an invitation from an earlier playthrough.
var call_after := ""
var world_seed := randi()
## The way that the family has taken through the night: "door", "gate" or "dawn".
var way := ""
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
## Where the voices of strangers come from who are not among `people`: who -> Node3D.
var voices: Dictionary = {}
## The child is lost in something, and has no eyes and ears for anything else.
var absorbed := false

var _answered: Array[String] = []
## What was already known of a knot when it was last shown.
var _shown_with: Dictionary = {}
var _use_down := false
var _use_fresh := false
## E went down in this step.
var _use_now := false
var tap_prompt := ""
var _held := 0.0
var _held_on: Spot
var _chats: Dictionary = {}
var _knocks := 0
var _since_knock := 99.0
var _hinted: Array[String] = []
var _ending: Endings
var _previewing := false
## The story as it was kept at the beginning of the night, so that another way can be taken.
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
		people[role] = p
		stage.add_child(p)
		p.be(false)
	player.stepped.connect(_on_step)


func person(role: String) -> Person:
	return people[role]


# ---------------------------------------------------------------- keeping the story

# Use known clear ground. A child crouched under a window may stand up on reload.
const ERRAND_STOPS := {
	"cloth": Vector3(-2.25, 0, 2.85),
	"gate": Vector3(-5.7, 0, 3.05),
	"shelter": Vector3(-6.4, Places.LANE, 1.2),
	"lane": Vector3(-6.4, Places.LANE, -5),
	"bend": Vector3(-5.2, Places.LANE, -12),
	"road": Vector3(-1.2, Places.LANE, -12.6),
	"shop": Vector3(4.5, Places.LANE, -12.2),
}
var _walking_errand := false
var _stop := ""
var sunday: Dictionary = {}


func checkpoint_if_free() -> void:
	if morning != null:
		morning.checkpoint_if_free()
	elif beat == "bundle" and not sunday.is_empty() and player.can_move and not speaking and not choosing():
		_keep()
	elif _walking_errand and not speaking and not choosing() and not _lifting:
		_keep()


func _nearest_stop() -> String:
	var best := ""
	var distance := INF
	for id: String in ERRAND_STOPS:
		var d := player.global_position.distance_squared_to(ERRAND_STOPS[id])
		if d < distance:
			distance = d
			best = id
	return best


func _keep() -> void:
	var data := {"world_seed": world_seed, "beat": beat, "told": told, "knots": knots.to_save(), "doings": doings.to_save(), "seen": seen.duplicate(), "mornings": mornings.duplicate(), "last_crossing": last_crossing.duplicate(true)}
	match beat:
		"bundle":
			data["sunday"] = sunday
			data["recent"] = recent
			data["chats"] = _chats
		"errand_out", "errand_back":
			data["stop"] = _nearest_stop() if _walking_errand else _stop
			data["recent"] = recent
			data["chats"] = _chats
		"train":
			if _dawn.is_empty():
				_dawn = data.duplicate(true)
			data["dawn"] = _dawn
			data["hour"] = morning.to_save() if morning != null else _hour
		"august":
			# Replay starts before the night’s dialogue and decisions.
			data["recent"] = recent
			_night = data.duplicate(true)
		"line":
			data["recent"] = recent
			data.merge({"way": way, "answered": _answered.duplicate(), "night": _night})
	SaveGame.write(data)


## Once the last part has been played, "Continue" leads back to the beginning of the night, or of the
## morning if the story ended there.
func _keep_again(part: String) -> void:
	if SaveGame.read().is_empty():
		return
	var data := (_dawn if part == "train" else _night).duplicate(true)
	if data.is_empty():
		data = {"told": told, "knots": knots.to_save(), "doings": doings.to_save()}
	data["world_seed"] = world_seed
	data["beat"] = part
	data["seen"] = seen.duplicate()
	data["mornings"] = mornings.duplicate()
	data["last_crossing"] = last_crossing.duplicate(true)
	SaveGame.write(data)


## Takes up a saved story. False if it cannot be used.
func restore(data: Dictionary) -> bool:
	var at: Variant = data.get("beat", "")
	if not (at is String) or not (at in BEATS):
		return false
	var saved_seed: Variant = data.get("world_seed", 1947)
	world_seed = int(saved_seed) if saved_seed is int or saved_seed is float else 1947
	knots.from_save(data.get("knots", {}))
	var said: Variant = data.get("told", "")
	told = said if said is String and Facts.has(said) else ""
	doings.from_save(data.get("doings", {}))
	recall_endings(data.get("seen", []))
	recall_mornings(data.get("mornings", []))
	recall_crossing(data.get("last_crossing"))
	beat = at
	_answered.clear()
	if beat == "bundle":
		var progress: Variant = data.get("sunday")
		if progress is Dictionary and progress.get("phase") in ["packing", "tied", "away"]:
			sunday = progress
	if beat in ["errand_out", "errand_back", "bundle", "august", "line"]:
		restore_recent(data.get("recent"))
	if beat in ["errand_out", "errand_back", "bundle"]:
		var stop: Variant = data.get("stop")
		_stop = stop if stop is String and ERRAND_STOPS.has(stop) else ""
		var chats: Variant = data.get("chats")
		if chats is Dictionary:
			for role: String in Text.CHATS[beat]:
				var n: Variant = chats.get(beat + role)
				if n is int or n is float:
					_chats[beat + role] = clampi(int(n), 0, Text.CHATS[beat][role].size())
	if beat == "train":
		var first: Variant = data.get("dawn", {})
		_dawn = first if first is Dictionary else {}
		var hour: Variant = data.get("hour", {})
		_hour = hour if hour is Dictionary else {}
	if beat == "line":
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


## Older saves have no crossing record.
func recall_crossing(before: Variant) -> void:
	last_crossing = {}
	if before is Dictionary and before.get("family") in ["five", "four", "alone", "with_him"] and (MorningText.CROSSING.has(before.get("route")) or MorningText.REGISTER.has(before.get("register"))):
		last_crossing = {"family": before.family, "apart": before.get("apart") == true}
		# An older arrival can be complete even if the carriage halt was never saved.
		if MorningText.CROSSING.has(before.get("route")):
			last_crossing["route"] = before.route
			if before.get("tea") in ["saw", "shared"]:
				last_crossing["tea"] = before.tea
		if before.get("register") is String and MorningText.REGISTER.has(before.register):
			last_crossing["register"] = before.register
			if before.register == "message" and last_crossing.has("route") and before.get("source") in ["bench", "jars", "train"]:
				last_crossing["source"] = before.source
		if Doings.valid_taps(before.get("rhythm")):
			last_crossing["rhythm"] = before.rhythm.duplicate()
		if before.family in ["alone", "four"] and MorningText.NEWS.has(before.get("news")):
			last_crossing["news"] = before.news
		if before.family in ["four", "five"] and before.get("platform_feet") is bool and before.platform_feet:
			last_crossing["platform_feet"] = true
		if before.family == "alone" and before.get("watched_both_ends") is bool and before.watched_both_ends:
			last_crossing["watched_both_ends"] = true
			if before.get("other_door") is bool and before.other_door:
				last_crossing["other_door"] = true
			if before.get("trunk_place") in ["sit", "stand"]:
				last_crossing["trunk_place"] = before.trunk_place
		if before.get("middle") in ["sister", "grandfather"]:
			last_crossing["middle"] = before.middle
			if before.family in ["four", "five"] and before.get("finger") in ["thumb", "little"]:
				last_crossing["finger"] = before.finger
		var father := Doings.father_memory(before)
		if father != "":
			last_crossing["father_memory"] = father
		if MorningText.LANE_GAME.has(before.get("lane_game")):
			last_crossing["lane_game"] = before.lane_game
		if MorningText.STITCH.has(before.get("stitch")):
			last_crossing["stitch"] = before.stitch
			if MorningText.WAKE_SOUND.has(before.get("wake_sound")):
				last_crossing["wake_sound"] = before.wake_sound
		if MorningText.UNWRAP.has(before.get("keepsake")):
			last_crossing["keepsake"] = before.keepsake
		if not Doings.left_home(before.get("packed"), last_crossing.get("keepsake", "")).is_empty():
			last_crossing["packed"] = before.packed.duplicate()
	if before is Dictionary and MorningText.HOUSE_SEARCH.has(before.get("pair")):
		last_crossing["pair"] = before.pair
	if before is Dictionary and MorningText.RETURN.has(before.get("reunion")):
		last_crossing["reunion"] = before.reunion
	if before is Dictionary and Postcard.valid(before.get("postcard")):
		last_crossing["postcard"] = before.postcard.duplicate(true)


func recall_mornings(before: Variant) -> void:
	mornings.clear()
	if before is Array:
		for how: Variant in before:
			if how is String and how in MorningText.ALL_ENDS and not (how in mornings):
				mornings.append(how)


func _exit_tree() -> void:
	if is_instance_valid(hud) and is_instance_valid(hud.stitches):
		hud.stitches.hide()
	if _lifting and is_instance_valid(player):
		player.lean = 0.0
	if _lifting and is_instance_valid(stage) and stage.washing != null:
		stage.washing.set_shader_parameter("hold", 0.0)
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
	if speaking or choosing() or _ending != null or beat in ["train", "line"]:
		return
	_previewing = not _previewing
	var late := (month == Facts.AUGUST) != _previewing
	var bar := stage.lane.gate_bar.transform
	stage.set_month(late, false)
	if beat == "bundle":
		stage.pack_indigo(true, false)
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
			_:
				next = await _august()
	finished.emit()


## Puts the world, the light, the people and the child where a part of the story begins.
func arrange(b: String) -> void:
	var late := b == "august"
	var away := b == "line" and way == "gate"
	month = Facts.AUGUST if late or b == "line" else Facts.JULY
	_by_day = not late
	_previewing = false
	stage.set_month(late or away)
	if b in ["bundle", "train", "line"]:
		stage.pack_indigo(true)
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
	if b == "line":
		_who_is_left(away)
	var c: Array = Places.CHILD_BY_CARTS if away else Places.CHILD[b]
	if b in ["errand_out", "errand_back"] and _stop != "":
		var turn := 90.0 if _stop in ["cloth", "gate"] else (0.0 if _stop in ["shelter", "lane"] else -90.0)
		player.place(ERRAND_STOPS[_stop], turn + (180 if b == "errand_back" else 0), 0)
	else:
		player.place(c[0], c[1], c[2])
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
	ambience.breeze = 0.5
	ambience.city_hum = 0.45
	ambience.radio = 0.40 if b in ["radio", "whisper", "handkerchief"] else (0.12 if b == "bundle" else (0.30 if b == "line" and way != "gate" else 0.0))
	ambience.crickets = 0.35 if b == "tell" else (0.45 if b == "august" else 0.0)
	ambience.unrest = 0.30 if b == "august" else 0.0
	ambience.birds = 0.5 if b in ["bundle", "train", "line"] else 0.0


func _clear() -> void:
	for t in talks:
		t.finish()
		t.queue_free()
	talks.clear()
	spots.clear()
	_held_on = null
	asking = false


# ---------------------------------------------------------------- the clock and the keys

var _last_parents := Vector4.INF
var _last_kin := Vector4.INF


func _foot(role: String) -> Vector2:
	var p := person(role)
	if p.visible and p.get_parent() == stage:
		var at := p.position
		if absf(at.y) < 0.25 and absf(at.x) < 4.55 and absf(at.z) < 4.55:
			return Vector2(at.x, at.z)
	return Vector2(100, 100)


func _pair(a: Vector2, b: Vector2) -> Vector4:
	return Vector4(a.x, a.y, b.x, b.y)


func _court_shade() -> void:
	var parents := _pair(_foot("mother"), _foot("father"))
	var kin := _pair(_foot("sister"), _foot("grandfather"))
	if parents == _last_parents and kin == _last_kin:
		return
	_last_parents = parents
	_last_kin = kin
	for mat: ShaderMaterial in [stage.court_earth, stage.court_rug]:
		mat.set_shader_parameter("parents", parents)
		mat.set_shader_parameter("kin", kin)


func _physics_process(delta: float) -> void:
	if beat == "":
		return
	_use_now = _use_fresh
	_use_fresh = false
	stage.season.advance(delta)
	_court_shade()
	_since_knock += delta
	var hands_free := Settings.listen_low and player.crouching and player.can_move
	var listens := not speaking and not choosing() and _held_on == null
	var closest := 1.0 if absorbed else 0.0
	for t in talks:
		# Give a direct reply the floor. A private conversation out in the
		# lane and the station clock still run while the child talks.
		if t.open and (speaking or choosing()):
			t.listening = false
			continue
		t.advance(delta, player, listens and (_use_down or (hands_free and not t.open)))
		if t.listening:
			closest = 1.0
	player.attention = move_toward(player.attention, closest, delta * 2.6)
	hud.attend(player.attention)
	if ambience != null:
		ambience.duck = player.attention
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
	var loud := speaking or choosing() or hud.spoken != "" or not player.can_move
	for t in talks:
		loud = loud or t.listening
	_quiet = 0.0 if loud else _quiet + delta
	if _quiet > 0.7:
		_quiet = 0.0
		var words: String = _thoughts.pop_front()
		caption("", words, Conversation.reading_time(words) + 1.0)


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


## Finds what E would do here, says so, and does it.
func _offer(delta: float) -> void:
	if tap_prompt != "":
		hud.prompt(tap_prompt)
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
	if best.low and not player.crouching:
		hud.prompt(best.words + " (go down low first)")
		return
	hud.prompt(("Hold E: " if best.hold > 0.0 else "E: ") + best.words, clampf(_held / best.hold, 0.0, 1.0) if best.hold > 0.0 else -1.0)
	if best.hold <= 0.0:
		if _use_now:
			best.act.call()
		return
	if _use_now:
		_held_on = best
	if _use_down and _held_on == best:
		_held += delta
		if _held >= best.hold:
			_held = 0.0
			_held_on = null
			best.act.call()
	else:
		_held = 0.0
		_held_on = null


func _offer_listening() -> void:
	for t in talks:
		if t.open or not t.in_earshot(player):
			continue
		if t.state == Conversation.TALKING:
			if Settings.listen_low:
				hud.prompt("Listening" if t.listening else "Crouch or hold E to listen")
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
		if flat > s.reach:
			continue
		var off := rad_to_deg(ahead.angle_to(way)) if way.length() > 0.01 else 0.0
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


func wrist_signal(at: Variant, volume: float) -> void:
	var pattern := doings.signal_delays()
	var span := 0.0
	for delay: float in pattern:
		span += delay
	for delay: float in pattern:
		if delay > 0.0:
			await wait(delay)
		hud.feel_tap(delay, span)
		sounds.play("knock_low", at, volume)
	await wait(0.52)
	hud.stitches.hide()


## Waits until `ask` is true, at most `limit` seconds. False if the time ran out.
func until(ask: Callable, limit := 1e9) -> bool:
	var left := limit
	while left > 0.0:
		if ask.call():
			return true
		left -= await ticked
	return ask.call()


## Lines said openly, one after the other. E goes on to the next.
func say(lines: Array, freeze := false) -> void:
	var could := player.can_move
	if freeze:
		player.can_move = false
	speaking = true
	hud.in_exchange = morning != null and morning.home != null and (
			morning.home.held != "" or morning._waiting_with or (not lines.is_empty() and lines[0][0] == "woman"))
	for line: Array in lines:
		await _say_one(line)
	hud.in_exchange = false
	speaking = false
	if freeze:
		player.can_move = could and player.vehicle == null


## Captions are reading material only. Replaying them must never grant clues.
func restore_recent(saved: Variant) -> void:
	recent.clear()
	if not saved is Array:
		return
	for line: Variant in saved.slice(maxi(0, saved.size() - RECENT_LIMIT)):
		if not line is Dictionary or not line.get("who") is String or not line.who in Text.NAMES.values():
			continue
		if not line.get("words") is String or line.words.is_empty() or line.words.length() > 512:
			continue
		if not line.get("place") is String or line.place.length() > 96:
			continue
		recent.append({"who": line.who, "words": line.words, "place": line.place})


func caption(who: String, words: String, seconds: float) -> void:
	hud.say(who, words, seconds)
	remember_caption(who, words)


func remember_caption(who: String, words: String) -> void:
	var place: String = Text.PARTS.get(beat, "")
	if morning != null:
		if morning.arrival != null:
			place = "Amritsar"
		elif morning.how in ["four", "five", "alone", "with_him"]:
			place = "On the train"
		elif morning.clock != null and morning.clock.minute >= Morning.SEVEN:
			var minute := int(morning.clock.minute)
			place = "Lahore  ·  %d:%02d" % [minute / 60, minute % 60]
	recent.append({"who": who, "words": words, "place": place})
	if recent.size() > RECENT_LIMIT:
		recent.pop_front()


func _say_one(line: Array) -> void:
	var seconds := Conversation.reading_time(line[1])
	caption(Text.NAMES[line[0]], line[1], seconds)
	_attend_to(line[0])
	var listeners: Array[Person] = []
	if line[0] == "child":
		for p: Person in people.values():
			if p.visible and p.global_position.distance_squared_to(player.global_position) < 16.0 and p.can_see(player.eyes(), player.crouching):
				p._reply_to = player
				listeners.append(p)
	var speaker: Node3D = people.get(line[0], voices.get(line[0]))
	if speaker != null:
		if speaker is Person:
			(speaker as Person).phrase(line[1], seconds)
		elif line[0] == "woman" and morning != null:
			morning.station.passenger_line(line[1], seconds)
		sounds.speak(line[0], speaker, seconds, 1.0)
	var sister := person("sister") if line == Text.SCENES.two_hidden[1] else null
	if sister != null:
		(speaker as Person).performance.cue(sister, seconds * 0.41)
		sister.react(Vector3(0.93, 0.16, 0), seconds + 0.32, seconds * 0.56)
	# Father counts the people still in the courtyard. Follow the caption
	# clock so skipping the line cannot carry a glance into the next one.
	var checking: bool = beat == "august" and line[0] == "mother" and line in MorningText.KNEES
	if checking:
		var height := 0.42 if line == MorningText.KNEES[0] else 0.06
		(speaker as Person).performance.cue(player.global_position + Vector3.UP * height, seconds * 0.72, 0.18, player)
	var count := line == MorningText.AUGUST.late[1] and beat == "august"
	var family: Array[Node3D] = []
	if count:
		family = [person("grandfather"), person("mother"), person("sister"), player]
	var counted := 0
	var left := seconds + 0.2
	var share_at := seconds * 0.59 + 0.2
	while left > 0.0:
		if count and counted < family.size() and left <= seconds + 0.2 - seconds * counted / family.size():
			(speaker as Person).performance.cue(family[counted], seconds / family.size() + 0.25)
			counted += 1
		var previous := left
		left -= await ticked
		# Check the child's face just before the joke lands.
		if is_instance_valid(sister) and previous > share_at and left <= share_at:
			sister.gaze = player
			# Search the rug between the children, then catch the child's eye.
			var rug := sister.global_position.lerp(player.global_position, 0.5)
			(speaker as Person).performance.cue(rug, seconds * 0.33, 0.16, player)
		if _use_now and left < seconds - 0.15:
			if is_instance_valid(speaker) and speaker is Person:
				(speaker as Person).phrase("", 0.0)
				sounds.hush(line[0])
			elif line[0] == "woman" and morning != null:
				morning.station.passenger_line("", 0.0)
				sounds.hush(line[0])
			if is_instance_valid(sister):
				if is_instance_valid(speaker):
					(speaker as Person).performance.release()
				sister.react(Vector3.ZERO, 0.0)
			break
	if (count or checking) and is_instance_valid(speaker):
		(speaker as Person).performance.release()
	for listener in listeners:
		if is_instance_valid(listener):
			listener._reply_to = null


## The child is asked something. `lines` are the answers it could give, each [name, words]. Returns the
## name of the one that was given.
func ask(lines: Array, reminder := "") -> String:
	var could := [player.can_move, player.can_look]
	player.can_move = false
	player.can_look = false
	reply = ReplyView.new()
	reply.lines = lines
	reply.reminder = reminder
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
	player.can_move = could[0] and player.vehicle == null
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
	var speaker: Node3D = people.get(role, voices.get(role))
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
			t.finish()
			talks.erase(t)
			t.queue_free()


func _on_said(who: String, text: String, seconds: float, clear: bool) -> void:
	person(who).phrase(text, seconds)
	sounds.speak(who, person(who), seconds, 1.0 if clear else 0.45)
	if speaking or choosing():
		return
	if clear:
		caption(Text.NAMES[who], text, seconds)
	else:
		hud.murmur(seconds)
		hint_once("listen_low" if Settings.listen_low else "listen")


func _on_learned(id: String, part: int) -> void:
	var again := knots.heard.has(id) and knots.month(id) != month
	var minute := int(morning.clock.minute) if morning != null else -1
	if knots.hear(id, part, month, minute):
		hud.show_heard(id, knots.parts(id), again)
		_put_together()


func _on_hushed(_by: String) -> void:
	if beat != "errand_back":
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
	var key := b + role
	var n: int = _chats.get(key, 0)
	_chats[key] = n + 1
	await say([[role, lines[mini(n, lines.size() - 1)]]])
	if role == "sister" and b == "errand_back" and n == 0 and doings.middle == "":
		await say([["sister", "Look under the fold. I counted us twice."]])
	person(role).gaze = null


# ---------------------------------------------------------------- the handkerchief

func open_kerchief(ask := false, requested := "") -> void:
	if kerchief != null:
		return
	kerchief = HandkerchiefView.new()
	kerchief.knots = knots
	kerchief.lesson = beat == "handkerchief"
	kerchief.retied.connect(func() -> void:
		doings.retied = true
		sounds.play("coins"))
	if morning != null:
		kerchief.clock = morning.clock
	kerchief.asking = ask or (asking and _father_near())
	kerchief.may_say_nothing = beat == "tell"
	kerchief.requested = requested
	if requested == "":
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
	hud.plate(Text.PLATES["july"])
	hud.aim(Text.AIMS["radio"])
	hint_once("walk", 12.0)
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
	var joined := await _hide_with_sister(sister)
	hud.drop_hint()
	await until(func() -> bool: return not speaking)
	if joined:
		sister.turn_to(player.global_position)
		await say(Text.SCENES["two_hidden"])
		doings.hid_together = true
	look_ahead()
	sister.turn_to(stage.radio_pos)
	await wait(1.6)
	return "whisper"


## Going low at the far end of the courtyard still leaves time to come closer.
func _hide_with_sister(sister: Person) -> bool:
	var left := 14.0
	var shown := ""
	while left > 0.0:
		var near := player.global_position.distance_to(sister.global_position) < 3.4
		if not speaking:
			if near and player.crouching:
				return true
			var cue := "crouch" if near else "near_sister"
			if cue != shown:
				shown = cue
				hud.hint(Text.HINTS[cue], left)
			sister.gaze = player
			sister.turn_to(player.global_position)
		left -= await ticked
	return false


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
	var rounds := [0]
	talk.ended.connect(func() -> void: rounds[0] += 1)
	var done := func() -> bool:
		if knots.parts("quiet_door") == Facts.ALL and talk.at_line >= talk.lines.size() - 1:
			return true
		return rounds[0] >= (1 if knots.parts("quiet_door") == Facts.ALL else 2) or talk.times_hushed >= 5
	await until(done, 170.0)
	await wait(1.6)
	stop_talk("whisper")
	return "handkerchief"


func _handkerchief() -> String:
	_free()
	var mother := person("mother")
	var neighbour := person("neighbour")
	if neighbour.visible:
		neighbour.walk(Places.NEIGHBOUR_HOME, 1.2)
		_let_neighbour_in()
	mother.turn_to(Vector3(0, 0, 2.2))
	hud.aim(Text.AIMS["handkerchief"])
	var given := [false]
	add_spot("give", "talk to Mother", mother, func() -> void: given[0] = true).reaching(2.3)
	# Not through the washing: the child has to come round it.
	await until(func() -> bool: return given[0] or (player.global_position.z > 2.3 and player.global_position.distance_to(mother.global_position) < 1.35))
	drop_spot("give")
	player.can_move = false
	await say(Text.SCENES["give"], true)
	sounds.play("coins")
	knots.put_coins(0)
	player.can_move = true
	hud.aim(Text.AIMS["coins"] if knots.loose().is_empty() else Text.AIMS["knot"])
	hud.hint(Text.HINTS["open"], 60.0)
	var used := [false]
	var watch := func(what: String, _which: String) -> void:
		if what == "closed":
			used[0] = true
	happened.connect(watch)
	await until(func() -> bool: return used[0], 60.0)
	# Let a player skip the lesson, but never speak over the open cloth.
	if kerchief != null:
		await until(func() -> bool: return kerchief == null)
	happened.disconnect(watch)
	hud.drop_hint()
	var aside: Array[Vector3] = [Vector3(-3.05, 0.0, 3.72)]
	mother.walk(aside, 1.0)
	if doings.retied:
		await say(Text.SCENES["coins_moved"].slice(0, 1), true)
		sounds.play("coins")
		await say(Text.SCENES["coins_moved"].slice(1), true)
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
	if beat != "august":
		neighbour.be(false)


var _lifting := false


func _take_edge(amount: float) -> void:
	stage.washing.set_shader_parameter("hold", amount)
	player.lean = smoothstep(0.12, 1.0, absf(amount))


func _offer_washing() -> Spot:
	if doings.middle != "":
		return null
	return add_spot("indigo", "", Vector3(-1.98, 1.13, 2.15), _count_stitches).reaching(1.85)


func _edge_prompt(washing: Spot) -> void:
	if washing != null:
		# The mend faces into the courtyard. The other end hangs over it by the door.
		washing.words = "lift the edge of the blue cloth" if player.global_position.z > 2.15 else "count the stitches on the blue cloth"


func _count_stitches() -> void:
	drop_spot("indigo")
	_lifting = true
	var side := 1.0 if player.global_position.z > 2.15 else -1.0
	# Approach from the same side of the line. Leave space for the replies below the patch.
	var mend := Vector3(-2.0, 1.075, 2.15)
	var eye := mend + Vector3(0.0, 0.045, 0.48 if side > 0.0 else -0.62)
	player.inspection = Transform3D(Basis.IDENTITY, eye).looking_at(mend)
	player.can_look = false
	player.can_move = false
	var hand := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	hand.tween_method(_take_edge, 0.0, side, 0.72)
	sounds.play("cloth")
	await say([["narrator", "The blue cloth blew against my hand. Five red stitches across a patch."],
			["sister", "One for each of us. Who goes in the middle?"]], true)
	doings.middle = await ask([["sister", "You. Then you can hold both our hands."],
			["grandfather", "Grandfather. He gets the most room."]])
	var finger := preload("res://scripts/world/rail/fingers.gd").new()
	finger.point_at_mend(player.camera, side > 0.0)
	tree_exiting.connect(finger.queue_free, CONNECT_ONE_SHOT)
	if doings.middle == "sister":
		await say([["child", "You. Then you can hold both our hands."], ["sister", "Give me yours first."]], true)
	else:
		await say([["child", "Grandfather. He gets the most room."], ["sister", "He’ll still put his feet on me."]], true)
	await finger.lower()
	var release := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	release.tween_method(_take_edge, side, 0.0, 0.78)
	_keep()
	await release.finished
	_lifting = false
	_free()
	look_ahead()


func _errand_out() -> String:
	_stop = ""
	_walking_errand = true
	_free()
	_bring(Places.LANE_IN_JULY)
	stage.season.change("july_lane", 12.0)
	hud.aim(Text.AIMS["errand_out"])
	_offer_chats("errand_out")
	var washing := _offer_washing()
	start_talk("shelter")
	var shop := start_talk("shop")
	var bought := [false]
	add_spot("buy", "buy salt and matches", person("keeper"), func() -> void: bought[0] = true).reaching(2.6).only(
			func() -> bool: return not player.crouching)
	var passed := false
	while not bought[0]:
		if not passed and not speaking and player.global_position.distance_to(ERRAND_STOPS["bend"]) < 1.35:
			passed = true
			checkpoint_if_free()
		_edge_prompt(washing)
		var near := player.global_position.distance_to(Vector3(7.3, player.global_position.y, -12.2))
		if near < 2.4 and not player.crouching and shop.state == Conversation.TALKING:
			# Nobody can stand at the counter unseen.
			shop.alarm = 1.0
		if near < 6.0:
			hint_once("counter")
		await ticked
	_walking_errand = false
	drop_spot("indigo")
	stop_talk("shop")
	await say(Text.SCENES["buy"].slice(0, 1), true)
	if doings.retied:
		await say(Text.SCENES["my_knot"], true)
	else:
		await say(Text.SCENES["buy"].slice(1, 2), true)
	sounds.play("coins")
	knots.spend_coins()
	await say(Text.SCENES["buy"].slice(2), true)
	doings.coin = await ask(Text.REPLIES["coin"])
	await say(_answered_with("coin", doings.coin) + (Text.SCENES["buy_chickpeas"] if doings.coin == "chickpeas" else Text.SCENES["buy_coin"]), true)
	await say(Text.SCENES["buy_after"])
	look_ahead()
	return "errand_back"


func _errand_back() -> String:
	_stop = ""
	_walking_errand = true
	_free()
	hud.aim(Text.AIMS["errand_back"])
	stage.season.change("july_late", 50.0)
	if ambience != null:
		ambience.radio = 0.0
		ambience.crickets = 0.25
	var lampman := person("lampman")
	if lampman.visible:
		lampman.walk(Places.LAMPMAN_LEAVES, 1.5)
	person("keeper").be(false)
	if not stage.lane.shutter.visible:
		sounds.play("shutter", Lane.COUNTER)
		stage.lane.shutter.visible = true
	# At home, out of sight from here, Mother and Father have found a corner to talk in.
	var home: Dictionary = Places.CAST["errand_back"][1]
	_bring(home)
	var washing := _offer_washing()
	if washing != null:
		person("sister").stand(Vector3(-1.14, 0.0, 2.52), -78.0)
	_offer_chats("errand_back")
	var talk := start_talk("evening")
	var given := [false]
	add_spot("deliver", "give Mother the salt and the matches", person("mother"), func() -> void: given[0] = true).reaching(2.3)
	var passed := false
	while not given[0]:
		if not passed and not speaking and player.global_position.distance_to(ERRAND_STOPS["gate"]) < 0.9:
			passed = true
			checkpoint_if_free()
		_edge_prompt(washing)
		for role: String in ["lampman", "carter", "reader"]:
			var p := person(role)
			if p.visible and not _in_view(p) and p.global_position.distance_to(player.global_position) > 5.0:
				p.be(false)
		await ticked
	_walking_errand = false
	drop_spot("indigo")
	stop_talk("evening")
	talk = null
	var lines: Array = Text.SCENES["deliver"]
	var brought: Array = []
	match doings.coin:
		"chickpeas":
			brought = Text.SCENES["deliver_chickpeas"]
		"coin":
			brought = Text.SCENES["deliver_coin"]
	await say(lines.slice(0, 1) + brought + lines.slice(1), true)
	return "tell"


## True if the child could see this person now, walls left out.
func _in_view(p: Person) -> bool:
	return player.camera.is_position_in_frustum(p.global_position + Vector3(0, 1.0, 0))


func _tell() -> String:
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
	else:
		await say([["child", Facts.words(id, Facts.Part.WHAT, month) if knots.knows(id, Facts.Part.WHAT) else Text.SHOWN["no_what"][0][1]]], true)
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
	if sunday.is_empty():
		doings.carried.clear()
	if doings.carried.size() != Doings.ROOM or sunday.get("phase") == "packing":
		doings.told.clear()
		if not sunday.is_empty():
			sunday["phase"] = "packing"
	hud.lids.closure = 1.0
	var packing := Packing.new(self)
	packing.name = "Packing"
	add_child(packing)
	packing.prepare()
	hud.plate(Text.PLATES["bundle"])
	await wait(0.8)
	hud.lids.move_to(0.0, 2.6)
	await wait(2.2)
	await packing.play()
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
	packing.queue_free()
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
func _train() -> String:
	player.can_look = false
	player.can_move = false
	doings.missed = ""
	doings.stepped_off = false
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
		doings.stepped_off = morning._jumped
		_drop_morning()
		knots.let_time_pass()
		arrange("august")
		return "august"
	if how == "two":
		last_crossing["pair"] = morning.house_memory()
	if how == "found":
		last_crossing["reunion"] = "waited" if morning.stayed_under_clock else ("moved" if morning.waited_under_clock else "found")
	if morning.crossing != "":
		var previous := last_crossing
		last_crossing = {"register": morning.arrival_result, "route": morning.crossing, "family": how, "apart": morning.home.apart and how in ["four", "five"]}
		if morning.tea_memory() != "":
			last_crossing["tea"] = morning.tea_memory()
		if how in ["four", "five"] and morning._met_sister and doings.hid_together and "platform_feet" in morning._said_once:
			last_crossing["platform_feet"] = true
		if how == "alone" and "watched_both_ends" in morning._said_once:
			last_crossing["watched_both_ends"] = true
			if "other_door" in morning._said_once:
				last_crossing["other_door"] = true
			for place in ["sit", "stand"]:
				if "trunk_" + place in morning._said_once:
					last_crossing["trunk_place"] = place
		if morning.report_source() != "":
			last_crossing["source"] = morning.report_source()
		if doings.middle != "":
			last_crossing["middle"] = doings.middle
			if how in ["four", "five"] and morning._met_sister:
				for finger in ["thumb", "little"]:
					if "finger_" + finger in morning._said_once:
						last_crossing["finger"] = finger
		for key in ["reunion", "pair", "postcard"]:
			if previous.has(key):
				last_crossing[key] = previous[key]
		if doings.signal_game != "":
			last_crossing["rhythm"] = doings.signal_delays().duplicate()
		if how in ["four", "five"] and knots.heard.has("blue_parcel"):
			for gesture in ["knock", "sleeve"]:
				if "father_" + gesture in morning._said_once:
					last_crossing["father_memory"] = gesture
					break
		var news := morning.grandfather_news()
		if news != "":
			last_crossing["news"] = news
		if morning.lane_game != "":
			last_crossing["lane_game"] = morning.lane_game
		if morning.stitch != "":
			last_crossing["stitch"] = morning.stitch
			if morning.wake_sound != "":
				last_crossing["wake_sound"] = morning.wake_sound
		if morning.keepsake != "":
			last_crossing["keepsake"] = morning.keepsake
		if not Doings.left_home(doings.carried, morning.keepsake).is_empty():
			last_crossing["packed"] = doings.carried.duplicate()
	var after := morning.lines_after()
	_keep_again("train")
	_ending = Endings.new(self)
	add_child(_ending)
	await _ending.pages_of_morning(how, after)
	if morning.crossing != "":
		call_after = "ring"
	elif how == "two":
		call_after = "pair"
	elif how == "found":
		call_after = "spoons"
	return ""


func _drop_morning() -> void:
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
	if doings.missed == "late":
		# Give Grandfather a clear sight line past Mother for the count.
		person("grandfather").stand(Vector3(0.15, 0, -0.62), -14.0)
		person("father").rotation.y = deg_to_rad(128.0)
		player.yaw = deg_to_rad(70.0)
	hud.plate(Text.PLATES["august"])
	await wait(0.8)
	hud.lids.move_to(0.0, 3.0)
	await wait(2.6)
	if doings.missed != "":
		if doings.stepped_off:
			await say(MorningText.KNEES, true)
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
	_keep_again("august")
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
	var day := Seventeenth.new(self)
	day.name = "Seventeenth"
	add_child(day)
	await day.play()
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
	last_crossing["postcard"] = Postcard.capture(way, doings, day.address_memory)
	day.queue_free()
	_keep_again("august")
	_ending = Endings.new(self)
	add_child(_ending)
	await _ending.pages(way, 1, Endings.EndingPages.PAGES - 1)
	call_after = "envelope"
	return ""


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
	_knocks = _knocks + 1 if _since_knock < 5.0 else 1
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
	sounds.step(player.global_position, hurrying)
