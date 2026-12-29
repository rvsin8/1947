extends RefCounted
## The tests themselves. Each group is one function; run_tests.gd calls them by name.

const Railway := preload("res://tests/rail.gd")
const East := preload("res://scripts/world/east.gd")
const Footbridge := East.Footbridge
const PrinterTable := preload("res://scripts/world/detail/printing_table.gd")
const Byway := preload("res://scripts/world/landmarks/byway.gd")
const TeaService := preload("res://scripts/world/detail/tea_service.gd")
const Journey := preload("res://scripts/story/journey.gd")
const Aftermath := preload("res://scripts/story/aftermath.gd")
const CaptionDisplay := preload("res://scripts/core/caption_display.gd")
const Controls := preload("res://scripts/core/controls.gd")
const CardView := preload("res://scripts/ui/card_view.gd")
const Conversation := preload("res://scripts/story/conversation.gd")
const Doings := preload("res://scripts/story/doings.gd")
const EndingPages := preload("res://scripts/ui/ending_pages.gd")
const Facts := preload("res://scripts/story/facts.gd")
const FrameWatch := preload("res://scripts/core/frame_watch.gd")
const Gather := preload("res://scripts/world/gather.gd")
const Handkerchief := preload("res://scripts/story/handkerchief.gd")
const IntroDirector := preload("res://scripts/intro/intro_director.gd")
const MorningText := preload("res://scripts/story/morning_text.gd")
const Lane := preload("res://scripts/world/lane.gd")
const Lettering := preload("res://scripts/core/lettering.gd")
const MapPainting := preload("res://scripts/intro/map_painting.gd")
const Person := preload("res://scripts/world/person.gd")
const Places := preload("res://scripts/story/places.gd")
const Player := preload("res://scripts/world/player.gd")
const Plays := preload("res://tests/plays.gd")
const Sewing := preload("res://scripts/ui/sewing.gd")
const ShopBook := preload("res://scripts/ui/shop_book.gd")
const Returned := preload("res://scripts/ui/returned_card.gd")
const ReplyView := preload("res://scripts/ui/reply_view.gd")
const Robot := preload("res://tests/robot.gd")
const SaveGame := preload("res://scripts/core/save_game.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Solid := preload("res://scripts/world/solid.gd")
const Story := preload("res://scripts/story/story.gd")
const Text := preload("res://scripts/story/script_text.gd")
const Ways := preload("res://scripts/world/ways.gd")
const TouchControls := preload("res://scripts/ui/touch_controls.gd")
const EyeFocus := preload("res://scripts/world/eye_focus.gd")
const Craft := preload("res://scripts/world/detail/craft.gd")
const Looks := preload("res://scripts/world/detail/looks.gd")

const GROUPS: Array[String] = ["linkage", "clearance", "platform", "watch_engine", "practice", "footing", "leather", "company", "passage_clock", "country_bowls", "quilt_reply", "passage_words", "country_reload", "country_walk", "country_rail", "mixing", "waters", "words", "knots", "hearing_parts", "cloth_layout", "keeping", "book", "ledger", "service", "handwork", "finale", "wrist", "seeking", "dye", "last_hank", "door_signal", "september", "late_father", "over_the_train", "two_bridges", "wrong_bridge", "evening_shawl", "hand_mill", "mill_morning", "mill_return", "rub_first", "rub_last", "rub_touch", "rub_account", "east", "east_late", "east_secret", "east_reload", "world", "radio", "talk", "menus", "story_notes", "recent_lines", "spoken_choices", "pad", "touch", "shapes", "corner", "shutter", "borrow", "return_lane", "paper_hands", "small_type", "in_margin", "half_told", "ladder", "last_rung", "operator", "exchange", "supper", "july", "silent", "packed_house", "train_resume", "train_last_call", "spoken_hours", "walk_west", "walk_fort", "two_birds", "last_print", "birds_apart", "print_by_touch", "train_alone", "train_four", "train_five", "train_two", "train_found", "train_pair",
		"door", "gate", "dawn", "late_door", "late_gate", "late_stay",
		"turned_door", "turned_dawn", "hurried_gate", "doings", "sunday", "cloth_again", "where_we_left", "thread", "window", "heights", "steady_heights", "knock", "asked_gate", "hand", "card", "card_carts", "card_dry", "under_the_tin", "wild_july", "wild_sunday", "wild_line", "wild_august"]

## East of this the child's own bed is over.
const BED_ENDS := -1.3
const COVER := 0
const INTRO := 1
const PLAY := 2

## Words that must not appear anywhere in the story: no real person
## speaks, and nothing is named that did not belong to Lahore in 1947.
const NEVER_SAID := [
		"nehru", "jinnah", "gandhi", "mountbatten", "radcliffe", "patel", "ismay",
		"basant", "kite", "paise", "lahore dawn", "minar", "wagah", "refugee camp", "disguise"]

var t: SceneTree  # run_tests.gd
var main: Node
var robot: Robot
var plays: Plays
## Nodes outside every scene before the game began.
var _adrift := 0.0


func _init(tests: SceneTree) -> void:
	t = tests
	SaveGame.path = "user://test_story_%d.json" % OS.get_process_id()
	Settings.path = "user://test_settings_%d.cfg" % OS.get_process_id()


# ---------------------------------------------------------------- a game to test

## Starts the game, with a kept story if one is given.
func start_game(kept := {}) -> void:
	await end_game()
	if not kept.is_empty():
		SaveGame.write(kept)
	_adrift = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	t.root.add_child(main)
	robot = Robot.new(t, main)
	plays = Plays.new(robot)
	await robot.until(func() -> bool: return main.world_ready,8.0,"the title is ready")
	await robot.rest(0.3)


## Ends it, and clears away what the test left behind.
func end_game() -> void:
	if robot != null:
		for key: Key in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SHIFT, KEY_CTRL, KEY_E]:
			robot.release(key)
		for words in robot.troubles:
			t.check(false, "the robot: " + words)
	if main != null:
		t.paused = false
		main.queue_free()
		await t.process_frame
		await t.process_frame
		var more := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) - _adrift)
		if more > 0:
			t.check(false, "%d nodes were made and never freed" % more)
	main = null
	robot = null
	plays = null
	SaveGame.erase()
	if FileAccess.file_exists(Settings.path):
		DirAccess.remove_absolute(Settings.path)


## Straight to a part of the story, past the cover and the intro.
func jump(beat: String) -> void:
	main._close_cover()
	main.jump_to(beat)
	await robot.rest(0.1)


## A story kept at the beginning of 14 August, with these things tied, and with what was done before.
func night_with(ids: Array, done := {}, told := "") -> Dictionary:
	var heard := {}
	var corners := ["", "", "", ""]
	for i in ids.size():
		heard[ids[i]] = {"parts": Facts.ALL, "month": Facts.JULY}
		corners[i] = ids[i]
	return {"beat": "august", "told": told, "doings": done, "seen": [], "knots": {"corners": corners, "heard": heard, "ever": {}}}


# ---------------------------------------------------------------- words and data

func practice() -> void:
	var direction := Person.Face.new()
	direction.for_role("Little sister")
	for figure: String in Person.Face.LANDMARKS:
		var mark: Array = Person.Face.LANDMARKS[figure]
		var right: Vector3 = mark[1]
		var front: Vector3 = mark[2]
		t.check(right.is_normalized() and front.is_normalized() and absf(right.dot(front)) < 0.00001, figure + " has an orthogonal face frame")
		t.check(mark[3] > 0.024 and mark[3] < 0.031, figure + " has plausible eye separation")
	direction.say("Billo, come here!", 2.1)
	var parted := false
	var blinked := false
	for i in 360:
		direction.advance(1.0 / 60.0)
		parted = parted or direction.expression.y > 0.48
		blinked = blinked or direction.expression.x > 0.95
		if i == 39:
			t.check(direction.expression.z > 0.80, "she opens the game with a smile")
	t.check(parted and blinked, "the shopkeeper talks and blinks")
	t.check(direction.expression.y == 0.0 and absf(direction.expression.z) < 0.01, "she listens again")
	direction.say("Who's this? Which community?", 3.9)
	direction.advance(0.5)
	t.check(direction.expression.w < -0.6, "an insistent question furrows the brow")
	direction.release()
	direction.advance(0.04)
	t.check(direction.expression.y == 0.0, "skipping stops the mouth movement")
	direction.listen("welcome",3.0)
	for i in 37:
		direction.advance(0.03)
	t.check(direction.expression.y==0.0 and direction.expression.z>0.76,"the listener recognises someone in silence")
	direction.say("Your father asks every cart that comes in.",2.8)
	direction.advance(0.68)
	t.check(direction.expression.y>0.01 and direction.expression.z< -0.5,"when she answers, the smile is gone")
	var father := Person.new("Father","father")
	t.root.add_child(father)
	father.stand(Vector3.ZERO, 0.0)
	father.gaze = Vector3(0.0,father.eye,2.0)
	father._process(2.0)
	var p := father._parts[0]
	var facing := father.facing()
	var pose: Vector4 = p.get_instance_shader_parameter(&"look")
	t.check(pose.y < -0.40 and facing.is_equal_approx(Vector3.BACK), "the eyes come up without moving the cone of sight")
	father.speak_pose("I left my purse in my other shirt.", 3.2)
	father._process(0.41)
	t.check(father.facing().is_equal_approx(facing), "a change of expression has no gameplay effect")
	father.free()


## Catch an upstream segment reversed by an export, a gap at a
## confluence, or a region accidentally coloured on the wrong projection.
func waters() -> void:
	var painting := MapPainting.new()
	t.root.add_child(painting)
	var streams := painting._beds
	t.same(streams.keys(), ["Jhelum","Chenab","Ravi","Beas","Sutlej"], "all five in geographical order")
	for river: String in streams:
		var line: PackedVector2Array = streams[river]
		t.check(line.size() > 100 and line[0].x > line[-1].x and line[0].y < line[-1].y, river+" comes out of the hills")
		var gap := 0.0
		for i in range(1, line.size()):
			gap = maxf(gap, line[i].distance_to(line[i-1]))
		t.check(gap < MapPainting.REFERENCE_SCALE*.24, "a continuous line for "+river)
		var q: Vector2 = (MapPainting.REACHES[river][0] - MapPainting.LAHORE) * Vector2(1,-1) * MapPainting.REFERENCE_SCALE
		t.check(_nearest_reach(q,line)<34.0,"the name belongs beside the water, "+river)
	for pair in [["Jhelum","Chenab"],["Ravi","Chenab"],["Beas","Sutlej"],["Sutlej","Chenab"]]:
		t.check(_nearest_reach(streams[pair[0]][-1],streams[pair[1]])<1.25, "%s meets the %s" % pair)
	t.check(_nearest_reach(Vector2.ZERO,streams["Ravi"])<12.0,"Lahore beside the Ravi")
	for range_: Array in painting._brush_segments:
		var at: Dictionary = painting.brush_state((range_[0]+range_[1])*0.5)
		t.same(at.down,range_[4],"the brush leaves the paper between attempts")
		t.same(at.held,range_[2]==range_[3],"the brush hesitates in place")
	painting.free()


func _nearest_reach(q: Vector2, line: PackedVector2Array) -> float:
	var distance := INF
	for i in range(1, line.size()):
		distance = minf(distance,q.distance_to(Geometry2D.get_closest_point_to_segment(q,line[i-1],line[i])))
	return distance


## Fast movement and a focused listener should never build up a
## backlog of footfalls or steal a bell or the two quiet knocks.
func mixing() -> void:
	var air := preload("res://scripts/audio/procedural_audio.gd").new()
	t.root.add_child(air)
	var bed := air._court.stream as AudioStreamOggVorbis
	t.check(bed.loop and bed.get_length() > 30.0, "the courtyard can last through all three cups")
	air.courtyard = 1.0
	air._process(1.0)
	var open: float = air._court.volume_linear
	t.check(open > 0.1 and air._court.playing, "hear the courtyard")
	air.muffle = 1.0
	air.duck = 1.0
	air._process(1.0)
	t.check(air._court.volume_linear < open * 0.05, "a hush when the eyes close")
	air.courtyard = 0.0
	air._process(1.0)
	t.check(not air._court.playing, "leave the courtyard behind")
	air.quiet()
	air.queue_free()
	await t.process_frame
	var sounds := preload("res://scripts/audio/spot_sounds.gd").new()
	t.root.add_child(sounds)
	# The bank is made on a low-priority thread. Headless fixed-fps runs
	# can advance thousands of frames while that worker is still running.
	var deadline := Time.get_ticks_msec() + 60_000
	while not sounds.is_ready() and Time.get_ticks_msec() < deadline:
		await t.process_frame
	t.check(sounds.is_ready(),"the soundbank is ready")
	for signal_id in ["cup_nail", "cup_spoon", "cup_full"]:
		t.same(sounds.group_for(signal_id, true), "signal", "keep the sisters’ reply clear of other household sounds")
	for id in sounds.IDS:
		if not t.check(sounds.streams.has(id),"the bank has "+id):
			continue
		var wave: AudioStreamWAV = sounds.streams[id]
		var samples := wave.data
		var peak := 0
		for i in range(0,samples.size(),2):
			peak = maxi(peak,absi(samples.decode_s16(i)))
		t.check(peak>=24 and peak<32767 and wave.get_length()>.035, "a real nonclipping waveform for "+id)
	if sounds.is_ready():
		for key in ["handbell","knock_low","knock_low"]:
			sounds.play(key,Vector3.ZERO)
		for i in 22:
			sounds.play("pencil")
			sounds.play("chuff",Vector3.LEFT)
			sounds.step(Vector3.RIGHT,true)
			sounds.play("door",Vector3.ZERO)
		t.same(sounds._live.signal.size(),3,"the bell and both halves of the knock")
		for bus: String in sounds._live:
			t.check(sounds._live[bus].size()<=sounds.VOICE_LIMIT[bus],"a bound on simultaneous "+bus+" sounds")
			for node: Node in sounds._live[bus]:
				t.check(not node.is_queued_for_deletion(),"no live cue has already been dropped")
		await t.process_frame
		await t.process_frame
		t.check(sounds.get_child_count()<=30,"retired playbacks have been released")
	sounds.queue_free()
	await t.process_frame


func words() -> void:
	_ledger()
	var corpus := CaptionDisplay.Punjabi.LINES.duplicate()
	var at_the_door := 0
	const REQUIRED := [["ਥੱਲੇ","ਦੋ ਵਾਰ"],["تھلّے","دو وار"],["thalle","do vaar"]]
	for source: String in corpus:
		var prompt := source.to_lower()
		# The spoon, the bell and a head count also say "twice".
		if "low" not in prompt or "twice" not in prompt:
			continue
		at_the_door += 1
		for i in 3:
			var clue: String = corpus[source][i].to_lower()
			for part: String in REQUIRED[i]:
				t.check(part in clue, "a listener can repeat the knock from " + clue + " (" + source + ")")
	t.check(at_the_door >= 11, "keep the knock in speech, reports and answers")
	corpus.merge(CaptionDisplay.Punjabi.SIGNS)
	for line: String in corpus:
		var readings: Array = corpus[line]
		t.same(readings.size(), 3, "three readings for " + line)
		for i in 3:
			var face: Font = CaptionDisplay.Punjabi.FACES[i]
			var missing := ""
			for sign: String in readings[i]:
				if not face.has_char(sign.unicode_at(0)):
					missing += sign
			t.same(missing, "", "the font has every character in " + readings[i])
	_facts()
	_script()
	_paths()
	_letters()


## Every letter and sign that the game writes must be in its own fonts: a browser has no others, and
## shows a box instead.
func _letters() -> void:
	# A string axis which Godot doesn't recognise silently yields the
	# default font. Check the actual widths in the loaded fonts.
	var phrase := "The way from Amritsar to our house in Lahore"
	for faces: Array in [[Lettering.serif(400,0),Lettering.serif(700,0)],[Lettering.sans(400),Lettering.sans(700)]]:
		var light: Font = faces[0]
		var heavy: Font = faces[1]
		t.check(heavy.get_string_size(phrase,HORIZONTAL_ALIGNMENT_LEFT,-1,41).x>light.get_string_size(phrase,HORIZONTAL_ALIGNMENT_LEFT,-1,41).x+10.0,"weight changes the lettering")
	var used := {}
	for folder: String in ["res://scripts", "res://scripts/story", "res://scripts/ui", "res://scripts/core", "res://scripts/intro", "res://scripts/world"]:
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".gd"):
				for line in FileAccess.get_file_as_string(folder.path_join(file)).split("\n"):
					if not line.strip_edges().begins_with("#"):
						for i in line.length():
							used[line[i]] = folder.path_join(file)
	t.check(used.size() > 80, "the letters of %d kinds are collected" % used.size())
	for face: Font in [Lettering.sans(480), Lettering.serif(500, 0)]:
		var missing: Array[String] = []
		for sign: String in used:
			if sign.unicode_at(0) >= 32 and not face.has_char(sign.unicode_at(0)):
				missing.append("%s in %s" % [sign, used[sign]])
		t.same(missing, [] as Array[String], "no sign is missing")


func _ledger() -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/historical_claims.json"))
	if not t.check(data is Dictionary and data.get("claims") is Array, "the ledger can be read"):
		return
	var ids := {}
	var spoken: Array[String] = []
	var day := RegEx.create_from_string("^1947(-(0[1-9]|1[0-2])(-(0[1-9]|[12][0-9]|3[01]))?)?$")
	for c: Dictionary in data["claims"]:
		var id: String = c.get("id", "")
		t.same(c.keys(), ["id", "claim", "date", "used_in", "to_check", "source", "status", "needs_review"], "fields of claim “%s”" % id)
		t.check(id != "" and not ids.has(id), "claim “%s” has a name of its own" % id)
		ids[id] = true
		var status: String = c["status"]
		t.check(status in ["UNVERIFIED","SOURCED","FICTION"],"historical status of " + id)
		t.check(not str(c["claim"]).strip_edges().is_empty() and not c["used_in"].is_empty(),"where the claim appears for " + id)
		if status != "UNVERIFIED":
			t.check(not str(c["source"]).strip_edges().is_empty(),"a named source or fiction credit for " + id)
		# Documentation alone cannot sign off the reconstruction.
		if status == "UNVERIFIED" or c["needs_review"]:
			t.check(is_same(c["needs_review"],true) and not str(c["to_check"]).strip_edges().is_empty(),"an open question for " + id)
		t.check(c["date"] == "" or day.search(c["date"]) != null, "the date of claim “%s”" % id)
		for path: String in c["used_in"]:
			t.check(FileAccess.file_exists("res://" + path), "claim “%s” is used in %s" % [id, path])
		if id.begins_with("caption_"):
			spoken.append(c["claim"])
	var shown: Array[String] = []
	for c: Array in IntroDirector.CAPTIONS:
		shown.append(c[4])
	t.same(spoken, shown, "every caption of the intro is in the ledger, in order")


## Every belief has its parts and an answer in the right chapter.
func _facts() -> void:
	var july := {}
	var august := {}
	for talk: String in Text.TALKS:
		var late := talk in ["doorway", "shutter", "march"]
		for line: Array in Text.TALKS[talk]["lines"]:
			if line.size() > 2:
				t.check(Facts.has(line[2]) and line[3] in Facts.PARTS, "talk “%s” gives away something that exists: %s" % [talk, line])
				var sum := august if late else july
				sum[line[2]] = int(sum.get(line[2], 0)) | int(line[3])
	var morning := {}
	var scenes: Array = MorningText.SCENES.values()
	for talk: Dictionary in MorningText.TALKS.values():
		scenes.append(talk["lines"])
	for scene: Array in scenes:
		for line: Array in scene:
			if line.size() > 2:
				t.check(Facts.has(line[2]) and line[3] in Facts.PARTS, "morning belief: %s" % [line])
				morning[line[2]] = int(morning.get(line[2], 0)) | int(line[3])
	for id: String in Facts.FACTS:
		var f: Dictionary = Facts.FACTS[id]
		for key: String in ["name", "who", "what", "cause", "was"]:
			t.check(str(f.get(key, "")) != "", "“%s” has a %s" % [id, key])
		for month: String in [Facts.JULY, Facts.AUGUST]:
			t.check(f[month]["so"] is bool and str(f[month]["time"]) != "", "“%s” has a time and a truth in %s" % [id, month])
		if id in Facts.OF_THE_MORNING:
			# Reading the board grants cause and time after the caption. The
			# July playthrough checks all three parts by actually reading it.
			var said := Facts.Part.WHAT if id == "train_board" else Facts.ALL
			t.same(int(morning.get(id, 0)), said, "parts spoken on 13 August for “%s”" % id)
			t.check(not july.has(id) and not Text.TOLD.has(id), "“%s” is not known in July" % id)
			t.check(MorningText.STILL_TIED.has(id) and not MorningText.STILL_TIED[id].is_empty(), "answer on 14 August for “%s”" % id)
			continue
		t.same(int(july.get(id, 0)), Facts.ALL, "parts of “%s” that can be heard in July" % id)
		t.check(Text.TOLD.has(id), "Father has an answer to “%s” in July" % id)
	for id: String in ["quiet_door", "dyers_gate", "lamp_man", "noise_passes"]:
		t.same(int(august.get(id, 0)), Facts.ALL, "parts of “%s” that can be heard in August" % id)


func _script() -> void:
	var lines: Array[Array] = []
	for talk: String in Text.TALKS:
		lines.append_array(Text.TALKS[talk]["lines"])
		lines.append_array(Text.TALKS[talk].get("cover", []))
	for id: String in Text.LOOKS:
		lines.append(["narrator", Text.LOOKS[id]])
	for row: String in Text.CARD:
		for id: String in Text.CARD[row]:
			lines.append(["child", Text.CARD[row][id]])
	for part: Dictionary in [Text.SCENES, Text.TOLD, Text.ANSWERS, Text.IN_THE_NIGHT, Text.FOR_GRANDFATHER, Text.SISTER]:
		for key: String in part:
			lines.append_array(part[key])
	for id: String in Text.THINGS:
		lines.append(Text.THINGS[id][1])
		lines.append(Text.LEFT_BEHIND[id])
	for question: String in Text.REPLIES:
		for reply: Array in Text.REPLIES[question]:
			lines.append(["child", reply[1]])
	for id: String in Text.IN_OTHER_WORDS:
		lines.append_array([["child", Text.IN_OTHER_WORDS[id][0]], ["child", Text.IN_OTHER_WORDS[id][1]]])
	lines.append_array([["child", Text.BLANKETS], ["child", Text.TO_HER_FACE]])
	for who: String in Doings.PEOPLE:
		var about: Dictionary = Text.GOODBYES[who]
		lines.append_array(about["asks"] + about["nothing"] + about["half"] + [[who, about["after"]], [who, Text.HOW]])
		for id: String in Text.PASSED_ON[who]:
			lines.append_array(Text.PASSED_ON[who][id][1])
	for who: String in Text.AT_THE_CARTS:
		for what: String in Text.AT_THE_CARTS[who]:
			lines.append_array(Text.AT_THE_CARTS[who][what])
	for id: String in Text.THOUGHTS:
		lines.append(["narrator", Text.THOUGHTS[id]])
	for beat: String in Text.CHATS:
		t.check(beat in Story.BEATS, "small talk belongs to a part of the story: " + beat)
		for role: String in Text.CHATS[beat]:
			for words: String in Text.CHATS[beat][role]:
				lines.append([role, words])
	for replies: Array in Text.AFTER_GAME.values():
		for words: String in replies:
			lines.append(["sister", words])
	var all := ""
	for line in lines:
		if line[0]!="narrator":
			t.check(CaptionDisplay.Punjabi.LINES.has(line[1]),"a reading for "+str(line))
		t.check(Text.NAMES.has(line[0]) and str(line[1]).strip_edges() != "", "somebody says something: %s" % [line])
		t.check(str(line[1]).length() < 150, "short enough for a caption: %s" % line[1])
		_even("%s: “%s”" % [Text.NAMES.get(line[0], ""), line[1]], 27, 1100.0)
		all += str(line[1]) + "\n"
	for id: String in Facts.FACTS:
		all += "\n".join([Facts.FACTS[id]["who"], Facts.FACTS[id]["what"], Facts.FACTS[id]["cause"], Facts.FACTS[id]["was"]]) + "\n"
	for group: Dictionary in [Text.AIMS, Text.PLATES, Text.HINTS, Text.PARTS, Text.NAMES]:
		all += "\n".join(group.values()) + "\n"
	for which: String in Text.ENDINGS:
		all += Text.ENDINGS[which]["title"] + Text.ENDINGS[which]["text"] + "\n"
		_even(Text.ENDINGS[which]["text"], 29, 800.0)
	_even(Text.LAST_WORDS, 29, 800.0)
	for id: String in Text.AFTER_THINGS:
		all += "\n".join(Text.AFTER_THINGS[id].values()) + "\n"
	for who: String in Text.AFTER_PEOPLE:
		for what: String in Text.AFTER_PEOPLE[who]:
			all += "\n".join(Text.AFTER_PEOPLE[who][what].values()) + "\n"
	for id: String in Text.AFTER_CARD:
		all += "\n".join(Text.AFTER_CARD[id].values()) + "\n"
	all += Text.AFTER_GRANDFATHER + Text.AFTER_CLAIM
	all = (all + Text.LAST_WORDS + Text.OTHER_WAYS).to_lower()
	for word: String in NEVER_SAID:
		t.check(RegEx.create_from_string("\\b" + word).search(all) == null, "the story never says “%s”" % word)
	t.same(Text.PARTS.keys(), Story.BEATS as Array, "every part of the story has a name for the cover")
	# Aims, hints and scenes that the code asks for by name.
	var code := FileAccess.get_file_as_string("res://scripts/story/story.gd") + FileAccess.get_file_as_string("res://scripts/story/endings.gd") + FileAccess.get_file_as_string("res://scripts/story/packing.gd") + FileAccess.get_file_as_string("res://scripts/story/seventeenth.gd")
	for ask: Array in [["Text\\.AIMS\\[\"(\\w+)\"", Text.AIMS], ["Text\\.HINTS\\[\"(\\w+)\"", Text.HINTS], ["hint_once\\(\"(\\w+)\"", Text.HINTS], ["Text\\.SCENES\\[\"(\\w+)\"", Text.SCENES]]:
		for found in RegEx.create_from_string(ask[0]).search_all(code):
			t.check(ask[1].has(found.get_string(1)), "the story text has “%s”" % found.get_string(1))


## Broken into lines, a text leaves no word alone on the last line of a paragraph.
func _even(text: String, size: int, widest: float) -> void:
	var face := Lettering.sans(460)
	var wide := Lettering.even_width(text, face, size, widest)
	for paragraph in text.split("\n", false):
		var set_text := TextParagraph.new()
		set_text.add_string(paragraph, face, size)
		set_text.width = wide
		var last := set_text.get_line_range(set_text.get_line_count() - 1)
		if set_text.get_line_count() > 1 and not paragraph.substr(last.x, last.y - last.x).strip_edges().contains(" "):
			t.check(false, "a word stands alone: %s" % paragraph)


## Every file that the code names is there.
func _paths() -> void:
	var name := RegEx.create_from_string("\"(res://[^\"%<>]+\\.[a-z0-9]+)\"")
	var seen := {}
	for file in _files("res://scripts") + _files("res://shaders") + _files("res://scenes"):
		for found in name.search_all(FileAccess.get_file_as_string(file)):
			seen[found.get_string(1)] = file
	t.check(seen.size() > 50, "the search for file names finds them (%d)" % seen.size())
	for path: String in seen:
		t.check(ResourceLoader.exists(path) or FileAccess.file_exists(path), "%s is there, as %s says" % [path, seen[path]])


func _files(folder: String) -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(folder):
		if f.get_extension() in ["gd", "gdshader", "tscn"]:
			out.append(folder + "/" + f)
	for d in DirAccess.get_directories_at(folder):
		out.append_array(_files(folder + "/" + d))
	return out


# ---------------------------------------------------------------- the handkerchief

func knots() -> void:
	var k := Handkerchief.new()
	t.check(not k.tie("quiet_door"), "nothing can be tied that was not heard")
	t.check(not k.hear("no such thing", Facts.Part.WHAT, Facts.JULY), "unknown things are not taken in")
	t.check(k.hear("quiet_door", Facts.Part.WHAT, Facts.JULY), "a part is new the first time")
	t.check(not k.hear("quiet_door", Facts.Part.WHAT, Facts.JULY), "and not the second time")
	t.check(k.knows("quiet_door", Facts.Part.WHAT) and not k.knows("quiet_door", Facts.Part.CAUSE), "only what was heard is known")
	k.put_coins(0)
	t.check(not k.untie(0), "the coins cannot be untied")
	for id: String in ["dyers_gate", "lamp_man", "station_road"]:
		k.hear(id, Facts.Part.WHAT, Facts.JULY)
	t.check(k.tie("quiet_door") and k.tie("dyers_gate") and k.tie("lamp_man"), "three corners are free beside the coins")
	t.check(not k.tie("quiet_door"), "nothing is tied twice")
	t.check(not k.tie("station_road"), "a full handkerchief takes nothing more")
	t.same(k.free_corner(), -1, "free corner")
	k.spend_coins()
	t.check(k.tie("station_road"), "the corner of the coins is free after the shopping")
	t.check(k.untie(k.corner_of("lamp_man")) and k.loose() == (["lamp_man"] as Array[String]), "what is untied stays in mind")
	k.let_time_pass()
	t.check(not k.heard.has("lamp_man") and k.is_tied("quiet_door"), "by August only the knots are left")
	t.check(k.ever.has("lamp_man"), "the last pages still know what was once heard")
	k.hear("quiet_door", Facts.Part.TIME, Facts.JULY)
	t.check(k.hear("quiet_door", Facts.Part.TIME, Facts.AUGUST) and k.month("quiet_door") == Facts.AUGUST, "a newer time replaces an older one")
	# What is said and what is so are two things, and neither hangs on who says it.
	t.check(not Facts.is_so("station_road", Facts.JULY) and Facts.is_so("quiet_door", Facts.AUGUST), "beliefs can be false or true")
	t.same(Facts.count(Facts.ALL), 3, "parts of a belief")


## Hearing the date alone must not put an answer on a knot or in a
## notice. Pick up the rest of the report later, with the cloth open.
func hearing_parts() -> void:
	const Cloth := preload("res://scripts/ui/handkerchief_view.gd")
	const HUD := preload("res://scripts/ui/hud.gd")
	var script := Settings.punjabi
	var notice := HUD.new()
	t.root.add_child(notice)
	for id: String in Facts.FACTS:
		for bits in range(1,8):
			var named := Facts.name_of(id,bits)
			t.check(not named.is_empty() and (named == Facts.name_of(id)) == bool(bits & Facts.Part.WHAT), "no title before the report for " + id)
		for season: String in [Facts.JULY,Facts.AUGUST]:
			for part: int in Facts.PARTS:
				var report := Facts.words(id, part, season)
				t.check(CaptionDisplay.Punjabi.LINES.has(report),"can recall " + report)
	for which in 4:
		Settings.punjabi = which
		var k := Handkerchief.new()
		k.hear("train_lamp",Facts.Part.TIME,Facts.JULY)
		k.hear("train_lamp",Facts.Part.CAUSE,Facts.JULY)
		k.tie("train_lamp")
		var cloth := Cloth.new()
		cloth.knots = k
		t.root.add_child(cloth)
		for full in [false,true]:
			if full:
				k.hear("train_lamp",Facts.Part.WHAT,Facts.JULY)
			notice.show_heard("train_lamp",k.parts("train_lamp"))
			await t.process_frame
			var expected := "Twenty to nine" if full else "The lampman"
			t.same(notice.heard_text,expected,"notification")
			t.same(cloth._marks[0].text,expected,"knot label")
			var side: Array[Node] = cloth._page.find_children("*","Label",true,false)
			var all := ""
			for line: Label in side:
				all += " " + line.text.replace("\n"," ")
			t.check(expected in all and ("twenty to nine" in all.to_lower()) == full,"only heard words in the cloth " + all)
			t.same(cloth._page.find_children("Punjabi","Label",true,false).size(),0 if which==3 else (3 if full else 2),"one reading per known part")
		cloth.queue_free()
		await t.process_frame
	notice.queue_free()
	Settings.punjabi = script
	await t.process_frame


func cloth_layout() -> void:
	const Cloth := preload("res://scripts/ui/handkerchief_view.gd")
	var before := [t.root.size,Lettering.grow,Lettering.corner,Lettering.across,Controls.pad,Settings.punjabi,Settings.text_size]
	Settings.text_size = 1.6
	for screen: Vector2i in [Vector2i(667,331),Vector2i(844,390),Vector2i(750,331),Vector2i(1280,720),Vector2i(1024,768),Vector2i(1720,720)]:
		t.root.size = screen
		var small := screen.x < 1000
		Controls.pad = Controls.TOUCH if small else before[4]
		Lettering.fit_to(t.root,small)
		Lettering.corner = Vector2(201,64)*t.root.get_visible_rect().size / Vector2(screen)
		var k := Handkerchief.new()
		for id: String in Facts.FACTS:
			k.hear(id,Facts.ALL,Facts.JULY)
		for id: String in ["train_lamp","lamp_man","quiet_door","train_late"]:
			k.tie(id)
		var cloth := Cloth.new()
		cloth.knots = k
		cloth.asking = true
		cloth.may_say_nothing = true
		t.root.add_child(cloth)
		for i in 4:
			Settings.punjabi = i
			for id: String in Facts.FACTS:
				cloth._choose(k.corner_of(id) if k.is_tied(id) else id)
				if id == "dyers_gate":
					cloth.tie_or_untie()
					t.check("full" in cloth._note.text and not k.is_tied(id),"a fifth knot must wait")
				for frame in 3:
					await t.process_frame
				var label := "%s reading %s of %s" % [screen,i,id]
				_all_inside(label)
				t.check(cloth._basket.size.y + 1.0 >= cloth._first_row(),"one whole loose memory in " + label)
				t.check(cloth._page.size.x <= cloth._wide + 1.0,"inside the measure in " + label)
				t.check(cloth._side.get_rect().end.y <= cloth._deeds.position.y + 1.0,"buttons free in " + label)
				if id == "dyers_gate":
					cloth.note("")
		cloth.queue_free()
		await t.process_frame
	t.root.size = before[0]
	Lettering.grow = before[1]
	Lettering.corner = before[2]
	Lettering.across = before[3]
	Controls.pad = before[4]
	Settings.punjabi = before[5]
	Settings.text_size = before[6]


# ---------------------------------------------------------------- saving

func keeping() -> void:
	SaveGame.erase()
	t.check(not SaveGame.exists() and SaveGame.read().is_empty(), "no story to begin with")
	t.check(SaveGame.write(night_with(["quiet_door", "lamp_man"])), "a story can be kept")
	t.same(SaveGame.read().get("beat"), "august", "and read back")
	var k := Handkerchief.new()
	t.check(k.from_save(SaveGame.read()["knots"]) and k.is_tied("quiet_door") and k.parts("lamp_man") == Facts.ALL, "with its knots")
	t.check(SaveGame.write(night_with([])) and SaveGame.read()["knots"]["heard"].is_empty(), "a later story replaces it")
	# A staged save is never a playable choice. A completed .new is the
	# most recent copy, even between the two renames of an exchange.
	var discard := FileAccess.open(SaveGame.path+".writing",FileAccess.WRITE)
	discard.store_string(JSON.stringify({"beat":"radio","version":1}))
	discard.close()
	t.same(SaveGame.read().beat,"august","an unfinished write cannot replace the story")
	# Version 1 records have no arbitrary new size cap; retain compatibility.
	var stage := FileAccess.open(SaveGame.path+".new",FileAccess.WRITE)
	stage.store_string(JSON.stringify({"beat":"line","version":1}))
	stage.close()
	t.check(SaveGame.read().beat=="line" and SaveGame.recovered,"the exchange has a verifiable later record")
	t.check(SaveGame.write({"beat":"train"}) and not SaveGame.recovered,"the exchange can be finished")
	var interrupted := FileAccess.open(SaveGame.path,FileAccess.WRITE)
	interrupted.store_string("{")
	interrupted.close()
	t.check(SaveGame.read().beat=="line" and SaveGame.recovered,"a truncated record has the newest safety copy")
	t.check(SaveGame.write({"beat":"bundle"}) and SaveGame.read().beat=="bundle","a rescued game can be saved")
	t.same(SaveGame._read(SaveGame.path+".previous").beat,"line","do not rotate a truncated record over its safety copy")
	SaveGame.erase()
	t.check(not SaveGame.has_files() and not FileAccess.file_exists(SaveGame.path+".writing"),"erasure includes working and rescue copies")
	t.check(not SaveGame.write({"beat":7}),"an invalid checkpoint cannot replace a good one")
	# Broken files are no stories, and no trouble.
	var broken := {
		"empty": "", "half": "{\"version\": 1, \"beat\": \"aug", "a list": "[1, 2]", "a word": "\"august\"", "another version": "{\"version\": 99, \"beat\": \"august\"}",
		"no version": "{\"beat\": \"august\"}", "a number as part": "{\"version\": 1, \"beat\": 7}", "noise": "\u0001\u0002{{{{",
	}
	for what: String in broken:
		# Isolate malformed primary records from valid recovery copies.
		SaveGame.erase()
		var f := FileAccess.open(SaveGame.path, FileAccess.WRITE)
		f.store_string(broken[what])
		f.close()
		t.check(not SaveGame.exists(), "a file with %s counts as no story" % what)
	# A game that was stopped between putting the old file away and naming the new one.
	SaveGame.write(night_with(["quiet_door"]))
	DirAccess.rename_absolute(SaveGame.path, SaveGame.path + ".new")
	t.check(SaveGame.exists() and SaveGame.read()["beat"] == "august", "a story whose file was being exchanged is not lost")
	SaveGame.erase()
	t.check(not SaveGame.exists(), "erased is erased")
	_save_crash_states()
	t.check(not k.from_save("nonsense") and not k.from_save({"corners": 3, "heard": []}), "knots that make no sense are refused")
	k.from_save({"corners": ["coins", "coins", "quiet_door", "ghost", "lamp_man"], "heard": {"quiet_door": {"parts": 255, "month": "never"}, "ghost": {"parts": 7}, "lamp_man": "?"}, "ever": {"quiet_door": "x", "ghost": 7}})
	t.same(k.corners, ["coins", "", "quiet_door", ""] as Array[String], "corners after reading a half-broken file")
	t.check(k.parts("quiet_door") == Facts.ALL and k.heard.size() == 1 and k.ever.size() == 1, "and only what makes sense is kept")
	# A complete-looking file can still have a broken chapter.
	await start_game(night_with(["quiet_door"]))
	SaveGame.write({"beat":"crossing","journey":{"route":42}})
	main._close_cover()
	main._show_cover()
	t.check(main.cover.can_continue and main.cover.kept_words.begins_with("Recovered"),"label a rescued story on the cover")
	main._go_on()
	await robot.rest(.4)
	t.check(main.story.beat=="august" and main.story.knots.is_tied("quiet_door"),"recovery uses the last playable story")
	t.same(SaveGame._read(SaveGame.path+".previous").beat,"august","a broken route has not replaced the good copy")
	# The same with two broken ones, both newer than the good one.
	SaveGame.erase()
	var good := night_with(["quiet_door"])
	good["version"] = 1
	for pair: Array in [["", {"beat": "crossing", "journey": {"route": 42}, "version": 1}], [".new", {"beat": "passage", "journey": {"route": 43}, "version": 1}], [".previous", good]]:
		var record := FileAccess.open(SaveGame.path + pair[0], FileAccess.WRITE)
		record.store_string(JSON.stringify(pair[1]))
		record.close()
	t.check(SaveGame.read(Story.playable).get("beat") == "august" and SaveGame.recovered, "two broken chapters, and the good one behind them is found")
	t.check(SaveGame.write({"beat": "line"}), "the story goes on from there")
	t.same([SaveGame._read(SaveGame.path).beat, SaveGame._read(SaveGame.path + ".previous").beat, FileAccess.file_exists(SaveGame.path + ".new")], ["line", "august", false], "no broken chapter became the safety copy")
	await start_game({"beat":"line","way":"door"})
	t.check(main.cover.can_continue,"the story is there when the cover opens")
	SaveGame.erase()
	main._go_on()
	await robot.rest(.3)
	t.check(main.at==COVER and not main.cover.can_continue and not SaveGame.has_files(),"continue never starts a new game on a vanished record")
	# The game itself takes a strange file for no story, too.
	await start_game()
	# The writer now correctly rejects unknown chapters. Inject the damaged
	# legacy checkpoint directly so we still exercise the real cover prompt.
	_save_record("", "unknown", 1, "nowhere")
	var damaged := FileAccess.get_file_as_string(SaveGame.path)
	main._close_cover()
	main._show_cover()
	t.check(not main.cover.can_continue and main.cover.unreadable, "an unknown part is not offered on the cover")
	main.cover._begin.pressed.emit()
	t.check(not main.cover.leaving and FileAccess.get_file_as_string(SaveGame.path) == damaged, "a damaged slot also needs a deliberate second choice before starting over")
	t.check(not main.story.restore({"beat": "nowhere"}) and not main.story.restore({}), "and cannot be restored")
	# 17 August is kept with the night before it, and nonsense in it does no harm.
	var line := {"beat": "line", "way": "gate", "answered": ["he_stays", "ghost", 4], "night": night_with(["quiet_door"])}
	t.check(main.story.restore(line) and main.story.way == "gate" and main.story.grandfather_settled() and main.story._night["beat"] == "august", "17 August is taken up again")
	t.check(main.story.restore({"beat": "line", "way": 7, "answered": "x", "night": []}) and main.story.way == "" and main.story._night.is_empty(), "and without what makes no sense")
	main.story._answered.clear()
	main.story.recall_endings(["door", "door", 5, "nothing"])
	t.same(main.story.seen, ["door"] as Array[String], "ways through the night that are remembered")
	await end_game()
	# Settings.
	Settings.tap_listen = true
	Settings.volume = 0.35
	Settings.text_size = 1.3
	Settings.picture = 1
	Settings.save_all()
	Settings.tap_listen = false
	Settings.volume = 1.0
	Settings.text_size = 1.0
	Settings.picture = 0
	Settings.load_all()
	t.check(is_equal_approx(Settings.volume, 0.35) and is_equal_approx(Settings.text_size, 1.3) and Settings.picture == 1, "settings are kept")
	t.check(Settings.tap_listen, "listening preference survives restart")
	var wrong := ConfigFile.new()
	wrong.set_value("sound", "volume", "loud")
	wrong.set_value("view", "view_angle", 900.0)
	wrong.set_value("view", "picture", -4)
	wrong.save(Settings.path)
	Settings.load_all()
	t.check(not Settings.tap_listen, "older settings retain hold-to-listen")
	t.check(is_equal_approx(Settings.volume, 0.35) and Settings.view_angle <= 85.0 and Settings.picture == 0, "settings that make no sense do no harm")
	Settings.volume = 0.85
	Settings.text_size = 1.0
	Settings.view_angle = 62.0
	_lighter()


## Explicit cleanup keeps fixtures independent even on a baseline that does not know recovery files.
func _clear_save_fixture() -> void:
	for suffix: String in ["", ".new", ".previous", ".writing"]:
		if FileAccess.file_exists(SaveGame.path + suffix):
			DirAccess.remove_absolute(SaveGame.path + suffix)


func _save_record(suffix: String, marker: String, version: Variant = 1, beat: String = "august") -> void:
	var raw := "{" if marker == "corrupt" else JSON.stringify({"version": version, "beat": beat, "marker": marker})
	var f := FileAccess.open(SaveGame.path + suffix, FileAccess.WRITE)
	f.store_string(raw)
	f.close()


func _save_crash_states() -> void:
	# Exhaust all missing/corrupt/valid combinations of the published records.
	# A complete staging record is still uncommitted, so it must never win.
	for fresh: int in range(3):
		for primary: int in range(3):
			for previous: int in range(3):
				_clear_save_fixture()
				for pair: Array in [[fresh, ".new", "fresh"], [primary, "", "primary"], [previous, ".previous", "previous"]]:
					if pair[0] != 0:
						_save_record(pair[1], "corrupt" if pair[0] == 1 else pair[2])
				_save_record(".writing", "unpublished")
				var expected := "fresh" if fresh == 2 else ("primary" if primary == 2 else ("previous" if previous == 2 else ""))
				t.same(SaveGame.read().get("marker", ""), expected, "crash recovery: new=%d primary=%d previous=%d" % [fresh, primary, previous])
	_clear_save_fixture()
	_save_record("", "old")
	_save_record(".new", "rescued")
	t.check(SaveGame.write({"beat": "august", "marker": "next"}), "write after recovering completed .new")
	t.same(SaveGame.read().get("marker", ""), "next", "new checkpoint is current")
	_save_record("", "corrupt")
	t.same(SaveGame.read().get("marker", ""), "rescued", "newest recovered record remains as backup")
	t.check(SaveGame.write({"beat": "august", "marker": "after"}), "can write after corrupt primary")
	_save_record("", "corrupt")
	t.same(SaveGame.read().get("marker", ""), "rescued", "corrupt primary did not overwrite readable backup")
	_clear_save_fixture()
	_save_record("", "prior")
	# Fail the exchange after .new is published: a reader must recover the new
	# checkpoint, and the next write must preserve it before recycling .new.
	t.check(DirAccess.make_dir_absolute(SaveGame.path + ".previous") == OK, "block backup rotation")
	t.check(not SaveGame.write({"beat": "august", "marker": "interrupted"}), "failed backup rotation is reported")
	t.same(SaveGame.read().get("marker", ""), "interrupted", "published checkpoint survives failed rotation")
	DirAccess.remove_absolute(SaveGame.path + ".previous")
	t.check(SaveGame.write({"beat": "august", "marker": "last"}), "exchange can resume after rotation failure")
	_save_record("", "corrupt")
	t.same(SaveGame.read().get("marker", ""), "interrupted", "resumed exchange protects interrupted record")
	_clear_save_fixture()
	_save_record("", "valid")
	_save_record(".new", "wrong_version", 1.5)
	t.same(SaveGame.read().get("marker", ""), "valid", "fractional version is rejected")
	_save_record(".new", "empty_beat", 1, "")
	t.same(SaveGame.read().get("marker", ""), "valid", "empty beat is rejected")
	_save_record(".new", "unknown_beat", 1, "nowhere")
	t.same(SaveGame.read().get("marker", ""), "valid", "unplayable chapter does not hide a valid checkpoint")
	t.check(not SaveGame.write({"beat": ""}), "invalid write is rejected")
	t.same(SaveGame.read().get("marker", ""), "valid", "invalid write preserves current checkpoint")
	# Force staging open to fail without touching existing records.
	t.check(DirAccess.make_dir_absolute(SaveGame.path + ".writing") == OK, "block staging path")
	t.check(not SaveGame.write({"beat": "august", "marker": "not_written"}), "failed staging write is reported")
	t.same(SaveGame.read().get("marker", ""), "valid", "failed staging preserves current checkpoint")
	DirAccess.remove_absolute(SaveGame.path + ".writing")
	_save_record(".previous", "backup")
	_save_record(".writing", "unpublished")
	SaveGame.erase()
	for suffix: String in ["", ".new", ".previous", ".writing"]:
		t.check(not FileAccess.file_exists(SaveGame.path + suffix), "erase removes checkpoint recovery file " + suffix)
	_clear_save_fixture()


## A slow computer gets a lighter picture, but not at the first hitch, and not against the player's will.
func _lighter() -> void:
	var watch := FrameWatch.new()
	var after := func(pictures: int, seconds: int) -> int:
		for i in seconds:
			if watch.weigh(1.0, pictures):
				Settings.go_lighter()
		return Settings.picture
	var steps := Settings.SHARES.size() - 1
	Settings.picture = 0
	Settings.extra = 0
	Settings.picture_chosen = false
	t.same(after.call(60, 60), 0, "picture after a minute at 60 a second")
	t.same(after.call(30, 60), 0, "picture after a minute at 30 a second")
	t.same(after.call(4, 3), 0, "picture after a hitch of three seconds")
	t.same(after.call(60, 1), 0, "picture when it runs again")
	t.same(after.call(15, 5), 1, "picture after five slow seconds")
	t.same(after.call(15, 5), 1, "picture while the computer settles in")
	t.same(after.call(15, 5), 2, "picture if it is still too slow")
	t.check(Settings.can_go_lighter(), "then it can still be drawn with fewer points")
	t.same(after.call(5, 60), 2, "picture when there is nothing lighter")
	t.check(not Settings.can_go_lighter() and Settings.extra in range(1, steps + 1), "and no fewer points: %d steps" % Settings.extra)
	Settings.extra = 0
	Settings.picture = 0
	Settings.picture_chosen = true
	t.same(after.call(5, 60), 0, "a picture that the player has chosen")
	Settings.picture_chosen = false
	for viewport: Vector2i in [Vector2i(1688,780), Vector2i(780,1688)]:
		t.near(Settings.web_scale(viewport, 1.0) * 1688, 640.0, 0.01, "same initial WebGL budget on rotation")
		Settings.picture_chosen = true
		for level in 3:
			Settings.picture = level
			t.near(Settings.web_scale(viewport, 1.0) * 1688, 1280.0 - level * 320.0, 0.01, "explicit web quality")
		Settings.picture_chosen = false
	Settings.picture = 0
	t.same(Settings.web_scale(Vector2i(480,320), 0.8), 0.8, "small canvas is never upscaled")
	var large := Vector2i(1920,1080)
	watch.free()
	watch = FrameWatch.new()
	var run := func(fps: int, seconds: int) -> int:
		for i in seconds:
			if not watch.fit_canvas(1.0, fps, large):
				watch.weigh(1.0, fps)
		return roundi(Settings.web_scale(large, 1.0) * large.x)
	t.same(run.call(60, 5), 640, "wait for a steady stream of real frames")
	t.same(run.call(60, 1), 960, "use the first increase on a fast desktop")
	t.same(run.call(60, 4), 1280, "try the full frame after settling")
	t.same(run.call(18, 2), 1280, "a brief hitch after a change is harmless")
	t.same(run.call(18, 1), 960, "stop if it costs too much")
	t.same(run.call(60, 30), 960, "do not oscillate")
	t.same(run.call(19, 2), 640, "fall all the way back if necessary")
	Settings.extra = 1
	t.same(run.call(60, 10), 528, "a genuinely smaller safety step at 1080p")
	Settings.extra = 0
	Settings.picture_chosen = true
	Settings.picture = 0
	t.same(run.call(5, 20), 1280, "manual quality wins")
	Settings.picture_chosen = false
	watch.free()


# ---------------------------------------------------------------- the world

func world() -> void:
	await start_game()
	await jump("errand_out")
	var child: Player = main.player
	t.near(child.eyes().y - child.global_position.y, 1.40, 0.01, "eyes standing")
	robot.press(KEY_CTRL)
	await robot.rest(1.2)
	t.near(child.eyes().y - child.global_position.y, 0.90, 0.01, "eyes crouched with Ctrl")
	robot.release(KEY_CTRL)
	await robot.rest(1.2)
	await robot.tap(KEY_C)
	await robot.rest(1.2)
	t.near(child.eyes().y - child.global_position.y, 0.90, 0.01, "eyes crouched with C")
	await robot.tap(KEY_C)
	await robot.rest(1.2)
	t.near(child.eyes().y - child.global_position.y, 1.40, 0.01, "eyes standing again")
	var view := Vector2(child.yaw, child.pitch)
	await robot.tap(KEY_I)
	await robot.tap(KEY_J)
	var lift := child.pitch - view.y
	t.check(lift > 0.0 and lift < 0.08 and angle_difference(view.x, child.yaw) > 0.0, "a small correction up and left with I and J")
	await robot.tap(KEY_K)
	await robot.tap(KEY_L)
	await robot.rest(0.15)
	t.near(child.pitch, view.y, 0.001, "K cancels the same tap up")
	t.near(angle_difference(view.x, child.yaw), 0.0, 0.001, "L cancels the same tap left with no drift")
	robot.press(KEY_L)
	await robot.rest(0.65)
	robot.release(KEY_L)
	t.check(angle_difference(view.x, child.yaw) < -0.80, "a sustained turn is faster")
	child.yaw = view.x
	t.near(await _speed([KEY_W]), 2.4, 0.06, "walking")
	t.near(await _speed([KEY_W, KEY_SHIFT]), 3.6, 0.08, "hurrying")
	t.near(await _speed([KEY_W, KEY_D], -7.7), 2.4, 0.06, "walking aslant")
	child.place(Vector3(-6.4, Lane.GROUND, 0.0), 0.0)
	await robot.rest(0.5)
	var ground := child.global_position.y
	var highest := ground
	robot.press(KEY_SPACE)
	for i in 40:
		await robot.step()
		highest = maxf(highest, child.global_position.y)
	robot.release(KEY_SPACE)
	t.near(highest, ground, 0.02, "there is no jump")
	_measures()
	var pieces: int = main.stage.find_children("*", "MeshInstance3D", true, false).size()
	t.check(pieces < 400 if Gather.wanted() else pieces > 500, "pieces that the world is drawn with: %d" % pieces)
	await _reach("errand_out", false)
	await _reach("august", true)
	await _previews()
	await _details()


## Metres per second along the lane while these keys are held.
func _speed(keys: Array, x := -6.4) -> float:
	main.player.place(Vector3(x, Lane.GROUND, 2.0), 0.0)
	await robot.rest(0.3)
	for key: Key in keys:
		robot.press(key)
	await robot.rest(0.5)
	var from := robot.at()
	await robot.rest(0.5)
	var far := Vector2(robot.at().x - from.x, robot.at().z - from.z).length() / 0.5
	for key: Key in keys:
		robot.release(key)
	await robot.rest(0.3)
	return far


func _ray(from: Vector3, to: Vector3, layers := Solid.Layer.WORLD) -> Dictionary:
	return main.stage.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, layers))


func _far(from: Vector3, way: Vector3) -> float:
	var hit := _ray(from, from + way * 60.0)
	return from.distance_to(hit["position"]) if not hit.is_empty() else INF


func _measures() -> void:
	var middle := Vector3(0.3, 2.3, 0.3)
	t.near(_far(middle, Vector3.LEFT) + _far(middle, Vector3.RIGHT), 9.0, 0.5, "the courtyard from west to east")
	t.near(_far(middle, Vector3.FORWARD) + _far(middle, Vector3.BACK), 9.0, 0.5, "the courtyard from north to south")
	var narrow := Vector3(-6.4, 1.9, -6.0)
	t.near(_far(narrow, Vector3.LEFT) + _far(narrow, Vector3.RIGHT), 3.0, 0.7, "width of the lane")
	var length := (Lane.SOUTH_GATE.z - Lane.COUNTER.z) + (Lane.COUNTER.x - Lane.SOUTH_GATE.x)
	t.near(length, 33.0, 5.0, "length of the lane round its corner")
	var counter := _ray(Lane.COUNTER + Vector3(0.3, 0.5, 0), Lane.COUNTER + Vector3(0.3, -0.5, 0))
	t.check(not counter.is_empty(), "the shop has a counter")
	if not counter.is_empty():
		t.near(counter["position"].y, 1.18, 0.02, "height of the counter")
	var somebody: Person = main.story.person("father")
	for figure: String in ["father", "mother", "aunt", "keeper", "lampman", "reader"]:
		somebody.wear(figure)
		var top := 0.0
		for part: MeshInstance3D in somebody._holder.find_children("*", "MeshInstance3D", true, false):
			top = maxf(top, (part.global_transform * part.get_aabb()).end.y - somebody.global_position.y)
		t.near(top, 1.72, 0.05, "“%s” from the ground to the top of the turban or shawl" % figure)
		t.near(somebody.eye, 1.60, 0.03, "eyes of “%s”" % figure)
	somebody.wear("father")


## Finds every place that the child can get to, and that none of them is outside.
func _reach(beat: String, gate_open: bool) -> void:
	main.jump_to(beat)
	await robot.rest(0.2)
	main.stage.lane.home_door.swing(true, 0.0)
	main.stage.lane.dyers_gate.swing(gate_open, 0.0)
	main.stage.lane.neighbour_door.swing(gate_open, 0.0)
	await robot.rest(0.2)
	var space: PhysicsDirectSpaceState3D = main.stage.get_world_3d().direct_space_state
	var body := CapsuleShape3D.new()
	body.radius = Player.RADIUS
	body.height = 1.1
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = body
	ask.collision_mask = Solid.Layer.WORLD | Solid.Layer.EDGE
	const STEP := 0.2
	var start := Vector2i(roundi(main.player.position.x / STEP), roundi(main.player.position.z / STEP))
	var open: Array[Vector2i] = [start]
	var been := {start: true}
	var area := Rect2(Vector2(start) * STEP, Vector2.ZERO)
	var holes := 0
	while not open.is_empty() and been.size() < 60000:
		var at: Vector2i = open.pop_back()
		var spot := Vector2(at) * STEP
		area = area.expand(spot)
		var floor_hit := _ray(Vector3(spot.x, 0.6, spot.y), Vector3(spot.x, -1.5, spot.y))
		if floor_hit.is_empty() or absf(floor_hit["position"].y) > 0.75:
			holes += 1
		for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := at + way
			if been.has(next):
				continue
			ask.transform = Transform3D(Basis.IDENTITY, Vector3(next.x * STEP, 0.22 + 0.55, next.y * STEP))
			if space.intersect_shape(ask, 1).is_empty():
				been[next] = true
				open.append(next)
	t.note("%s: %.0f m² to walk on, x %.1f to %.1f, z %.1f to %.1f" % [beat, been.size() * STEP * STEP, area.position.x, area.end.x, area.position.y, area.end.y])
	t.same(holes, 0, "%s: places without ground" % beat)
	t.check(area.position.x > -13.5 and area.end.x < 32.0 and area.position.y > -33.0 and area.end.y < 11.0, "%s: no way out of the world" % beat)
	var want: Array[Vector3] = [Vector3(0, 0, 2), Vector3(-6.4, 0, 6.0), Vector3(-6.4, 0, -9.0), Vector3(6.6, 0, -12.6), Vector3(-7.4, 0, 1.4)]
	if gate_open:
		want.append_array([Vector3(-9.6, 0, 4.2), Vector3(-1.8, 0, -15.4), Vector3(8.6, 0, -23.0), Vector3(18.0, 0, -20.6)])
	else:
		t.check(area.position.y > -15.5, "%s: the barred gate holds" % beat)
	for p in want:
		var cell := Vector2i(roundi(p.x / STEP), roundi(p.z / STEP))
		t.check(been.has(cell), "%s: the child can get to (%.1f, %.1f)" % [beat, p.x, p.z])


## F9 swaps July's things for August's. Wherever the child stands then, it can walk away.
func _previews() -> void:
	main.jump_to("errand_out")
	await robot.rest(0.2)
	for at: Vector2 in [Vector2(-3.4, 1.9), Vector2(-2.7, 2.1), Vector2(-3.6, 2.3), Vector2(-1.0, 2.1)]:
		main.player.place(Vector3(at.x, 0.0, at.y), 180.0)
		await robot.rest(0.2)
		await robot.tap(KEY_F9)
		await robot.rest(0.4)
		var freed := false
		for turn in 8:
			main.player.yaw = turn * PI / 4.0
			var from := robot.at()
			robot.press(KEY_W)
			await robot.rest(0.6)
			robot.release(KEY_W)
			freed = freed or from.distance_to(robot.at()) > 0.5
		t.check(freed, "after F9 the child can walk away from (%.1f, %.1f)" % [at.x, at.y])
		await robot.tap(KEY_F9)
		await robot.rest(0.1)
	t.same(main.stage.season.look, "july", "F9 twice leads back to July")


## What only makes the world look lived in: it is there in its month and hour, and minds its own business.
func _details() -> void:
	var detail: Node3D = main.stage.get_node("Detail")
	for kind: String in ["trodden", "swept", "open_ground", "drain_water", "painted", "lattice", "beast", "wings", "tufts", "awning",
			"line_cloth", "line_print", "line_print_dark", "line_stripes", "glass"] + Looks.SURFACES.keys():
		var m := Looks.of(kind) as ShaderMaterial
		t.check(m != null and m.shader != null, "there is a material “%s”" % kind)
		for one: Dictionary in m.shader.get_shader_uniform_list():
			if one["name"] == "noise_tex" or String(one["name"]).ends_with("_normal"):
				t.check(m.get_shader_parameter(one["name"]) != null, "“%s” has its picture %s" % [kind, one["name"]])
	for piece: GeometryInstance3D in main.stage.find_children("*", "GeometryInstance3D", true, false):
		if piece is MeshInstance3D and (piece as MeshInstance3D).mesh == null:
			t.check(false, "%s has nothing to show" % main.stage.get_path_to(piece))
	var animals: Node3D = main.stage.get_node("Animals")
	await jump("errand_out")
	await robot.rest(0.5)
	t.check((animals.get_node("InJuly") as Node3D).visible, "in July there are hens in the lane")
	var goat: Vector3 = Vector3(-7.30, 0.2, -12.55)
	t.check(not _ray(goat + Vector3(1.5, 0, 0), goat, Solid.Layer.EDGE).is_empty(), "nobody walks through the goat")
	t.check(not (main.stage.get_node("Air/Ash") as Node3D).visible, "no ash in July")
	# Sparrows fly up in front of a child and come down again behind it.
	var bird: Dictionary = {}
	for one: Dictionary in animals._sparrows:
		if one["home"].distance_to(Vector3(-6.75, Lane.GROUND, -7.6)) < 1.5:
			bird = one
	main.player.place(Vector3(-6.4, Lane.GROUND, -2.0), 0.0)
	await robot.rest(6.0)
	t.near(bird["bird"].position.y, bird["home"].y, 0.05, "a sparrow on the ground")
	main.player.place(Vector3(bird["home"].x, Lane.GROUND, bird["home"].z + 0.6), 0.0)
	await robot.rest(3.0)
	t.check(bird["bird"].position.distance_to(bird["up"]) < 0.05, "it sits on the wall while somebody stands there")
	main.player.place(Vector3(-6.4, Lane.GROUND, -1.0), 0.0)
	await robot.rest(8.0)
	t.near(bird["bird"].position.y, bird["home"].y, 0.05, "and is down again when they have gone")
	await jump("august")
	await robot.rest(0.5)
	t.check(not (animals.get_node("InJuly") as Node3D).visible, "on 14 August the hens are gone")
	t.check(_ray(goat + Vector3(1.5, 0, 0), goat, Solid.Layer.EDGE).is_empty(), "and nothing is left where the goat stood")
	t.check((main.stage.get_node("Air/Ash") as Node3D).visible, "ash comes down on 14 August")
	var picture := Settings.picture
	Settings.picture = Settings.LIGHTEST
	await robot.rest(0.5)
	t.check(not (main.stage.get_node("Air/Dust") as Node3D).visible and not (detail.get_node("Stones") as Node3D).visible, "the lightest picture leaves the finest things out")
	var with_shadow := func(part: GeometryInstance3D) -> bool: return part.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.check(not t.get_nodes_in_group(Craft.SMALL).any(with_shadow), "and the shadows of small things")
	Settings.picture = 0
	await robot.rest(0.5)
	t.check(t.get_nodes_in_group(Craft.SMALL).all(with_shadow), "which are back in the finest")
	Settings.picture = picture


# ---------------------------------------------------------------- overhearing

func radio() -> void:
	await start_game()
	await jump("radio")
	var story: Story = main.story
	await robot.rest(0.1)
	var radio_at_start: float = main.audio.radio
	main.player.place(Vector3(3.5, 0.0, -0.62), -90.0)
	await robot.rest(0.1)
	t.check(main.audio.radio > radio_at_start and main.audio.courtyard == 1.0, "the dial grows clearer as we approach")
	await jump("radio")
	story = main.story
	await plays.first_tea()
	await robot.until(func() -> bool: return main.hud.hint_text.contains("Ctrl"), 90.0, "the sister invites the child to hide")
	var sister := story.person("sister")
	t.check(sister.facing().dot(sister.global_position.direction_to(main.player.global_position)) > 0.9, "the sister looks towards the child")
	robot.press(KEY_CTRL)
	await robot.until(func() -> bool: return main.hud.spoken.contains("two pairs of feet"), 10.0, "Grandfather plays along")
	t.check(sister.gaze == story.person("grandfather"), "she listens to Grandfather first")
	await robot.until(func() -> bool: return sister._expression.x > 0.89, 4.0, "the shared smile")
	t.check(sister.gaze == main.player and sister.facing().dot(sister.global_position.direction_to(main.player.global_position)) > 0.95, "she shares the joke with the child")
	robot.release(KEY_CTRL)

	sister.phrase("Is it a noise, or is it people?", 2.0)
	sister._process(0.5)
	t.check(sister._expression.y > 0.7 and sister._expression.x < 0, "fear")
	sister.phrase("", 0.0)
	sister._process(0.5)
	t.check(sister._expression == Vector3.ZERO, "skip clears expression")
	await _behind_the_washing()
	await _coins_in_the_corner()
	await _first_customer()


func _behind_the_washing() -> void:
	await jump("whisper")
	var stage: Story.LahoreStage = main.stage
	var sheet := stage.door_sheet
	var ordinary := sheet.material_override
	await robot.go([Vector2(0.88, 1.70), Vector2(-3.0, 1.70)])
	await robot.tap(KEY_C)
	if not await robot.until(func() -> bool: return main.hud.prompt_text.contains("listen"), 40.0, "the whisper through cotton"):
		return
	var shadow: Story.BehindTheSheet = main.story._through_linen
	t.check(sheet.material_override == ordinary and shadow.render_target_update_mode == SubViewport.UPDATE_DISABLED,
			"the extra camera is idle until the child listens")
	robot.face(main.story.person("mother").eyes())
	robot.press(KEY_E)
	await robot.rest(1.3)
	t.check(sheet.material_override != ordinary and shadow._strength > 0.95, "the two visitors appear in the weave")
	t.check(main.hud._aim_box.self_modulate.a < 0.02, "the invitation fades when we have found them")
	t.check(main.story.talks[0].times_hushed == 0 and main.story.talks[0].listening, "the sheet still hides the child")
	robot.release(KEY_E)
	await robot.rest(1.4)
	t.check(sheet.material_override == ordinary and shadow.render_target_update_mode == SubViewport.UPDATE_DISABLED,
			"letting go restores the same sheet and retires the second view")
	t.check(main.hud._aim_box.self_modulate.a == 1.0, "the invitation comes back")
	robot.press(KEY_E)
	await robot.rest(1.3)
	robot.release(KEY_E)
	await jump("handkerchief")
	t.check(not is_instance_valid(shadow) and sheet.material_override == ordinary, "a chapter change cannot leave figures behind")


func _coins_in_the_corner() -> void:
	await jump("handkerchief")
	await robot.go([Vector2(-2.63, 2.94)])
	if not await robot.until(func() -> bool: return main.story.speaking, 4.0, "Mother has her errand"):
		return
	await robot.rest(1.93)
	var piece := main.story.get_node_or_null("TheHeavyCorner") as Story.CoinCorner
	if not t.check(is_instance_valid(piece) and piece.visible, "Kiran feels the knot as Mother names it"):
		return
	var eye: Camera3D = main.player.camera
	var seen := eye.to_local(piece.global_position)
	t.check(seen.x < -0.02 and seen.z < -0.17 and seen.z > -0.5, "a child's reach, clear of Mother's face")
	t.same(main.hud.aim_text, "", "Kiran is already with Mother")
	await robot.tap(KEY_ESCAPE)
	var when := piece._clock
	await robot.rest(0.4)
	t.check(t.paused and piece._clock == when, "the hand waits for the child to return")
	await robot.tap(KEY_ESCAPE)
	for i in 3:
		await robot.rest(0.5)
		await robot.tap(KEY_E)
	await robot.rest(0.2)
	t.check(not is_instance_valid(piece) and main.player.can_move, "moving on quickly clears the cloth and gives back control")
	t.same(main.story.knots.corners.count(Handkerchief.COINS), 1, "even a hurried handover gives one knot")
	await robot.tap(KEY_TAB)
	t.check(main.story.kerchief != null, "opening the cloth after the last word still works")
	await robot.tap(KEY_TAB)


func _first_customer() -> void:
	await start_game()
	await jump("radio")
	var family: Story = main.story
	main.player.place(Vector3(2.0, 0.0, 1.1), 0.0)
	t.same(main.hud.hint_text, Text.HINTS.walk, "help on the approach")
	await robot.use("shop_game")
	await robot.rest(1.1)
	t.check(main.hud.hint_text == "" and main.hud.aim_text == "" and main.hud._plate_age < 0.0,
			"room for the shopkeeper as soon as we sit with her")
	await robot.until(func() -> bool: return main.hud.aim_text.contains("Who pays"), 30.0, "the first cup is ready")
	# A step beyond Mother's reach, with Grandfather much nearer and still in view.
	main.player.place(Vector3(2.51, 0.0, 0.14), -45.9, 5.6)
	await robot.rest(0.2)
	t.same(main.hud.prompt_text, "Step closer to Mother", "a near miss is not a different customer")
	main._pause()
	var near_mother := SaveGame.read()
	main._resume()
	t.same(near_mother.get("counter", {}).get("step"), "serve", "pause keeps the invitation even before the first pour")
	robot.press(KEY_E)
	await robot.rest(0.75)
	main.player.place(Vector3(2.50, 0.0, -0.22), -45.9, 5.6)
	await robot.rest(0.75)
	t.check(family.doings.tea.is_empty() and family._held_on == null, "walking into reach cannot spend an old hold")
	robot.release(KEY_E)
	for who: String in ["Grandfather", "Father", "Mother"]:
		robot.face(family.person(who.to_lower()).eyes())
		await robot.rest(0.2)
		t.same(main.hud.prompt_text, "Hold E: pour tea for " + who, "offer the cup to " + who)
	await robot.use("serve_mother")
	await robot.until(func() -> bool: return family.doings.tea.size() == 1, 2.0, "Mother takes the cup")
	t.same(family.doings.tea, ["mother"], "only the intended promise is recorded")
	t.same(main.hud.aim_text, "", "a served customer is free to answer")
	main._leave()
	await robot.rest(0.3)
	main._go_on()
	await robot.rest(0.4)
	t.check(main.hud.hint_text == "" and main.hud._plate_age < 0.0, "the tutorial stays off on Continue")
	t.same(main.story.doings.tea, ["mother"], "the served cup survives the reload")
	t.check("How much?" in main.hud.spoken, "an interrupted first promise survives the pour")
	await robot.until(func() -> bool: return "One story" in main.hud.spoken, 8.0, "the price of Mother's cup")
	await _counter_saves(near_mother)


func _counter_saves(first: Dictionary) -> void:
	await _continue(first)
	await robot.rest(1.2)
	t.check(main.player.position.distance_to(Vector3(2.51, 0, 0.14)) < 0.03 and
			main.hud.prompt_text == "Step closer to Mother", "same place, view and cup on Continue")
	t.same(main.story.doings.tea.size(), 0, "no phantom payment for resuming the first cup")
	var asking := first.duplicate(true)
	asking.doings.tea = ["mother", "grandfather", "father"]
	asking.counter.step = "question"
	asking.counter.child[5] = true
	await _continue(asking)
	t.check(main.story.choosing() and main.player.crouching, "the unanswered tap and low point of view both return")
	await plays.answer("three")
	t.same(main.story.doings.tap, "three", "the shopkeeper heard the reply")
	var kept_signal := SaveGame.read()
	t.same(kept_signal.get("counter", {}).get("step"), "signal", "keep a signal interrupted before the last knock")
	await _continue(kept_signal)
	await robot.until(func() -> bool: return "even if it's dark" in main.hud.spoken, 10.0, "the sister hears the saved signal")
	t.check(main.story.doings.tap == "three" and not main.story.choosing(), "never ask twice")
	t.same(main.sounds.played.count("cup_nail"), 3, "the saved signal has three distinct contacts on the empty cup")
	var previous := first.duplicate(true)
	previous.erase("counter")
	await _continue(previous)
	t.check(main.hud.aim_text.contains("play shop"), "an older July save still starts at the invitation")
	for invalid: Array in [[0,0,30,0,0,false], [-0.15,0,-3.55,0,0,false], [1,0,1,"left",0,true]]:
		var broken := first.duplicate(true)
		broken.counter = {"child": invalid, "step": [] if invalid[5] else "promise"}
		await _continue(broken)
		t.check(main.player.position.distance_to(Story.Places.CHILD.radio[0]) < 0.05 and
				main.story.counter_step == "", "ignore an impossible spot or an unearned promise")


func talk() -> void:
	await start_game()
	await jump("errand_out")
	var story: Story = main.story
	var t_shelter: Conversation = story.talks[0]
	# E means whoever the child can see, not whoever stands behind it.
	await robot.until(func() -> bool: return not story.speaking, 30.0, "Mother's errand")
	var beside: Vector3 = story.person("mother").position + Vector3(0, 0, -0.5)
	main.player.place(beside, 180.0)
	await robot.rest(0.2)
	t.same(main.hud.prompt_text, "E: talk to Mother", "face to face")
	main.player.place(beside, 0.0)
	await robot.rest(0.2)
	t.check(not main.hud.prompt_text.contains("Mother"), "back to back: “%s”" % main.hud.prompt_text)
	# In plain view they say something harmless and wait.
	main.player.place(Vector3(-7.9, Lane.GROUND, -1.6), 90.0)
	robot.press(KEY_E)
	await robot.until(func() -> bool: return t_shelter.state == Conversation.HUSHED, 6.0, "people falling silent in front of a child")
	await robot.rest(6.0)
	t.check(not story.knots.heard.has("line_known") and not story.knots.heard.has("station_road"), "nothing is given away to somebody who can be seen")
	t.same(t_shelter.state, Conversation.HUSHED, "they stay silent while the child stands there")
	var interrupted := JSON.parse_string(JSON.stringify(t_shelter.snapshot())) as Dictionary
	var test_talk := Conversation.new()
	test_talk.lines = t_shelter.lines
	test_talk.take_up(interrupted)
	t.check(test_talk.state==Conversation.HUSHED and test_talk.times_hushed==t_shelter.times_hushed,"a hush must survive JSON's floating-point enums")
	t.near(test_talk._left,t_shelter._left,.001,"no extra syllable on an interrupted word")
	interrupted.state = 1.5
	test_talk.take_up(interrupted)
	t.check(test_talk.state==Conversation.HUSHED,"a fractional state has no meaning")
	test_talk.free()
	robot.release(KEY_E)
	# Out of sight, but too far away.
	main.player.place(Vector3(-6.4, Lane.GROUND, -9.5), 180.0)
	robot.press(KEY_E)
	await robot.until(func() -> bool: return t_shelter.state == Conversation.TALKING, 12.0, "people going on once the child is gone")
	await robot.rest(20.0)
	robot.release(KEY_E)
	t.check(story.knots.parts("line_known") == 0, "nothing is heard from too far away")
	# Near and hidden, but without listening.
	main.player.place(Vector3(-7.5, Lane.GROUND, 1.5), 20.0)
	robot.press(KEY_CTRL)
	await robot.rest(55.0)
	t.check(story.knots.parts("line_known") == 0 and story.knots.parts("station_road") == 0, "nothing is learned without holding E")
	t.check(main.hud.prompt_text.contains("listen"), "but the game offers it: “%s”" % main.hud.prompt_text)
	# An alternative to holding down E for an entire conversation.
	Settings.tap_listen = true
	await robot.rest(0.20)
	t.same(main.hud.prompt_text, "E: listen", "a tap is offered")
	await robot.tap(KEY_E)
	await robot.rest(0.30)
	t.check(t_shelter.listening and not story._use_down and main.hud.prompt_text == "E: stop listening", "a tap keeps listening after release")
	await robot.tap(KEY_E)
	await robot.rest(0.20)
	t.check(not t_shelter.listening and story._listening_to == null, "another tap stops")
	await robot.tap(KEY_E)
	await robot.until(func() -> bool: return story.knots.parts("line_known") != 0, 75.0, "learning by tapping once")
	main.player.place(Vector3(-6.4, Lane.GROUND, -9.5), 180.0)
	await robot.rest(0.25)
	t.check(story._listening_to == null and not t_shelter.listening, "leaving earshot cancels a tap")
	main.player.place(Vector3(-7.5, Lane.GROUND, 1.5), 20.0)
	await robot.rest(0.30)
	t.check(not t_shelter.listening, "returning does not listen by itself")
	Settings.tap_listen = false
	# And with E held.
	robot.press(KEY_E)
	await robot.until(func() -> bool: return story.knots.parts("line_known") == Facts.ALL and story.knots.parts("station_road") == Facts.ALL, 110.0, "hearing it all from a hiding place")
	robot.release(KEY_E)
	robot.release(KEY_CTRL)
	# Letting go of E while the game is paused must not leave the child listening.
	robot.press(KEY_E)
	await robot.rest(0.3)
	await robot.tap(KEY_ESCAPE)
	robot.release(KEY_E)
	await robot.tap(KEY_ESCAPE)
	await robot.rest(0.5)
	t.check(not story._use_down, "E let go of during a pause counts as let go")
	# Running feet are heard.
	var before := t_shelter.times_hushed
	main.player.place(Vector3(-6.3, Lane.GROUND, 3.0), 0.0)
	robot.press(KEY_SHIFT)
	robot.press(KEY_W)
	await robot.rest(3.0)
	robot.release(KEY_W)
	robot.release(KEY_SHIFT)
	t.check(t_shelter.times_hushed > before, "running past is noticed")


# ---------------------------------------------------------------- menus

func menus() -> void:
	await start_game()
	t.check(main.at == COVER and not main.cover.can_continue, "a new player sees the cover without “Continue”")
	await robot.rest(2.0)
	t.same(_marked(), "Begin", "the first line of the menu")
	await robot.tap(KEY_DOWN)
	t.same(_marked(), "Themorningtrain", "the train can be played from the cover")
	await robot.tap(KEY_DOWN)
	t.same(_marked(), "Placesofrefuge", "the architectural walk is beside the train")
	await robot.tap(KEY_DOWN)
	t.same(_marked(), "Settings", "the arrow keys move")
	await robot.tap(KEY_ENTER)
	await robot.rest(0.2)
	t.check(not main.cover._corner.visible, "the settings open")
	Settings.volume = 0.85
	var louder := t.root.get_viewport().gui_get_focus_owner()
	for i in 14:
		if louder is HSlider:
			break
		await robot.tap(KEY_UP)
		louder = t.root.get_viewport().gui_get_focus_owner()
	t.check(louder is HSlider, "the keys reach the sliders")
	var angle := [Settings.volume, Settings.mouse_speed, Settings.view_angle, Settings.text_size]
	await robot.tap(KEY_RIGHT)
	t.check(angle != [Settings.volume, Settings.mouse_speed, Settings.view_angle, Settings.text_size], "and move them")
	await robot.tap(KEY_ESCAPE)
	await robot.rest(0.2)
	t.check(main.cover._corner.visible and FileAccess.file_exists(Settings.path), "Esc closes the settings and keeps them")
	Settings.view_angle = 62.0
	Settings.text_size = 1.0
	Settings.mouse_speed = 1.0
	Settings.volume = 0.85
	t.same(_marked(), "Begin", "the mark after the settings")
	await robot.tap(KEY_DOWN)
	await robot.tap(KEY_DOWN)
	await robot.tap(KEY_DOWN)
	await robot.tap(KEY_DOWN)
	t.same(_marked(), "Storynotes", "the notes are visible before play")
	await robot.tap(KEY_ENTER)
	await robot.rest(.2)
	t.same(_marked(), "Next", "history without opening the story")
	await robot.tap(KEY_RIGHT)
	t.same(main.cover.get_node("StoryNotes").page,1,"next page with the right arrow")
	await robot.button(JOY_BUTTON_DPAD_LEFT)
	t.same(main.cover.get_node("StoryNotes").page,0,"back a page with the pad")
	await robot.tap(KEY_ESCAPE)
	t.same(_marked(), "Storynotes", "return to the cover with the notes marked")
	t.check(not SaveGame.exists(),"the notes have no effect on the kept story")
	await robot.tap(KEY_DOWN)
	t.same(_marked(), "Credits", "the sixth line")
	await robot.tap(KEY_ENTER)
	await robot.rest(0.2)
	t.same(_marked(), "Back", "the way out of the credits")
	await robot.button(JOY_BUTTON_B)
	t.check(main.cover._corner.visible and main.cover._side == null, "B closes the credits")
	await robot.rest(0.2)
	await robot.tap(KEY_SPACE)
	await robot.until(func() -> bool: return main.at == INTRO, 5.0, "the intro")
	t.check(not SaveGame.exists(), "nothing is kept before the story begins")
	await robot.rest(4.0)
	t.near(main.intro.clock, 4.0, 1.2, "the intro runs")
	await robot.tap(KEY_SPACE)
	await robot.until(func() -> bool: return main.at == PLAY, 5.0, "the story after the intro is skipped")
	t.same(main.story.beat, "radio", "the first part")
	t.check(main.player.can_move and main.hud.visible, "the child can walk")
	# Browser help shares a line with listening and other story hints.
	var web := Controls.in_browser
	var pad_name := Controls.pad
	Controls.in_browser = true
	Controls.pad = ""
	main.hud.hint(Text.HINTS["listen"], 1.0)
	main._process(0.65)
	t.same(main.hud.hint_text, Text.HINTS["listen"], "mouse advice never displaces a gameplay hint")
	main.hud._process(1.1)
	main._process(0.1)
	t.same(main.hud.hint_text, Text.HINTS["click"], "point out how to turn when the hint line is free")
	main.hud._process(7.0)
	main._process(0.1)
	t.same(main.hud.hint_text, "", "the click hint expires for a keyboard-only player")
	main.hud.hint(Text.HINTS["listen"], 1.0)
	main._process(0.1)
	t.same(main.hud.hint_text, Text.HINTS["listen"], "a later gameplay hint also has priority")
	Controls.in_browser = web
	Controls.pad = pad_name
	# Pause.
	await robot.rest(1.0)
	await robot.tap(KEY_ESCAPE)
	t.check(t.paused and main.pause != null, "Esc stops the world")
	var going: int = main.story.talks.size()
	var smoke: float = main.stage.smoke_clock
	await robot.rest(5.0)
	t.check(main.story.talks.size() == going and is_equal_approx(main.stage.smoke_clock, smoke), "and it stays stopped")
	await robot.tap(KEY_ENTER)
	await robot.rest(0.2)
	t.check(not t.paused and main.pause == null, "“Go on” goes on")
	# The F keys.
	var ink := Settings.ink
	await robot.tap(KEY_F8)
	t.check(Settings.ink != ink and main.ink.visible == Settings.ink, "F8 draws the ink outline")
	await robot.tap(KEY_F8)
	t.check(Settings.ink == ink, "and takes it away")
	await robot.tap(KEY_F10)
	await robot.rest(0.4)
	t.check(main.debug != null and main.debug.report().contains("The quiet door"), "F10 shows what is believed and what is so")
	await robot.tap(KEY_0)
	t.same(main.story.knots.heard.size(), Facts.FACTS.size(), "0 on that page: things heard")
	await robot.tap(KEY_4)
	await robot.rest(0.2)
	t.same(main.story.beat, "errand_out", "4 on that page")
	await robot.tap(KEY_F10)
	t.check(main.debug == null, "F10 closes it")
	await robot.tap(KEY_F9)
	t.same(main.stage.season.look, "august", "F9 shows August")
	await robot.tap(KEY_F9)
	# The handkerchief can be opened and closed, and Esc closes it without a pause.
	await robot.tap(KEY_TAB)
	t.check(main.story.kerchief != null and not main.player.can_move, "Tab opens the handkerchief")
	await robot.tap(KEY_ESCAPE)
	t.check(main.story.kerchief == null and main.player.can_move and not t.paused, "Esc closes it")
	# Back to the cover, and on again.
	await robot.tap(KEY_ESCAPE)
	await robot.tap(KEY_DOWN)
	await robot.tap(KEY_DOWN)
	t.same(_marked(), "Leavetothecover", "the way out of the pause")
	await robot.tap(KEY_ENTER)
	await robot.rest(2.6)
	t.check(main.at == COVER and not t.paused and main.cover.can_continue, "leaving leads to the cover")
	t.same(main.cover.kept_words, Text.PARTS["errand_out"]+"   ·   6:00 PM", "the cover gives both the errand and the minute kept")
	t.same(_marked(), "Continue", "“Continue” comes first")
	await robot.tap(KEY_DOWN)
	await robot.tap(KEY_ENTER)
	await robot.rest(1.2)
	t.check(main.at == COVER and SaveGame.exists(), "“Begin” asks before a kept story goes")
	var line: Button = main.cover._begin
	var area := line.get_global_rect()
	t.check(main.cover._armed == line, "route asks for confirmation")
	await robot.tap(KEY_ESCAPE)
	t.check(main.cover._armed == null and main.cover._labels[line].text == "Full story · July", "Esc keeps the story")
	await robot.tap(KEY_ENTER)
	t.check(area == line.get_global_rect() and main.cover._armed == line, "the second tap stays in place")
	await robot.tap(KEY_DOWN)
	t.check(main.cover._armed == null, "changing routes disarms the previous choice")
	await robot.tap(KEY_ENTER)
	t.check(main.cover._armed == main.cover._morning, "the jump to August has its own confirmation")
	await robot.button(JOY_BUTTON_B)
	t.check(main.cover._armed == null and SaveGame.exists(), "B keeps the story")
	await robot.tap(KEY_UP)
	await robot.tap(KEY_UP)
	await robot.tap(KEY_ENTER)
	await robot.until(func() -> bool: return main.at == PLAY, 5.0, "going on with the story")
	t.same(main.story.beat, "errand_out", "the part after “Continue”")


## A gamepad does what the keys do, and what is written names its buttons.
func pad() -> void:
	t.same(Controls._look_curve(Vector2(0.1, -0.12)), Vector2.ZERO, "stay still with a resting stick")
	t.near(Controls._look_curve(Vector2(0.181, 0.0)).x, 0.0, 0.001, "begin a fine turn gently")
	t.near(Controls._look_curve(Vector2(0.5, 0.0)).x, 0.24, 0.03, "half travel leaves room to aim")
	t.same(Controls._look_curve(Vector2.UP), Vector2.UP, "a full turn")
	var corner := Controls._look_curve(Vector2(-1.0, 1.0))
	t.near(corner.length(), 1.0, 0.001, "diagonal input stays at the full turn rate")
	t.near(corner.dot(Vector2(-1.0, 1.0).normalized()), corner.length(), 0.001, "keep the stick angle")
	await start_game()
	await robot.rest(2.0)
	await robot.button(JOY_BUTTON_DPAD_DOWN)
	t.same(_marked(), "Themorningtrain", "the cross moves the mark on the cover")
	await robot.button(JOY_BUTTON_DPAD_UP)
	await robot.button(JOY_BUTTON_DPAD_UP)
	await robot.button(JOY_BUTTON_A)
	await robot.until(func() -> bool: return main.at == INTRO, 5.0, "the intro")
	await robot.rest(0.5)
	t.same(main.intro._skip_hint.text, "A / Start: skip", "the intro says")
	var lens: MeshInstance3D = main.intro._lens
	t.check(not lens.visible, "no camera effect over the map")
	main.intro.advance(70.0 - main.intro.clock)
	t.check(lens.visible and main.intro._still_life.visible, "the first three cups")
	main.intro.advance(5.1)
	t.check(main.intro._glanced and main.intro._listening, "the little shopkeeper looks up")
	await robot.button(JOY_BUTTON_A)
	await robot.until(func() -> bool: return main.at == PLAY, 5.0, "the story")
	await robot.rest(0.5)
	t.check(not is_instance_valid(lens), "skip retires the short lens before walking")
	t.check(main.hud._hint_label.text.begins_with("Left stick: walk"), "the first hint: “%s”" % main.hud._hint_label.text)
	robot.stick(JOY_AXIS_LEFT_Y, -1.0)
	await robot.rest(0.8)
	t.near(main.player.pace, 2.4, 0.1, "walking with the stick")
	robot.stick(JOY_AXIS_LEFT_Y, 0.0)
	await robot.button(JOY_BUTTON_B)
	await robot.rest(0.3)
	t.check(main.player.crouching, "B goes down low")
	await robot.button(JOY_BUTTON_B)
	await robot.button(JOY_BUTTON_START)
	t.check(main.pause != null, "Start pauses")
	await robot.button(JOY_BUTTON_A)
	await robot.rest(0.2)
	t.check(main.pause == null, "A goes on")
	await robot.button(JOY_BUTTON_START)
	await robot.button(JOY_BUTTON_DPAD_DOWN)
	await robot.button(JOY_BUTTON_A)
	await robot.rest(0.2)
	t.check(not main.pause._menu.visible, "the settings open from the pause")
	await robot.button(JOY_BUTTON_B)
	await robot.rest(0.2)
	t.check(main.pause != null and main.pause._menu.visible, "B leads back from the settings")
	await robot.button(JOY_BUTTON_B)
	await robot.rest(0.2)
	t.check(main.pause == null and not main.player.crouching, "B leads back to the story, without going down low")
	main.story.knots.hear("quiet_door", Facts.Part.WHAT, Facts.JULY)
	await jump("tell")
	await robot.until(func() -> bool: return main.story.kerchief != null, 20.0, "Father's question")
	await robot.rest(0.2)
	t.check(main.story.kerchief.keys_text().contains("Y: close"), "the handkerchief names buttons: “%s”" % main.story.kerchief.keys_text())
	main.story.kerchief._choose("quiet_door")
	await robot.button(JOY_BUTTON_RIGHT_SHOULDER)
	t.check(main.story.knots.is_tied("quiet_door"), "RB ties a knot")
	await robot.button(JOY_BUTTON_Y)
	await robot.rest(0.2)
	t.check(main.story.kerchief == null, "Y closes the handkerchief")
	await robot.button(JOY_BUTTON_Y)
	await robot.rest(0.2)
	main.story.kerchief._marks[main.story.knots.corner_of("quiet_door")].grab_focus()
	await robot.button(JOY_BUTTON_X)
	await robot.until(func() -> bool: return main.story.told == "quiet_door", 10.0, "Father's answer")
	# Somebody waits for an answer.
	await _question()
	await robot.button(JOY_BUTTON_DPAD_DOWN)
	t.same(_marked(), "Say_coin", "the cross moves the mark among the answers")
	await robot.button(JOY_BUTTON_START)
	t.check(main.pause != null, "Start pauses in the middle of a question")
	await robot.button(JOY_BUTTON_A)
	await robot.rest(0.3)
	t.check(main.pause == null and main.story.reply != null and _marked().begins_with("Say_"), "and afterwards the question still stands")
	await robot.button(JOY_BUTTON_DPAD_DOWN)
	await robot.button(JOY_BUTTON_X)
	await robot.rest(0.2)
	t.check(main.story.reply == null and _said == "coin", "X says it: “%s”" % _said)
	# Other makers, and back to the keys.
	Controls.pad = "sony"
	t.same(Controls.words(Text.HINTS["show"]), "Triangle: open the handkerchief      Square: show the knot", "words for one maker")
	Controls.pad = "nintendo"
	t.same(Controls.words(Text.HINTS["crouch"]), "Hold L, or press A: go down low", "words for another")
	Controls.pad = "pad"
	for id: String in Text.HINTS:
		var words := Controls.words(Text.HINTS[id])
		for key: String in ["Tab", "Ctrl", "W A S D", "Mouse", "Shift", "Esc", "E:", " E "]:
			t.check(not words.contains(key), "the hint “%s” names no key" % id)
	await robot.tap(KEY_SPACE)
	t.same(Controls.words(Text.HINTS["open"]), Text.HINTS["open"], "with the keyboard the keys are named again")


## A telephone: nothing but fingers on the glass.
func touch() -> void:
	await start_game()
	await robot.rest(2.0)
	var fingers: TouchControls = main.touch
	# A full-screen wrapper left by either panel would intercept the next tap.
	for title: String in ["Settings", "Credits"]:
		await robot.touch_on(_button_called(title))
		await robot.rest(.2)
		if not t.check(not main.cover._corner.visible, "a tap opens " + title):
			return
		await robot.touch_on(_button_called("Back"))
		await robot.rest(.2)
		t.check(main.cover._corner.visible, "a tap closes " + title)
	await robot.touch_on(_button_called("Begin"))
	await robot.until(func() -> bool: return main.at == INTRO, 5.0, "the intro")
	await robot.rest(0.5)
	t.check(Controls.touching(), "a finger was noticed")
	t.same(main.intro._skip_hint.text, "Tap here: skip", "the intro says")
	var clock_before_turn: float = main.intro.clock
	main._set_phone_cover(true)
	await robot.rest(0.25)
	t.same(main.intro.clock, clock_before_turn, "the film waits behind the rotation message")
	main._set_phone_cover(false)
	await robot.rest(0.25)
	t.check(main.intro.clock > clock_before_turn, "the film continues when the screen is visible")
	await robot.touch_on(main.intro._skip_hint)
	await robot.until(func() -> bool: return main.at == PLAY, 5.0, "the story")
	await robot.rest(0.5)
	t.check(main.hud._hint_label.text.begins_with("Left thumb: walk"), "the first hint: “%s”" % main.hud._hint_label.text)
	t.check(fingers.shown() and not fingers.is_offered("handkerchief"), "the buttons show, without the handkerchief that Mother still has")
	await jump("errand_out")
	await robot.rest(0.3)
	t.check(fingers.is_offered("handkerchief"), "and with it once it is given")
	# Walking, hurrying and looking about, all at the same time.
	var child: Player = main.player
	child.place(Vector3(-6.4, Lane.GROUND, 2.0), 0.0)
	await robot.rest(0.3)
	robot.finger(0, Vector2(210, 520), true)
	robot.slide(0, Vector2(210, 520), Vector2(210, 452))
	await robot.rest(0.8)
	t.near(child.pace, 2.4, 0.1, "walking with the thumb")
	robot.slide(0, Vector2(210, 452), Vector2(210, 412))
	await robot.rest(0.8)
	t.near(child.pace, 3.6, 0.15, "hurrying, with the thumb further out")
	var yaw := child.yaw
	robot.finger(1, Vector2(800, 300), true)
	robot.slide(1, Vector2(800, 300), Vector2(860, 300))
	await robot.rest(0.1)
	t.check(child.yaw < yaw - 0.05 and child.pace > 2.0, "the other thumb turns to the right meanwhile")
	robot.finger(1, Vector2(860, 300), false)
	robot.finger(0, Vector2(210, 412), false)
	await robot.rest(0.8)
	t.near(child.pace, 0.0, 0.05, "standing, with no thumb on the glass")
	await robot.touch(_touch_button("crouch_toggle"))
	await robot.rest(1.2)
	t.check(child.crouching, "“Low” goes down low")
	await robot.touch(_touch_button("crouch_toggle"))
	await robot.rest(0.3)
	t.check(not child.crouching, "and up again")
	robot.finger(2, _touch_button("use"), true)
	await robot.rest(0.1)
	t.check(Input.is_action_pressed("use"), "“Use” is held")
	robot.finger(2, _touch_button("use"), false)
	await robot.rest(0.1)
	t.check(not Input.is_action_pressed("use"), "and let go")
	# Turning the phone over should release both fingers, keep a checkpoint
	# and leave the game paused until the player is ready to continue.
	robot.finger(0, Vector2(210, 520), true)
	robot.slide(0, Vector2(210, 520), Vector2(210, 440))
	await robot.rest(0.1)
	main._set_phone_cover(true)
	await robot.rest(0.2)
	t.check(main.pause != null and t.paused and not Input.is_action_pressed("move_forward"), "portrait pauses play and lifts the thumb")
	main._set_phone_cover(false)
	t.check(main.pause != null and t.paused, "a visible screen still waits for Go on")
	robot.finger(0, Vector2(210, 440), false)
	await robot.touch_on(_button_called("Go on"))
	await robot.rest(0.2)
	# A menu under a thumb that still walks.
	robot.finger(0, Vector2(210, 520), true)
	robot.slide(0, Vector2(210, 520), Vector2(210, 440))
	await robot.touch(_touch_button("pause"))
	await robot.rest(0.2)
	t.check(main.pause != null and not fingers.shown(), "“Pause” pauses, and the buttons go")
	t.check(not Input.is_action_pressed("move_forward"), "nobody walks on behind the menu")
	main._set_phone_cover(true)
	main._set_phone_cover(false)
	t.check(main.pause != null and t.paused, "a manual pause survives rotation")
	robot.finger(0, Vector2(210, 440), false)
	await robot.touch_on(_button_called("Go on"))
	await robot.rest(0.2)
	t.check(main.pause == null and fingers.shown(), "“Go on” goes on")
	# The handkerchief.
	await robot.touch(_touch_button("handkerchief"))
	await robot.rest(0.2)
	t.check(main.story.kerchief != null and not fingers.shown(), "“Cloth” opens the handkerchief")
	await robot.touch_on(_button_called("Close"))
	await robot.rest(0.2)
	t.check(main.story.kerchief == null, "and “Close” closes it")
	main.story.knots.hear("quiet_door", Facts.Part.WHAT, Facts.JULY)
	await jump("tell")
	await robot.until(func() -> bool: return main.story.kerchief != null, 20.0, "Father's question")
	await robot.rest(0.2)
	await robot.touch_on(_button_called(Facts.name_of("quiet_door")))
	await robot.touch_on(_button_called("Tie"))
	await robot.rest(0.2)
	t.check(main.story.knots.is_tied("quiet_door"), "a tap ties a knot")
	await robot.touch_on(_button_called("Show it to Father"))
	await robot.until(func() -> bool: return main.story.told == "quiet_door", 10.0, "Father's answer")
	await _question()
	t.check(not fingers.shown(), "the round buttons make room for a question")
	await robot.touch_on(_button_called("“I will take it home"))
	await robot.rest(0.2)
	t.check(main.story.reply == null and _said == "coin", "a tap says it: “%s”" % _said)
	for id: String in Text.HINTS:
		var words := Controls.words(Text.HINTS[id])
		for key: String in ["Tab", "Ctrl", "W A S D", "Mouse", "Shift", "Esc", "E:", " E "]:
			t.check(not words.contains(key), "the hint “%s” names no key" % id)
	# On a web page, Ctrl and W would close the game.
	Controls.pad = ""
	Controls.in_browser = true
	for id: String in Text.HINTS:
		t.check(not Controls.words(Text.HINTS[id]).contains("Ctrl"), "the hint “%s” does not name Ctrl in a browser" % id)
	Controls.in_browser = false


var _said := ""


## Asks what becomes of the small coin, wherever the child stands.
func _question() -> void:
	_said = ""
	var ask := func() -> void: _said = await main.story.ask(Text.REPLIES["coin"])
	ask.call()
	await robot.rest(0.6)


## The middle of one of the round buttons on the glass.
func _touch_button(action: String) -> Vector2:
	for b: Array in TouchControls.BUTTONS:
		if b[0] == action:
			return main.touch.middle_of(b)
	return Vector2.ZERO


## The reader remembers the caption, not the sound event that prompted it.
func story_notes() -> void:
	const Notes := preload("res://scripts/ui/story_notes.gd")
	await start_game()
	await jump("radio")
	await robot.tap(KEY_ESCAPE)
	if main.pause == null:
		t.check(false,"the pause opens")
		return
	var lamp: float = main.stage.smoke_clock
	var usual := t.root.size
	var scale := Settings.text_size
	var larger := Lettering.grow
	var corner_before := Lettering.corner
	_button_called("Story notes").pressed.emit()
	await robot.step()
	var spread: Notes = main.pause.get_node("StoryNotes")
	t.same(spread.page,0,"the content note opens first")
	var here: Vector2 = spread.size * .5
	robot.finger(0,here,true)
	await robot.step()
	robot.slide(0,here,here-Vector2(115.,17.))
	await robot.step()
	robot.finger(0,here-Vector2(115.,17.),false)
	await robot.rest(.11)
	t.same(spread.page,1,"a swipe turns one page")
	await robot.touch_on(spread._previous)
	t.same(spread.page,0,"the previous button responds to a tap")
	t.same(_marked(),"Next","back on the first page the focus is on an enabled control")
	Settings.text_size = 1.6
	for shape: Array in [[Vector2i(1280,720),1.0],[Vector2i(1024,768),1.0],
			[Vector2i(667,331),1.45],[Vector2i(750,331),1.45],[Vector2i(667,375),1.38]]:
		t.root.size = shape[0]
		await robot.step()
		Lettering.grow = shape[1]
		Lettering.corner = Vector2(201.,64.) * t.root.get_visible_rect().size / Vector2(t.root.size)
		spread.clear_corner()
		await robot.step()
		for i in Notes.LEAVES.size():
			if i > 0:
				await robot.tap(KEY_RIGHT)
			t.same(spread.page,i,"one leaf at a time")
			_all_inside("story note %d at %s" % [i,shape[0]])
			t.check(spread._text_bottom+8.<spread._credit.position.y and spread._body_px>=22,
					"room for the source and both paragraphs")
			t.check(spread._title.get_line_count()==1 and spread._eyebrow.get_line_count()==1,
					"headings fit the column")
			t.check(not spread._next.get_rect().intersects(spread._previous.get_rect()),
					"separate targets")
		for i in Notes.LEAVES.size()-1:
			await robot.button(JOY_BUTTON_DPAD_LEFT)
	t.root.size = usual
	Settings.text_size = scale
	Lettering.grow = larger
	Lettering.corner = corner_before
	await robot.step()
	t.check(t.paused and is_equal_approx(main.stage.smoke_clock,lamp),"the story waits while we read")
	await robot.button(JOY_BUTTON_B)
	t.check(t.paused and main.pause._menu.visible and _marked()=="Storynotes","the pause keeps its place")
	await robot.tap(KEY_ENTER)
	for i in Notes.LEAVES.size():
		await robot.tap(KEY_ENTER)
	t.check(t.paused and main.pause._menu.visible and _marked()=="Storynotes","Close ends on the same button")
	await robot.tap(KEY_ESCAPE)
	t.check(not t.paused,"the pause ends only on a separate press")


func recent_lines() -> void:
	await start_game()
	await jump("radio")
	var h: Node = main.hud
	h.hush()
	h.recent.clear()
	h.murmur(.4)
	await robot.rest(.12)
	t.check(h.recent.is_empty(), "murmuring does not give away a sentence")
	h.say("Father", "Never displayed", 1.0)
	h.say("Grandfather", "When I was young.", 3.0)
	await robot.step()
	t.same(h.recent, [["Grandfather", "When I was young."]], "a caption overwritten before display stays out")
	h.say("Mother", "How can you know that?", 4.0)
	await robot.rest(.2)
	await robot.tap(KEY_ESCAPE)
	if main.pause == null:
		t.check(false, "the pause opens")
		return
	var lamp: float = main.stage.smoke_clock
	var left: float = h._spoken_left
	var original: int = Settings.punjabi
	t.same(main.pause.recent.size(), 2, "just the two captions in view")
	await robot.tap(KEY_RIGHT)
	t.same(_marked(), "Recentlines", "the reader has keyboard focus from Go on")
	await robot.tap(KEY_ENTER)
	var panel: Node = main.pause.find_child("Reader", true, false)
	if panel == null:
		t.check(false, "the reader opened")
		return
	t.same(panel._name.text, "Mother", "last speaker first")
	t.check(panel._later.disabled and not panel._earlier.disabled, "there is nothing ahead")
	await robot.tap(KEY_UP)
	t.same(panel._words.text, "When I was young.", "arrow up returns one line")
	await robot.button(JOY_BUTTON_DPAD_DOWN)
	t.same(panel._words.text, "How can you know that?", "D-pad moves forward again")
	for i in 4:
		_button_called("Read").pressed.emit()
		var which := (original + i + 1) % 4
		t.same(panel._words._script, which, "this page can be read in each script")
		t.same(panel._words._punjabi.visible, which != 3, "English stays visible")
		t.same(Settings.punjabi, original, "the reader keeps the general setting")
	t.check(t.paused and is_equal_approx(main.stage.smoke_clock, lamp) and is_equal_approx(h._spoken_left, left),
			"the same world and the same caption wait outside the reader")
	await robot.button(JOY_BUTTON_B)
	t.check(t.paused and main.pause._menu.visible and _marked() == "Recentlines", "return to the pause")
	await robot.tap(KEY_ESCAPE)
	t.check(not t.paused and main.pause == null and h.spoken.contains("How can you know that?"), "the interrupted line resumes")
	# Use sentences from the story so the live reading check still runs as
	# the history fills and drops its oldest lines.
	var samples := CaptionDisplay.Punjabi.LINES.keys().filter(
			func(line: String) -> bool: return "%" not in line).slice(0,27)
	var expected := []
	for sample: String in samples:
		h.say("Mother",sample,2.0)
		expected.append(["Mother",sample])
		await robot.step()
	t.same(h.recent.size(),24,"only the last twenty-four sentences fit")
	t.same(h.recent,expected.slice(3),"the reader keeps every remaining sentence in order")
	var before: int = h.get_instance_id()
	await jump("train")
	t.check(main.hud.get_instance_id() != before and main.hud.recent.size() < 2, "no line from another story")


## Every choice must be legible before selection, including a single tap.
func spoken_choices() -> void:
	const Amritsar := preload("res://scripts/story/crossing_text.gd")
	const Canal := preload("res://scripts/story/passage_text.gd")
	var old := [t.root.size, Settings.punjabi, Settings.text_size, Controls.pad, Lettering.corner]
	t.root.size = Vector2i(667,331)
	await start_game()
	main._close_cover()
	Controls.pad = Controls.TOUCH
	Settings.text_size = 1.6
	Lettering.fit_to(t.root,true)
	Lettering.corner = Vector2(201,64) * t.root.get_visible_rect().size / Vector2(t.root.size)
	var cards: Array = []
	for k: String in Text.CARD.what:
		if k != "shut":
			cards.append([k,Text.CARD.what[k]])
	var sets := [Amritsar.IDENTITY,Amritsar.NAME,Amritsar.MESSAGE,Canal.NAME,Text.REPLIES.coin,
			Text.REPLIES.sister,preload("res://scripts/story/tea.gd").REPLY,
			preload("res://scripts/story/green_window.gd").ROOM,
			preload("res://scripts/story/operator.gd").DIAL]
	sets.append_array(MorningText.REPLIES.values())
	sets.append(cards)
	for rows: Array in sets:
		var card: CardView
		if rows == cards:
			card = CardView.new()
			main.add_child(card)
			card.write(0,Text.CARD.what.gate,true)
			card.write(2,Text.CARD.when.thursday,true)
		var choice := ReplyView.new()
		choice.lines = rows
		main.add_child(choice)
		choice._age = 1.0
		for i in [1,2,3,0]:
			Settings.punjabi = i
			for j in 5:
				await robot.step()
			var page := "%s, script %d" % [rows[0][1],i]
			_all_inside(page)
			t.check(choice._box.get_global_rect().end.y <= t.root.get_visible_rect().size.y, "options inside "+page)
			if card != null:
				t.check(card.lower_edge()+6 <= choice._box.position.y,"nothing lies over the card")
				var writing: String = Text.CARD.what.gate
				t.same(card._rows[0].text,CaptionDisplay.Punjabi.LINES[writing][i] if i<3 else writing,"keep the chosen line on the page")
			for b in choice._buttons:
				var gloss: Label = b.get_node("Reading")
				t.same(gloss.visible, i<3, "can read before choosing "+b.name)
				if gloss.visible:
					var area := b.get_global_rect()
					t.check(area.grow(1.).encloses(gloss.get_global_rect()) and absf(area.get_center().x-gloss.get_global_rect().get_center().x)<1.1, "paired answers share a centre "+page)
					t.check(b.size.y > gloss.size.y + b.get_theme_font("font").get_height(b.get_theme_font_size("font_size")), "space for both readings "+page)
		if rows == Amritsar.IDENTITY:
			var answer := []
			choice.said.connect(func(id: String) -> void: answer.append(id))
			await robot.touch_on(choice._buttons[4].get_node("Reading"))
			t.same(answer,["quiet"],"touch the Punjabi line to remain silent")
		if rows == Amritsar.NAME:
			var answer := []
			choice.said.connect(func(id: String) -> void: answer.append(id))
			await robot.button(JOY_BUTTON_DPAD_DOWN)
			await robot.button(JOY_BUTTON_A)
			t.same(answer,["first"],"one step per answer on the controller")
		choice.free()
		if card != null:
			card.free()
		await robot.step()
	Settings.punjabi = old[1]
	Settings.text_size = old[2]
	Controls.pad = old[3]
	Lettering.corner = old[4]
	t.root.size = old[0]
	Lettering.fit_to(t.root)


func _button_called(words: String) -> Button:
	for b: Button in t.root.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and b.text.strip_edges().begins_with(words):
			return b
	robot.trouble("there is no button “%s”" % words)
	return null


## Windows of every shape, from a tablet to a long telephone: all that is written or can be pressed
## has its place, and the pictures fill the window without being pulled out of shape.
func shapes() -> void:
	var usual := t.root.size
	for shape: Array in [[Vector2i(1024, 768), 1.0], [Vector2i(1180, 820), 1.0], [Vector2i(844, 390), 1.33], [Vector2i(750, 331), 1.45], [Vector2i(667, 375), 1.38], [Vector2i(1000, 400), 1.3], [Vector2i(1720, 720), 1.0]]:
		t.root.size = shape[0]
		await _one_shape("%d x %d" % [shape[0].x, shape[0].y], shape[1])
	t.root.size = usual


## The same with a sign in the lower right corner, as whoever serves the page of a browser may put one
## there: this wide and high on the glass.
func corner() -> void:
	const SIGN := Vector2(201, 64)
	var usual := t.root.size
	for shape: Array in [[Vector2i(844, 390), 1.33], [Vector2i(750, 331), 1.45], [Vector2i(667, 331), 1.45], [Vector2i(1280, 720), 1.0], [Vector2i(1720, 720), 1.0]]:
		t.root.size = shape[0]
		await _one_shape("%d x %d with a sign" % [shape[0].x, shape[0].y], shape[1], SIGN / Vector2(shape[0]))
	t.root.size = usual


## `taken`: the parts of the width and the height that lie under a sign in the lower right corner.
func _one_shape(name: String, grow: float, taken := Vector2.ZERO) -> void:
	await start_game()
	if grow > 1.0:
		Controls.pad = Controls.TOUCH
	Lettering.grow = grow
	Lettering.across = t.root.get_visible_rect().size.x
	Lettering.corner = t.root.get_visible_rect().size * taken
	main.get_tree().call_group(Lettering.IN_CORNER, "clear_corner")
	# The cover and what is behind its menu, laid out for this window.
	main._close_cover()
	main._show_cover()
	await robot.rest(2.5)
	_all_inside("the cover, " + name)
	# Continue and its line of context make this the deepest version of the menu.
	SaveGame.write({"beat":"errand_out","shops":{}})
	main._close_cover()
	main._show_cover()
	await robot.rest(0.25)
	t.check(main.cover.can_continue, "a real saved game is offered, " + name)
	_all_inside("with a saved story, " + name)
	t.check(main.cover._menu.position.y >= main.cover._subtitle.get_rect().end.y,
		"a saved game leaves room for the title, " + name)
	SaveGame.erase()
	main._close_cover()
	main._show_cover()
	await robot.rest(0.25)
	for line: String in ["Settings", "Story notes", "Credits"]:
		_button_called(line).pressed.emit()
		await robot.rest(0.3)
		_all_inside("the cover's %s, %s" % [line.to_lower(), name])
		_button_called("Back").pressed.emit()
		await robot.rest(0.3)
	main._begin()
	var intro: IntroDirector = main.intro
	await robot.until(func() -> bool: return intro.clock > 0.0, 5.0, "the first picture of the intro")
	for at: float in [3.0, 15.0, 26.0, 33.0, 45.0, 50.0, 60.0, 80.0, 88.0]:
		intro.clock = at
		await robot.rest(0.1)
		_all_inside("the intro after %.0f s, %s" % [at, name])
		if at < 27.0:
			var sheet: Vector4 = MapPainting.SHEET_RECT
			var from: Vector2 = intro.map.to_screen(Vector2(sheet.x, sheet.y))
			var to: Vector2 = intro.map.to_screen(Vector2(sheet.x + sheet.z, sheet.y - sheet.w))
			t.check(from.x <= 1.0 and from.y <= 1.0 and to.x >= intro.map.size.x - 1.0 and to.y >= intro.map.size.y - 1.0, "the map fills the window after %.0f s, %s: %s to %s" % [at, name, from, to])
	for shot: Array in IntroDirector.MEMORIES:
		intro._apply(shot[0] + 2.0)
		t.check(not intro._map_layer.visible and not main.get_viewport().disable_3d, "the camera is in Lahore")
		t.check(intro.camera.is_position_in_frustum(shot[3]), "the subject stays in frame")
	# The story.
	main._play("radio")
	await robot.rest(3.0)
	main.hud.prompt("Hold E: listen", 0.5)
	await robot.step()
	_all_inside("the story, " + name)
	if grow > 1.0:
		var all := t.root.get_visible_rect()
		var sign := Rect2(all.end - Lettering.corner, Lettering.corner)
		for one: Array in TouchControls.BUTTONS:
			var at: Vector2 = main.touch.middle_of(one)
			var wide: float = one[4] * grow
			t.check(all.grow(-wide).has_point(at) and (taken == Vector2.ZERO or at.distance_to(at.clamp(sign.position, sign.end)) >= wide), "the button “%s” at %s lies free, %s" % [one[1], at, name])
			for other: Array in TouchControls.BUTTONS:
				t.check(other == one or at.distance_to(main.touch.middle_of(other)) > wide + other[4] * grow, "and not on “%s”" % other[1])
		# Both fine-handling prompts must remain between the two thumbs.
		var edges := TouchControls.taken()
		for busy: bool in [true, false]:
			main.hud.hands_busy = busy
			main.hud.prompt("E: rub three lines  ·  Up or down to slide  ·  Sideways to leave" if busy else
				"E: print over the first bird   ·   Move sideways to place it or back to put it down")
			main.hud._process(.01)
			var prompt: Rect2 = main.hud._prompt.get_global_rect()
			t.check(prompt.position.x >= floorf(edges.x) and prompt.end.x <= ceilf(all.end.x - edges.y)
				and all.encloses(prompt), "the whole instruction fits between the thumbs, " + name)
		main.hud.prompt("")
	# A long line right after a short one gets its place at once.
	var captions: CaptionDisplay = main.hud.captions
	var old_script := Settings.punjabi
	for reading in [3, 1, 2, 0]:
		Settings.punjabi = reading
		captions.show_caption("Human.", 1.0, "Human.")
		t.check(captions._punjabi.visible == (reading < 3) and (reading == 3 or captions._punjabi.text == CaptionDisplay.Punjabi.LINES["Human."][reading]), "a change of script takes effect within the same line")
	for script in 4:
		Settings.punjabi = script
		captions.set_size_now(43)
		for line: String in CaptionDisplay.Punjabi.LINES:
			captions.show_caption("Mother: " + line, 1.0, line)
			t.same(captions._punjabi.visible, script < 3, "Punjabi script choice")
			t.check(captions._box.position.y >= 0 and captions._box.position.x >= 0, "the two readings fit %s, script %d, %s @ %s in %s: %s" % [name, script, captions._box.size, captions._box.position, captions.size, line])
	Settings.punjabi = old_script
	main.hud.refresh()
	for line: String in ["( voices )", "Grandfather: “Lines on paper. I have seen four faces on the rupee, and not one of them asked me to leave my house.”", "Yes."]:
		captions.show_caption(line, 1.0)
		t.same(captions.text, line, "the caption")
		t.check(captions._box.size.y < t.root.get_visible_rect().size.y * 0.4, "and its box of %s for “%s”, %s" % [captions._box.size, line.left(20), name])
	_all_inside("a caption, " + name)
	var sample: String = Text.TALKS.radio.lines[4][1]
	main.hud.say("Grandfather", sample, 5.0)
	captions.set_size_now(43)
	await robot.rest(.18)
	main.hud.prompt("Hold E: listen", .72)
	main.hud._process(.01)
	t.check(main.hud._prompt.visible and main.hud._prompt_label.text.contains("listen") and main.hud._bar.visible,
			"holding to listen stays legible, " + name)
	var lettering: Rect2 = captions._box.get_global_rect()
	t.check(lettering.position.y >= main.hud._prompt.get_global_rect().end.y + 6, "action above the two readings, " + name)
	if grow > 1.0:
		t.check(lettering.position.x >= (TouchControls.REST.x + TouchControls.REACH) * grow, "left thumb is clear, " + name)
	main._pause()
	await robot.rest(0.2)
	_all_inside("the pause, " + name)
	_button_called("Recent lines").pressed.emit()
	await robot.rest(.2)
	for i in 4:
		_button_called("Read").pressed.emit()
		await robot.step()
		_all_inside("reading a caption again, %d, %s" % [i,name])
	_button_called("Back").pressed.emit()
	await robot.rest(.15)
	_button_called("Settings").pressed.emit()
	await robot.rest(0.2)
	_all_inside("the settings, " + name)
	_button_called("Back").pressed.emit()
	main._resume()
	for id: String in Facts.FACTS:
		for part: int in Facts.PARTS:
			main.story.knots.hear(id, part, Facts.JULY)
	await jump("tell")
	await robot.until(func() -> bool: return main.story.kerchief != null, 20.0, "Father's question")
	await robot.rest(0.2)
	for id: String in Facts.FACTS:
		main.story.kerchief._choose(id)
		await robot.step()
		_all_inside("the handkerchief with “%s”, %s" % [id, name])
	main.story.close_kerchief()
	# The longest question that can be asked: everything that fits, and the blankets.
	var longest: Array = []
	for id: String in ["he_stays", "noise_passes", "quiet_door", "station_road", "lamp_man"]:
		longest.append([id, Text.IN_OTHER_WORDS[id][0]])
	var reply := ReplyView.new()
	reply.lines = longest + [["nothing", Text.BLANKETS]]
	main.add_child(reply)
	await robot.rest(0.3)
	_all_inside("an answer to choose, " + name)
	reply.free()
	# The card, and under it as many answers as there can be at once.
	var card := CardView.new()
	main.add_child(card)
	for row in 3:
		var longest_line := ""
		for words: String in Text.CARD[["what", "how", "when"][row]].values():
			longest_line = words if words.length() > longest_line.length() else longest_line
		card.write(row, longest_line)
	var could: Array = []
	for id: String in Text.CARD["what"]:
		if id != "shut":
			could.append([id, Text.CARD["what"][id]])
	reply = ReplyView.new()
	reply.lines = could
	main.add_child(reply)
	await robot.rest(1.6)
	_all_inside("the card and what it could say, " + name)
	t.check(card._card.get_global_rect().end.y <= reply._box.get_global_rect().position.y, "the card %s lies above the answers %s, %s" % [card._card.get_global_rect(), reply._box.get_global_rect(), name])
	reply.free()
	card.free()
	var scrap := Story.ShopHour.Print.new()
	scrap.fold = "read"
	main.add_child(scrap)
	await robot.rest(.39)
	_all_inside("the newspaper, "+name)
	var last_x := -1.0
	for b: Button in scrap._buttons:
		var face := b.get_global_rect()
		t.check(b.get_minimum_size().x<=b.size.x and face.size.y>24 and face.position.x>=last_x,"separate marks on newsprint, "+name)
		last_x = face.end.x
	scrap.free()
	var returned := Returned.new()
	returned.d = Doings.new()
	returned.d.from_save({"card":{"what":"gate","how":"seen","when":"before"},"claimed":true,"reading":"pencil"})
	main.add_child(returned)
	await robot.rest(0.49)
	_all_inside("under the tea tin, "+name)
	for b: Button in returned._buttons:
		t.check(b.get_minimum_size().x<=b.size.x and b.size.y>=48,"enough room for a new line, "+name)
	returned.free()
	var ledger_view := ShopBook.new()
	ledger_view.lines = preload("res://scripts/story/crossing_text.gd").LAST
	ledger_view.customer = "mother"
	ledger_view.rhythm = 1
	main.add_child(ledger_view)
	await robot.rest(0.4)
	_all_inside("the private ledger, "+name)
	for answer: Button in ledger_view._buttons:
		t.check(answer.get_minimum_size().x<=answer.size.x and answer.size.y>=48, "answers fit the book, "+name)
	ledger_view.free()
	var needle := Sewing.new()
	needle.lines = Sewing.ACTIONS
	main.add_child(needle)
	await robot.rest(0.42)
	_all_inside("Masi's cloth, "+name)
	needle.stitches = "lllr"
	needle._labels()
	await robot.rest(0.12)
	_all_inside("Masi's hem, "+name)
	needle.free()
	var pages := EndingPages.new()
	pages.knots = main.story.knots
	var done := Doings.new()
	done.from_save({"carried": ["papers", "blanket", "pot"], "told": {"carter": {"fact": "station_road", "whole": true}, "reader": {"fact": "road_shut", "whole": true}, "neighbour": {"fact": "dyers_gate", "whole": true}}})
	done.card = {"what": "door", "how": "seen", "when": ""}
	done.claimed = true
	pages.after = Aftermath.lines("dawn", done, main.story.knots)
	main.add_child(pages)
	for number in EndingPages.PAGES:
		pages._show(number)
		for sub in pages.spread_count:
			if sub!=0:
				pages._show(number,sub)
			if number==0:
				pages.coda.take(true)
			await robot.rest(0.1)
			var title := "the last pages, %d / %d, %s" % [number,sub,name]
			_all_inside(title)
			var boundary := Rect2(Vector2.ZERO,EndingPages.AREA)
			var placed: Array[Rect2] = []
			for l: Label in pages._leaf.find_children("*","Label",true,false):
				var here := l.get_rect()
				t.check(boundary.encloses(here),title+" on paper "+l.text.left(35))
				for prior in placed:
					if here.intersects(prior):
						t.check(false,title+" overlaps "+l.text.left(35))
				placed.append(here)
	pages.free()
	await end_game()
	Controls.pad = ""
	Lettering.grow = 1.0
	Lettering.corner = Vector2.ZERO


## Everything on the screen that is read or pressed lies within the window.
func _all_inside(where: String) -> void:
	var window := t.root.get_visible_rect().grow(1.5)
	var out: Array[String] = []
	for c: Control in t.root.find_children("*", "Control", true, false):
		if not (c is Label or c is BaseButton or c is Range) or not c.is_visible_in_tree() or c is ScrollBar:
			continue
		if c is Label and c.text.strip_edges() == "":
			continue
		var room := c.get_global_rect()
		var folder := c.get_parent()
		while folder != null and not folder is ScrollContainer:
			folder = folder.get_parent()
		if folder != null:
			room = (folder as ScrollContainer).get_global_rect()
		if not window.encloses(room) or (Lettering.corner != Vector2.ZERO and Rect2(window.end - Vector2(1.5, 1.5) - Lettering.corner, Lettering.corner).intersects(room)):
			out.append("“%s” at %s" % [str(c.get("text")).left(40) if c.get("text") != null else c.name, room])
	t.check(out.is_empty(), "%s: all within %s%s" % [where, window.size - Vector2(3, 3), "" if out.is_empty() else ", but " + "; ".join(out)])


func _marked() -> String:
	var owner := t.root.get_viewport().gui_get_focus_owner()
	return str(owner.name) if owner != null else "nothing"


# ---------------------------------------------------------------- the story, played through

## Wait at the station without bringing Father the new time. The family
## misses the train, which opens 14 August. Use the bench to let time pass.
func _miss_train(read_board := false) -> void:
	var story: Story = main.story
	await robot.until(func() -> bool: return main.player.can_move, 70.0, "waking on the thirteenth")
	t.same(story.beat, "train", "the morning after packing")
	t.same(story.knots.parts("train_late"), Facts.Part.WHAT | Facts.Part.CAUSE, "Father repeats the clerk's time")
	var route: Array[Vector2] = []
	for mark: String in ["court", "court_south", "door_in", "door_out", "lane_door", "lane_south", "gate",
			"square", "alley", "alley_end", "road", "road_end", "forecourt", "steps", "entrance", "hall"]:
		var p := Ways.at(mark)
		route.append(Vector2(p.x, p.z))
	await robot.go(route)
	if read_board:
		await robot.go([Vector2(-6.1, 43.35)])
		await robot.use("board")
		await robot.until(func() -> bool: return not story.speaking, 25.0, "reading the board")
		t.same(story.knots.parts("train_board"), Facts.ALL, "the time, its source and when it changed")
		await robot.go([route.back()])
	await robot.go([Vector2(-8.6, 48.0), Vector2(-13.2, 49.4), Vector2(-15.0, 48.0)])
	await robot.until(func() -> bool: return story.morning.clock.minute > 432, 90.0, "seven twelve")
	await robot.use("sit_1")
	t.check(story.morning._sits, "the child sits on the platform")
	t.check(absf(main.player.pitch) < 0.25, "sitting lifts the view off the floor")
	t.check(main.player.forward().dot((Ways.at("platform_middle") - main.player.position).normalized()) > 0.93,
		"the family will be in sight from the middle bench")
	await robot.until(func() -> bool: return story.morning.how != "", 180.0, "departure")
	t.same(story.morning.how, "missed", "the train leaves without the family")
	t.same(main.hud.aim_text, "", "no boarding order over the moving train")
	t.check(MorningText.THOUGHTS.train_in not in story._thoughts, "a delayed thought cannot announce a standing train after departure")
	await plays.beat("august", 240.0)
	t.same(story.doings.missed, "knew" if read_board else "nobody", "what the child knew")
	t.same(SaveGame.read().get("mornings"), ["missed"], "the morning is kept")


## The whole of it from the cover: July with open ears, then the neighbour's door, and the last pages.
func july() -> void:
	await start_game()
	await robot.rest(1.0)
	await robot.tap(KEY_SPACE)
	await robot.until(func() -> bool: return main.at == INTRO, 5.0, "the intro")
	await robot.until(func() -> bool: return main.at == PLAY, 100.0, "the end of the intro, unskipped")
	var story: Story = main.story
	await plays.whisper()
	t.same(story.knots.parts("quiet_door"), Facts.ALL, "parts heard of the whisper at the door")
	await plays.to_mother()
	await plays.tie("quiet_door")
	await plays.errand()
	for id: String in ["line_known", "station_road", "lamp_man", "dyers_gate"]:
		t.same(story.knots.parts(id), Facts.ALL, "parts heard of “%s”" % id)
	await plays.tie("lamp_man")
	await plays.tie("dyers_gate")
	await plays.buy()
	await plays.way_home()
	t.same(story.knots.parts("noise_passes"), Facts.ALL, "parts heard of the evening talk")
	await plays.tie("noise_passes")
	t.same(story.knots.free_corner(), -1, "free corner after four knots")
	await plays.deliver()
	story.kerchief._marks[story.knots.corner_of("quiet_door")].grab_focus()
	await robot.rest(0.1)
	await robot.tap(KEY_E)
	await plays.beat("bundle", 60.0)
	t.same(story.told, "quiet_door", "what Father was told")
	t.same(story.knots.heard.size(), 4, "things left by August")
	t.same(story.doings.coin, "chickpeas", "what became of the small coin")
	t.check(robot.heard.any(func(line: String) -> bool: return line.contains("Neither is much use without the other")), "the child puts the gate and the lamp together")
	await plays.three_things(["doll", "pot", "seeds"])
	await plays.goodbyes({"neighbour": "nothing", "reader": "noise_passes"}, false)
	await plays.home_on_sunday(false)
	await _miss_train(true)
	t.same(story.knots.heard.size(), 4, "things left by the last night")
	var early := "\n".join(robot.heard)
	for id: String in Facts.FACTS:
		t.check(not early.contains(Facts.FACTS[id]["was"]), "nobody says during the story what became of “%s”" % id)
	await plays.father_asks()
	await plays.show("quiet_door")
	t.check(story.ways["door"], "the neighbour's door is a way")
	await plays.quiet_door()
	await plays.last_pages()
	t.same(SaveGame.read().get("seen"), ["door"], "ways seen")
	t.same(SaveGame.read().get("beat"), "after", "the shop book is kept afterwards")
	t.check(main.cover.can_continue and main.cover.kept_words.contains("shop book"), "the cover says so: “%s”" % main.cover.kept_words)


## A child who listens to nobody, ties nothing and tells nothing still gets to the end.
func silent() -> void:
	await start_game()
	await robot.rest(1.0)
	await robot.tap(KEY_SPACE)
	await robot.until(func() -> bool: return main.at == INTRO, 5.0, "the intro")
	await robot.rest(0.3)
	await robot.tap(KEY_SPACE)
	await robot.until(func() -> bool: return main.at == PLAY, 5.0, "the story")
	var story: Story = main.story
	await plays.whisper(false)
	await plays.to_mother()
	await robot.tap(KEY_TAB)
	await robot.rest(0.3)
	await robot.tap(KEY_TAB)
	await plays.errand(false)
	await plays.buy("coin")
	await plays.way_home(false)
	await plays.deliver()
	t.check(story.knots.tied().is_empty(), "nothing is tied")
	story.kerchief._pick("nothing")
	await plays.beat("bundle", 60.0)
	t.same(story.told, "", "what Father was told")
	await plays.three_things(["papers", "blanket", "key"])
	await plays.goodbyes({}, false)
	await plays.home_on_sunday(false)
	await _miss_train()
	t.check(story.doings.told.is_empty(), "nobody was told anything")
	t.check(story.knots.heard.is_empty(), "nothing is left in mind by August")
	await robot.until(func() -> bool: return main.hud.aim_text == Text.AIMS["listen_again"], 60.0, "being sent out to listen once more")
	await robot.until(func() -> bool: return not story.speaking, 20.0, "the end of the talk")
	await plays.overhear_parents()
	await plays.tie("noise_passes")
	await robot.go(Plays.TO_FATHER_FROM_COURT)
	await plays.show("noise_passes")
	t.check(story.ways["stay"], "staying is a way")
	await plays.until_dawn(true)
	await plays.last_pages()
	t.same(SaveGame.read().get("seen"), ["dawn"], "ways seen")


func door() -> void:
	await _night(["quiet_door"], ["quiet_door"], "door")


func gate() -> void:
	await _night(["lamp_man", "dyers_gate"], ["dyers_gate"], "gate")


func dawn() -> void:
	await _night(["noise_passes"], ["noise_passes"], "dawn")


## Goes on with a story kept at the beginning of 14 August and takes one way to its last page.
func _night(tied: Array, shown: Array, way: String) -> void:
	await start_game(night_with(tied))
	await robot.rest(2.4)
	await robot.tap(KEY_ENTER)
	await robot.until(func() -> bool: return main.at == PLAY, 5.0, "the night")
	await plays.father_asks()
	for id: String in shown:
		await plays.show(id)
	await _take(way)


func _take(way: String, ahead := false) -> void:
	t.check(main.story.ways[{"door": "door", "gate": "gate", "dawn": "stay"}[way]], "the family agrees to “%s”" % way)
	match way:
		"door":
			await plays.quiet_door()
		"gate":
			await plays.behind_the_lamp(ahead)
		_:
			await plays.until_dawn()
	await plays.last_pages()
	t.same(SaveGame.read().get("seen"), [way], "ways seen")


## With false or useless things in the handkerchief, the child is sent out to listen in the lane.
func late_door() -> void:
	await _sent_out(["station_road", "no_one_moves"])
	await plays.overhear(Plays.TO_DOORWAY, "reader", "quiet_door")
	await plays.tie("quiet_door")
	await robot.go(Plays.TO_FATHER_FROM_LANE)
	await plays.show("quiet_door")
	await _take("door")


func late_gate() -> void:
	await _sent_out(["line_known"])
	await plays.overhear(Plays.TO_SHUTTER, "lampman", "lamp_man", 100.0)
	await plays.overhear([], "lampman", "dyers_gate", 100.0)
	await plays.tie("lamp_man")
	await plays.tie("dyers_gate")
	await robot.go(Plays.HOME_FROM_SHOP + Plays.TO_FATHER_FROM_LANE)
	await plays.show("lamp_man")
	await _take("gate", true)


func late_stay() -> void:
	await _sent_out([])
	await plays.overhear_parents()
	await plays.tie("noise_passes")
	await robot.go(Plays.TO_FATHER_FROM_COURT)
	await plays.show("noise_passes")
	t.check(main.story.ways["stay"], "staying is a way")
	await plays.until_dawn(true)
	await plays.last_pages()
	t.same(SaveGame.read().get("seen"), ["dawn"], "ways seen")


## The family follows the child towards the gate already, and then the child knocks at the neighbour's.
func turned_door() -> void:
	await _wavering("quiet_door")
	await plays.set_out_and_turn_back()
	await plays.quiet_door(true)
	await robot.until(func() -> bool: return _child_at(Places.CHILD_SEAT_IN_ROOM), 40.0, "sitting in the neighbour's room")
	await robot.rest(6.0)
	_all_at(Places.SITTING_IN_ROOM)
	await plays.last_pages()
	t.same(SaveGame.read().get("seen"), ["door"], "ways seen")


## The same, but the child runs home and puts out the lamp.
func turned_dawn() -> void:
	await _wavering("noise_passes")
	# Along the wall between the courtyard and the lane: nobody takes that for setting out.
	await robot.go([Vector2(1.3, 0.7), Vector2(0.8, -1.7), Vector2(0.4, -2.75), Vector2(-4.0, -2.75)])
	await robot.rest(4.0)
	for role: String in FAMILY:
		t.check(Places.at_home(main.story.person(role).position), "%s is still at home" % role)
	await robot.go([Vector2(0.4, -2.75), Vector2(0.8, -1.7), Vector2(1.3, 0.7)])
	await plays.set_out_and_turn_back()
	robot.press(KEY_SHIFT)
	await robot.go([Vector2(-5.6, 3.05), Vector2(-3.4, 3.05), Vector2(-1.9, 3.35), Vector2(0.6, 3.2)])
	robot.release(KEY_SHIFT)
	await plays.until_dawn()
	for role: String in FAMILY:
		t.check(Places.at_home(main.story.person(role).position), "%s is not shut out" % role)
	await robot.until(func() -> bool: return _child_at(Places.CHILD_SEAT_AT_HOME), 20.0, "sitting at home")
	await robot.rest(6.0)
	_all_at(Places.SITTING_STILL)
	await plays.last_pages()
	t.same(SaveGame.read().get("seen"), ["dawn"], "ways seen")


## A child who runs all the way does not lose the family, and nobody cuts through a wall to catch up.
func hurried_gate() -> void:
	await _wavering("")
	robot.press(KEY_SHIFT)
	await plays.behind_the_lamp(true)
	robot.release(KEY_SHIFT)
	await plays.until_reading()
	_all_at(Places.AT_CARTS)
	await plays.last_pages()
	t.same(SaveGame.read().get("seen"), ["gate"], "ways seen")


const FAMILY: Array[String] = ["father", "mother", "sister", "grandfather"]


## Father has agreed to the gate, and to one way more.
func _wavering(other: String) -> void:
	var tied: Array = ["lamp_man", "dyers_gate"]
	if other != "":
		tied.append(other)
	await start_game(night_with(tied))
	await robot.rest(2.4)
	await robot.tap(KEY_ENTER)
	await robot.until(func() -> bool: return main.at == PLAY, 5.0, "the night")
	await plays.father_asks()
	await plays.show("dyers_gate")
	t.check(main.story.ways["gate"], "the gate is a way")
	if other != "":
		await plays.show(other)
	t.same(main.story.ways.values().count(true), 1 if other == "" else 2, "ways the family agrees to")


func _child_at(place: Vector3) -> bool:
	return main.player.global_position.distance_to(place) < 0.3


## Places are [figure, position, …] or [position, …].
func _all_at(places: Dictionary) -> void:
	for role: String in places:
		var there: Array = places[role]
		var place: Vector3 = there[0] if there[0] is Vector3 else there[1]
		var off := Vector2(main.story.person(role).position.x - place.x, main.story.person(role).position.z - place.z).length()
		t.check(off < 0.35, "%s is at the right place (%.2f m off)" % [role, off])


func _sent_out(tied: Array) -> void:
	await start_game(night_with(tied))
	await robot.rest(2.4)
	await robot.tap(KEY_ENTER)
	await robot.until(func() -> bool: return main.at == PLAY, 5.0, "the night")
	if not tied.is_empty():
		await plays.father_asks()
		for id: String in tied:
			await plays.show(id)
			t.check(not main.story.knots.is_tied(id), "“%s” comes undone" % id)
	await robot.until(func() -> bool: return main.hud.aim_text == Text.AIMS["listen_again"], 60.0, "being sent out to listen")
	await robot.until(func() -> bool: return not main.story.speaking, 20.0, "the end of the talk")
	await robot.rest(0.5)


# ---------------------------------------------------------------- what is done, and what comes of it

## The child's doings by themselves: who acts on what, what is kept, and that nothing is left without
## words on the last pages.
func doings() -> void:
	var d := Doings.new()
	t.same(d.outcome("carter"), "", "somebody who was told nothing")
	d.tell("carter", "road_shut", false)
	t.same(d.outcome("carter"), "", "a thing known only by half moves nobody")
	d.tell("carter", "road_shut", true)
	t.same(d.outcome("carter"), "waits", "and a whole one does")
	d.carried.assign(["key", "doll"])
	d.coin = "coin"
	d.answer = "unknown"
	d.held_hand = true
	d.card = {"what": "door", "how": "seen", "when": "thursday"}
	d.claimed = true
	var again := Doings.new()
	again.from_save(JSON.parse_string(JSON.stringify(d.to_save())))
	t.check(again.carried == d.carried and again.outcome("carter") == "waits" and again.coin == "coin", "doings are kept and read back")
	t.check(again.card == d.card and again.claimed and again.answer == "unknown" and again.held_hand, "the answer, the hand and the exact card make it across")
	d.card = {}
	d.claimed = false
	again.from_save({"carried":["key","doll"], "answer":"none", "held_hand":"yes", "card":{"what":"well","how":"seen","when":2}, "claimed":true})
	t.check(again.answer == "" and not again.held_hand and not again.claimed and again.card_worth() == "undated", "a damaged postmark cannot invent a witness")
	t.same(again.first_of(["pot", "doll"] as Array[String]), "doll", "the first thing that was carried")
	for nonsense: Variant in [null, 5, [], {"carried": "key", "told": [1], "coin": 7}, {"told": {"carter": "x", "nobody": {"fact": "road_shut"}, "reader": {"fact": "ghost", "whole": 1}}}]:
		again.from_save(nonsense)
		t.check(again.carried.is_empty() and again.told.is_empty() and again.coin == "", "doings that make no sense are dropped: %s" % [nonsense])
	again.from_save({"carried": ["key", "key", "radio", "doll", "pot", "seeds"]})
	t.same(again.carried, ["key", "doll", "pot"] as Array[String], "no more in the bundle than fits")
	# On 10 August the child cannot yet have heard the news of the train.
	var before_train := Facts.FACTS.keys().filter(func(id: String) -> bool: return id not in Facts.OF_THE_MORNING)
	for who: String in Doings.PEOPLE:
		t.same(Text.PASSED_ON[who].size(), Facts.FACTS.size() - Facts.OF_THE_MORNING.size(), "things that can be told to the %s" % who)
		for id: String in Facts.FACTS:
			if id in Facts.OF_THE_MORNING:
				continue
			t.check(Text.PASSED_ON[who].has(id), "the %s has an answer to “%s”" % [who, id])
			t.check(Text.AFTER_PEOPLE[who].has(Text.PASSED_ON[who][id][0]), "and what comes of it is told on the last pages")
		for what: String in Text.AFTER_PEOPLE[who]:
			t.check(Text.AFTER_PEOPLE[who][what].has("any"), "“%s” of the %s has words for every ending" % [what, who])
	for id: String in Text.THINGS:
		for table: Dictionary in [Text.LEFT_BEHIND, Text.IN_THE_NIGHT, Text.AFTER_THINGS, Places.THINGS]:
			t.check(table.has(id), "%s is complete" % Text.THINGS[id][0])
	for id: String in Facts.FACTS:
		if id in Facts.OF_THE_MORNING:
			continue
		t.check(Text.IN_OTHER_WORDS.has(id), "the child can put “%s” into its own words" % id)
	for question: String in ["people", "noise", "unknown"]:
		t.check(Text.SISTER.has(question) and Text.SISTER.has("after_" + question), "the sister comes back to “%s”" % question)
	for id: String in Text.AUGUST_BEGINS:
		t.check((id == "" or Facts.has(id)) and Text.SCENES.has(Text.AUGUST_BEGINS[id]), "the last evening begins after “%s”" % id)
	for ending: String in Text.ENDINGS:
		var page := Aftermath.lines(ending, d, Handkerchief.new())
		t.same(page.size(), 5, "lines after “%s”: two things and three people" % ending)
	# Whatever is on the card, something is told about it afterwards.
	for what: String in Text.CARD["what"]:
		for how: String in ["", "seen", what]:
			for day: String in ["", "today", "thursday", "before"]:
				d.card = {"what": what, "how": how, "when": day}
				t.check(Text.AFTER_CARD[what].has(d.card_worth()), "a card with %s is worth something: %s" % [d.card, d.card_worth()])
	d.card = {"what": "gate", "how": "gate", "when": "today"}
	t.same(d.card_worth(), "undated", "a shut gate on a card that says today")
	d.card = {"what": "gate", "how": "", "when": "thursday"}
	t.same(d.card_worth(), "whole", "and on one that says how old it is")
	d.claimed = true
	t.same(Aftermath.lines("door", d, Handkerchief.new()).slice(5), [Text.AFTER_CARD["gate"]["whole"], Text.AFTER_CLAIM] as Array[String], "the card on the page")
	d.from_save(d.to_save())
	t.check(d.card.what == "gate" and d.card.when == "thursday" and not d.claimed, "a blank witness stays blank when the card crosses")
	var known := Handkerchief.new()
	known.hear("he_stays", Facts.Part.WHAT, Facts.JULY)
	t.check(Text.AFTER_GRANDFATHER in Aftermath.lines("dawn", d, known) and not Text.AFTER_GRANDFATHER in Aftermath.lines("dawn", d, known, true)
			and not Text.AFTER_GRANDFATHER in Aftermath.lines("gate", d, known), "Grandfather's secret is only told where nobody found it out")


## The whole Sunday with every key that belongs to it, and then the neighbour's door, where somebody
## knocks who was told how to.
func sunday() -> void:
	var kept := night_with(["quiet_door", "dyers_gate", "station_road"])
	kept["beat"] = "bundle"
	await start_game(kept)
	await robot.rest(2.4)
	t.same(main.cover.kept_words, Text.PARTS["bundle"], "the cover names the part")
	await robot.tap(KEY_ENTER)
	var story: Story = main.story
	await plays.beat("bundle", 10.0)
	await robot.until(func() -> bool: return main.hud.aim_text.contains("0 of 3"), 40.0, "Mother's question")
	await robot.go([Plays.YARD])
	# Picked up, and put back again.
	await robot.go(Plays.TO_THING["doll"])
	await robot.use("take_doll")
	var packing: Node = story.get_node("Packing")
	t.check(packing.held == "doll" and packing._things["doll"].get_parent() == main.player.camera, "the doll is in the child's hands")
	await robot.until(func() -> bool: return not story.speaking, 10.0, "what the sister says")
	await robot.use("back_doll")
	t.check(packing.held == "" and packing._things["doll"].position.is_equal_approx(Places.THINGS["doll"][0]), "and back where it was")
	await robot.go([Plays.YARD])
	await plays.pack("pot")
	await plays.pack("key")
	t.check(main.hud.aim_text.contains("2 of 3"), "the aim counts: “%s”" % main.hud.aim_text)
	await plays.pack("blanket")
	t.same(main.hud.aim_text, Text.AIMS["packed"], "three things")
	# A change of mind.
	await robot.go(Plays.TO_CLOTH)
	await robot.use("out")
	t.check(packing.held == "blanket" and story.doings.carried == (["pot", "key"] as Array[String]), "the last thing comes out again")
	await robot.go([Plays.YARD] + Plays.TO_THING["blanket"])
	await robot.use("back_blanket")
	await robot.go([Plays.YARD])
	await plays.pack("seeds")
	# F9 leads to the other month and back, and the Sunday is still a Sunday.
	await robot.tap(KEY_F9)
	await robot.tap(KEY_F9)
	t.same(main.stage.season.look, "sunday", "the light after F9 twice")
	await robot.go(Plays.TO_CLOTH)
	await robot.use("done")
	await robot.until(func() -> bool: return main.stage.lane.home_door.is_open, 60.0, "the open door")
	t.same(story.doings.carried, ["pot", "key", "seeds"] as Array[String], "what is in the bundle")
	await robot.until(func() -> bool: return not story.speaking, 10.0, "a quiet moment")
	t.check(robot.heard.any(func(line: String) -> bool: return line.contains("tell her that we are coming back")), "somebody speaks for what stays behind")
	await plays.goodbyes({"neighbour": "nothing", "reader": "quiet_door", "carter": "dyers_gate"})
	t.same([story.doings.outcome("neighbour"), story.doings.outcome("reader"), story.doings.outcome("carter")], ["", "door", "wheels"], "what comes of the words in the lane")
	t.same(story.knots.parts("he_stays"), Facts.ALL, "parts heard of what Grandfather says to Mother")
	await plays.tie("he_stays")
	await plays.home_on_sunday(false)
	await _miss_train()
	t.check(story.knots.is_tied("he_stays") and SaveGame.read()["doings"]["carried"] == ["pot", "key", "seeds"], "all of it is kept for the last night")
	await plays.father_asks()
	await plays.show("he_stays")
	t.check(story.grandfather_settled() and not story._any_way(), "Father has talked to Grandfather, and that is not yet a way")
	await plays.show("quiet_door")
	await plays.quiet_door()
	await plays.answer("noise", 60.0)
	await robot.until(func() -> bool: return main.hud.aim_text == Text.AIMS["path_hand"], 30.0, "the sister's hand")
	await robot.use("hand")
	t.check(story.doings.held_hand, "the child holds its sister's hand")
	await robot.until(func() -> bool: return main.hud.aim_text == Text.AIMS["path_open"], 60.0, "a knock, low, and twice")
	await robot.go([Vector2(-10.2, 3.75), Vector2(-9.35, 4.35)])
	await robot.use("open")
	await robot.until(func() -> bool: return _child_at(Places.CHILD_SEAT_IN_ROOM), 40.0, "sitting down again")
	await robot.rest(1.0)
	_all_at(Places.SITTING_IN_ROOM)
	_all_at({"reader": Places.READER_INSIDE})
	var night := "\n".join(robot.heard)
	for words: String in ["I knew that it was people", "Your hand is cold", "Drink, and pass it on", "told the right man"]:
		t.check(night.contains(words) or await _hears(words), "that night somebody says “%s”" % words)
	await plays.until_reading()
	t.same(story._ending.open_pages.after.size(), 7, "lines about afterwards")
	t.check(MorningText.AFTER_MISSED["nobody"] in story._ending.open_pages.after, "the missed train on the last page")
	await plays.last_pages()


func _hears(words: String, limit := 40.0) -> bool:
	return await robot.until(func() -> bool: return "\n".join(robot.heard).contains(words), limit, "“%s”" % words)


## A child who does not get up when it knocks: the neighbour opens. And whoever was told nothing at all
## by an older game still gets to the end.
func knock() -> void:
	await _continue(night_with(["quiet_door"], {"carried": ["doll"], "told": {"reader": {"fact": "quiet_door", "whole": true}}}))
	await plays.father_asks()
	await plays.show("quiet_door")
	await plays.to_quiet_door()
	robot.face(Lane.NEIGHBOUR_DOOR + Vector3(0.45, 0.85, 0.0))
	await robot.rest(0.3)
	t.same(main.hud.prompt_text, "Ctrl or C: go low to knock", "standing at the door gives a control, not an action")
	t.check(not main.hud._aim_box.visible and not main.hud._hint.visible and main.hud._prompt.visible, "only the next step on the door")
	robot.face(main.player.eyes() + Vector3.RIGHT)
	await robot.rest(0.2)
	t.check(main.hud._aim_box.visible and main.hud._hint.visible, "looking away brings back the route and its controls")
	robot.face(Lane.NEIGHBOUR_DOOR + Vector3(0.45, 0.85, 0.0))
	await robot.rest(0.2)
	await robot.tap(KEY_E)
	t.same(main.story._knocks, 0, "standing up, the child cannot give the signal")
	await robot.go_low(true)
	await robot.rest(0.6)
	await robot.use("knock")
	t.same(main.hud.prompt_text, "E: knock once more", "one knock left")
	t.check(not main.hud._aim_box.visible and not main.hud._hint.visible, "do not ask for two more knocks after the first")
	await robot.rest(5.1)
	t.same(main.hud.prompt_text, "E: knock twice", "after the signal expires the prompt starts over")
	await plays.knock_and_go_in()
	await plays.answer("people", 60.0)
	await robot.until(func() -> bool: return main.hud.aim_text == Text.AIMS["path_hand"], 30.0, "in the lamplight")
	await robot.rest(0.2)
	t.check("take her hand" in main.hud.prompt_text, "she is close enough and visible by the lamp")
	await robot.rest(0.9)
	t.check(main.story.person("sister").performance.reaching > 0.97 and not main.hud._aim_box.visible, "the gesture takes the place of the explanation")
	await robot.use("hand")
	var close := main.get_viewport().get_camera_3d() as Camera3D
	t.check(close.name == &"InHerLap" and main.story.doings.held_hand, "a completed hold gets the shot")
	robot.face(main.player.eyes() + main.player.camera.global_basis.z)
	await robot.rest(0.32)
	t.check(main.player.camera.current and main.story.doings.held_hand, "a turn leaves the shot without undoing the hold")
	await _hears("Your hand is cold", 58.0)
	t.check(not main.story._ending.has_node("TwoHands"), "the close-up has given the room back")
	await _hears("is no use if it stays shut", 120.0)
	await plays.last_pages()
	t.check("\n".join(robot.heard).contains("Do we know them?"), "the sister answers")
	t.same(SaveGame.read().get("seen"), ["door"], "ways seen")


## Half of the way was told to Father in July, Grandfather was talked to by the neighbour, and the
## carter has brought his cart.
func asked_gate() -> void:
	await _continue(night_with(["lamp_man"], {"carried": ["key", "papers", "blanket"], "coin": "chickpeas",
			"told": {"neighbour": {"fact": "he_stays", "whole": true}, "carter": {"fact": "lamp_man", "whole": true}, "reader": {"fact": "noise_passes", "whole": true}}}, "dyers_gate"))
	await plays.father_asks()
	t.check("\n".join(robot.heard).contains("It lies loose, as you said"), "Father remembers July")
	await plays.show("lamp_man")
	t.check(main.story.ways["gate"], "one knot is enough for the gate if Father knows the other half")
	await plays.behind_the_lamp()
	await plays.until_reading()
	var night := "\n".join(robot.heard)
	t.check(night.contains("does not need a guard") and not night.contains("Go on. I will put the bar back"), "Grandfather comes along by himself")
	t.check(night.contains("I kept it for one") and night.contains("This is the other half"), "the cart is there, and the other half of the chickpeas")
	t.check(not main.story.person("reader").visible, "the man with the newspaper sits at home")
	await plays.last_pages()


## At home in the dark, with nothing in the bundle that anybody would name, and no hand held.
func hand() -> void:
	await _continue(night_with(["noise_passes"], {}, "noise_passes"))
	await plays.father_asks()
	t.check("\n".join(robot.heard).contains("I have filled every jar"), "Mother remembers July")
	await plays.show("noise_passes")
	await plays.until_dawn()
	await plays.answer("unknown", 60.0)
	await robot.until(func() -> bool: return main.hud.aim_text == Text.AIMS["path_hand"], 30.0, "in the dark")
	await robot.rest(0.2)
	t.check("take her hand" in main.hud.prompt_text, "Kiran sits looking at her family")
	var before: Vector3 = main.player.camera.global_basis.z
	t.check(main.player.camera.current and not main.story._ending._hands.visible and not main.story._ending._hands.is_processing(),
			"the cuffs are prepared behind closed eyes without changing what we see")
	await _hears("I noticed it", 65.0)
	await robot.rest(0.18)
	var close := main.get_viewport().get_camera_3d() as Camera3D
	t.check(close.name == &"InHerLap" and not main.story.doings.held_hand, "her sister takes the initiative")
	await robot.rest(3.2)
	t.check(main.player.camera.current and before.is_equal_approx(main.player.camera.global_basis.z), "look up facing the same way")
	t.check(not main.story._ending.has_node("TwoHands"), "no spare camera or lights left in the room")
	await plays.until_reading()
	var night := "\n".join(robot.heard)
	t.check(night.contains("I noticed it only when it was over") and night.contains("Do you know now?"), "the sister helps herself")
	t.check(not main.story.spots.any(func(s: RefCounted) -> bool: return s.id == "hand"), "and the hand is not offered for ever")
	await plays.last_pages()


## 17 August at home, taken up from the cover. The child goes and looks at everything first, and writes
## what is so today.
func card() -> void:
	var night := night_with(["quiet_door", "dyers_gate", "station_road"], {"told": {"carter": {"fact": "road_shut", "whole": true}}})
	var kept := night.duplicate(true)
	kept.merge({"beat": "line", "way": "door", "answered": ["quiet_door"], "night": night, "seen": ["door"]}, true)
	kept["knots"]["ever"] = {"quiet_door": 7, "dyers_gate": 7, "station_road": 7}
	kept["knots"]["corners"] = ["quiet_door", "", "", ""]
	await start_game(kept)
	await robot.rest(2.4)
	t.check(main.cover.kept_words.begins_with(Text.PARTS["line"]), "the cover names the part: " + main.cover.kept_words)
	await robot.tap(KEY_ENTER)
	await plays.beat("line", 10.0)
	await plays.look_round()
	var story: Story = main.story
	var lane: Node3D = main.stage.lane
	t.check(lane.nailed.visible and not main.stage.home_lamp_lit.visible, "a board on the gate, and daylight")
	t.check(story.person("carter").visible and story.person("reader").visible, "the carter has waited, as he was told")
	await robot.tap(KEY_F9)
	t.check(lane.nailed.visible and not story._previewing, "no other month on this day")
	await robot.go([Vector2(0.05, 2.75), Vector2(-1.9, 3.3), Vector2(-3.4, 3.05), Vector2(-5.5, 3.0), Vector2(-6.7, 4.0), Vector2(-7.2, 4.4)])
	await robot.use("look_door")
	await _hears("moves under one finger")
	await robot.go([Vector2(-6.4, 1.2), Vector2(-6.4, -9.0), Vector2(-5.2, -12.0), Vector2(-1.9, -12.8)])
	await robot.use("look_gate")
	await _hears("On Thursday that bar still lifted")
	await robot.go([Vector2(4.4, -12.4)])
	var day: Node = story.get_node("Seventeenth")
	await robot.until(func() -> bool: return day.heard_road, 60.0, "how the lampman knows about the road")
	await robot.go([Vector2(-1.2, -12.6), Vector2(-5.2, -12.0), Vector2(-6.4, -9.0), Vector2(-6.4, 1.2), Vector2(-5.6, 3.05), Vector2(-3.4, 3.05), Vector2(-1.9, 3.3), Vector2(0.05, 2.75)])
	t.same(day._could_say().map(func(line: Array) -> String: return line[0]), ["shut", "door", "road", "well"], "what the card could say")
	await plays.write_card(["shut", "seen", "today"])
	t.same([story.doings.card, story.doings.claimed, story.doings.card_worth()], [{"what": "shut", "how": "seen", "when": "today"}, false, "whole"], "the card")
	await _hears("One does not wash such things out")
	await plays.give_card()
	await _hears("had been as old as that")
	if not t.check(await plays.journey(), "the family reaches Amritsar carrying the memory of the card"):
		return
	t.same(story._ending.open_pages.page, 0, "the shop book that comes after October")
	t.check(Text.AFTER_CARD["shut"]["whole"] in story._ending.open_pages.after, "what became of the card")
	var again := SaveGame.read()
	t.same(again.beat,"after","the story did not rewind to the night")
	t.same(again.knots.corners,kept.knots.corners,"only the knot that was still tied at the start of 17 August remains tied")
	t.check(again.knots.ever.has("station_road") and again.knots.ever.has("dyers_gate"),"the untied corners also survive as memories")
	t.same(again.seen,["door"],"remember the chosen door")
	t.same(again.doings.card,story.doings.card,"keep the entire dated card")
	await plays.last_pages()


## The same day by the carts. The child has not gone back to the gate, and writes more than it knows.
func card_carts() -> void:
	await start_game()
	main.story.recall_endings(["gate"])
	await jump("line")
	var story: Story = main.story
	t.check(story.way == "gate" and story.person("carter").visible and story.person("reader").visible and not story.person("neighbour").visible, "the day begins by the carts")
	await plays.look_round()
	var day: Node = story.get_node("Seventeenth")
	await robot.until(func() -> bool: return day.heard_road, 40.0, "how the lampman knows about the road")
	# Back through the dyers' lane: the gate is shut from there as well.
	await robot.go([Vector2(15.6, -21.6), Vector2(12.0, -22.6), Vector2(8.6, -23.1), Vector2(5.3, -23.0), Vector2(2.4, -22.3), Vector2(-0.4, -22.7), Vector2(-2.1, -20.9), Vector2(-2.35, -18.6), Vector2(-1.25, -16.4), Vector2(-1.78, -15.3)])
	t.same(day._could_say()[0][0], "gate", "what the child would write without looking")
	await robot.use("look_gate")
	await _hears("have come through the wood")
	t.same(day._could_say()[0][0], "shut", "and after it has looked")
	await robot.go([Vector2(-1.25, -16.4), Vector2(-2.35, -18.6), Vector2(-2.1, -20.9), Vector2(-0.4, -22.7), Vector2(2.4, -22.3), Vector2(5.3, -23.0), Vector2(8.6, -23.1), Vector2(12.0, -22.6), Vector2(15.6, -21.6)])
	await plays.write_card(["road", "seen", ""])
	t.check(story.doings.claimed and story.doings.card_worth() == "undated", "a card that says more than the child knows")
	t.check("\n".join(robot.heard).contains("It was already written"), "and Mother has asked")
	await _hears("Then it can be washed")
	await plays.give_card()
	if not t.check(await plays.journey(), "the family brings the doubtful card to Amritsar"):
		return
	var page: Array[String] = story._ending.open_pages.after
	t.check(Text.AFTER_CARD["road"]["undated"] in page and Text.AFTER_CLAIM in page, "both are told afterwards")
	await plays.last_pages()


## Goes on with a kept story from the cover.
func _continue(kept: Dictionary) -> void:
	await start_game(kept)
	await robot.rest(2.4)
	await robot.tap(KEY_ENTER)
	await robot.until(func() -> bool: return main.at == PLAY, 5.0, "the night")


# ---------------------------------------------------------------- without sense

func wild_sunday() -> void:
	await _wild("bundle", 1008)


func wild_line() -> void:
	await _wild("line", 1947)


func wild_july() -> void:
	await _wild("errand_out", 7)


func wild_august() -> void:
	await _wild("august", 11)


## Two minutes of keys at random. Nothing may break, and the child never leaves the world.
func _wild(beat: String, seed_of_it: int) -> void:
	await start_game()
	await jump(beat)
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_of_it
	var keys: Array[Key] = [KEY_W, KEY_W, KEY_W, KEY_W, KEY_A, KEY_S, KEY_D, KEY_SHIFT, KEY_CTRL, KEY_C, KEY_E, KEY_E, KEY_E, KEY_TAB, KEY_R, KEY_SPACE,
			KEY_ENTER, KEY_UP, KEY_DOWN, KEY_ESCAPE, KEY_F8, KEY_F9, KEY_F10, KEY_8, KEY_7, KEY_4, KEY_0]
	var held := {}
	var outside := 0
	for i in 360:
		var key := keys[dice.randi() % keys.size()]
		if held.has(key):
			robot.release(key)
			held.erase(key)
		else:
			robot.press(key)
			held[key] = true
		if dice.randf() < 0.5 and main.at == PLAY:
			main.player.yaw += dice.randf_range(-1.5, 1.5)
		await robot.rest(dice.randf_range(0.05, 0.6))
		if main.at == COVER and main.cover != null:
			# “Quit” would end the tests as well.
			for c: Dictionary in main.cover.quitted.get_connections():
				main.cover.quitted.disconnect(c["callable"])
			if main.cover.leaving and not main.cover._chosen.get_name() in ["begun", "continued"]:
				main.cover.leaving = false
				main.cover._left = 0.0
				main.cover.set_process(true)
		if main.at == PLAY and main.player != null:
			var p: Vector3 = main.player.global_position
			if p.y < -0.6 or p.y > 1.2 or p.x < -13.5 or p.x > 32.0 or p.z < -33.0 or p.z > 11.0:
				outside += 1
	for key: Key in held:
		robot.release(key)
	t.same(outside, 0, "times the child was outside the world")
	t.check(main.at in [COVER, INTRO, PLAY], "the game still runs")


# ---------------------------------------------------------------- 13 August
const ROAD := [Vector2(-6.4, 3.0), Vector2(-6.5, 10.7), Vector2(-7.6, 11.9),
		Vector2(-9.3, 13.4), Vector2(-9.3, 19.9), Vector2(-8.9, 23.4),
		Vector2(-8.2, 32.8), Vector2(-8, 37.75), Vector2(-8, 40.1), Vector2(-8.4, 43.6)]
const PLATFORM := [Vector2(-8.6, 48), Vector2(-13.18, 49.4), Vector2(-13.18, 51.9)]
const BOARD := [Vector2(-13.18, 53.92)]


func clearance() -> void:
	await Railway.clearance(t)


func platform() -> void:
	await Railway.platform(t)


func watch_engine() -> void:
	await Railway.watch(self)


func linkage() -> void:
	await Railway.linkage(t)


func _train_start(kept := {}) -> Node:
	if kept.is_empty():
		await start_game()
		await robot.rest(2.0)
		await robot.tap(KEY_DOWN)
		await robot.tap(KEY_ENTER)
	else:
		await _continue(kept)
	await plays.beat("train", 8.0)
	await robot.until(func() -> bool: return main.story.morning != null and main.story.morning._ready_to_save, 70.0, "the station and household are ready")
	return main.story.morning


func _wait_for_train(m: Node, minute: float) -> void:
	m.clock.rush = 5.0
	await robot.until(func() -> bool: return m.clock.minute >= minute or main.story.reply != null, 185.0, "the station clock at %f" % minute)
	m.clock.rush = 1.0


## The yard on 13 August: what is taken in and what stays, a blanket that is only ever in one place, and a
## sun that keeps Grandfather's word.
func packed_house() -> void:
	await start_game()
	await jump("radio")
	var stage: Node3D = main.stage
	t.check(stage.everyday.is_visible_in_tree() and stage.blanket.is_visible_in_tree(), "in July everything is in its place")
	for x: float in [-3.9, -3.3, -2.76, -2.72, -2.17, -1.62, -1.59, -1.0, -0.5]:
		t.check(_cloth_at(x), "in July a child can hide behind the line at %.2f" % x)
	var m := await _train_start({"beat": "train", "doings": {"carried": ["seeds", "pot", "blanket"]}})
	stage = main.stage
	var yard: Node3D = m.leaving
	var mother: Person = main.story.person("mother")
	var father: Person = main.story.person("father")
	_advance(m, 425.0)
	t.check(not stage.everyday.is_visible_in_tree() and not stage.radio_light.visible, "the quilts are in, and the radio is dark")
	t.check(not _cloth_at(-3.3) and not _cloth_at(-1.0) and _cloth_at(-2.17), "one cloth is left on the line, and only that hides anybody")
	t.check(yard.has_node("Doll") and not yard.has_node("Seeds"), "the doll that was not taken is still there")
	t.check(yard.red.visible and father.held("bundle") == null, "Sunday's bundle stands before Father")
	t.check(stage.blanket.visible and yard.pile.visible and not yard.checked.visible, "at five past seven the blanket is still on the bed")
	var kept := {}
	for i in 60:
		_advance(m, 436.0 + i * 0.075)
		t.same(int(stage.blanket.visible) + int(mother.held("folded_blanket") != null) + int(yard.checked.visible), 1, "one blanket at 7:%05.2f" % (m.clock.minute - 420.0))
		if kept.is_empty() and mother.held("folded_blanket") != null:
			main.story.checkpoint()
			kept = SaveGame.read()
	t.check(m.home.took_blanket and yard.checked.visible and m.home.doing["mother"] == "packs", "at twenty past seven it is a bundle")
	t.check(mother.position.distance_to(m.home.HOME["mother"][0]) < 0.1, "and Mother stands where she stood")
	# With the bare bed before him Grandfather explains the old clock, once.
	main.player.place(main.story.person("grandfather").position + Vector3(-1.3, 0, 1.7), 0.0)
	var line: String = m.Words.SCENES["sun_on_bed"][1][1]
	t.check(await robot.until(func() -> bool: return main.hud.captions.text.contains(line), 30.0, "Grandfather's clock"), "he says it")
	t.same(m._said_once.count("sun_on_bed"), 1, "once")
	t.check(not _bed_in_sun(8 * 60 + 24.0), "at twenty-four past eight there is still shade on the bed")
	t.check(_bed_in_sun(8 * 60 + 30.0), "at half past eight the sun lies on the whole of it")
	# Who carries a bundle has taken it away from here.
	m.home.said_with = "father"
	m.home.tell_father()
	_advance(m, 470.0)
	t.check(father.held("bundle") != null and not yard.red.visible, "Father has taken the red one")
	t.check(yard.checked.visible and mother.held("bundle") == null, "Mother has not left yet")
	_advance(m, 493.0)
	t.check(mother.held("bundle") != null and not yard.checked.visible and not yard.pile.visible, "now she carries hers")
	# In the coach he puts it on the floor. Getting off he takes it along.
	for what: String in ["holds", "searches", "holds", "down"]:
		m.home.doing["father"] = what
		yard.show_house(m.home)
		t.same([yard.in_coach.visible, father.held("bundle").visible, yard.red.visible], [what == "holds", what != "holds", false], "one red bundle while he %s" % what)
	yard.back_home()
	t.check(yard.red.visible and yard.checked.visible and not stage.blanket.visible, "both on the ground again if nobody got away")
	# Taken up again in the moment in which she carries it.
	t.check(not kept.is_empty() and kept.hour.house.took_blanket, "kept on the way")
	m = await _train_start(kept)
	mother = main.story.person("mother")
	yard = m.leaving
	t.same(int(main.stage.blanket.visible) + int(mother.held("folded_blanket") != null) + int(yard.checked.visible), 1, "one blanket after Continue")
	_advance(m, 441.0)
	t.check(yard.checked.visible and mother.held("folded_blanket") == null, "and she ties it as before")
	# An older game kept nothing about it.
	kept.hour.house.erase("took_blanket")
	kept.hour.house.people.mother.doing = "packs"
	m = await _train_start(kept)
	t.check(not m.home.took_blanket and main.stage.blanket.visible, "a morning kept by an older game")
	await jump("radio")
	await robot.rest(0.5)
	t.check(main.stage.everyday.is_visible_in_tree() and main.stage.blanket.visible and _cloth_at(-3.3), "July has everything again")
	t.near(EyeFocus.softness(0.8), EyeFocus.MOST, 0.0001, "the eye rests on what is near")
	t.near(EyeFocus.softness(3.0), 0.0, 0.0001, "and sees the lane as sharp as ever")
	await end_game()


## The town's own clock, in steps no longer than a quarter of a second.
func _advance(m: Node, minute: float) -> void:
	while minute - m.clock.minute > 0.00001:
		m._tick(minf((minute - m.clock.minute) * m.clock.pace, 0.25))


## Somebody in the yard and a child in the south corner have a cloth between them at this place on the line.
func _cloth_at(x: float) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(Vector3(x, 1.0, 1.6), Vector3(x, 1.0, 2.7), Solid.Layer.CLOTH)
	return not main.stage.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## The sun of that minute on the four corners and the middle of the child's own bed. What gives the shade are
## the drawn walls, those of the town behind them included.
func _bed_in_sun(minute: float) -> bool:
	var looks: Dictionary = main.stage.season.LOOKS
	var u: float = (minute - 420.0) / (main.story.morning.SUN_UP - 420.0)
	var at: Vector2 = (looks["first_sun"]["sun"] as Vector2).lerp(looks["departure"]["sun"], u)
	var way := Basis.from_euler(Vector3(deg_to_rad(-at.x), deg_to_rad(at.y), 0.0)).z
	var walls := []
	for one: MeshInstance3D in main.stage.find_children("*", "MeshInstance3D", true, false):
		if not one.is_visible_in_tree() or one.mesh == null or one.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		var box: AABB = one.global_transform * one.get_aabb()
		if box.end.x > BED_ENDS and box.end.y > 0.55 and box.position.z < 4.5 and box.end.z > -6.0:
			walls.append([one.mesh.generate_triangle_mesh(), one.global_transform.affine_inverse()])
	t.check(walls.size() > 20, "there are walls to give shade")
	var bed := Transform3D(Basis(Vector3.UP, deg_to_rad(6.0)), Vector3(-2.4, 0.50, 0.75))
	for corner: Vector3 in [Vector3.ZERO, Vector3(0.86, 0, 0.42), Vector3(0.86, 0, -0.42), Vector3(-0.86, 0, 0.42), Vector3(-0.86, 0, -0.42)]:
		var from := bed * corner
		# The bed gives itself no shade.
		from += way * ((BED_ENDS - from.x) / way.x)
		for wall: Array in walls:
			var into: Transform3D = wall[1]
			if wall[0] != null and not (wall[0] as TriangleMesh).intersect_ray(into * from, (into.basis * way).normalized()).is_empty():
				return false
	return true


## The clerk was right a week ago. Preserve both the direction of the
## correction and the words on the board when Kiran repeats them.
func _reported_hours() -> void:
	const TO := ["ਨੌਂ ਵੱਜਣ ਨੂੰ ਵੀਹ", "نَوں وجّن نوں ویہہ", "naun vajjan nu veeh"]
	const PAST := ["ਨੌਂ ਵੱਜ ਕੇ ਵੀਹ", "نَوں وجّ کے ویہہ", "naun vajj ke veeh"]
	const BOARD := ["ਅੱਠ ਵੱਜ ਕੇ ਚਾਲੀ", "اٹھ وجّ کے چالّی", "atth vajj ke chaali"]
	var reports := 0
	var script := CaptionDisplay.Punjabi.LINES
	for source: String in script:
		var said := source.to_lower()
		if "twenty to ten" in said:
			continue
		var a := said.find("twenty to")
		var b := said.find("twenty past")
		if a < 0 and b < 0 and source != Facts.FACTS.train_board.what:
			continue
		reports += 1
		for i in 3:
			var line: String = script[source][i].to_lower()
			var early := line.find(TO[i])
			var late := line.find(PAST[i])
			t.same(early >= 0,a >= 0,"twenty to in " + source + " / " + line)
			t.same(late >= 0,b >= 0,"twenty past in " + source + " / " + line)
			if a >= 0 and b >= 0:
				t.same(a < b,early < late,"the correction comes in the same order")
			if source == Facts.FACTS.train_board.what:
				t.check(BOARD[i] in line,"Kiran repeats the digits in full")
	t.check(reports >= 23,"the family, witnesses and the three reports all have times")


func spoken_hours() -> void:
	_reported_hours()
	const Speech := CaptionDisplay.ClockSpeech
	const Watch := Speech.TownClock
	var ears := {}
	for key: String in Speech.LINES:
		for minute in range(408, 521):
			var phrase: String = MorningText.ANSWERS[key][1] % Watch.words(minute)
			var lines := Speech.readings(phrase)
			t.check(lines.size() == 3 and not ears.has(phrase), "both tellers keep their own minute at " + phrase)
			ears[phrase] = true
			for i in lines.size():
				var face: Font = CaptionDisplay.Punjabi.FACES[i]
				var missing := ""
				for ch: String in lines[i]:
					if not face.has_char(ch.unicode_at(0)):
						missing += ch
				t.check(missing == "" and "%" not in lines[i], "a complete reading of " + lines[i] + " missing " + missing)
	t.same(Speech.time_at(520,0), "ਨੌਂ ਵੱਜਣ ਨੂੰ ਵੀਹ ਮਿੰਟ ਨੇ", "twenty to nine")
	t.same(Speech.time_at(495,1), "سوا اٹھّ وجّے نیں", "a quarter past eight")
	t.same(Speech.time_at(510,2), "saadhe atth vajje ne", "half past eight")
	t.same(Speech.time_at(465,2), "paune atth vajje ne", "a quarter to eight")
	var old: int = Settings.punjabi
	var m := await _train_start()
	Settings.punjabi = 0
	await _wait_for_train(m, 452.0)
	var past := ""
	for role: String in ["reader","teaman"]:
		if role == "reader":
			m._talk_to_reader()
		else:
			m._talk_to_teaman()
		await plays.answer("time")
		var who: String = Text.NAMES[role]
		await robot.until(func() -> bool: return main.hud.spoken.begins_with(who), 12.0, "a reply from " + who)
		await robot.step()
		var named := Watch.words(m.clock.minute - (12.0 if role == "reader" else 0.0))
		var reply: String = MorningText.ANSWERS[role + "_time"][1] % named
		t.same(main.hud.original,reply,"the reader's watch loses twelve minutes")
		t.check(main.hud.captions._punjabi.visible and main.hud.captions._readings == Speech.readings(reply),
				"the spoken time reaches the screen")
		if role == "reader":
			past = reply
		await robot.rest(7.0)
	main._pause()
	await robot.rest(.2)
	_button_called("Recent lines").pressed.emit()
	await robot.rest(.2)
	var panel: Node = main.pause.find_child("Reader",true,false)
	while panel._at > 0 and panel._words.text != past:
		panel._turn(-1)
	t.same(panel._words.text,past,"the old watch reading stays on that page")
	t.same(panel._words._readings,Speech.readings(past),"in all scripts")
	main._resume()
	Settings.punjabi = old
	await _wait_for_train(m,520.1)
	t.same(m.how,"missed","watching the time is not boarding")
	t.check(m.train != null and not m.train.standing,"the train departs")


func train_resume() -> void:
	var m := await _train_start()
	await _wait_for_train(m, 426.5)
	await robot.tap(KEY_ESCAPE)
	var kept := SaveGame.read()
	var minute: float = m.clock.minute
	t.near(kept.hour.minute, minute, 0.01, "a pause keeps the present minute")
	t.check(Story.playable(kept),"the complete morning is playable")
	var broken: Dictionary = kept.duplicate(true)
	broken.hour.house.people.father.at[1] = INF
	t.check(not Story.playable(broken),"the ground must be finite")
	broken = kept.duplicate(true)
	broken.hour.house.people.mother.walk.points = [[0,0,"bad"]]
	t.check(not Story.playable(broken),"part of a path cannot put the family back at seven")
	broken = kept.duplicate(true)
	broken.hour.child[4] = 1e100
	t.check(not Story.playable(broken),"an impossible saved camera is caught on the cover")
	broken = kept.duplicate(true)
	for key: String in ["asked_with","has_shoes","told_half","bread","from_keeper","gate","departed"]:
		broken.hour[key] = "yes"
	for key: String in ["mother_knows","apart","called_on_her","looked_out"]:
		broken.hour.house[key] = "no"
	broken.hour.house.people.sister.walk.waits = []
	var preview_walk := Story.Morning.Household.Walker.new(null, null)
	t.check(preview_walk.resume_walk(broken.hour.house.people.sister.walk) and not preview_walk.waits,"the walker ignores an invalid flag")
	await robot.rest(3.0)
	t.near(m.clock.minute, minute, 0.0001, "the clock respects a pause")
	m = await _train_start(kept)
	t.near(m.clock.minute, minute, 0.02, "resume at the same minute")
	t.check(main._where(kept).ends_with("7:06 AM"), "the cover shows the minute of the checkpoint")
	t.check(main.hud._plate.get_child(0).text.ends_with("7:06 AM"), "the resumed morning opens on its own minute")
	t.same(Text.morning_time(518.99),"8:38 AM","no rounding up before the whistle")
	t.same(main.story.talks.size(), 1, "a conversation is not duplicated by a restore")
	await _wait_for_train(m, 466.0)
	t.check(m.home.doing.lampman == "rests", "the lampman crossed to the shelter")
	# Visit each bench via ordinary actions from a point just in front of it.
	var before_benches: Array = main.player.snapshot()
	for i in Story.Morning.BENCHES.size():
		var start: Vector3 = Story.Morning.BENCHES[i][0] + Vector3(0, 0, 0.86)
		main.player.place(start, 0.0)
		await robot.rest(0.3)
		if not await robot.use("sit_%d" % i, 2.0):
			return
		await robot.rest(0.7)
		t.check(m._sits and m.clock.rush > 1.0 and absf(main.player.pitch) < 0.25,
			"bench %d advances time with a view across the platform" % i)
		await robot.tap(KEY_E)
		await robot.rest(0.15)
		t.check(not m._sits and main.player.can_move and m.clock.rush == 1.0
			and start.distance_to(main.player.position) < 0.2, "bench %d gives back control" % i)
	main.player.return_to(before_benches)
	await _wait_for_train(m, 510.0)
	t.check(m.train.standing, "the morning train has arrived")
	await _wait_for_train(m, 520.1)
	t.same(m.how, "missed", "the family were going by the old timetable")
	kept = SaveGame.read()
	t.check(kept.hour.departed, "the departure has been written")
	m = await _train_start(kept)
	t.same(m.how, "missed", "no second chance to board on restore")
	t.check(main.hud._plate.get_child(0).text.ends_with("8:40 AM"), "the date on Continue agrees with departure")
	t.check(m.clock.minute >= 520.0, "the station clock has not gone back")
	t.same(main.hud.aim_text, "", "Continue retires the old boarding order too")
	await robot.rest(6.0)
	t.same(main.hud.aim_text, MorningText.AIMS.find_family, "after the departure, the child can look for family at home")
	await plays.beat("august", 170.0)
	t.same(main.story.doings.missed, "nobody", "this family never learned the new time")


## Father has stepped out beside the door to wait for Kiran. At 8:39.8
## he calls to Mother, but the child can still step inside until 8:40.
func train_last_call() -> void:
	const Family := Story.Morning.Household
	var clock := Family.TownClock.new()
	var train := Family.Train.new()
	var child := Player.new()
	t.root.add_child(child)
	var people := {}
	for role in Family.ROLES:
		people[role] = Person.new(role)
		t.root.add_child(people[role])
	var expected := {"late":"four", "with elder":"five", "resume":"four", "wait":"two", "alone":"alone"}
	for scenario: String in expected:
		clock.minute = Family.DOORS_SHUT
		train.standing = true
		child.position = Ways.at("our_door")
		people.father.position = Family.BY_DOOR
		var home := Family.new(clock, people, child, train)
		home.doing.father = "door"
		home.doing.mother = "aboard"
		home.doing.sister = "aboard"
		home.doing.grandfather = "aboard" if scenario == "with elder" else "sits"
		home.tick(0.0)
		t.same(home.doing.father, "stays", "Father waits on the platform")
		if scenario == "alone":
			home.doing.father = "down"
			home.doing.mother = "stands"
			home.doing.sister = "stands"
		if scenario != "wait":
			child.position = Family.Train.door(Family.Train.OURS, 1) + Vector3(0, 0, 0.3)
		clock.minute = Family.Train.LEAVES - 0.05
		if scenario != "resume":
			home.tick(0.0)
			if scenario in ["late", "with elder"]:
				t.same(home.doing.father, "enters", "Father follows as soon as Kiran boards")
		clock.minute = Family.Train.LEAVES
		home.finish_entering()
		t.same(home.outcome(), expected[scenario], "who leaves at the whistle, " + scenario)
		if expected[scenario] in ["four", "five"]:
			t.check(home.aboard("father") and people.father.position == Family.INSIDE.father[0], "Father is in the carriage when counted")
	for actor: Person in people.values():
		actor.free()
	child.free()
	train.free()


func train_alone() -> void:
	await _rail_trip("alone")


func train_four() -> void:
	await _rail_trip("four")


func train_five() -> void:
	await _rail_trip("five")


func train_pair() -> void:
	await _rail_trip("with_him")


func train_two() -> void:
	await _rail_trip("two")


func train_found() -> void:
	await _rail_trip("found")


func _rail_trip(result: String) -> void:
	var m := await _train_start()
	await robot.go([Vector2(-0.65, -0.42)])
	await robot.use("mother")
	await robot.until(func() -> bool: return m.from_mother.size() == 1, 35.0, "where to wait")
	await robot.use("mother")
	await robot.until(func() -> bool: return m.from_mother.size() == 2, 35.0, "the address of the aunt")
	await plays.tie("aunt_house")
	await robot.go(Plays.OUT_ON_SUNDAY + ROAD)
	await robot.use("board")
	await robot.until(func() -> bool: return main.story.knots.parts("train_board") == Facts.ALL, 20.0, "reading the timetable")
	t.same(main.story.knots.parts("train_board"), Facts.ALL, "the child's own eyes are a source")
	var with_elder := result in ["with_him", "five"]
	if result != "alone":
		var back := ROAD.duplicate()
		back.reverse()
		await robot.go(back)
		if with_elder:
			await robot.use("neighbour")
			await robot.until(func() -> bool: return not main.story.speaking, 45.0, "the neighbour's news")
		await robot.go([Vector2(-5.6, 3.05), Vector2(-3.4, 3.05), Vector2(-1.9, 3.35), Vector2(0.05, 2.7)])
		if result != "with_him":
			if result == "found":
				await _wait_for_train(m, 506.5)
			await robot.use("father")
			await plays.answer("train")
			if result != "found":
				await plays.answer("father", 60.0)
			await robot.until(func() -> bool: return m.home.knows(), 70.0, "Father believes the child")
		if with_elder:
			await robot.go([Vector2(0.55, 1.3), Vector2(1.2, -0.7)])
			await robot.go_low(true)
			await robot.rest(0.5)
			await robot.use("shoes")
			await robot.until(func() -> bool: return not main.story.speaking, 30.0, "the shoes")
			await robot.go_low(false)
			await robot.use("grandfather")
			await plays.answer("found")
			await robot.until(func() -> bool: return m.home.doing.grandfather == "walks", 70.0, "Grandfather sets off")
			t.check(main.story.person("grandfather").wearing_shoes() and not main.story.stage.shoes.visible,"he has the very pair I found behind the jar")
			await robot.follow(main.story.person("grandfather"), func() -> bool: return m.home.doing.grandfather in ["rests", "aboard"], 140.0, "walking beside Grandfather")
		elif result == "four":
			await robot.go(Plays.OUT_ON_SUNDAY + ROAD)
	if result in ["two", "found"]:
		await _wait_for_train(m, 520.2)
	else:
		await _wait_for_train(m, 509.0)
		if with_elder:
			await robot.go([Vector2(-13.18, 51.9)])
		else:
			await robot.go(PLATFORM)
		await robot.go(BOARD)
		t.check(m.home.child_aboard(), "the child boarded through a carriage door")
		if result == "alone":
			await plays.answer("nobody", 60)
		await _wait_for_train(m, 520.2)
	t.note("morning ends at %.2f: %s, %s, %s" % [m.clock.minute, m.how, m.home.doing, robot.at()])
	if not t.same(m.how, result, "who is on the train"):
		return
	if not await plays.beat("passage",680.0):
		return
	t.same(main.story.journey.route, result, "the family count survives departure")
	await plays.last_pages()
	var record := SaveGame.read()
	t.check(record.beat == "after" and record.journey.route == result and record.journey.entry == "human","the rail outcome reaches the final book")


func arrival(how: String) -> Dictionary:
	var j := Journey.new()
	j.route = how
	return {"beat":"crossing","journey":j.to_save(),"doings":{"tea":["father","mother","grandfather"],"tap":"three"}}


func book() -> void:
	for line: String in Journey.BOARD:
		var page := Journey.new()
		page.route = "alone"
		page.board = line
		page.step = "pass"
		t.check(not page.advance(119.99) and page.copied=="","paper is empty before the bell")
		t.check(page.advance(0.02) and page.copied == line,"copied at the bell")
		page.board = "blank"
		page.address = false
		page.advance(505.0)
		t.check(page.copied == line and page.copied_address,"the runner keeps what he took")
		var saved := Journey.new()
		t.check(saved.from_save(JSON.parse_string(JSON.stringify(page.to_save()))) and saved.copied == line and saved.copied_address and not saved.address,"paper and chalk persist separately")
		for claim: String in Journey.ARCH:
			page.record_claim(claim)
			t.check(page.route == "alone" and page.claim == claim and page.public_question==(claim!="back") and page.overheard == (line=="full" and claim in ["muslim","hindu"]),"a question only draws attention when a name is already known")
		for new_line: String in Journey.BOARD:
			var said: String = Story.Crossing.Words.at_arch(new_line)[1][1]
			var shown: String = Story.Crossing.East.ON_BOARD[new_line]
			t.check(said.contains("Kiran")== (new_line in ["full","first"]) and said.contains("Billo")==(new_line=="pet") and not said.contains("Kaur"), "Leela honours the current line even after a copy")
			t.check(shown=={"full":"Kiran Kaur • Lahore","first":"Kiran","pet":"Billo","blank":""}[new_line],"the slate adds no place to a short name")
		for route: String in ["alone","two","found","five","gate"]:
			saved.route = route
			saved.elapsed = Journey.COPY_AT_LANE-0.01
			t.check(not saved.aunt_heard(),"the paper has to reach the lane")
			saved.advance(0.02)
			t.check(saved.aunt_heard()==(line=="full" or (line=="pet" and route in ["two","found"])),"only her sister can read the pet name on the first sheet")
	var broken := Journey.new()
	t.check(not broken.from_save([]) and not broken.from_save({"route":"ghost"}),"refuse a missing journey")
	t.check(broken.from_save({"route":"five","step":12,"position":[true,1,32,89],"board":5,"elapsed":"many","claim":"other","train_notes":["junk",4],"doors":[9]})
			and broken.position.is_empty() and broken.claim=="" and broken.train_notes.is_empty() and broken.step=="arrive","drop malformed choices")


## The final entry becomes part of the private book as soon as the pencil
## touches paper. The runner's list cannot acquire that answer.
func ledger() -> void:
	var kept := arrival("four")
	kept.doings.carried = ["doll", "pot", "seeds"]
	kept.journey.merge({"step":"book", "elapsed":149.0, "board":"first", "copied":"full",
			"claim":"aunt", "opened_at":75.0, "answer":"two","address":false},true)
	# An old game could stop in the middle of Masi's trunk.
	kept.journey.position = [9.25, -29.33, 34.0, -21.5]
	await _continue(kept)
	if not await plays.offer("book"):
		return
	var resumed: Vector3 = main.player.position - Story.Crossing.East.ORIGIN
	t.check(Vector2(resumed.x, resumed.z).distance_to(Vector2(8.51, -28.61)) < 0.03, "Continue puts the child on the near side of the trunk")
	t.check(absf(rad_to_deg(main.player.pitch) + 21.5) < 0.1 and absf(rad_to_deg(main.player.yaw) - 34.0) < 0.1, "keep the direction she was looking")
	if not await plays.east_walk([Vector2(5.84,-26.94)]) or not await robot.use("book"):
		return
	if not await robot.until(func() -> bool: return main.story.reply is ShopBook, 55.0, "the sisters' book is open"):
		return
	await robot.rest(0.6)
	var spread: ShopBook = main.story.reply
	t.same(spread.customer,"father","the first cup was Father's")
	t.same(spread.rhythm,3,"the left leaf remembers the old code")
	t.check(main.story.journey.answer=="two","the new code has its own place")
	t.check(spread._buttons.size()==5 and _marked()=="Say_human","all five answers are available")
	for i in 3:
		await robot.tap(KEY_DOWN)
	t.same(_marked(),"Say_name","choosing with the arrow keys")
	await robot.tap(KEY_ESCAPE)
	await robot.rest(0.5)
	await robot.tap(KEY_ESCAPE)
	await robot.rest(0.4)
	t.same(_marked(),"Say_name","unpausing keeps the pencil where it was")
	await robot.tap(KEY_E)
	await robot.rest(0.6)
	t.check(spread._done and spread.entry=="name" and spread.writing<2.0, "the line is being written")
	var written := SaveGame.read()
	t.check(written.journey.entry=="name" and written.journey.step=="leave","the first stroke commits the choice")
	t.check(written.journey.board=="first" and written.journey.copied=="full","the answer belongs only in the private ledger")
	t.check("paper" in main.sounds.played and "pencil" in main.sounds.played,"the leaf and pencil make distinct sounds")
	await _continue(written)
	if not await plays.offer("pour"):
		return
	var east: Node = main.story.crossing.east
	var unpacked := east.get_node_or_null(^"Unpacked")
	if t.check(unpacked != null, "Continue unpacks the bundle before the first pour"):
		t.check(unpacked.get_child_count() == 3 and unpacked.has_node(^"doll/PlaceAtTheShop")
				and unpacked.has_node(^"pot") and unpacked.has_node(^"seeds/OneSeed"), "only what she carried is at Masi's")
		var doll: Node3D = unpacked.get_node(^"doll")
		t.check(doll.position.distance_to(Story.Crossing.East.COUNTER + Vector3.UP * 0.72) < 0.90,
				"the doll is on the counter, close to her sister")
	# Check at ankle height. A ray to the floor below the prop would always hit.
	for object: Vector3 in [Story.Crossing.East.STOVE, Story.Crossing.East.BICYCLE, Story.Crossing.East.WHEEL,
			Story.Crossing.East.TRUNK, Story.Crossing.East.Unpacked.PLACES.pot[0]]:
		var blocked := Vector2(object.x, object.z)
		var spare: Vector2 = east.safe_footing(blocked)
		t.check(spare != blocked and east.safe_footing(spare) == spare, "Continue has clear ground next to %s" % object)
		var base := Story.Crossing.East.ORIGIN + object
		t.check(not _ray(base + Vector3.UP * 1.15, base + Vector3.UP * 0.08).is_empty(),
				"the solid in the yard stops Kiran's feet at %s" % object)
	t.check(east.written.visible and not east.ledger.visible and main.story.reply==null, "the table remembers the open ledger")
	t.check(east.written.find_children("*","Label3D",true,false).any(func(l: Label3D)->bool: return l.text=="Billo"),"the chosen name is in the room")
	t.check(main.story.journey.entry=="name" and not main.story.person("grandfather").visible,"a missing person is still missing")
	if not await robot.use("pour"):
		return
	await robot.rest(5.75)
	var child: Node3D = main.story.crossing._keeper
	if t.check(is_instance_valid(child),"the younger child can take the cup"):
		t.check(child.contact==1.0 and child.peak_stretch<1.01,"she reaches without extending her bones")
		t.check(east.service.glass.global_position.distance_to(child.to_global(child.socket))<0.001,"her hands follow the brass")
		t.check(east.service.glass.position.y>0.047,"the glass comes off the table")
		var centre: Vector3 = east.service.glass.global_position + Vector3.UP*0.057
		for i in 2:
			var knuckle: Vector3 = child.hands[i].to_global(Vector3((1-2*i)*0.007,0,0.049))
			t.check(absf(centre.distance_to(knuckle)-0.043)<0.004,"the fingers meet the rim on side %d" % i)
	await plays.until_reading()
	t.check("tea" in main.sounds.played and main.story.journey.entry=="name","the pour completes this choice")
	t.same(main.sounds.played.count("cup_full"), 3, "her full cup answers the original knock, even when the second answer differed")
	t.check(main.story._ending.open_pages.words.text.contains("Billo"),"the last pages agree")
	await plays.last_pages()


## The tea falls into an upright cup whatever the camera does. Quitting
## while hearing the chosen knock preserves the answer.
func service() -> void:
	var steady := Settings.steady_view
	for test: Array in [[1.4,55.0,0.42,false],[0.90,85.0,-0.72,true],[1.4,62.0,-0.24,true]]:
		Settings.steady_view = test[3]
		var trial := Node3D.new()
		t.root.add_child(trial)
		var camera := Camera3D.new()
		trial.add_child(camera)
		camera.position = Vector3(425.85,test[0],13.16)
		camera.rotation = Vector3(test[2],0.38,0)
		camera.fov = test[1]
		var service_scene := TeaService.new()
		trial.add_child(service_scene)
		service_scene.position = Vector3(426,0.72,11.80)
		var glass := Node3D.new()
		trial.add_child(glass)
		service_scene.build(glass)
		service_scene.take(camera)
		var valid := true
		var last := 0.0
		var drops := 0
		for frame in 233:
			camera.rotation.x = sin(frame*0.15)
			camera.rotation.y += 0.03
			service_scene.show_pour(frame/60.0)
			var stream := service_scene.stream
			var level := service_scene.surface.position.y
			valid = valid and level>=last and level<=0.108 and glass.global_position.y>=0.72
			last = level
			if stream.visible:
				drops += 1
				var lip := service_scene.kettle.global_transform*TeaService.LIP
				var landed := glass.to_local(stream.global_transform*Vector3(-0.022,-0.15,0))
				valid = valid and lip.distance_to(stream.global_position)<0.001 and glass.global_basis.y.dot(Vector3.UP)>0.999
				valid = valid and Vector2(landed.x,landed.z).length()<0.030 and landed.y>=level-0.002
		t.check(drops>70 and valid,"tea flows from the lip into the glass at %s degrees" % test[1])
		service_scene.set_down()
		t.check(not service_scene.held and glass.position.is_equal_approx(TeaService.OFFERED)
				and service_scene.kettle.position.is_equal_approx(TeaService.REST) and last>0.103,"a filled cup within reach")
		trial.queue_free()
		await t.process_frame
	Settings.steady_view = steady
	var kept := arrival("five")
	kept.doings.carried = ["key", "blanket", "papers"]
	kept.journey.merge({"step":"tap","elapsed":159.0,"copied":"first","claim":"quiet"},true)
	await _continue(kept)
	if not await plays.offer("secret") or not await plays.east_walk([Vector2(5.84,-26.94)]) or not await robot.use("secret"):
		return
	await plays.answer("one")
	await robot.rest(0.11)
	var heard := SaveGame.read()
	t.check(heard.journey.answer=="one" and heard.journey.step=="tap","the first tap survives a cut")
	await _continue(heard)
	if not await plays.offer("book",101.0):
		return
	t.check(main.story.journey.answer=="one" and main.story.doings.tap=="three","the two rhythms remain distinct")
	var bundle: Node = main.story.crossing.east.get_node_or_null(^"Unpacked")
	if t.check(bundle != null, "her things are in the room when she answers her sister"):
		t.check(bundle.get_child_count() == 3 and bundle.has_node(^"key") and bundle.has_node(^"blanket")
				and bundle.has_node(^"papers") and not bundle.has_node(^"doll"), "the missing doll stays in Lahore")
		var pot: Vector3 = Story.Crossing.East.ORIGIN + Story.Crossing.East.Unpacked.PLACES.pot[0]
		t.check(_ray(pot + Vector3.UP * 1.15, pot + Vector3.UP * 0.08).is_empty(), "no invisible pot beside the stove")
		var flat := Vector2(pot.x, pot.z) - Vector2(Story.Crossing.East.ORIGIN.x, Story.Crossing.East.ORIGIN.z)
		t.same(main.story.crossing.east.safe_footing(flat), flat, "a pot left behind cannot move the player on Continue")


## A loose thread can be put down without being unpicked. The four
## directions are visible from both sides of the cloth and reach the book.
func handwork() -> void:
	var load_test := Journey.new()
	for bad: Variant in ["llllr","north",["l"],25,"l r",null]:
		t.check(load_test.from_save({"route":"five","hem":bad}) and load_test.hem=="","do not keep invalid sewing data")
	for n in 16:
		var line := ""
		for i in 4:
			line += "r" if n&(1<<i) else "l"
		t.check(load_test.from_save({"route":"five","hem":line}) and load_test.to_save().hem==line,"keep "+line)
	var kept := arrival("four")
	kept.journey.merge({"step":"book","elapsed":160.0,"copied":"first","claim":"quiet",
			"road":{"offer":"private","scrap":"given"},"answer":"one","silk":"indigo"},true)
	await _continue(kept)
	if not await plays.offer("needle") or not await plays.east_walk([Vector2(4.21,-26.70),Vector2(4.14,-28.90)]):
		return
	if not await robot.use("needle") or not await robot.until(func() -> bool: return main.story.reply is Sewing,45.0,"Masi's cloth"):
		return
	await robot.rest(0.44)
	t.same(_marked(),"Say_l","the left slant has focus")
	await robot.tap(KEY_E)
	await robot.rest(0.5)
	await robot.tap(KEY_E)
	var saved := SaveGame.read()
	t.check(saved.journey.hem=="ll" and "sewing" in saved.journey.talked,"each stitch stays, even before the thread comes through")
	await _continue(saved)
	if not await plays.offer("needle") or not await robot.use("needle") or not await robot.until(func() -> bool: return main.story.reply is Sewing,7.0,"pick up the needle"):
		return
	await robot.rest(0.55)
	var square := main.story.reply as Sewing
	t.check(square.stitches=="ll","the unfinished cloth is there")
	t.check(square.silk==Journey.Dyer.SILKS.indigo,"Bashir’s thread in the needle")
	await robot.tap(KEY_E)
	await robot.rest(0.54)
	await robot.tap(KEY_RIGHT)
	await robot.tap(KEY_ESCAPE)
	await robot.rest(0.48)
	await robot.tap(KEY_ESCAPE)
	await robot.rest(0.3)
	t.same(_marked(),"Say_r","the needle waits on a pause")
	await robot.tap(KEY_E)
	await robot.rest(0.66)
	t.check(square.stitches=="lllr" and _marked()=="Say_l","the fourth stitch can turn back")
	await robot.tap(KEY_E)
	await robot.rest(0.73)
	t.check(square.back and main.story.journey.hem=="lllr","inspecting the reverse preserves the original")
	await robot.tap(KEY_RIGHT)
	await robot.tap(KEY_E)
	if not await plays.offer("book",40.0):
		return
	t.check("stitched" in main.story.journey.talked and "thread" in main.sounds.played,"a completed hem")
	var yard: Node = main.story.crossing.east
	t.check(yard._made_stitches=="lllr" and yard.sampler.is_inside_tree(),"the blue square in the room")
	if not await plays.east_walk([Vector2(4.14,-27.06),Vector2(5.84,-26.94)]) or not await robot.use("book"):
		return
	if not await robot.until(func() -> bool: return main.story.reply is ShopBook,55.0,"writing the account"):
		return
	t.same(main.story.reply.hem,"lllr","the same rhythm in ink")
	t.check(main.story.reply.silk==Journey.Dyer.INKS.indigo,"Bashir’s colour beside the entry")


## The last word is shared, not a test of which answer the child gave
## at the arch or in her private book. Lifting the cup never changes it.
func finale() -> void:
	for id: String in Journey.BOOK:
		var kept := arrival("four")
		kept.journey.merge({"step":"book","elapsed":180.0,"board":"pet","copied":"full",
				"answer":"three","hem":"lrrl","claim":"sikh","opened_at":103.0},true)
		await _continue(kept)
		if not await plays.offer("book") or not await plays.east_walk([Vector2(5.84,-26.94)]) or not await robot.use("book"):
			return
		await plays.answer(id,56.0)
		if not await plays.offer("pour") or not await robot.use("pour"):
			return
		var crossing: Node = main.story.crossing
		if not await robot.until(func() -> bool: return is_instance_valid(crossing._last_cup), 25.0, "the sister answers"):
			return
		t.check(crossing._last_cup.current and not main.player.can_look and main.hud.captions.anchor_right < 0.61, "the last line leaves room for the hands")
		var saved_view := Settings.steady_view
		Settings.steady_view = true
		await robot.rest(0.05)
		var fixed: Transform3D = crossing._last_cup.global_transform
		await robot.rest(0.5)
		t.check(crossing._last_cup.global_transform.is_equal_approx(fixed), "a steady last shot")
		Settings.steady_view = saved_view
		await plays.until_reading()
		t.check(crossing._last_cup == null and main.player.camera.current and main.hud.captions.anchor_right == 1.0, "the last camera retires under closed eyes")
		var pages: EndingPages = main.story._ending.open_pages
		t.check(pages.page==0 and pages.coda!=null and not pages.uncovered,"the last cup for "+id)
		t.check(pages.memory.entry==id and pages.memory.hem=="lrrl" and pages.memory.rhythm==3,"the private page and stitches for "+id)
		await plays.turn_page()
		await robot.rest(0.8)
		t.check(pages.coda.over and pages.uncovered and pages.coda._words.visible,"the cup is lifted for "+id)
		var lines := pages.coda._words.get_children().map(func(l: Label) -> String: return l.text)
		t.check(lines==["ਇਨਸਾਨ","انسان","Human"],"the same three readings for "+id)
		t.check(main.story.journey.entry==id and SaveGame.read().journey.board=="pet" and SaveGame.read().journey.copied=="full","the words never leak")
		await plays.turn_page()
		await robot.rest(0.52)
		t.same(pages.page,1,"reading the account")
		await robot.tap(KEY_LEFT)
		await robot.rest(1.0)
		t.check(pages.page==0 and pages.coda.over,"coming back does not replace the cup")
		await plays.last_pages()
		var finished := SaveGame.read()
		t.check(finished.beat=="after" and finished.journey.entry==id,"the record keeps "+id)
		await end_game()


## Looking at the hand while carrying water is an ordinary world
## interaction. No one behind the slate knows which way the cuff went.
func wrist() -> void:
	var kept := arrival("five")
	kept.journey.merge({"step":"cup","elapsed":39.1,"board":"blank","position":[5.43,0.36,90.0,0.0]},true)
	await _continue(kept)
	if not await plays.offer("drink"):
		return
	await robot.rest(0.8)
	t.check(not main.story.journey.wrist_seen,"at the pump I am beyond his reach")
	await _pull_cuff()
	t.check(main.story.journey.cuff=="down" and main.story.crossing._held.covered,"I can cover the steel while still holding water")
	main._pause()
	var carrying := SaveGame.read()
	main._resume()
	await _continue(carrying)
	if not await plays.offer("drink"):
		return
	var glass: Node3D = main.story.crossing._held
	var j: Journey = main.story.journey
	t.check(glass.covered and glass.cuff.position.length()>0.02 and j.cuff=="down", "the sleeve stays where I left it")
	if not await plays.east_walk([Vector2(3.32,0.01),Vector2(2.89,-1.77),Vector2(0.03,-2.73)]):
		return
	await robot.rest(1.8)
	t.check(not j.wrist_seen, "cloth covers the steel, even in plain view")
	# A cloth hung across his sight line hides the bare wrist as well.
	var screen := Solid.box(main.story.crossing.east,Vector3(0,1.2,-4.88),Vector3(4.5,2.40,0.1),0.0,Solid.Layer.CLOTH)
	await _pull_cuff()
	await robot.rest(0.68)
	t.check(not j.wrist_seen and not glass.covered,"a curtain between us is enough")
	screen.queue_free()
	await robot.rest(0.68)
	t.check(j.wrist_seen and not glass.covered and j.cuff=="up","there is time for him to see the kara")
	await _pull_cuff()
	t.check(j.wrist_seen and glass.covered and glass.cuff.position.length()>0.02,"he cannot unsee it")
	var again := Journey.new()
	t.check(again.from_save(SaveGame.read().journey) and again.wrist_seen and again.cuff=="down","two separate facts survive a restart")
	for claim: String in Journey.ARCH:
		again.record_claim(claim)
		t.check(again.by_washing()==(claim in ["muslim","quiet","hindu","back"]) and not again.overheard, "no name can have travelled")
	var clean := Journey.new()
	t.check(clean.from_save({"route":"five","wrist_seen":"yes","cuff":false}) and not clean.wrist_seen and clean.cuff=="","bad data cannot give the man a memory")
	if not await plays.east_walk([Vector2(-2.92,-2.23),Vector2(-4.7,-0.69)]) or not await robot.use("drink"):
		return
	if not await plays.offer("blue") or not await plays.east_walk([Vector2(-4.8,3.78),Vector2(0.23,3.75),Vector2(0,2.68)]) or not await robot.use("blue"):
		return
	await plays.answer("refuse")
	if not await plays.offer("arch") or not await plays.pass_arch("hindu"):
		return
	t.check(j.by_washing() and not j.overheard and j.board=="blank","only the passage through the square made a difference")
	t.check("I thought I knew" in "\n".join(robot.heard) and not "Somebody's asking for" in "\n".join(robot.heard),"Baldev remembers without discovering a name")
	if not await plays.find_home() or not await plays.tea_again("name","three"):
		return
	t.check("Were you really that small?" in "\n".join(robot.heard) and "kara" in main.sounds.played,"Mother and the youngest have their own knowledge of that wrist")
	await plays.last_pages()


func _pull_cuff() -> void:
	main.story.player.pitch = -0.97
	await robot.rest(0.32)
	t.check(main.hud.prompt_text.contains("sleeve") or main.hud.prompt_text.contains("cuff"),"my eyes can find my hand")
	robot.press(KEY_E)
	await robot.rest(0.45)
	robot.release(KEY_E)
	await robot.rest(0.58)


func seeking() -> void:
	var search := Journey.Search
	var longest := 0.0
	var before := search.INSIDE
	# No plotted jumps. Check every simulated tenth of a second for
	# a forty-second interruption, then for each possible turn home.
	for interrupt: float in [-1.0,1.4,2.3,2.75,3.6,6.0,10,14,28,33,36,45,60,70]:
		before = search.INSIDE
		for i in 801:
			var at := search.at(i/10.0,interrupt)
			longest = maxf(longest,before.distance_to(at))
			before = at
		t.check(before.is_equal_approx(search.INSIDE),"Masi gets home after turning at %.1f" % interrupt)
	t.check(longest <= search.PACE*0.10+0.0001,"no sudden jump between door and arch (%.3f m)" % longest)
	var early := Journey.new()
	early.from_save({"route":"five","step":"home","elapsed":162.0,"met_at":129.0,"copied":"full","board":"full"})
	t.check(not early.aunt_out() and early.where_is_masi()==search.INSIDE,"she will not leave again after meeting the child")
	var kept := arrival("two")
	kept.journey.merge({"step":"door","claim":"aunt","opened_at":122.0,"elapsed":144.0,
		"copied":"pet","board":"blank","address":false,"position":[-1.23,-12.86,180,0]},true)
	await _continue(kept)
	if not await plays.offer("find_masi"):
		return
	var j: Journey = main.story.journey
	var aunt: Node3D = main.story.voices.aunty
	t.check(j.aunt_out() and aunt.visible,"my sister knew the name on the old list")
	await robot.until(func() -> bool: return j.elapsed>Journey.COPY_AT_LANE+search.AT_FRONT+0.15,25.0,"Masi reaches the striped arch")
	t.check(aunt.position.distance_to(search.FRONT)<0.10 and j.searching(),"she walks up to the first arch")
	t.check(main.story.crossing.east.door.rotation.y>1.43,"Masi left her door open")
	var bar: Node3D = main.story.crossing.east.gate
	t.check(bar.lift>1.25 and bar.arms[0].rotation.z>1.2 and bar.arms[1].rotation.z< -1.2,"the arms of the barrier raise clear of the lane")
	await robot.until(func() -> bool: return j.elapsed>Journey.COPY_AT_LANE+33.0,29.0,"she leaves for the other arch without me")
	var where := aunt.position
	t.check(where.x<-3.8 and where.x>-6.5,"she is between the two arches")
	main._pause()
	var mid := SaveGame.read()
	main._resume()
	await _continue(mid)
	if not await plays.offer("find_masi"):
		return
	aunt = main.story.voices.aunty
	j = main.story.journey
	t.check(aunt.position.x<=where.x and aunt.position.distance_to(j.where_is_masi())<0.10,"the search continues from the clock")
	if not await plays.east_walk([Vector2(-5.5,-12.95),Vector2(-10.38,-12.19)]) or not await robot.use("find_masi"):
		return
	var answer_at := aunt.position
	await robot.rest(4.96)
	t.check(aunt.position.distance_to(answer_at)<0.06 and j.greeting(),"Masi stops to hear the answer")
	if not await plays.offer("in"):
		return
	t.check("found_masi" in j.talked and j.doors.is_empty() and j.met_at>=Journey.COPY_AT_LANE,"we found one another without knocking")
	t.check(aunt.position.distance_to(search.INSIDE)<0.1 and j.where_is_masi()==search.INSIDE,"Masi goes home through the door")
	t.check("Something only her daughter" in "\n".join(robot.heard),"she asks for a family memory")
	if not await plays.east_walk([Vector2(-6.1,-12.53),Vector2(-3.8,-14.66),Vector2(2.8,-16.4),Vector2(6,-21.0),Vector2(6,-23.30)]) or not await robot.use("in"):
		return
	if not await plays.offer("secret"):
		return
	t.check(main.story.crossing.east.door.rotation.y==0.0 and not j.aunt_out(),"the yard closes in October")


func east() -> void:
	await _continue(arrival("five"))
	if not t.check(await plays.journey(),"a whole family can finish in Amritsar"):
		return
	var page: Dictionary = SaveGame.read()
	t.check(page.beat=="after" and page.journey.entry=="human" and page.journey.answer=="two","Kiran's private answer is kept")
	t.check(robot.heard.any(func(words: String) -> bool: return words.contains("both") or words.contains("Both of them fit")),"the name and the choice both fit")
	await plays.last_pages()
	await _continue(page)
	t.check(main.story.reading() and main.story.journey.entry=="human","Continue reads the same book")
	await plays.last_pages()


func east_late() -> void:
	await _continue(arrival("gate"))
	if not await plays.arrive_east("full"):
		return
	await robot.rest(122)
	t.check(main.story.journey.copied_address and main.story.journey.copied=="full","the runner does not wait")
	if not await plays.fill_cup() or not await plays.drink("private") or not await plays.change_line("pet"):
		return
	if not await plays.pass_arch("hindu"):
		return
	t.check(main.story.journey.overheard and not main.story.journey.address,"the paper drew attention even after the board was rubbed out")
	t.check(Story.Crossing.Words.INTRODUCE.pet in "\n".join(robot.heard) and not Story.Crossing.Words.INTRODUCE.full in "\n".join(robot.heard),"only the forgotten paper could give the name away")
	if not await plays.find_home(true) or not await plays.tea_again("sikh","three"):
		return
	t.same(main.story.journey.doors,["first","second","third"] as Array[String],"all three doors answer")
	await plays.last_pages()


func east_secret() -> void:
	await _continue(arrival("two"))
	if not await plays.arrive_east("pet") or not await plays.fill_cup() or not await plays.drink("refuse"):
		return
	if not await plays.pass_arch("back") or not await plays.find_home() or not await plays.tea_again("place","three"):
		return
	t.check(main.story.journey.claim=="back" and not main.story.journey.public_question,"the covered walk avoids the question entirely")
	await plays.last_pages()


func east_reload() -> void:
	await _continue(arrival("alone"))
	if not await plays.arrive_east("blank") or not await plays.fill_cup():
		return
	var place := robot.at()
	main._pause()
	var cup: Dictionary = SaveGame.read()
	main._resume()
	await _continue(cup)
	if not await plays.offer("drink"):
		return
	t.check(place.distance_to(robot.at())<0.2 and is_instance_valid(main.story.crossing._held),"the cup and the carrying position survive a pause and restart")
	var hand: Node3D = main.story.crossing._held
	t.check(hand.visible and hand.has_node("Water") and hand.has_node("Hand") and hand.has_node("BrassCup"),"a full cup is held in the hand after reloading")
	t.check(hand.global_position.distance_to(main.player.camera.global_position) < 0.61, "the cup follows the player")
	if not await plays.drink("private") or not await plays.pass_arch("muslim"):
		return
	t.check(Story.Crossing.Words.INTRODUCE.blank in "\n".join(robot.heard) and not robot.heard.any(func(words: String) -> bool: return "Kiran" in words.trim_prefix("Kiran: ") or "Billo" in words),"no one calls a hidden name even at the arch")
	t.check(main.story.crossing._held == null and not is_instance_valid(hand),"the hand and cup are put away once Sakina has them")
	await robot.rest(123)
	main._pause()
	var arch: Dictionary = SaveGame.read()
	main._resume()
	await _continue(arch)
	if not await plays.offer("third"):
		return
	t.check(main.story.journey.copied=="blank" and main.story.journey.claim=="muslim" and not main.story.voices.runner.visible,"keep an irreversible answer, including a blank name")
	if not await plays.find_home() or not await plays.tea_again("empty","one"):
		return
	await plays.last_pages()


## Two clocks continue through the join between the fields and the city.
func company() -> void:
	var road := Journey.new()
	road.route = "door"
	road.road.time = 113.0
	road.road.offer = "known"
	road.road.scrap = "kept"
	road.enter_town()
	t.check(road.early() and road.elapsed==0.0 and road.company_time()==113.0,"a hurrying child has not taken the family along")
	t.check(not road.name_known(),"a name given to someone heading west has not reached the eastern gate on its own")
	road.record_claim("hindu")
	t.check("separated" in road.talked and not road.overheard,"she has chosen an answer before her family reached her")
	const c := Journey.Company
	for role: String in Story.Crossing.FAMILY:
		var end: Vector3 = Story.Crossing.FAMILY[role][1]
		var prev := c.on_road(role,221.0,end)
		var biggest := 0.0
		for i in 1200:
			var there := c.on_road(role,221.0+(i+1)/60.0,end)
			biggest = maxf(biggest,prev.distance_to(there))
			prev = there
		t.check(biggest<0.034 and prev.is_equal_approx(c.EAST+end),role+" walks through the join without a sudden move")
		for rear in [true,false]:
			var at := c.through(role,0,end,rear)
			var gate := false
			for i in 192:
				var next := c.through(role,(i+1)*0.25,end,rear)
				if at.z > c.EAST.z-8.37 and next.z <= c.EAST.z-8.37:
					gate = absf(at.x-c.EAST.x+(10.0 if rear else 0.0)) < 0.7
				at = next
			t.check(gate and at.z<c.EAST.z-16,role+" can follow through the chosen opening")
	var late := Journey.new()
	late.route = "dawn"
	late.road.time = 352.0
	late.enter_town()
	t.check(late.copied_early and late.copied=="blank" and late.copied_address,"the boy has already left if the family arrived two minutes before Kiran")
	late.board = "full"
	late.step = "pump"
	var back := Journey.new()
	t.check(back.from_save(late.to_save()) and back.copied_early and back.copied=="blank" and back.board=="full","a late name stays on the slate, without travelling back in time")
	var still := Journey.new()
	still.route = "five"
	still.step = "notice"
	still.advance(121.0)
	t.check(still.copied_early and still.copied=="blank","the runner does not wait for Kiran to approach the slate")
	var data := arrival("gate")
	var first := Journey.new()
	first.route = "gate"
	first.road.time = 117.0
	first.position = [-11.06,6.11,0.0,0.0]
	first.enter_town()
	data.journey = first.to_save()
	await _continue(data)
	if not await plays.offer("wait_family"):
		return
	t.check(not main.story.person("father").visible,"after reloading he is still out on the road")
	if not await robot.use("wait_family") or not await plays.offer("names"):
		return
	var page: Journey = main.story.journey
	t.check("waited" in page.talked and page.company_time()>=235 and main.story.person("father").visible,"waiting under the sign has a visible cost and brings Father into view")
	await robot.rest(6.0)
	t.check(page.copied_early and page.copied_address,"waiting consumed the same two minutes as the boy with the book")
	main._pause()
	var saved := SaveGame.read()
	main._resume()
	await _continue(saved)
	if not await plays.arrive_east("pet"):
		return
	page = main.story.journey
	t.check("waited" in page.talked and page.board=="pet" and page.copied=="blank" and page.copied_early,"after a reload the private visit can continue, the copy has still gone")
	if not await plays.fill_cup() or not await plays.drink("private") or not await plays.pass_arch("aunt"):
		return
	await robot.rest(24.0)
	t.check(main.story.person("mother").position.z<c.EAST.z-13.0,"Mother has walked through the gate on her own time")


func passage_clock() -> void:
	var j := Journey.new()
	j.route = "alone"
	var road := j.road
	var before := Vector2.ZERO
	for i in 8500:
		road.advance(1.0/60.0)
		var v := road.locomotive()
		if v.x+0.0001<before.x or absf(v.x-before.x)>0.151 or absf(v.y-before.y)>0.014:
			t.check(false,"journey jumps at "+str(i))
			break
		before = v
	t.check(absf(road.locomotive().x-433.175)<0.002,"a carriage door arrives level with the Amritsar platform")
	road.offer = "known"
	road.scrap = "kept"
	road.where = [-13.175,-0.42,25,0]
	var other := Journey.new()
	t.check(other.from_save(j.to_save()) and other.road.time==road.time and other.road.scrap=="kept" and other.road.where==road.where,"save holds the exact moment, viewpoint and quilt corner")
	other.board = "blank"
	other.record_claim("hindu")
	t.check(other.overheard,"the name called on the road has travelled ahead")
	other.from_save({"route":"door","road":{"time":-1,"offer":"other","where":[1421,19,14,32],"scrap":"given"}})
	t.check(other.road.time==0 and other.road.offer=="" and other.road.scrap=="" and other.road.where.is_empty(),"a damaged road save cannot put the child outside the world")


func country_bowls() -> void:
	var data := arrival("alone")
	data.beat = "passage"
	data.journey.road = {"time":9.5,"where":[-17.245,-0.63,180,14],"seen":["start"]}
	await _continue(data)
	if not t.check(await plays.offer("seam"),"the moving coach offers the bowls"):
		return
	var train: Node3D = main.story.passage.train
	var seam: RefCounted = main.story.spots.filter(func(s: RefCounted) -> bool: return s.id=="seam")[0]
	t.check(seam.at==train.basket and train.basket.get_parent()==train and train._bowls.size()==2,"the interaction belongs to the physical basket")
	var start: Vector3 = seam.place()
	var touched := []
	train.bowls_touched.connect(func(at: Vector3) -> void: touched.append(at))
	t.check(await robot.use("seam"),"the child can look up to listen")
	await robot.rest(7.0)
	t.check(main.story.journey.road.seen.has("seam") and not seam.offered(),"the moment happens just once")
	t.check(touched.size()>0 and seam.place().x>start.x+12.0,"the bowls travel with their coach and touch over the rail joints")
	t.check("cup" in main.story.sounds.played,"the child hears the bowls above her")


func country_walk() -> void:
	await _cross_fields("gate","known")


func country_rail() -> void:
	await _cross_fields("alone","private")


func _cross_fields(route: String, answer: String) -> void:
	var data := arrival(route)
	data.beat = "passage"
	await _continue(data)
	if not await robot.until(func() -> bool: return main.story.passage.live,48.0,"the road opens"):
		return
	var flock: MultiMeshInstance3D = main.story.passage.land._egrets
	if route == "gate":
		if not t.check(flock != null and not flock.visible,"the rice is quiet before Kiran steps out"):
			return
		flock.pass_over(5.0)
		t.check(flock.visible and flock.multimesh.visible_instance_count == 4,"one bird waits behind")
		flock.pass_over(6.1)
		t.same(flock.multimesh.visible_instance_count,5,"the last egret catches up")
		flock.pass_over(44.0)
		t.check(not flock.visible,"no second flight from a late save")
		flock.pass_over(5.0)
		t.check(flock.visible and flock.multimesh.visible_instance_count == 4,"restore the same flight on the cart clock")
		flock.pass_over(main.story.journey.road.time)
	else:
		t.check(flock == null,"no roadside flock on the train")
	if not t.check(await plays.travel(answer),"the actual route reaches the eastern platform"):
		return
	var j: Journey = main.story.journey
	t.check(j.road.scrap=="kept" and j.road.offer==answer and j.road.time>100,"the traveller kept Naseem’s corner")
	t.check(robot.at().x>406 and main.hud.lids.closure==0.0,"the city is entered in daylight")
	if not t.check(await plays.journey(),"the whole route through the doors and into October"):
		return
	t.check(j.road.scrap=="given" and j.message=="corner","Sakina receives the message without leaving a public address")
	await plays.last_pages()



func quilt_reply() -> void:
	for route: String in ["five","gate"]:
		for answer: String in ["known","called","private","declined"]:
			var family := Journey.new()
			family.route = route
			family.road.offer = answer
			family.road.scrap = "kept" if answer != "declined" else ""
			var back := Journey.new()
			t.check(back.from_save(family.to_save()),"the corner can come by either way")
			back.record_claim("hindu")
			t.same(back.overheard,route=="five" and answer=="known","only a name called along the train is heard at the arch")
	var data := arrival("five")
	data.beat = "passage"
	data.journey.road = {"time":59,"where":[-13.18,-.54,0,-14],"seen":["start"]}
	await _continue(data)
	if not await plays.offer("naseem") or not await robot.use("naseem"):
		return
	if not await robot.until(func() -> bool: return "Sakina" in main.hud.spoken,24.,"her other daughter"):
		return
	await robot.rest(.92)
	main.story.checkpoint()
	var midway := SaveGame.read()
	await _continue(midway)
	await robot.until(func() -> bool: return main.story.passage.live,15.,"the same halt")
	await robot.rest(.1)
	t.check("Sakina" in main.hud.spoken and main.hud.lids.closure==0.,"resume in sight at her daughter's name")
	var remaining := Conversation.reading_time(main.hud.original) - float(midway.journey.road.elapsed_line)
	t.near(main.hud._spoken_left,remaining-.1,.065,"keep just the unread time")
	if not await robot.until(func() -> bool: return main.story.reply!=null,40.,"Kiran's answer"):
		return
	main.story.checkpoint()
	var open := SaveGame.read()
	await _continue(open)
	await robot.until(func() -> bool: return main.story.passage.live,15.,"resume with a choice")
	await robot.rest(.2)
	if not t.check(main.story.reply!=null,"no repeated introduction as the train leaves"):
		return
	t.near(main.story.journey.road.time,open.journey.road.time+.2,.08,"no debt for the closed game")
	await plays.answer("private")
	main.story.checkpoint()
	var told := SaveGame.read()
	t.same(told.journey.road.offer,"private","the choice was made before the next save")
	await _continue(told)
	await robot.until(func() -> bool: return main.story.passage.live,15.,"the reply")
	await robot.rest(.12)
	t.check("white stitches" in main.hud.spoken,"the clue to finding her is still heard")
	await robot.until(func() -> bool: return not main.story.speaking,14.,"the promise is made once")
	t.check(not main.story.journey.name_known() and not "Kiran Kaur" in str(robot.heard),"the conversation can stay private")
	t.check(main.story.journey.road.scrap=="kept" and not main.story.passage._reachable(),"no extra corner")
	main.story.checkpoint()
	var last := SaveGame.read()
	await _continue(last)
	await robot.until(func() -> bool: return main.story.passage.live,15.,"the train continues")
	await robot.rest(.46)
	t.check(not main.story.speaking and main.story.reply==null,"no invitation or answer repeated after the talk")
	# With the full name, an interrupted echo can be heard again
	# without taking a second scrap.
	await _continue(open)
	await plays.answer("known",17.)
	await robot.until(func()->bool: return "other end" in main.hud.spoken,23.,"the far carriage calls back")
	main.story.checkpoint()
	var echo := SaveGame.read()
	await _continue(echo)
	await robot.until(func()->bool: return main.story.passage.live,15.,"hear what the other passengers heard")
	await robot.rest(.16)
	t.check("Kiran Kaur?" in main.hud.spoken and main.story.journey.name_known(),"a public name travels")
	t.check(main.story.journey.road.scrap=="kept" and main.story.journey.road.voice=="echo","the echo is not a second exchange")


func passage_words() -> void:
	var road := Journey.PassageTime.new()
	road.restore({"time":123,"offer":"known","scrap":"kept","voice":"echo","line":1},true)
	t.same(road.voice,"echo","the last carriage answers")
	road.restore({"time":129,"offer":"invited","scrap":"given","voice":[],"elapsed_line":{}},false)
	t.check(road.voice=="request" and road.scrap=="" and road.line==0 and road.elapsed_line==0.,"the unfinished invitation in an older save")
	road.restore({"voice":"echo","offer":"private","seen":["start"]},true)
	t.same(road.voice,"","a private name cannot be called out")
	road.restore({"seen":["start","orchard"],"voice":"orchard"},true)
	t.same(road.voice,"","no mango seller on the train")
	road.restore({"seen":["start","seam"],"voice":"seam"},false)
	t.same(road.voice,"","no railway bowls on the cart road")
	road.restore({"voice":"orchard","seen":["start"]},false)
	t.same(road.voice,"","no conversation before a visit")
	var data := arrival("gate")
	data.beat = "passage"
	data.journey.road = {"time":126.5,"where":[292.,24.1,0,0],"seen":["start"]}
	await _continue(data)
	if not await plays.offer("orchard") or not t.check(await robot.use("orchard"),"stop by the trees"):
		return
	if not await robot.until(func() -> bool: return "leaving too" in main.hud.spoken,10.,"ask the seller"):
		return
	await robot.rest(.54)
	main._pause()
	var save := SaveGame.read()
	main._resume()
	t.check(save.journey.road.voice=="orchard" and save.journey.road.line==1,"stop on Kiran's question")
	await _continue(save)
	if not await robot.until(func() -> bool: return main.story.passage.live,15.,"the orchard"):
		return
	await robot.rest(.14)
	t.check("leaving too" in main.hud.spoken and not main.story.player.can_move,"stay to hear the answer")
	t.near(main.story.journey.road.elapsed_line,save.journey.road.elapsed_line+.14,.06,"only the time spent here")
	await robot.until(func() -> bool: return "since he was ten" in main.hud.spoken,22.,"the seller finishes his story")
	await robot.until(func() -> bool: return main.story.player.can_move,13.,"step back onto the road")
	t.check(main.story.journey.road.voice=="" and main.story.journey.road.seen.count("orchard")==1,"the meeting is over")
	t.check(main.story.spots.all(func(s: RefCounted) -> bool: return s.id!="orchard" or not s.offered()),"heard just once")


func country_reload() -> void:
	var data := arrival("five")
	data.beat = "passage"
	data.journey.road = {"time":59,"where":[-13.18,-0.54,0,-14],"seen":["start"]}
	await _continue(data)
	await plays.offer("naseem")
	var j: Journey = main.story.journey
	var aboard := Railway.manifest(t,main.story.passage.train)
	t.check(main.player.vehicle!=null and j.road.time>=59 and j.road.time<62,"Continue stands at the carriage door in the same halt")
	t.check(await robot.use("naseem"),"she can reach the woman in the doorway")
	await plays.answer("called",53.0)
	await robot.rest(9.0)
	main.story.checkpoint()
	var record := SaveGame.read()
	var seconds := j.road.time
	t.check(record.beat=="passage" and record.journey.road.offer=="called" and record.journey.road.scrap=="kept","the corner is kept once")
	await _continue(record)
	await robot.until(func() -> bool: return main.story.passage.live,10,"return to the open carriage")
	j = main.story.journey
	t.check(j.road.time>=seconds-0.03 and j.road.time<seconds+0.2 and j.road.scrap=="kept","no time is charged to the player for the closed game")
	t.check(is_instance_valid(main.story.passage._carry) and not main.story.passage._reachable(),"the corner has not returned to Naseem")
	await robot.rest(3)
	t.check(main.story.person("sister").get_parent()==main.story.passage.train,"a passenger returns on the train")
	t.same(Railway.manifest(t,main.story.passage.train),aboard,"same places after a second load")
	data = arrival("two")
	data.beat = "passage"
	data.journey.road = {"time":130.2,"where":[194.1,45.6,170,-12],"seen":["start"]}
	await _continue(data)
	await robot.until(func() -> bool: return main.story.passage.live,10,"return after the last cart")
	await robot.rest(1.0)
	t.check(not main.story.passage._reachable() and main.story.land.cart.position.x<194.0,"the westbound cart has gone despite the child waiting")
	t.check(absf(robot.at().x-194.1)<0.12 and robot.at().y> -0.05,"return to the right side of the road")

## An encounter on the clock. Kiran can reach an open desk or a bare one.
func dye() -> void:
	var read := Journey.new()
	for bad: Variant in ["",true,42,"lemon",{},["madder"],null]:
		t.check(read.from_save({"step":"door","route":"gate","silk":bad}) and read.silk=="","no foreign dye name in a save")
	t.check(read.from_save({"step":"cup","route":"gate","silk":"indigo"}) and read.silk=="","the lane lies ahead")
	for hue: String in Journey.Dyer.COLOURS:
		var kept := arrival("gate")
		kept.journey.merge({"step":"door","claim":"aunt","opened_at":70.0,"elapsed":89.0,"board":"blank","address":false,
			"position":[8.82,-14.68,-123.0,-2.0]},true)
		await _continue(kept)
		if not await plays.offer("wind") or not await robot.use("wind") or not await plays.offer(hue):
			return
		if not await plays.east_walk([Vector2(9.88,-16.49)]) or not await robot.use(hue):
			return
		await robot.rest(0.18)
		var work: Node = main.story.crossing._winding
		t.check(work.hands.size()==2 and work.last_gap<0.081,"raise the slack hank")
		await robot.rest(1.34)
		t.check(work.last_gap>0.151 and not main.player.can_move,"both hands take up the slack")
		var snap := SaveGame.read()
		t.check(snap.journey.silk==hue and "wind" in snap.journey.talked,"the length is mine from the first moment")
		if hue=="yellow":
			if not await plays.offer("third",87.0):
				return
			t.check("sparrows" in "\n".join(robot.heard) and main.player.can_move,"a story for the child, then let her go")
		await _continue(snap)
		if not await plays.offer("third"):
			return
		var j: Journey = main.story.journey
		t.check(j.silk==hue and "Bashir" in str(Aftermath.east(j)),"a particular memory survives for "+hue)
		for spot: RefCounted in main.story.spots:
			t.check(not spot.id in Journey.Dyer.COLOURS and spot.id!="wind","the gift cannot be taken twice")


func last_hank() -> void:
	var dyer := Journey.Dyer
	for warned: bool in [false,true]:
		var clock := Journey.new()
		clock.step="pass"
		clock.address=warned
		clock.advance(120.04)
		clock.address=false
		t.check(dyer.departure(clock)==(156.0 if warned else 224.0),"only the copy could send him away early")
		clock.advance(dyer.departure(clock)-clock.elapsed-0.01)
		t.check(dyer.working(clock) and dyer.at(clock)==dyer.STALL,"he is still at the bench")
		var jump := 0.0
		var last := dyer.STALL
		for i in 361:
			clock.advance(0.1)
			var now := dyer.at(clock)
			jump = maxf(jump,last.distance_to(now))
			last = now
		t.check(jump<=dyer.SPEED*0.1+0.001 and not dyer.here(clock) and dyer.unbarred(clock),"a walk all the way to the cart road")
	var kept := arrival("gate")
	kept.journey.merge({"step":"pass","elapsed":155.0,"copied":"first","copied_address":true,
		"board":"first","address":false,"position":[-9.87,-6.22,0,0]},true)
	await _continue(kept)
	if not await plays.offer("short"):
		return
	var j: Journey = main.story.journey
	var man: Person = main.story.voices.dyer
	if not await robot.until(func() -> bool: return dyer.unbarred(j),26,"there goes the latch"):
		return
	t.check(man.position.distance_to(dyer.TURN)<0.22 and main.story.crossing._left_stall,"Bashir at the bar")
	await robot.rest(1.17)
	t.check(main.story.crossing.east.back.lift>1.23,"he lifts it for himself")
	if not await plays.east_walk([Vector2(-10,-10.4)]) or not await plays.offer("third"):
		return
	t.check(j.by_washing() and j.claim=="back" and not j.public_question,"walk through without a word")
	if not await plays.east_walk([Vector2(-4.8,-12.28),Vector2(2.6,-13.85),Vector2(9.82,-15.19)]):
		return
	if not await plays.offer("empty_bench") or not await robot.use("empty_bench") or not await plays.offer("third"):
		return
	t.check("dyer_gone" in j.talked and j.silk=="" and not man.visible,"the work is still there but he has gone west")
	main._pause()
	var saved := SaveGame.read()
	main._resume()
	await _continue(saved)
	if not await plays.offer("third"):
		return
	t.check(not main.story.voices.dyer.visible and main.story.crossing.east.back.lift>1.22,"neither the man nor the bar resets on return")


func _evening(route: String) -> Dictionary:
	var kept := arrival(route)
	kept.journey.merge({"step":"watch","elapsed":280.0,"claim":"aunt","copied":"blank","board":"blank","address":false,
			"talked":["separated"] if route=="gate" else []},true)
	return kept


func door_signal() -> void:
	var shape := Journey.Homecoming
	for n in 4:
		var night := Journey.Homecoming.new()
		night.advance(4.0)
		for i in n:
			t.check(night.knock() and not night.knock(),"each tap is distinct")
			night.advance(0.45)
		var again := Journey.Homecoming.new()
		again.restore(JSON.parse_string(JSON.stringify(night.record())),false)
		t.check(again.beats.size()==n and again.can_tap()==(n<3),"the ring remembers "+str(n))
		var when := night.unfasten()
		t.check(is_equal_approx(when,again.unfasten()) and night.hinge()==0,"the closed bolt after coming back")
		again.advance(when-again.seconds+0.66)
		t.check(again.hinge()>0.6 and again.hinge()<0.91 and not again.knock(),"the old signal cannot be changed once it was heard")
		again.advance(10)
		for role: String in shape.WHO:
			t.check(again.inside() and again.where(role,false)==shape.STOP[role],"one more crossing the sill")
		t.check(again.sound_match(n)==(n!=0),"the new signal can be different")
	for corrupt: Variant in [false,{"seconds":-5,"first":"mother","beats":[1,2]},null,{"seconds":"later","first":null,"beats":[0]}]:
		var other := Journey.Homecoming.new()
		other.restore(corrupt,false)
		t.check(other.seconds==0.0 and other.first=="" and other.beats.size()<=1 and other.can_tap(),"corrupt times cannot leave Masi stuck")
	var misplaced := Journey.new()
	t.check(misplaced.from_save({"route":"five","step":"watch","watch":{"seconds":1321,"first":"sister"}}) and misplaced.step=="home","no invented separation")
	await _continue(_evening("with_him"))
	if not await plays.offer("brass") or not await plays.east_walk([Vector2(6.22,-23.54)]) or not await robot.use("brass"):
		return
	var story: Node = main.story
	var w: RefCounted = story.journey.watch
	var where: float = w.seconds
	main._pause()
	var kept := SaveGame.read()
	await robot.rest(3.04)
	t.check(kept.journey.watch.beats.size()==1 and w.seconds==where,"taking a break between two knocks")
	main._resume()
	await _continue(kept)
	if not await plays.offer("brass",8.0):
		return
	story = main.story
	w = story.journey.watch
	t.check(absf(w.seconds-where)<0.2 and w.can_tap(),"the cover and fade do not use up the answer time")
	if not await robot.use("brass") or not await robot.use("brass"):
		return
	t.check(w.beats.size()==3 and not w.can_tap(),"the younger sister will hear all three")
	if not await plays.east_walk([Vector2(7.23,-26.2)]):
		return
	await robot.until(func() -> bool: return w.hinge()>0.72,18.0,"half-way open")
	var quarter: float = w.hinge()
	main._pause()
	var opening := SaveGame.read()
	main._resume()
	await _continue(opening)
	story = main.story
	if not await robot.until(func() -> bool: return story.crossing!=null and story.crossing._night!=null,7.0,"still September"):
		return
	w = story.journey.watch
	t.check(absf(story.crossing.east.door.rotation.y-quarter)<0.18 and w.beats.size()==3,"the door does not close over them")
	for r: String in ["mother","sister","father"]:
		t.check(story.person(r).wearing_shoes(),"shod at the door after the long road, "+r)
	if not await plays.offer("meet_mother") or not await robot.use("meet_mother"):
		return
	t.check(story.person("grandfather").visible and story.journey.watch.first=="mother","Grandfather is here too")
	if not await plays.offer("secret",95.0):
		return
	for r: String in ["mother","sister","father","grandfather"]:
		t.check(not story.person(r).wearing_shoes(),"shoes put away in October, "+r)
	t.check("I knew it was you." in "\n".join(robot.heard),"the dark proves what she promised in July")
	t.check(story.crossing.east.inner.night.is_empty() and story.crossing.east.door.rotation.y==0 and story.person("grandfather").visible,"the lights are out in October")


func september() -> void:
	await _continue(_evening("alone"))
	if not await plays.evening("sister",0):
		return
	var s: Node = main.story
	var w: RefCounted = s.journey.watch
	t.check(w.beats.is_empty() and w.seconds>36 and w.first=="sister","there is no failed signal")
	t.check("I let Masi" in w.remember(3,false,false),"her account of waiting belongs in the book")
	t.check(not s.person("grandfather").visible and "The same two knocks" in "\n".join(robot.heard),"the people heard before the door was opened")
	main._pause()
	var saved := SaveGame.read()
	main._resume()
	await _continue(saved)
	if not await plays.offer("secret",95.0):
		return
	t.check("waiting to hear it again" in "\n".join(robot.heard) and not main.story.person("grandfather").visible,"silence belongs to this story too")


func late_father() -> void:
	await _continue(_evening("gate"))
	if not await plays.evening("father",1) or not await plays.offer("secret",80.0):
		return
	t.check("I went back to the pump." in "\n".join(robot.heard) and main.story.journey.watch.first=="father","the only person still outside was Father")
	t.check(main.story.person("grandfather").visible and main.story.person("sister").visible,"all five in the yard")
	t.check("scrap" not in main.story.journey.watch.remember(3,true,false),"a blank line never becomes a scrap in the book")

## A stance interval has a fixed point in the world. Once both ends of
## the chain are known the hip, knee and ankle retain their distances.
func footing() -> void:
	for id: String in Person.Stride.ANKLES:
		var person := Person.new(id,id)
		t.root.add_child(person)
		person.stand(Vector3.ZERO,0)
		var stride: RefCounted = person._steps
		var support := true
		var error := 0.0
		var shift := 0.0
		var jump := 0.0
		var l := Vector4.ZERO
		var r := Vector4.ZERO
		for i in 501:
			var u := i*0.002
			stride.pose(u*TAU)
			support = support and (stride.left.y<0.0001 or stride.right.y<0.0001)
			var half: float = stride.length*0.5
			for foot: Vector4 in [stride.left,stride.right]:
				var upper := Vector2(foot.z,half+stride.body.x-foot.w)
				var calf := Vector2(foot.z-foot.x,half+foot.w-foot.y)
				error = maxf(error,maxf(absf(upper.length()-half),absf(calf.length()-half)))
			if i>0:
				jump = maxf(jump,maxf(l.distance_to(stride.left),r.distance_to(stride.right)))
				if u<0.50:
					var step: float = 0.004*stride.span
					shift = maxf(shift,absf((stride.left.x-l.x)+step))
			l = stride.left
			r = stride.right
		t.check(support,id+" always has a foot on the ground")
		t.check(error<0.0001 and shift<0.0001,"both links stay the same length and the supporting foot stays put for "+id)
		t.check(jump<0.025,"no pop as the feet exchange weight for "+id)
		person.free()
	var father := Person.new("Father","father")
	t.root.add_child(father)
	father.stand(Vector3.ZERO,0)
	var grip := Vector3(0.064,1.09,0.248)
	var bag := father.carry("bundle",grip,{"size":0.17})
	father.go_along([Vector3(0,0,2)],0.32,0.23)
	father.give_way(Vector3(0.4,0,0.51),0.63)
	father._process(0.23)
	t.check(father._aside < -0.54 and absf(bag.position.x-grip.x-father._aside)<0.076,"Father steps round me, burden and all")
	father.halt()
	for i in 130:
		father._process(1.0/60.0)
	t.check(father._holder.position.length()<0.003 and bag.position.distance_to(grip)<0.004,"both return to rest together")
	var shade := Story.Morning.PlatformShade.new({"father": father, "mother": null, "sister": null, "grandfather": null})
	t.root.add_child(shade)
	father.stand(Vector3(-16, Story.Morning.Station.FLOOR, 48), 15)
	father.be(true)
	shade._process(0)
	t.same(shade._next, 3, "one patch of shade and one print per shoe")
	father.visible = false
	shade._process(0)
	t.same(shade._next, 0, "no trace of a hidden family member")
	father.visible = true
	father.position.y += 0.14
	shade._process(0)
	t.same(shade._next, 0, "no print on the platform from the carriage")
	shade.free()
	father.free()

## Grandfather has just boarded, but nobody else is in the train
## and he won't go on his own. He must stand to come down again.
func leather() -> void:
	for id: String in Person.Shoes.LAST:
		var p := Person.new(id,id)
		p.shod(true)
		var part := p._pair
		var count := p._parts.size()
		var mesh := part.mesh
		var box := mesh.get_aabb()
		t.check(mesh.get_surface_count()==1 and box.size.y<0.11 and box.size.y>0.046 and box.position.y>=-0.004,id+" fitted for the road")
		t.check(part.get_parent()==p._holder and p._parts.has(part),id+" both feet receive the pose")
		p.shod(false)
		p.shod(true)
		t.check(p.wearing_shoes() and part==p._pair and count==p._parts.size(),id+" only one pair")
		p.free()
	var m := await _train_start()
	var g: Person = main.story.person("grandfather")
	t.check(not g.wearing_shoes() and main.story.stage.shoes.visible,"his shoes are still under the bed")
	m.home.begin("grandfather","rises")
	t.check(g.wearing_shoes() and not g.seated,"he stands")
	m.home.begin("grandfather","aboard")
	t.check(g.wearing_shoes() and g.seated,"the same shoes when he sits")
	m.home.begin("grandfather","down")
	t.check(g.wearing_shoes() and not g.seated,"he stands up before coming down")
	var save: Dictionary = m.home.to_save()
	save.people.grandfather.figure = "elder"
	t.check(m.home.from_save(save) and not g.seated and g.wearing_shoes(),"a saved game with the old seated pose recovers")

## Close the game between sentences, including a line deliberately
## left unwritten. Once in the lampman's hands the card is out of mine.
func card_dry() -> void:
	var night := night_with(["quiet_door", "dyers_gate"])
	var data := night.duplicate(true)
	data.merge({"beat":"line","way":"door","night":night,"seen":["door"]},true)
	await _continue(data)
	await plays.look_round()
	if not await robot.go([Vector2(0.05,2.75),Vector2(-1.9,3.3),Vector2(-3.4,3.05),Vector2(-5.5,3.0),Vector2(-6.7,4.0),Vector2(-7.2,4.4)]):
		return
	if not await robot.use("look_door"):
		return
	await _hears("moves under one finger")
	var at: Vector3 = robot.at()
	main._pause()
	var save := SaveGame.read()
	main._resume()
	t.check(save.post.stage=="look" and save.post.looked==["door"],"the door we tried")
	await _continue(save)
	await plays.look_round()
	t.check(robot.at().distance_to(at)<0.081 and "door" in main.story._sunday.looked,"still by that door")
	if not await robot.go([Vector2(-6.7,4.0),Vector2(-5.5,3.0),Vector2(-3.4,3.05),Vector2(-1.9,3.3),Vector2(0.05,2.75),Vector2(2.2,0.8),Vector2(2.9,-0.2)]):
		return
	if not await robot.use("write"):
		return
	await plays.answer("door")
	for row in ["how","when"]:
		if not await robot.until(func() -> bool: return main.story.reply!=null,10,"room for "+row):
			return
		main._pause()
		save = SaveGame.read()
		main._resume()
		t.check(save.post.stage=="write" and save.post.writing.what=="door" and not save.post.writing.has(row),"the line in ink, up to "+row)
		await _continue(save)
		if not await robot.until(func() -> bool: return main.story.reply!=null,18,"back at "+row):
			return
		var page: Node = main.story._sunday._view
		var sent: String = Text.CARD.what.door
		var reading: String = CaptionDisplay.Punjabi.LINES[sent][Settings.punjabi] if Settings.punjabi < 3 else sent
		t.same(page._original[0], sent, "the card keeps the words that Kiran chose")
		t.check(page._rows[0].text==reading and page._rows[0].visible_ratio==1,"the ink is dry in the current script")
		t.check(not main.story.hud.aim_text.contains("Look round"),"no second look once we have written")
		await plays.answer("none" if row=="how" else "thursday")
	if not await plays.offer("give_card",42):
		return
	await robot.rest(0.76)
	main._pause()
	save = SaveGame.read()
	main._resume()
	var here: Vector3 = main.story.person("lampman").position
	t.check(save.post.stage=="give" and save.post.lamp>0.68 and save.post.lamp<3.4,"lampman on his way")
	await _continue(save)
	if not await plays.offer("give_card",12):
		return
	t.check(main.story.person("lampman").position.distance_to(here)<0.33,"no return to the far end of the lane")
	t.check(main.story.doings.card=={"what":"door","how":"","when":"thursday"} and main.story.doings.card_worth()=="bare","we chose to leave a line empty")
	await plays.give_card()
	if not await _hears("For the other side?",12):
		return
	main._pause()
	save = SaveGame.read()
	main._resume()
	t.same(save.post.stage,"sent","the card has left our hands")
	await _continue(save)
	if await _hears("For the other side?",15):
		t.check(main.story.reply==null and not main.story.hud.aim_text.contains("to the lampman"),"no second delivery")

func _tin_story(what: String,how: String,day: String,claimed: bool) -> Dictionary:
	var save := arrival("door")
	save.doings.card = {"what":what,"how":how,"when":day}
	save.doings.claimed = claimed
	save.journey.merge({"step":"book","board":"blank","copied":"blank","claim":"aunt","answer":"two"},true)
	return save


func under_the_tin() -> void:
	for subject: String in Text.AFTER_CARD:
		for worth: String in Text.AFTER_CARD[subject]:
			t.check(not Doings.Reverse.MARKS.get(subject,{}).get(worth,"").is_empty(),"a pencil note for "+subject+" "+worth)
	var d := Doings.new()
	for bad: Variant in [true,1,{},["here"],"heard","never"]:
		d.from_save({"card":{"what":"well","when":"today"},"pencil":bad,"reading":"speak"})
		t.check(d.pencil=="" and d.reading=="back","nothing was invented on the reverse")
	d.from_save({"card":{"what":"bad"},"reading":"front","pencil":"there"})
	t.check(d.reading=="" and d.pencil=="","no note without a card")
	var data := _tin_story("road","seen","",true)
	await _continue(data)
	if not await plays.offer("tin") or not await plays.east_walk([Vector2(6.84,-26.107),Vector2(6.79,-27.41)]):
		return
	if not await robot.use("tin") or not await robot.until(func()->bool:return main.story.reply is Returned,4,"Masi's card"):
		return
	await robot.rest(0.65)
	t.same(_marked(),"Say_turn","first turn the card over")
	await robot.button(JOY_BUTTON_A)
	await robot.rest(0.71)
	var card_ui := main.story.reply as Returned
	if not t.check(card_ui!=null and card_ui.back and card_ui.d.reading=="back","the pad turns the card"):
		return
	await robot.button(JOY_BUTTON_DPAD_RIGHT)
	t.same(_marked(),"Say_write","move to the pencil")
	await robot.button(JOY_BUTTON_A)
	await robot.rest(0.54)
	var saved := SaveGame.read()
	if not t.check(saved.doings.claimed and saved.doings.reading=="pencil" and saved.doings.pencil=="","the unmade choice"):
		return
	await _continue(saved)
	if not await robot.until(func()->bool:return main.story.reply is Returned,12,"pencil ready again"):
		return
	await robot.rest(0.65)
	t.same(_marked(),"Say_heard","I can tell her now")
	await robot.tap(KEY_E)
	saved = SaveGame.read()
	t.check(saved.doings.reading=="show" and saved.doings.pencil=="heard" and saved.doings.card==data.doings.card,"the new pencil line changes no earlier line")
	await _continue(saved)
	if not await robot.until(func()->bool:return main.story.reply is Returned,12,"show Masi"):
		return
	await robot.rest(0.55)
	card_ui = main.story.reply as Returned
	t.check(_marked()=="Say_speak" and card_ui.back,"opened on my own addition")
	await robot.tap(KEY_E)
	if not await plays.offer("tin",42):
		return
	d = main.story.doings
	t.check("rub the other one out" in "\n".join(robot.heard),"Masi heard what I had to say")
	var lines := Aftermath.lines("door",d,Handkerchief.new())
	t.check(Doings.Reverse.REMEMBER.heard in lines and Text.AFTER_CLAIM not in lines and Text.AFTER_CARD.road.undated in lines,"both dates survive, and the account is truthful")
	if not await robot.use("tin"):
		return
	await robot.rest(0.55)
	card_ui = main.story.reply as Returned
	if not t.check(card_ui!=null and not card_ui.back,"read it again"):
		return
	await robot.tap(KEY_E)
	await robot.rest(0.84)
	t.check(card_ui.back and not card_ui._buttons.any(func(b:Button) ->bool: return b.name=="Say_write"),"one pencil line, never two")
	await robot.tap(KEY_RIGHT)
	await robot.tap(KEY_E)
	t.check(main.story.reply==null and d.reading=="","the card goes back")
	var fresh := _tin_story("well","","today",false)
	fresh.doings.reading="back"
	await _continue(fresh)
	if not await robot.until(func()->bool:return main.story.reply is Returned,12,"the other card"):
		return
	await robot.rest(0.61)
	card_ui = main.story.reply as Returned
	await robot.tap(KEY_RIGHT)
	await robot.tap(KEY_E)
	await robot.rest(0.50)
	t.check(card_ui.lines.size()==3 and _marked()=="Say_here","an honest card has no confession")
	await robot.tap(KEY_RIGHT)
	await robot.tap(KEY_E)
	t.check(main.story.doings.pencil=="there" and SaveGame.read().doings.pencil=="there","I put our old house in the margin")


## Same afternoon either side of half past. All the approach, purchase
## and knocking use normal inputs. Only the starting minute is supplied.
func _at_six(ago: float, at: Vector3, low := false) -> Dictionary:
	var d := night_with(["quiet_door"])
	d.beat = "errand_out"
	d.knots.corners[1] = "coins"
	d.shops = {"elapsed":ago,"child":[at.x,at.y,at.z,0.0,0.0,low]}
	return d


func shutter() -> void:
	var kept := _at_six(158,Vector3(-7.5,-.1,1.5),true)
	await _continue(kept)
	var q: Story.ShopHour = main.story.shops
	await robot.rest(.4)
	t.check(main.player.crouching,"a hiding place is still a hiding place")
	t.check(q.paper_is_out() and main.story.talks.size()==2,"two conversations at nineteen past")
	main._pause()
	var start := q.elapsed
	var frozen := SaveGame.read()
	await robot.rest(2.1)
	t.near(q.elapsed,start,.0001,"only a pause stops the half hour")
	main._resume()
	await robot.rest(3.4)
	var p: Person = main.story.person("reader")
	t.check(not q.paper_is_out() and main.story.talks.size()==1 and p._led,"the reader goes to the fifth house")
	var spot := p.position
	main.story.checkpoint()
	kept = SaveGame.read()
	t.check(kept.shops.talks.size()==1 and not kept.shops.talks.has("shelter"),"no words after he took the paper")
	await _continue(kept)
	q = main.story.shops
	p = main.story.person("reader")
	t.check(p.position.distance_to(spot)<.11,"the folded paper travels from the right place")
	t.check(q.elapsed>=kept.shops.elapsed and main.story.talks.size()==1,"the shelter never restarts")
	t.check(main.story.talks[0].at_line==kept.shops.talks.shop.line,"the counter conversation stays on its own line")
	t.near(main.story.talks[0]._left,kept.shops.talks.shop.left,.10,"the moment of the next word stays put")
	await robot.rest(6.6)
	t.check(p.position.distance_to(Lane.NEIGHBOUR_DOOR)<1.25 and p.held("newspaper")==null,"a fifth reader gets the paper")
	t.check(main.stage.lane.folded_paper.visible and absf(p.position.y-Lane.ROOM_FLOOR)<.005,"a loose rail and a raised doorstep")
	await robot.rest(39.0)
	t.check(not q.lamp_at_counter() and main.story.talks.is_empty(),"at twenty five past, the lampman is on his way")
	t.check(main.story.person("lampman").position.x<4.8,"the lamp is moving")
	await robot.tap(KEY_TAB)
	await robot.rest(37.0)
	t.check(q.closed() and main.story.kerchief!=null and main.stage.lane.shutter.visible,"the shutter comes down while a corner is untied")
	t.check(not main.story.person("keeper").visible,"the counter is empty")
	await robot.tap(KEY_TAB)
	await plays.beat("errand_back",8.0)
	await robot.until(func() -> bool: return main.story.shops.live,10.0,"people at home")
	t.check(main.story.doings.errand=="shut" and main.story.knots.is_tied("coins"),"no purchases without the child")
	await robot.go([Vector2(-6.4,1.5),Vector2(-5.7,3.05),Vector2(-3.9,3.0),Vector2(-2.2,2.75)])
	await plays.deliver()
	t.check(main.story.doings.errand=="empty" and not main.story.knots.is_tied("coins"),"Mother gets the coins back")
	t.check("pickle jar" in "\n".join(robot.heard),"the little sister tastes the brine")
	await _continue(frozen)
	t.check(main.story.talks[0].at_line==int(frozen.shops.talks.shelter.line) and main.story.shops.minute()==18*60+19,"a suspended sentence at the exact minute")


func borrow() -> void:
	# Customer through before the bell. Mid-conversation Continue cannot charge her twice.
	await _continue(_at_six(238.0, Vector3(6.9,-.1,-12.2)))
	await robot.use("buy")
	await robot.until(func() -> bool: return main.story.reply!=null,30.0,"change, even though it has now struck")
	t.check(main.story.shops.elapsed>=240.0 and main.story.shops.sale=="change" and not main.stage.lane.shutter.visible,"a customer who came before the bell")
	var kept := SaveGame.read()
	t.check(kept.shops.sale=="change" and not "coins" in kept.knots.corners,"paid once")
	await _continue(kept)
	await plays.answer("coin")
	await plays.beat("errand_back",45.0)
	t.check(main.story.doings.coin=="coin" and main.story.doings.errand=="bought" and not "coins" in main.sounds.played,"the small coin came back")
	# Missed it, with the quiet knock in a corner.
	await _continue(_at_six(239.3, Vector3(-6.85,-.1,4.32)))
	await plays.beat("errand_back",8)
	await robot.until(func() -> bool: return main.story.shops.live,9,"back in the lane")
	t.check(main.story.spots.any(func(s) -> bool: return s.id=="borrow"),"another way to carry something home")
	await robot.use("borrow")
	await robot.until(func() -> bool: return main.story.doings.errand=="borrowed" and not main.story.speaking,60,"to owe an onion")
	t.check(main.sounds.played.count("knock_low")==2 and not main.stage.lane.neighbour_door.is_open,"she knew who it was by the knock")
	kept = SaveGame.read()
	await _continue(kept)
	t.check(main.story.doings.errand=="borrowed" and not main.story.spots.any(func(s) -> bool: return s.id=="borrow"),"one twist of paper, once")
	t.check(robot.at().distance_to(Vector3(-6.85,-.1,4.32))<.22,"the player keeps her place")
	await robot.go([Vector2(-6.4,3.1),Vector2(-5.7,3.05),Vector2(-3.9,3.0),Vector2(-2.2,2.75)])
	await plays.deliver()
	t.check("A purple onion." in "\n".join(robot.heard) and not main.story.knots.is_tied("coins"),"Mother learns what they owe")
	t.check("purple onion" in "\n".join(Aftermath.lines("door",main.story.doings,main.story.knots)),"the last pages remember a neighbour's kindness")


func return_lane() -> void:
	await _continue(_at_six(12.0,Vector3(6.90,-.10,-12.2)))
	await plays.buy()
	var s: Story = main.story
	t.check(s.shops.elapsed<100 and s.person("keeper").visible and not main.stage.lane.shutter.visible,"the shop keeps its own hours")
	t.check(s.person("reader").held("newspaper")!=null and s.talks.size()==2,"father's whispers and an argument carry on")
	var saved := SaveGame.read()
	await _continue(saved)
	s = main.story
	t.check(s.doings.coin=="chickpeas" and s.shops.elapsed>=saved.shops.elapsed,"the clock goes on from the sale")
	t.check(s.shops.elapsed<100 and s.person("keeper").visible and not main.stage.lane.shutter.visible,"still open on Continue")
	await plays.way_home(false)
	await robot.until(func() -> bool: return s.shops.elapsed>166.7,168,"the fifth house on the way back")
	t.check(s.talks.size()==1 and s.person("reader").held("newspaper").scale.x<.55,"the argument stops before the paper leaves his hand")
	s.checkpoint()
	await _continue(SaveGame.read())
	s = main.story
	await robot.rest(.58)
	t.check(s.person("reader").held("newspaper")==null and main.stage.lane.folded_paper.visible,"a single paper survives a mid-fold interruption")
	await robot.rest(74)
	t.check(s.shops.closed() and main.stage.lane.shutter.visible and not s.person("keeper").visible,"a shutter falls behind her")
	t.check(s.doings.coin=="chickpeas" and s.doings.errand=="bought","no second errand")
	await plays.deliver()
	t.check("I will eat half" in "\n".join(robot.heard),"the chickpeas reached home")


func paper_hands() -> void:
	await _continue(_at_six(159.2,Vector3(-6.3,-.1,5.32)))
	var p: Person = main.story.person("reader")
	if not t.check(p._arms!=null,"the reader bends at the elbow"):
		return
	var left := p._arms.left
	var right := p._arms.right
	var l := left.hand
	var r := right.hand
	var sampled := 0
	var smallest := 1.0
	var most := 0.0
	var lost := 0.0
	var error := 0.0
	var arm_length := 0.0
	for i in 700:
		await robot.step()
		for arm: Person.Arms.Arm in [left,right]:
			var elbow := arm.shoulder+arm.upper*(arm.joint-arm.shoulder)
			var fingertip := elbow+arm.lower*(arm.grip-arm.joint)
			error = maxf(error,fingertip.distance_to(arm.hand))
			arm_length = maxf(arm_length,absf(elbow.distance_to(fingertip)-arm.b))
			arm_length = maxf(arm_length,absf(elbow.distance_to(arm.shoulder)-arm.a))
		if p.held("newspaper")!=null:
			lost = maxf(lost,maxf(left.hand.distance_to(p._arms._l),right.hand.distance_to(p._arms._r)))
			smallest = minf(smallest,left.hand.distance_to(right.hand))
			sampled += 1
		most = maxf(most,maxf(l.distance_to(left.hand),r.distance_to(right.hand)))
		l = left.hand
		r = right.hand
	t.check(sampled>400 and error<.00002 and arm_length<.00002,"both arms over the walk "+str([sampled,error,arm_length]))
	t.check(lost<.025 and smallest<.22 and smallest>.13,"pinch both edges as he folds "+str([lost,smallest]))
	t.check(most<.052 and maxf(l.y,r.y)<1.0,"his hands come away gradually "+str([most,l.y,r.y]))


## The same paper can be read at the shelter, interrupted there and
## found again in its next owner's door. Time passes while it is open.
func small_type() -> void:
	await _continue(_at_six(158.0,Vector3(-7.45,-.1,-1.82)))
	await robot.use("print")
	if not t.check(main.story.reply is Story.ShopHour.Print,"he holds out last week's paper"):
		return
	await robot.rest(.53)
	var page: Story.ShopHour.Print = main.story.reply
	t.check(page.fold=="seen" and page.lines.size()==2,"seeing the title isn't reading the qualification")
	await robot.touch(page._lower.get_global_transform()*Vector2(343,92))
	await robot.rest(1.43)
	t.check(main.story.doings.fold=="read","touch opens the fold")
	t.check(page.gone and page.lines==[["away","Look up"]],"the report can still be read, the paper has moved on")
	main.story.checkpoint()
	var half := SaveGame.read()
	t.check(half.shops.held_at=="shelter","the eye remembers")
	await _continue(half)
	await robot.rest(.55)
	page = main.story.reply
	if not t.check(page!=null and page.gone and page.fold=="read","no second chance to write on a memory"):
		return
	await robot.tap(KEY_E)
	await robot.rest(9.0)
	await robot.go([Vector2(-6.32,-1.32),Vector2(-6.32,3.1),Vector2(-6.8,4.61)])
	await robot.use("print_door")
	await robot.rest(.49)
	page = main.story.reply
	if not t.check(page!=null and page.at_door and page.lines.size()==3,"find the sheet at the door"):
		return
	await robot.touch(page._top.get_global_transform()*Vector2(355,280))
	await robot.rest(.8)
	t.check(main.story.doings.fold=="lahore" and page.lines.size()==1,"put a ring round the place on the printed sheet")
	await _continue(SaveGame.read())
	await robot.rest(.6)
	page = main.story.reply
	if not t.check(page!=null and page.at_door and page.fold=="lahore" and page.lines.size()==1,"stop even as the pencil is going round"):
		return
	await robot.button(JOY_BUTTON_X)
	await robot.rest(.4)
	t.check(main.story.reply==null and main.story.shops.held_at=="" and not "pencil" in main.sounds.played,"lay down the sheet with a pad")
	await _continue(_at_six(124.0,Vector3(-7.45,-.1,-1.82)))
	await robot.use("print")
	await plays.answer("open")
	await robot.rest(.75)
	await plays.answer("until")
	await robot.rest(.58)
	await plays.answer("away")
	t.check(main.story.doings.fold=="until" and main.sounds.played.count("pencil")==1,"a single red line in the crease")
	t.check(not main.story.knots.knows("line_known",Facts.Part.WHAT),"reading the Act never plants a rumour")
	t.check("school" in "\n".join(Aftermath.shops(main.story.doings)),"the word turns up in Amritsar")


func in_margin() -> void:
	var kept := night_with(["line_known"],{"fold":"read"})
	kept.beat = "tell"
	await _continue(kept)
	await robot.rest(.5)
	main.story.kerchief._marks[0].grab_focus()
	await robot.tap(KEY_E)
	await plays.beat("bundle",47.)
	var kitchen := "\n".join(robot.heard)
	t.check(main.story.told=="line_known" and "In the crease." in kitchen and not Text.TOLD.line_known[0][1] in kitchen,"Father gets both accounts")
	kept = night_with([],{"fold":"lahore"})
	kept.beat = "bundle"
	await _continue(kept)
	await plays.three_things(["key","seeds","doll"])
	await robot.go(Plays.OUT_ON_SUNDAY)
	await robot.go(Plays.TO_NEIGHBOUR)
	await plays.tell("neighbour","nothing")
	t.check("width of a tonga" in "\n".join(robot.heard),"the neighbour sees a fence round Lahore")
	t.same(main.story.knots.parts("quiet_door"),Facts.Part.WHAT|Facts.Part.CAUSE,"she explains the knock, without supplying a date")
	await robot.go(Plays.TO_READER)
	await plays.tell("reader","quiet_door")
	t.check(main.story.doings.outcome("reader")=="door","something learned in return can still help somebody else")


func half_told() -> void:
	for case: Array in [["line_known","read"],["line_known","seen"],["station_road",""]]:
		var kept := night_with([case[0]],{"fold":case[1]})
		kept.beat = "tell"
		kept.knots.heard[case[0]].parts = Facts.Part.CAUSE
		await _continue(kept)
		await robot.rest(.51)
		main.story.kerchief._marks[0].grab_focus()
		await robot.tap(KEY_E)
		await plays.beat("bundle",47)
		var said := "\n".join(robot.heard)
		t.check(not Text.TOLD[case[0]][0][1] in said and not Text.SCENES.tell_paper[0][1] in said,"no invented report for "+str(case))
		if case[1]=="read":
			t.check("I read it myself" in said and main.story.told=="line_known","a first-hand reading is still available")
		else:
			t.check("the end of something" in said and main.story.told=="","Father cannot act on a road he never heard about")


func ladder() -> void:
	var kept := _at_six(22.,Vector3(-.15,.0,-2.42))
	await _continue(kept)
	await robot.use("up")
	var h: Story.ShopHour = main.story.shops
	t.check(h.roof.climbing and h.roof.up and not main.player.can_move,"both hands are busy on the ladder")
	await robot.rest(2.92)
	await robot.tap(KEY_TAB)
	t.check(main.story.kerchief==null and h.roof.climbing and robot.at().y>1.55 and robot.at().y<2.77,"no knot in mid-air")
	var midway := robot.at()
	main._pause()
	var when := h.elapsed
	await robot.rest(1.0)
	t.near(h.elapsed,when,.001,"the child can pause on a rung")
	t.check(robot.at()==midway,"a foot stays put on the rung")
	main._resume()
	main.story.checkpoint()
	kept = SaveGame.read()
	t.check(kept.shops.roof.get("up")==true,"a climb is saved")
	await _continue(kept)
	h = main.story.shops
	t.check(robot.at().distance_to(midway)<.125,"resume on the same rung")
	await robot.rest(4.2)
	t.check(h.roof.Terrace.upstairs(robot.at()) and main.player.can_look and main.player.can_move,"feet on our roof")
	t.check(h.elapsed>28.8 and h.elapsed<30.,"the errand takes seven seconds longer")
	robot.press(KEY_W)
	await robot.rest(2.22)
	robot.release(KEY_W)
	await robot.rest(.18)
	t.check(robot.at().z < -9.2 and robot.at().z > -9.6 and h.roof.Terrace.upstairs(robot.at()),"the coping keeps our feet on the roof")
	await robot.go([Vector2(.01,-7.75),Vector2(2.05,-7.75)])
	robot.face(Vector3(5.,4.7,-7.76))
	robot.press(KEY_W)
	await robot.rest(.57)
	robot.release(KEY_W)
	t.check(robot.at().x<2.6 and robot.at().x>2.11,"a cot at the far side blocks the way")
	await robot.go([Vector2(1.65,-6.9),Vector2(.15,-5.45)])
	main.story.checkpoint()
	var back := robot.at()
	await _continue(SaveGame.read())
	h = main.story.shops
	t.check(robot.at().distance_to(back)<.12,"a save keeps the child upstairs")
	await robot.use("down")
	await robot.rest(3.52)
	var high := robot.at()
	t.check(h.roof.climbing and not h.roof.up and high.y>=1.5 and high.y<=2.6,"descending over the edge")
	main.story.checkpoint()
	await _continue(SaveGame.read())
	h = main.story.shops
	t.check(robot.at().distance_to(high)<.135 and not h.roof.up,"a halfway descent resumes with a downward step")
	await robot.rest(3.72)
	t.check(robot.at().distance_to(h.roof.FOOT)<.07 and main.player.can_move and main.player.seat_eye==0.0,"back beside the ladder")
	t.check("rung" in main.sounds.played and "flex" in main.sounds.played,"the lower rungs creak again")
	await robot.go([Vector2(-.64,-1.2),Vector2(-.69,1.8)])
	t.check(robot.at().y>-.1 and robot.at().y<.1,"able to walk across the yard")


func last_rung() -> void:
	await _continue(_at_six(236.7,Vector3(-.05,0,-2.27)))
	var h: Story.ShopHour = main.story.shops
	await robot.use("up")
	await robot.rest(3.96)
	t.check(h.closed() and main.story.beat=="errand_out" and h.roof.climbing,"a shutter heard from the ladder never cuts short a climb")
	main.story.checkpoint()
	await _continue(SaveGame.read())
	h = main.story.shops
	await plays.beat("errand_back",6.)
	await robot.until(func() -> bool: return h.live,9.,"family reaches the yard")
	t.check(h.roof.Terrace.upstairs(robot.at()) and main.story.doings.errand=="shut","the family moved while Kiran was on the roof")
	var orig := Vector2(main.player.yaw,main.player.pitch)
	Settings.steady_view = true
	await robot.use("down")
	orig = Vector2(main.player.yaw,main.player.pitch)
	await robot.rest(7.22)
	t.check(robot.at().distance_to(h.roof.FOOT)<.07 and not h.roof.climbing,"a way down after closing time")
	t.check(Vector2(main.player.yaw,main.player.pitch).distance_to(orig)<.001,"steady view keeps the chosen angle")
	Settings.steady_view = false
	await robot.go([Vector2(-.60,1.64),Vector2(-.94,2.72)])
	t.check(main.story.knots.is_tied("coins") and h.closed(),"the detour costs time, not the money")


func _at_tin(when := 22.) -> void:
	await _continue(_at_six(when,Vector3(2.11,3.345,-9.48)))
	await robot.rest(.51)
	await robot.use("tin")
	await robot.rest(.45)


func _thread_length(q: Node) -> float:
	var d := 0.
	for i in 72:
		d += q.point(i/72.).distance_to(q.point((i+1)/72.))
	return d


func operator() -> void:
	await _continue(_at_six(13.,Vector3(-.07,0,-2.37)))
	await robot.use("up")
	await robot.rest(7.5)
	t.check(main.hud.hint_text.contains("blue tin"),"the taps can also be read")
	await robot.go([Vector2(1.8,-5.64),Vector2(2.065,-7.82),Vector2(2.11,-9.49)])
	await robot.rest(.44)
	var l: RefCounted = main.story.shops.roof.line
	var p: Node = l.toy
	t.check(p.noor.visible and p.near_tin.visible,"somebody is waiting")
	t.check(p.sag>1. and p.support>.0,"the thread lies on the coping")
	t.near(_thread_length(p),p.LENGTH,.011,"use all of the thread at rest")
	await robot.use("tin")
	await robot.rest(.49)
	t.check(l.phase=="hold" and main.player.can_move and main.hud.prompt_text.contains("wind"),"pull back or take in the slack")
	t.check(p.sag>.9 and p.tension<.15,"sound cannot travel with the thread loose")
	t.near(_thread_length(p),p.LENGTH,.01,"use the thread in the air")
	robot.face(p.noor.eyes())
	robot.press(KEY_S)
	await robot.until(func() -> bool: return p.tension>.98,1.1,"step back for a taut thread")
	await robot.rest(.65)
	robot.release(KEY_S)
	await robot.rest(.31)
	t.check(main.player.reach>0. and p.span<=p.LENGTH+.0001 and robot.at().z< -8.36,"holding back cannot stretch the thread")
	t.check(p.sag<.035 and l.active() and "twang" in main.sounds.played,"the thread rings when taut")
	t.check(main.hud.prompt_text.contains("speak") and p.end_b.y>4.99,"Noor raises her tin")
	robot.press(KEY_W)
	await robot.rest(.22)
	robot.release(KEY_W)
	await robot.rest(.26)
	t.check(p.sag>.6 and l.active() and not l.connected(),"stepping forward breaks the connection")
	await robot.tap(KEY_CTRL)
	await robot.rest(.63)
	t.check(not l.active() and not main.story.speaking and not p.hand.visible and p.end_a==p.SILL,"can put the tin down at any time")
	t.check(main.story.doings.number=="" and not str(robot.heard).contains("Shopkeeper"),"the shopkeeper cannot interrupt from the street")
	await robot.use("tin")
	await robot.rest(.44)
	await robot.tap(KEY_E)
	await robot.rest(.8)
	t.check(l.assisted and l.active() and p.tension>.98,"one key takes in the slack")
	await robot.tap(KEY_E)
	await plays.answer("moon",22.)
	await robot.until(func() -> bool: return not l.active(),52.,"the moon gets home")
	t.check(main.story.doings.number=="moon" and "moon" in " ".join(Aftermath.shops(main.story.doings)),"a number to remember")
	t.check(str(robot.heard).contains("shoes") and str(robot.heard).contains("sparrows") and l.toy.noor.visible,"a real answer on the other end")


func exchange() -> void:
	await _at_tin(130.)
	await robot.tap(KEY_E)
	await robot.rest(.87)
	main.story.checkpoint()
	var data := SaveGame.read()
	t.check(data.shops.line.phase=="hold" and data.shops.line.wound,"save a raised tin and the shortened thread")
	await _continue(data)
	var l: RefCounted = main.story.shops.roof.line
	await robot.rest(.84)
	t.check(l.active() and l.toy.tension>.98,"still listening after Continue")
	await robot.tap(KEY_E)
	await robot.until(func() -> bool: return main.story.reply!=null,22.,"a question")
	await robot.rest(2.)
	var eyes := main.player.camera as Camera3D
	var height := eyes.unproject_position(l.toy.noor.eyes()).y / t.root.get_visible_rect().size.y
	t.check(height > .24 and height < .37,"keep the other caller clear of the captions")
	t.check(l.toy.end_a.distance_to(main.player.eyes())<.47 and l.toy.tension>.96,"the arm cannot grow during a long call")
	t.check(l.connected() and main.story.shops.elapsed>l.SUPPER and l.toy.noor.visible,"Noor gives a caller time to answer")
	main.story.checkpoint()
	await _continue(SaveGame.read())
	l = main.story.shops.roof.line
	t.check(main.story.reply!=null and l.toy.noor.visible,"an unfinished call still has an operator")
	await plays.answer("masi")
	await robot.rest(6.)
	main.story.checkpoint()
	data = SaveGame.read()
	t.check(data.shops.line.phase=="answer" and data.shops.line.next>0,"the answer has begun")
	await _continue(data)
	l = main.story.shops.roof.line
	t.check(l.connected() and main.story.doings.number=="masi","the same number resumes")
	await robot.until(func() -> bool: return not l.active(),49.,"the aunt hangs up")
	await robot.rest(3.)
	t.check(str(robot.heard).contains("counts") and not str(robot.heard).contains("Lahore exchange"),"continue with the last words and no repeated choice")
	t.check(not l.toy.noor.visible and main.story.shops.elapsed>160. and not main.story.shops.paper_is_out(),"the paper went on its way during the call")
	t.check(main.player.can_move and main.player.can_look and main.player.reach==0.,"able to move again")


func supper() -> void:
	await _at_tin(134.)
	var l: RefCounted = main.story.shops.roof.line
	await robot.rest(4.1)
	t.check(l.active() and not l.toy.noor.visible and l.toy.end_b==l.toy.RAIL,"the other tin stays behind after supper")
	await robot.tap(KEY_E)
	await robot.rest(.98)
	await robot.tap(KEY_E)
	await robot.until(func() -> bool: return not l.active(),14.,"listen to an empty window")
	t.check(main.story.doings.number=="late" and str(robot.heard).contains("wood"),"hear the other end without inventing a reply")
	await _at_tin(24.)
	l = main.story.shops.roof.line
	await robot.tap(KEY_E)
	await robot.rest(.92)
	await robot.tap(KEY_E)
	await plays.answer("self")
	await robot.until(func() -> bool: return not l.active(),50.,"Kiran finds her own roof")
	t.check(main.story.doings.number=="self" and str(robot.heard).contains("Move over"),"a call to the roof")
	await robot.rest(.67)
	await robot.use("tin")
	await robot.rest(.48)
	await robot.tap(KEY_E)
	await robot.rest(.87)
	await robot.tap(KEY_E)
	await robot.until(func() -> bool: return not l.active(),18.,"trade places with the operator")
	t.check(main.story.doings.number=="self" and str(robot.heard).contains("kitchen"),"a second call trades places and preserves the first")


func _reopen_pack() -> Node:
	main._pause()
	var save := SaveGame.read()
	var q: Node = main.story._packing
	var when: float = q.elapsed
	var position := robot.at()
	await robot.rest(.22)
	t.near(q.elapsed,when,.0001,"time stands still on pause on Sunday")
	t.check(save.packing.phase==q.phase and save.packing.held==q.held,"the same hand and cloth after saving")
	main._resume()
	await _continue(save)
	q = main.story._packing
	if q==null:
		t.check(false,"no fresh start when Sunday's progress is known")
		return null
	t.check(robot.at().distance_to(position)<.12,"on the same stone after Continue")
	t.near(q.elapsed,when,.15,"the courtyard keeps the hour")
	return q


func cloth_again() -> void:
	var data := night_with(["quiet_door","dyers_gate"])
	data.beat = "bundle"
	await _continue(data)
	await robot.until(func() -> bool: return main.hud.aim_text.contains("0 of 3"),40.,"choose three things")
	await robot.go([Plays.YARD])
	await plays.pack("key")
	await robot.go(Plays.TO_THING.doll)
	await robot.use("take_doll")
	t.check(main.story.speaking and main.story._packing.held=="doll","stop during a sister's sentence")
	var q: Node = await _reopen_pack()
	if q==null:
		return
	t.check(q.held=="doll" and q._things.doll.get_parent()==main.player.camera,"continue with a doll in hand")
	t.check((q._things.key.position as Vector3).distance_to(Places.CLOTH+Places.IN_CLOTH[0])<.02,"key stays where it was laid")
	t.check(main.story.doings.carried==["key"] and main.hud.aim_text.contains("1 of 3"),"the doll is separate")
	await robot.until(func() -> bool: return not main.story.speaking,8.,"finish the sister's thought")
	t.check(str(robot.heard).contains("sit on top"),"the interrupted words resume")
	await robot.use("back_doll")
	await robot.go([Plays.YARD])
	await plays.pack("papers")
	await plays.pack("blanket")
	await robot.go(Plays.TO_CLOTH)
	await robot.use("out")
	q = await _reopen_pack()
	if q==null:
		return
	t.check(q.held=="blanket" and main.story.doings.carried==["key","papers"],"the top blanket is out of the cloth")
	await robot.use("lay")
	await robot.until(func() -> bool: return not main.story.speaking,6.,"three, again")
	await robot.use("done")
	await robot.rest(4.1)
	q = await _reopen_pack()
	if q==null:
		return
	t.check(q.phase=="tied" and not q._things.has("papers") and q._things.has("doll"),"no second copy of the packed things")
	await robot.until(func() -> bool: return main.stage.lane.home_door.is_open,28.,"the lane opens after reloading")
	t.check(main.story.doings.carried==["key","papers","blanket"] and q.phase=="lane","the three stay together")
	t.check(main.story.spots.all(func(a: RefCounted) -> bool: return not a.id.begins_with("take_")),"a tied cloth cannot be packed a second time")


func where_we_left() -> void:
	var data := night_with(["quiet_door","dyers_gate","station_road"])
	data.beat = "bundle"
	await _continue(data)
	await plays.three_things(["seeds","doll","key"])
	await robot.go(Plays.OUT_ON_SUNDAY)
	await robot.go(Plays.TO_NEIGHBOUR)
	await robot.use("bye_neighbour")
	await robot.until(func() -> bool: return main.story.reply!=null,22.,"a question next door")
	var q: Node = await _reopen_pack()
	if q==null:
		return
	t.check(main.story.reply!=null and q._who=="neighbour" and q._asked==["neighbour"],"a question is still open in the lane")
	t.check(q.alone and main.story.talks.size()==1 and q._stays.get("line")>=0,"the conversation at home was underway")
	await plays.answer("nothing")
	await robot.until(func() -> bool: return not main.story.speaking,25.,"blankets")
	await robot.go(Plays.TO_READER)
	await robot.use("bye_reader")
	await plays.answer("quiet_door")
	await robot.rest(1.3)
	t.check(q._course=="reply" and main.story.doings.outcome("reader")=="door","he has heard about the hinge")
	var at_home: int = main.story.talks[0].at_line
	q = await _reopen_pack()
	if q==null:
		return
	t.check(main.story.speaking and main.story.reply==null and q._course=="reply","no second choice after the advice was given")
	t.check(main.story.talks[0].at_line==at_home and q._asked==["neighbour","reader"],"the family at home and two visits continue")
	await robot.until(func() -> bool: return not main.story.speaking,34.,"what the man said")
	await robot.go(Plays.TO_CARTER)
	await plays.tell("carter","dyers_gate")
	await robot.go(Plays.HOME_FROM_CARTER)
	robot.press(KEY_CTRL)
	await robot.rest(.56)
	q = await _reopen_pack()
	if q==null:
		return
	t.check(main.player.crouching and main.hud.aim_text==Text.AIMS["go_home"],"still out of sight with the three questions answered")
	t.check(main.story.doings.outcome("reader")=="door" and main.story.doings.outcome("carter")=="wheels","every answer survives")
	await robot.tap(KEY_C)
	await plays.home_on_sunday()
	t.check(SaveGame.read().doings.carried==["seeds","doll","key"],"the same bundle on Wednesday")


func _second_call(when := 299., at := Vector3(2.11,3.345,-9.48), before := "") -> void:
	var data := night_with(["quiet_door"])
	data.beat = "bundle"
	data.doings = {"carried":["key","seeds","doll"],"number":"moon","measure":before}
	data.packing = {"phase":"lane","elapsed":when,"child":[at.x,at.y,at.z,0.,0.,false]}
	await _continue(data)
	await robot.rest(.54)


func _sunday_tin() -> void:
	await robot.use("tin")
	await robot.rest(.48)
	await robot.tap(KEY_E)
	await robot.rest(1.12)
	await robot.tap(KEY_E)
	await robot.rest(.53)


func thread() -> void:
	await _second_call(274.,Vector3(-.13,.0,-2.38))
	await robot.use("up")
	await robot.rest(2.94)
	var q: Node = await _reopen_pack()
	t.check(q.roof.climbing and q.roof.up,"continue on Sunday's ladder")
	await robot.rest(4.43)
	await robot.go([Vector2(1.8,-5.64),Vector2(2.065,-7.82),Vector2(2.11,-9.49)])
	await robot.rest(.44)
	await _sunday_tin()
	var l: RefCounted = q.roof.line
	t.check(l.connected() and l.phase=="hello","Salma's call is distinct from July")
	if not await robot.until(func() -> bool: return main.story.reply!=null,50.,"space on our door"):
		return
	await robot.rest(8.)
	t.check(l.toy.noor.visible and q.elapsed>l.SEWING,"stay at the window while the family waits")
	q = await _reopen_pack()
	l = q.roof.line
	t.check(l.phase=="choose" and main.story.reply!=null,"pick up at the same question")
	await plays.answer("room")
	if not await robot.until(func() -> bool: return l.phase=="slide",20.,"the reel"):
		return
	await robot.rest(1.33)
	t.check(is_instance_valid(l.reel.spool) and l.reel.along<.001 and not l.reel.low,"the child must lower this end first")
	await robot.tap(KEY_E)
	if not await robot.until(func() -> bool: return l.reel.along>.23,6.,"come down the thread"):
		return
	var distance: float = l.reel.along
	var speed: float = l.reel.speed
	t.check(l.reel.ring.position.distance_to(l.toy.point(lerpf(.979,.021,distance)))<.001,"the ring is on the thread")
	q = await _reopen_pack()
	l = q.roof.line
	t.near(l.reel.speed,speed,.05,"velocity on Continue")
	t.near(l.reel.along,distance,.02,"distance down the thread")
	t.check(l.reel.low and main.story.doings.number=="moon","hand stays down and the first call is remembered")
	await robot.tap(KEY_E)
	await robot.rest(1.11)
	t.check(l.reel.speed<speed and l.phase=="slide","lifting the tin slows the ring")
	await robot.tap(KEY_E)
	await robot.until(func() -> bool: return l.phase=="arrived",9.,"in our hands")
	await robot.rest(1.8)
	q = await _reopen_pack()
	l = q.roof.line
	t.check(l.phase=="arrived" and main.story.doings.measure=="spool","Kiran keeps the length")
	await robot.until(func() -> bool: return not l.active(),32.,"leave with the thread in a pocket")
	await robot.rest(2.7)
	t.check(not l.toy.noor.visible and main.player.can_move and main.player.reach==.0 and not main.story.speaking,"Noor has gone to her fitting")
	await robot.go([Vector2(2.,-7.82),Vector2(1.69,-5.64),Vector2(-.14,-5.52)])
	await robot.use("down")
	await robot.rest(7.16)
	t.check(robot.at().distance_to(q.roof.FOOT)<.13,"back to the courtyard on Sunday")


func window() -> void:
	await _second_call(324.)
	await _sunday_tin()
	var l: RefCounted = main.story._packing.roof.line
	t.check(not l.toy.noor.visible and not l.connected(),"fitting without Kiran")
	await robot.until(func() -> bool: return not l.active(),14.,"no answer")
	t.check(main.story.doings.measure=="late" and main.story.doings.number=="moon","a missed Sunday cannot overwrite July")
	await _second_call(61.)
	await _sunday_tin()
	await plays.answer("here",55.)
	l = main.story._packing.roof.line
	await robot.until(func() -> bool: return not l.active(),28.,"a place on her side")
	t.check(main.story.doings.measure=="declined" and not is_instance_valid(l.reel.ring),"Salma can stay with her own shutter")


func heights() -> void:
	await _continue(_at_six(38.,Vector3(2.41,0.,-3.50)))
	await robot.rest(.47)
	await robot.use("measure")
	await robot.rest(1.43)
	t.check(main.hud.spoken.contains("toes") and not main.stage.heights.line.visible,"remember being measured before the call")
	await _second_call(116.,Vector3(2.383,.0,-3.527),"spool")
	t.check(str(Aftermath.shops(main.story.doings)).contains("my pocket"),"keep the thread even if the door is missed")
	await robot.use("hang")
	await robot.rest(1.36)
	var q: Node = await _reopen_pack()
	var m: RefCounted = q.measure
	t.check(m.phase=="open" and m.hands.visible and not main.stage.heights.pencil.visible,"still holding the pencil")
	await robot.rest(1.97)
	t.near(m.hands.knot.position.y,.101,.001,"the knot hangs over the stone")
	t.check(main.hud.prompt_text.contains("stone"),"read how to lower it")
	await robot.rest(3.22)
	var sister: Vector3 = main.story.person("sister").position
	q = await _reopen_pack()
	t.check(sister.distance_to(main.story.person("sister").position)<.025 and sister.distance_to(q.measure.AT)<.025,"her sister keeps walking while the knot waits and stays there through a reload")
	await robot.tap(KEY_E)
	await robot.rest(.46)
	q = await _reopen_pack()
	m = q.measure
	t.check(m.phase=="lower","let the thread fall the last inch")
	await robot.rest(2.15)
	t.near(m.hands.knot.position.y,.0,.001,"the knot touches the stone")
	t.check(main.hud.prompt_text.contains("Salma") and not main.stage.heights.line.visible,"the new mark waits for Kiran")
	await robot.tap(KEY_E)
	await robot.rest(.39)
	var extent: float = main.stage.heights.line.scale.x
	t.check(m.phase=="write" and extent>.04 and extent<.98,"a pencil stroke in progress")
	q = await _reopen_pack()
	m = q.measure
	t.near(main.stage.heights.line.scale.x,extent,.16,"finish the same line")
	await robot.rest(3.5)
	t.check(m.phase=="sister" and main.story.doings.measure=="mark","the mark has taken")
	t.check(main.story.person("sister").position.distance_to(m.AT)<.017 and main.story.person("sister").figure=="girl_up","standing by her earlier mark")
	q = await _reopen_pack()
	await robot.until(func() -> bool: return not main.story.speaking,40.,"keep a pencil above the line")
	t.check(main.stage.heights.pencil.visible and main.stage.heights.line.visible,"the pencil is back")
	t.near(main.stage.heights.line.global_position.y,1.22,.0008,"Salma's height")
	t.check(main.player.can_move and main.player.can_look and main.player.seat_eye==.0,"free to go afterwards")
	await robot.use("measure")
	await robot.rest(1.12)
	t.check(main.hud.spoken.contains("blue one"),"remember the new mark")
	t.check(str(Aftermath.shops(main.story.doings)).contains("three of us"),"a door holds three heights")
	var data := night_with(["quiet_door"])
	data.doings = main.story.doings.to_save()
	await _continue(data)
	t.check(main.stage.heights.line.visible and main.story.doings.measure=="mark","the line survives into the night of the fourteenth")


func steady_heights() -> void:
	await _second_call(438.,Vector3(2.52,.0,-3.65),"spool")
	Settings.steady_view = true
	await robot.use("hang")
	var eyes := Vector2(main.player.yaw,main.player.pitch)
	await robot.rest(3.52)
	await robot.tap(KEY_E)
	await robot.rest(2.21)
	await robot.tap(KEY_E)
	await robot.rest(3.91)
	t.check(eyes.distance_to(Vector2(main.player.yaw,main.player.pitch))<.001 and main.stage.heights.line.visible,"steady view can draw without a camera turn")
	Settings.steady_view = false


## Start at the station road. From here on only the ordinary movement
## controls are used. The two sites and the station share the family clock.
func _to_garden() -> Node:
	var m := await _train_start()
	main.player.place(Vector3(-12.75,-.11,33.0),90.)
	await robot.rest(.4)
	var before: float = m.clock.minute
	if not await robot.go(Byway.WALK):
		return null
	t.check(m.station.byway.garden!=null,"the arches lead through to Hazuri Bagh")
	t.check(m.clock.minute>before+6.0,"the journey out has a cost")
	var pavilion := Byway.Garden.locate(Byway.Garden.PAVILION)
	if not await _walk_in_garden([[-54,pavilion.z],[-13,pavilion.z],[0,pavilion.z]]):
		return null
	t.check(robot.at().y>.74 and robot.at().y<.85,"Kiran walks up the steps")
	t.check(m.clock.minute<460.0,"there is still time to go home")
	return m


func _walk_in_garden(points: Array) -> bool:
	for p: Array in points:
		var w := Byway.local_to_world(Vector3(p[0],0,p[1]))
		if not await robot.go([Vector2(w.x,w.z)],.12):
			return false
		t.check(Story.Morning.valid_record(main.story.morning.to_save()),
			"the family save accepts the foot of the child at " + str(p))
	return true


func _at_garden_save(m: Node) -> Node:
	await robot.tap(KEY_ESCAPE)
	var mark := SaveGame.read()
	t.check(Story.playable(mark),"a pause during the visit can be continued")
	var before := robot.at()
	var minute: float = m.clock.minute
	var station_clock: float = m.clock.minute
	var wrong: Dictionary = mark.duplicate(true)
	wrong.hour.child[0] = -167.0
	wrong.hour.child[2] = 34.0
	t.check(not Story.playable(wrong),"a point behind the houses is outside the street")
	wrong.hour.child[0] = -800.0
	t.check(not Story.playable(wrong),"out of range coordinates are still rejected")
	await robot.rest(.8)
	t.near(station_clock,m.clock.minute,.0001,"the settings pause both clocks together")
	m = await _train_start(mark)
	t.near(m.clock.minute,minute,.03,"Continue keeps the family clock")
	t.check(m.station.byway.garden!=null and robot.at().distance_to(before)<.1,"the floor and the child come back together")
	return m


func walk_west() -> void:
	var m: Node = await _to_garden()
	if not m:
		return
	# West through the garden and across the reservoir court.
	if not await _walk_in_garden([[0,277],[0,182],[0,148],[11,94],[11,67],[0,-6]]):
		return
	m = await _at_garden_save(m)
	if not await _walk_in_garden([[11,67],[11,94],[0,148],[0,182],[0,277],[0,295.5],[-14,295.5],[-50,294]]):
		return
	var reverse := Byway.WALK.duplicate()
	reverse.reverse()
	if not await robot.go(reverse):
		return
	t.check(m.how=="" and m.clock.minute>460 and m.clock.minute<520,"a child walking back from the hall gets back before the train")
	t.check(m.home.doing.lampman=="rests","while Kiran walked, the lampman went to the shelter")


func walk_fort() -> void:
	var m: Node = await _to_garden()
	if not m:
		return
	var d := Byway.Garden.locate(Byway.Garden.DERA)
	if not await _walk_in_garden([[0,311],[d.x,311],[d.x,d.z-3],[d.x+2.7,d.z-3],
			[d.x+2.7,d.z+3],[d.x,d.z+3]]):
		return
	m = await _at_garden_save(m)
	await _wait_for_train(m,510.)
	t.check(m.train.standing,"the household train arrives even from Dera Sahib")
	await _wait_for_train(m,520.4)
	t.same(m.how,"missed","the end of the service remains irreversible at the shrine")
	var after := SaveGame.read()
	t.check(Story.playable(after) and after.hour.departed,"departure is kept across the city")
	m = await _train_start(after)
	t.same(m.how,"missed","continuing cannot bring back the train")


func _at_printers(minute: float) -> Node:
	var m := await _train_start()
	main.player.place(Vector3(-13.0,-.11,33.),90.)
	if not await robot.go(Byway.WALK.slice(0,4)):
		return null
	if not await robot.go([Vector2(-72.4,21.64),Vector2(-73.59,18.14)]):
		return null
	t.check(m.printers.table!=null,"the table stands in the lane")
	robot.face(PrinterTable.HERE+PrinterTable.BED)
	if minute>m.clock.minute:
		await _wait_for_train(m,minute)
	await robot.rest(.36)
	return m


func _lift_block(m: Node, role: String) -> bool:
	if not await robot.use("press_"+role):
		return false
	if not await robot.until(func() -> bool: return m.printers.phase=="place",35.,"the block in my hand"):
		return false
	await robot.rest(.19)
	t.check(main.hud.prompt_text.contains("sideways") and main.touch_prompt(),"guidance and the touch button are available over the cloth")
	return true


func two_birds() -> void:
	var m := await _at_printers(462.0)
	if not m:
		return
	t.check(m.printers._available(0) and m.printers._available(1),"both women meet at the bench")
	if not await _lift_block(m,"shanti"):
		return
	await robot.tap(KEY_S)
	t.check(main.player.can_move and m.printers.phase=="" and main.story.doings.impressions==Vector2(-1,-1),"stepping back leaves no ink")
	if not await _lift_block(m,"shanti"):
		return
	robot.press(KEY_D)
	await robot.rest(.735)
	robot.release(KEY_D)
	await robot.rest(.08)
	var right: float = m.printers.across
	t.check(right>.59,"a shift of the block to the right")
	m = await _at_garden_save(m)
	if not t.check(m.printers.phase=="place" and not main.player.can_move,"resume with the same block in hand"):
		return
	t.near(m.printers.across,right,.001,"the hand remembers its place")
	await robot.button(JOY_BUTTON_X)
	await robot.rest(.41)
	t.near(main.story.doings.impressions.x,right,.0001,"the colour transfers on contact")
	m = await _at_garden_save(m)
	t.near(main.story.doings.impressions.x,right,.0001,"the wet print survives")
	if not await robot.until(func() -> bool: return main.player.can_move and not main.story.speaking,18.,"the block goes back"):
		return
	t.check(not m.printers._available(0),"the same block cannot print twice")
	if not await _lift_block(m,"farida"):
		return
	t.check(main.hud.prompt_text.contains("over the first bird"),"the cloth warns about an overprint")
	robot.press(KEY_A)
	await robot.rest(.89)
	robot.release(KEY_A)
	await robot.tap(KEY_E)
	await robot.rest(9.)
	var d: Doings = main.story.doings
	t.check(d.impressions.y>0. and d.impressions.y<right-.22,"the two birds look away")
	t.check(Aftermath.shops(d)[0].contains("touch tails"),"a pleat in the printed cloth")
	await robot.tap(KEY_TAB)
	await robot.rest(.23)
	var panel: Node = main.story.kerchief
	t.check(panel!=null and panel.impressions==d.impressions and panel._paint.get_shader_parameter("places")==d.impressions,
		"my marks are on the actual handkerchief")


func last_print() -> void:
	var m := await _at_printers(0.)
	if not m:
		return
	t.check(m.printers._available(0) and not m.printers._available(1),"the second block is still coming")
	t.check(m.printers.women[1].position.x<-130.,"Farida walks independently of the child")
	var loom: PrinterTable = m.printers.table
	t.check(m.printers.women[1].held("block").visible and not loom.blocks[1].visible and
		loom.samples[1].get_shader_parameter("places")==Vector2(-1.,-1.),"the bird is travelling with Farida")
	if not await _lift_block(m,"shanti"):
		return
	await _wait_for_train(m,475.)
	t.check(main.player.can_move and m.printers.phase=="","the child can keep walking when Shanti leaves")
	t.check(not m.printers._available(0) and m.printers._available(1),"the other block has arrived")
	t.check(main.story.doings.impressions.x<0.,"the unused block left no impression")
	t.check(m.printers.women[0].held("block").visible and not m.printers.women[1].held("block").visible and
		loom.samples[1].get_shader_parameter("places")==Vector2(-1.,.5),"one parcel leaves as the other is opened")
	var where: Vector3 = m.printers.women[0].position
	m = await _at_garden_save(m)
	t.check(where.distance_to(m.printers.women[0].position)<.16,"the woman carrying the block keeps her place in the lane")
	if not await _lift_block(m,"farida"):
		return
	await robot.tap(KEY_E)
	await robot.rest(9.)
	t.check(Aftermath.shops(main.story.doings)[0].contains("berry"),"a single blue bird goes east")


func birds_apart() -> void:
	var d := Doings.new()
	for pair: Array in [[.3,.7,"crumb"],[.56,.51,"feet"],[.35,-1.,"legs"],[-1.,.55,"berry"],[.8,.15,"tails"]]:
		d.impressions = Vector2(pair[0],pair[1])
		var before := d.impressions
		d.from_save(JSON.parse_string(JSON.stringify(d.to_save())))
		t.check(before.is_equal_approx(d.impressions),"the print kept its place")
		t.check(Aftermath.shops(d)[0].contains(pair[2]),"a different October memory for "+str(pair))
	for invalid in [["1",INF],null,[-.5,.86],[.12,-1],Vector2(.44,.72),[1.1,1.1],[],[-1.0]]:
		d.from_save({"impressions":invalid})
		t.same(d.impressions,Vector2(-1,-1),"a torn record adds no print")
	d.from_save({"tea":["mother","father","grandfather"],"tap":"three"})
	t.check(d.tap=="three" and d.impressions==Vector2(-1,-1),"earlier games keep the cloth they had")


## The same cloth can be reached by the left thumb and printed with
## the right. The fixed view never follows the forward lean.
func print_by_touch() -> void:
	var m := await _train_start()
	m.station.byway.approach(PrinterTable.HERE,true)
	main.player.place(PrinterTable.AT+Vector3(.0,.0,2.4),0.)
	await _wait_for_train(m,461.)
	robot.face(PrinterTable.HERE+PrinterTable.BED)
	await robot.rest(4.8)
	var p: Node = m.printers
	var table: PrinterTable = p.table
	t.check("block_red" in main.sounds.played and "block_blue" in main.sounds.played,
		"both printers strike the cloth")
	for i in 2:
		var worker: Node = p.women[i]
		var largest := .0
		for j in 91:
			var contact := table.printing(i,j/90.,1.)
			worker.handle_block(contact,1.)
			var hand: Vector3 = worker._arms.left.hand*worker._size
			largest = maxf(largest,worker.to_global(hand).distance_to(contact))
		t.check(largest<.004,"the hand follows the block through its whole stroke, gap %.4f"%largest)
		var die: MeshInstance3D = table.blocks[i].get_node("Relief")
		t.check(is_equal_approx(die.material_override.get_shader_parameter("die"),float(i)),
			"the tool has a face")
	var old := Settings.steady_view
	Settings.steady_view = true
	main.player.place(PrinterTable.AT+Vector3(.0,.0,.06),.0)
	robot.face(PrinterTable.HERE+PrinterTable.BED)
	await robot.rest(.68)
	if not await _lift_block(m,"farida"):
		Settings.steady_view = old
		return
	var here: Vector2 = t.root.get_visible_rect().size*Vector2(.16,.62)
	# A mostly horizontal swipe with a little downward drift is still a slide.
	var along := here+Vector2(-83.,9.)
	robot.finger(0,here,true)
	robot.slide(0,here,along)
	await robot.rest(.41)
	robot.finger(0,along,false)
	await robot.rest(.12)
	t.check(Controls.touching() and main.touch.shown() and main.touch.is_lit("use"),
		"the action is lit under the thumb")
	var place: float = p.across
	t.check(place<.59,"a thumb can move the block")
	await robot.touch(_touch_button("use"))
	await robot.rest(.358)
	t.near(main.story.doings.impressions.y,place,.0001,"the right thumb transfers the bird")
	await robot.rest(1.18)
	t.check(main.player.lean==Vector3.ZERO and p.phase=="press","steady view keeps the eyes still")
	await robot.rest(8.)
	t.check(main.player.can_move and main.player.lean==Vector3.ZERO and p.phase=="","the hand is free again")
	Settings.steady_view = old


func _return_above() -> bool:
	var before := robot.at()
	var now: float = main.story.journey.elapsed
	await robot.tap(KEY_ESCAPE)
	var mark := SaveGame.read()
	if not t.check(Story.playable(mark),"the walk is playable at "+str(before-East.ORIGIN)):
		return false
	var kept := Journey.new()
	t.check(kept.from_save(mark.journey) and not kept.position.is_empty(),"the way back from the tank is remembered")
	await robot.rest(.6)
	t.near(now,main.story.journey.elapsed,.14,"the clock waits while the game is paused")
	await _continue(mark)
	if not await robot.until(func() -> bool: return main.story.crossing!=null and main.story.player.can_move and main.story.journey.step=="notice",14.,"the walk can go on"):
		return false
	await robot.rest(.19)
	var actual := robot.at()
	t.check(is_instance_valid(main.story.crossing.east.south.temple),"the street still meets the tank after loading")
	t.check(main.story.journey.elapsed>=now and main.story.journey.elapsed<=now+4.,"the same station clock after the walk")
	return t.check(before.distance_to(actual)<.141,"the step where the child stood at "+str(before)+" now "+str(actual))


func over_the_train() -> void:
	await _continue(arrival("five"))
	if not await robot.until(func() -> bool: return main.story.journey.step=="notice" and main.player.can_move,30.,"free to cross the railway"):
		return
	if not await plays.east_walk([Vector2(2.83,9.08),Vector2(8.95,9.24),Vector2(13.36,9.509),
			Vector2(15.38,7.611),Vector2(16.891,8.),Vector2(22.28,8.)]):
		return
	t.check(robot.at().y>2.35 and robot.at().y<2.8,"halfway up the first stair")
	if not await _return_above():
		return
	var x := Footbridge.CROSS
	var q := Footbridge.TEMPLE
	if not await plays.east_walk([Vector2(x,8.24),Vector2(x,14.38)]):
		return
	t.check("step_span" in main.story.sounds.played,"shoes drum on timber")
	t.near(robot.at().y,Footbridge.RISE,.02,"the wheels pass beneath me")
	var first_train: Node = main.story.crossing.east.train
	t.check(first_train!=null and main.story.journey.elapsed<Journey.TRAIN_MOVES,"I can see the train before it leaves")
	Railway.manifest(t,first_train)
	if not await plays.east_walk([Vector2(x,24.),Vector2(x,30.34)]):
		return
	if not await _return_above():
		return
	if not await plays.east_walk([Vector2(x,Footbridge.FOOT+.68),Vector2(x,46.),
			Vector2(x,59.86),Vector2(x,113.659),Vector2(q.x,113.74),Vector2(q.x,125.2)]):
		return
	if not await _return_above():
		return
	if not await plays.east_walk([Vector2(q.x,q.z-10.93),Vector2(q.x-12.2,q.z-11.92),Vector2(q.x-12.2,q.z+11.92)]):
		return
	if not await _return_above():
		return
	if not await plays.east_walk([Vector2(q.x+12.2,q.z+11.92)]):
		return
	t.check("step_paving" in main.story.sounds.played,"shoes on the bank")
	t.check(Footbridge.contains(Vector2(q.x+12.2,q.z+11.92)) and main.story.crossing.east.south.temple!=null,
		"the circuit round the island without a loading screen")
	t.check(not Footbridge.contains(Vector2(q.x+28.9,q.z+18.53)) and not Footbridge.contains(Vector2(q.x,q.z)),
		"neither a point in the water nor the closed centre can be restored")
	for block: Vector2 in [Vector2(3.62,1.8),Vector2(-4.5,0.),Vector2(.0,4.5),Vector2(4.5,-4.5),
			Vector2(2.8,8.8),Vector2(-8.73,-7.2)]:
		t.check(not Footbridge.contains(Vector2(q.x,q.z)+block),"a saved position cannot occupy masonry "+str(block))
	t.check(Footbridge.contains(Vector2(q.x+1.44,q.z-8.83)),"a player can pause in an open arch")
	if not await robot.until(func() -> bool: return main.story.journey.copied_early,22.,"the runner leaves without my name"):
		return
	if not await _return_above():
		return
	t.check(main.story.journey.copied=="blank" and main.story.journey.copied_address,"a sheet already carried cannot be recalled")
	if not await plays.east_walk([Vector2(q.x+12.2,q.z-11.92),Vector2(q.x,q.z-11.92),Vector2(q.x,113.74),
			Vector2(x,113.659),Vector2(x,48.2),Vector2(x,27.16),Vector2(x,8.01),Vector2(16.85,8.),
			Vector2(14.16,7.039),Vector2(13.31,9.502),Vector2(7.1,9.18),Vector2(6.88,4.27),
			Vector2(4.61,3.67),Vector2(1.097,4.),Vector2(.0,2.94)]):
		return
	if not await robot.use("names"):
		return
	if not await plays.answer("first"):
		return
	t.check(main.story.journey.copied=="blank" and main.story.journey.copied_address,
		"an entry made after returning cannot change what left the station")


func _paper_start(known: bool) -> bool:
	var data := arrival("five")
	data.journey.merge({"position":[Footbridge.POST.x-.93,Footbridge.POST.z,-90.,-16.],
		"step":"notice","elapsed":116.3},true)
	if known:
		data.doings.measure = "mark"
	await _continue(data)
	if not await plays.offer("salma"):
		return false
	if not await robot.use("salma"):
		return false
	if not await robot.until(func() -> bool: return main.story.journey.paper.phase=="place",5.,"slide the slip"):
		return false
	await robot.rest(.23)
	return true


func _paper_reload() -> bool:
	var phase: String = main.story.journey.paper.phase
	var at: float = main.story.journey.paper.level
	var age: float = main.story.journey.paper.age
	var then: float = main.story.journey.elapsed
	await robot.tap(KEY_ESCAPE)
	var kept := SaveGame.read()
	if not t.check(Story.playable(kept),"can stop with the paper against the post"):
		return false
	await _continue(kept)
	if not await robot.until(func() -> bool: return main.story.crossing!=null and main.story.crossing._live,10.,"back at the post"):
		return false
	await robot.rest(.067)
	var paper: RefCounted = main.story.journey.paper
	t.check(paper.phase==phase and not main.player.can_move,"resumed the same gesture")
	t.near(main.story.journey.elapsed,then,.21,"no time away from the game")
	t.near(paper.level,at,.00001,"same height as before")
	t.near(paper.age,age,.21,"time within this stroke")
	return t.check(is_instance_valid(main.story.crossing.east.south.door.hands),"the hands are still on the paper")


func rub_last() -> void:
	if not await _paper_start(true):
		return
	await robot.tap(KEY_D)
	await robot.rest(.39)
	t.check(main.story.journey.paper.taken<.0 and main.player.can_move,"let go without marking the slip")
	if not await robot.use("salma"):
		return
	await robot.rest(2.)
	robot.press(KEY_W)
	await robot.rest(1.24)
	robot.release(KEY_W)
	await robot.rest(.12)
	if not await _paper_reload():
		return
	t.near(main.story.journey.paper.level,Footbridge.Door.UPPER,.00001,"against the top line")
	await robot.tap(KEY_E)
	await robot.rest(1.214)
	if not await _paper_reload():
		return
	var j: RefCounted = main.story.journey
	if not await robot.until(func() -> bool: return j.paper.phase=="" and main.player.can_move,6.,"put the rubbing away"):
		return
	t.same(Footbridge.Door.caught(j.paper.taken),[4,5],"the two highest grooves")
	t.check(j.paper.named and j.copied_early and j.copied=="blank","Salma's marks and no name for the runner")
	t.check(not main.story.crossing.east.south.door.spare.visible,"only one piece of paper")
	await robot.tap(KEY_E)
	t.check(j.paper.phase=="" and main.player.can_move,"no second chance after it goes in my pocket")


func rub_first() -> void:
	if not await _paper_start(false):
		return
	robot.press(KEY_S)
	await robot.rest(1.4)
	robot.release(KEY_S)
	await robot.tap(KEY_E)
	await robot.rest(4.45)
	var j: RefCounted = main.story.journey
	t.near(j.paper.taken,Footbridge.Door.LOWER,.00001,"against the bottom line")
	t.same(Footbridge.Door.caught(j.paper.taken),[0],"only the lowest mark fits against the bottom stop")
	t.check(not j.paper.named and j.paper.phase=="" and main.player.can_move,"a child whose name I never knew")
	t.check(j.copied_early and j.copied=="blank","the bell can go in the middle of a stroke")
	for i in 405:
		var lines := Footbridge.Door.caught(Footbridge.Door.LOWER+.00099*i)
		t.check(lines.size()>=1 and lines.size()<=3,"legible even on the torn edges")
	for bad in [null,{},[1,2,3],{"taken":"1.1","hand":4},{"taken":-1.,"hand":["place",.4,1.,400.,0.,18.,4.,0.]},
			{"taken":INF},{"taken":1.4},{"taken":.2,"hand":["rub",.67,.87,33.66,0.,48.05,1.,.2]}]:
		var data: Dictionary = j.to_save()
		data.rubbing = bad
		var clone := Journey.new()
		t.check(clone.from_save(data) and clone.paper.taken<.0 and clone.paper.phase=="","a damaged slip cannot move the child")


func rub_touch() -> void:
	var prior := Settings.steady_view
	Settings.steady_view = true
	if not await _paper_start(true):
		Settings.steady_view = prior
		return
	var saved_pitch: float = main.player.pitch
	var here: Vector2 = t.root.get_visible_rect().size*Vector2(.16,.62)
	var down := here+Vector2(.0,86.)
	var fold: RefCounted = main.story.journey.paper
	robot.finger(0,here,true)
	robot.slide(0,here,down)
	await robot.rest(.5)
	robot.finger(0,down,false)
	await robot.rest(.111)
	t.check(Controls.touching() and main.touch.shown() and main.touch.is_lit("use"),"the pencil is available on the right")
	t.check(fold.phase=="place" and fold.level<.928,"left thumb lowers the slip")
	t.near(main.player.pitch,saved_pitch,.001,"steady view prevents the gaze following the pencil")
	var at: float = fold.level
	await robot.touch(_touch_button("use"))
	await robot.rest(.39)
	t.near(fold.taken,at,.001,"the right thumb fixes the height")
	t.check(fold.phase=="rub" and main.player.lean==Vector3.ZERO,"pencil moves instead of the camera")
	await robot.rest(4.1)
	t.check(not main.hud.hands_busy and main.player.can_move,"let go on touch")
	Settings.steady_view = prior
	Controls.pad = ""


func rub_account() -> void:
	var kept := _tin_story("road","seen","",true)
	var high := 1.13106666666667
	kept.journey.rubbing = {"taken":high,"named":true}
	kept.doings.measure = "mark"
	kept.journey.position = [5.835,-27.34,0.,-15.]
	await _continue(kept)
	if not await plays.offer("paper") or not await robot.use("paper"):
		return
	await robot.rest(1.21)
	t.check(not main.story.crossing.east.bookmark.visible and not main.player.can_move,"I am holding it up")
	if not await plays.offer("book",37.):
		return
	t.check(main.story.journey.paper.lifted and main.story.crossing.east.bookmark.visible,"the same rubbing goes back on the counter")
	t.check(robot.heard.any(func(line: String)->bool: return "the ladder" in line),"my sister remembers which home")
	var saved := SaveGame.read()
	t.check(saved.journey.rubbing.lifted,"can stop between showing her and opening the book")
	await _continue(saved)
	if not await plays.offer("book") or not await robot.use("book"):
		return
	if not await robot.until(func()->bool: return main.story.reply!=null,44.,"the red book opens"):
		return
	var leaf: Node = main.story.reply._stock.get_node_or_null("InTheFold")
	if t.check(leaf!=null,"the doorpost is beside Father's bicycle"):
		t.near(leaf.material.get_shader_parameter("at_height"),high,.0001,"the same two grooves")
	await plays.answer("human")
	if not await plays.offer("pour",38.):
		return
	var at: Node = main.story.crossing.east
	t.check(at.bookmark.position.distance_to(at.ledger.position)<.15,"the paper is between the leaves")
	t.check(main.story.journey.entry=="human" and "Salma" in Aftermath.east(main.story.journey).text,"a page with room for another name")
	var other := Journey.new()
	saved.journey.rubbing.named = false
	t.check(other.from_save(saved.journey) and not "Salma" in Aftermath.east(other).text,"her name is never learned from a groove alone")


func _the_market(second: float) -> bool:
	var kept := arrival("five")
	kept.journey.merge({"step":"notice","elapsed":second,"position":[Footbridge.CROSS+3.474,45.951,-55.,.0]},true)
	await _continue(kept)
	return await plays.offer("devki",20.)


func two_bridges() -> void:
	if not await _the_market(44.):
		return
	var bridge: Node = main.story.crossing.bridges
	var slow: float = bridge.meet
	var j: RefCounted = main.story.journey
	if not await robot.use("devki"):
		return
	if not await robot.until(func() -> bool: return "salma" in j.talked and not main.story.speaking,48.,"whose key it is"):
		return
	t.check("devki" in j.talked and j.paper.knows(main.story),"hear Salma's name without a print or a call in Lahore")
	var x := Footbridge.CROSS
	if not await plays.east_walk([Vector2(x,47.816),Vector2(x,60.),Vector2(x,106.622),
			Vector2(x,113.66),Vector2(x-15.372,113.66),Vector2(x-15.37,112.31)]):
		return
	if not await robot.use("bimla"):
		return
	t.check(j.sent=="bimla" and j.found_bridge>60. and j.found_bridge<154.,"the child knows which bridge")
	t.check(bridge.meet<slow-3. and bridge.meet>j.elapsed,"Bimla goes looking sooner")
	await robot.rest(5.32)
	if not await robot.follow(bridge.women[1],func() -> bool: return j.elapsed>j.found_bridge+14.,20.,"after Bimla"):
		return
	var where: Vector3 = bridge.women[1].global_position
	var when: float = bridge.meet
	if not await _return_above():
		return
	var again: Node = main.story.crossing.bridges
	var now: RefCounted = main.story.journey
	t.near(again.meet,when,.007,"the meeting time is the same on both sides of the save")
	t.check(where.distance_to(again.women[1].global_position)<.6 and now.sent=="bimla","Bimla is still on her way")
	if not await robot.follow(again.women[1],func() -> bool: return now.elapsed>=when+.4,90.,"where they see each other"):
		return
	var together: float = again.women[0].global_position.distance_to(again.women[1].global_position)
	t.near(together,again.GAP,.071,"room for the shawl between the sisters")
	t.check("by_the_bridge" in now.talked and now.copied_early,"they found one another after the second bell")
	t.check(now.copied=="blank" and now.copied_address,"finding them did not put my name on the sheet")
	await robot.rest(1.3)
	for i in 2:
		var woman: Node = again.women[i]
		var sister: Node = again.women[1-i]
		var across: Vector3 = woman.global_position.direction_to(sister.global_position)
		t.check(woman.gaze==sister and woman.facing().dot(across)>.85,"each sister looks across the shawl")
		var grip: Node3D = woman.held("cover" if i==0 else "bundle")
		var palm: Vector3 = woman._arms.left.hand*woman._size
		t.check(palm.distance_to(grip.position)<.104,"her hand under the cloth")


func hand_mill() -> void:
	await preload("res://tests/mill.gd").july(self)


func mill_morning() -> void:
	await preload("res://tests/mill.gd").august(self)


func mill_return() -> void:
	await preload("res://tests/mill.gd").october(self)


func evening_shawl() -> void:
	const ShawlTest := preload("res://tests/shawl.gd")
	await ShawlTest.hands(t)


func wrong_bridge() -> void:
	if not await _the_market(182.):
		return
	var b: Node = main.story.crossing.bridges
	var j: RefCounted = main.story.journey
	t.check(b.women[0].position.z>66. and b.women[1].position.z>110.,"Devki has set out on her own")
	t.check(j.sent=="" and j.found_bridge<.0,"neither woman has met the player")
	var here: Vector3 = b.where(1,b.meet)
	t.near(here.distance_to(b.where(0,b.meet)),b.GAP,.053,"both walks end face to face")
	t.check(b.meet>190. and b.meet<225. and b.home>b.meet,"a meeting and a walk back")
	await robot.rest(maxf(b.meet-j.elapsed+.53,.5))
	t.check(b.women[1].position.distance_to(here)<.03,"they meet without waiting for the player")
	t.check(not "by_the_bridge" in j.talked,"out of earshot")
	await robot.rest(maxf(b.meet+8.22-j.elapsed,.1))
	t.check(b.women[1].held("cover")!=null and b.women[1].held("bundle")!=null,"Bimla holds both things for a moment")
	if not await _return_above():
		return
	b = main.story.crossing.bridges
	j = main.story.journey
	t.check(j.elapsed>b.meet+8. and j.elapsed<b.meet+9.29,"we returned in the middle of the exchange")
	t.check(b.women[1].held("cover")!=null and b.women[1].held("bundle")!=null,"Bimla came back holding both")
	t.check(not "by_the_bridge" in j.talked,"the meeting still belongs to them")
	await robot.rest(maxf(b.home-j.elapsed+.58,.5))
	t.check(b.women[0].held("bundle")!=null and b.women[1].held("cover")!=null,"Devki takes the parcel on the walk home")
	t.check(b.women[0].position.distance_to(b.PATH.front())<.08,"the sisters come back to the blue door")
	t.check(b.women[0].position.distance_to(b.women[1].position)>.8,"two places to stand")
	var data: Dictionary = j.to_save()
	data.sent = "bimla"
	data.found_bridge = 21.
	var bad := Journey.new()
	t.check(bad.from_save(data) and bad.sent=="" and bad.found_bridge<.0,"no directions without first hearing the request")
