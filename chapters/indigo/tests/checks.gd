extends RefCounted
## The tests themselves. Each group is one function; run_tests.gd calls them by name.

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
const Lane := preload("res://scripts/world/lane.gd")
const Lettering := preload("res://scripts/core/lettering.gd")
const MapPainting := preload("res://scripts/intro/map_painting.gd")
const Person := preload("res://scripts/world/person.gd")
const Places := preload("res://scripts/story/places.gd")
const Player := preload("res://scripts/world/player.gd")
const Plays := preload("res://tests/plays.gd")
const ReplyView := preload("res://scripts/ui/reply_view.gd")
const Robot := preload("res://tests/robot.gd")
const SaveGame := preload("res://scripts/core/save_game.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Solid := preload("res://scripts/world/solid.gd")
const Story := preload("res://scripts/story/story.gd")
const StoryFrames := preload("res://scripts/intro/story_frames.gd")
const Text := preload("res://scripts/story/script_text.gd")
const TouchControls := preload("res://scripts/ui/touch_controls.gd")
const Craft := preload("res://scripts/world/detail/craft.gd")
const Looks := preload("res://scripts/world/detail/looks.gd")

const GROUPS: Array[String] = ["radio", "shelter", "sources", "minutes", "feet", "trunk", "address", "rail", "rendezvous", "court", "rhythm", "backstep", "aboard", "open_carriage", "riddle", "words", "knots", "keeping", "world", "talk", "listening", "menus", "pad", "touch", "shapes", "corner", "july", "fold", "silent",
		"door", "gate", "dawn", "late_door", "late_gate", "late_stay",
		"turned_door", "turned_dawn", "hurried_gate", "doings", "sunday", "knock", "asked_gate", "hand", "card", "card_carts", "wild_july", "wild_sunday", "wild_line", "wild_august"]

const COVER := 0
const INTRO := 1
const PLAY := 2

## Words that must not appear anywhere in the story: religion decides nothing here, no real person
## speaks, and nothing is named that did not belong to Lahore in 1947.
const NEVER_SAID := ["muslim", "hindu", "sikh", "christian", "islam", "allah", "guru", "mosque", "temple", "gurdwara", "church",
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
		t.check(await main.audio.drain(main.sounds.stop_for_exit()), "the mixer released all sounds before teardown")
		main.queue_free()
		await t.process_frame
		await t.process_frame
		t.check(PhysicsServer3D.space_is_active(t.root.world_3d.space), "restore the host space after play")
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

func words() -> void:
	const Punjabi := preload("res://scripts/story/radio_punjabi.gd")
	var errand: Array[Dictionary] = []
	for memory: String in Text.PARCEL_MEMORY.values():
		errand.append({"who": Text.NAMES.narrator, "words": memory})
	for scene in ["whisper", "shelter", "shop"]:
		for key in ["lines", "cover"]:
			for line: Array in Text.TALKS[scene][key]:
				errand.append({"who": Text.NAMES[line[0]], "words": line[1]})
	for scene in ["sister_low", "two_hidden", "knock", "give", "coins_moved", "my_knot", "give_after", "buy", "buy_coin", "buy_chickpeas", "buy_after", "deliver", "deliver_chickpeas", "deliver_coin"]:
		for line: Array in Text.SCENES[scene]:
			errand.append({"who": Text.NAMES[line[0]], "words": line[1]})
	for reply: Array in Text.REPLIES.coin:
		errand.append({"who": Text.NAMES.child, "words": reply[1]})
	for scene in ["errand_out", "errand_back"]:
		for role: String in Text.CHATS[scene]:
			for words: String in Text.CHATS[scene][role]:
				errand.append({"who": Text.NAMES[role], "words": words})
	for scene in ["evening", "stays"]:
		for key in ["lines", "cover"]:
			for line: Array in Text.TALKS[scene][key]:
				errand.append({"who": Text.NAMES[line[0]], "words": line[1]})
	for scene in ["tell", "bundle"]:
		for role: String in Text.CHATS[scene]:
			for words: String in Text.CHATS[scene][role]:
				errand.append({"who": Text.NAMES[role], "words": words})
	for scene in ["tell_nothing", "july_end", "bundle_start", "bundle_full", "bundle_tied", "bundle_not_yet", "bundle_end", "bundle_night"]:
		for line: Array in Text.SCENES[scene]:
			errand.append({"who": Text.NAMES[line[0]], "words": line[1]})
	for item: String in Text.THINGS:
		for line: Array in [Text.THINGS[item][1], Text.LEFT_BEHIND[item]]:
			errand.append({"who": Text.NAMES[line[0]], "words": line[1]})
	for id: String in Text.TOLD:
		for line: Array in Text.TOLD[id]:
			errand.append({"who": Text.NAMES[line[0]], "words": line[1]})
		errand.append({"who": Text.NAMES.child, "words": Facts.words(id, Facts.Part.WHAT, Facts.JULY)})
	errand.append({"who": Text.NAMES.child, "words": Text.SHOWN.no_what[0][1]})
	const Dawn := preload("res://scripts/story/morning_text.gd")
	for scene in ["tea_skin", "shelter_shared", "shelter_confirmed", "shelter_empty", "father_asks", "brings_word", "nobody_there", "hide_again", "feet_again", "point_shoes", "feet_aboard", "platform_feet", "watched_both_ends",
			"leaves_alone", "leaves_with_him", "knows_house", "half_knows_house", "no_house", "jumped",
			"missed", "missed_knew", "missed_half", "missed_late", "missed_at_home", "missed_grandfather", "missed_night",
			"breakfast", "crumbs", "night_before", "wake", "clock_reunion", "meeting", "aunt_house", "father_when",
			"half", "half_again", "asks_him", "finds_out", "date_keeper", "date_lampman", "missing_reason", "tell_both",
			"tell", "tell_lampman", "tell_board", "tell_keeper", "tell_unsure", "since", "since_board", "since_unknown", "believed", "believed_board",
			"found_clock", "passing_clock", "left_clock", "kept_waiting", "father_counted", "found_home", "came_home", "father_thirsty", "found_street", "found_evening",
			"left_two", "left_two_beside", "ask_house", "hand_house", "left_house_known", "left_house_half", "left_house_never"]:
		for line: Array in Dawn.SCENES[scene]:
			errand.append({"who": Text.NAMES[line[0]], "words": line[1]})
	errand.append({"who": Text.NAMES.father, "words": Text.CHATS.line.father[0]})
	for group: Dictionary in Text.CARD.values():
		for words: String in group.values():
			errand.append({"who": Text.NAMES.child, "words": words})
	errand.append({"who": Text.NAMES.child, "words": Text.LEAVE_OUT})
	for reply: Array in Text.REPLIES.address:
		errand.append({"who": Text.NAMES.child, "words": reply[1]})
	for scene in ["address_cities", "address_district", "address_known", "address_told", "address_city", "address_country",
			"card_what", "card_how", "card_when", "card_you_saw", "card_full", "card_short"]:
		for line: Array in Text.SCENES[scene]:
			errand.append({"who": Text.NAMES[line[0]], "words": line[1]})
	for exchange: Array in Dawn.AUGUST.values() + [Dawn.KNEES]:
		for line: Array in exchange:
			errand.append({"who": Text.NAMES[line[0]], "words": line[1]})
	errand.append({"who": Text.NAMES.father, "words": Dawn.HALF_WILL_DO[1]})
	for key: String in Dawn.ANSWERS:
		if key.begins_with("woman_"):
			errand.append({"who": Text.NAMES.woman, "words": Dawn.ANSWERS[key][1]})
	for words: String in Dawn.CHATS.woman:
		errand.append({"who": Text.NAMES.woman, "words": words})
	errand.append({"who": Text.NAMES.child, "words": Dawn.WATCH_REPLY[1]})
	errand.append({"who": Text.NAMES.woman, "words": Dawn.SCENES.woman_asks[0][1]})
	errand.append({"who": Text.NAMES.child, "words": "My little sister. She’s with me."})
	for line: Array in Dawn.WINDOW_LINES.values():
		errand.append({"who": Text.NAMES[line[0]], "words": line[1]})
	errand.append({"who": Text.NAMES.outside, "words": Dawn.WINDOW_REQUEST})
	for reply: Array in Dawn.REPLIES.father + Dawn.REPLIES.shelter + Dawn.REPLIES.half + Dawn.REPLIES.who_with + Dawn.REPLIES.trunk_seat + preload("res://scripts/story/morning.gd").halt_replies(true, false):
		errand.append({"who": Text.NAMES.child, "words": reply[1]})
	for key: String in Dawn.HEARD:
		if key == "strikes":
			for hour in range(1, 13):
				errand.append({"who": "", "words": Dawn.HEARD.strikes % preload("res://scripts/world/town_clock.gd").NUMBERS[hour]})
		else:
			errand.append({"who": "", "words": Dawn.HEARD[key]})
	for reply: Array in Dawn.REPLIES.teaman:
		errand.append({"who": Text.NAMES.child, "words": reply[1]})
	for question in ["Did a man pass with a blue bundle?", "Have you seen my mother and a little girl?", "May I tap on a cup for my sister?"]:
		errand.append({"who": Text.NAMES.child, "words": question})
	for line: Array in [
			["daughter", "Did you come from Lahore? We’re trying to get there."],
			["child", "We’ve just come the other way."],
			["tailor", "My brother’s looking for a cart. Here, can you hold this end?"],
			["daughter", "It’s our kitchen door. In Amritsar."],
			["tailor", "Every birthday I marked her height on the wood. This morning I copied the marks onto cloth."],
			["child", "How tall are you today?"],
			["child", "What’s that crooked mark?"],
			["child", "I have to find someone."],
			["narrator", "I held the strip flat. He put a red stitch where the top of her head came to."],
			["daughter", "Wait. I’ve got my shoes on."],
			["tailor", "Stand still. There. One for each."],
			["daughter", "A crack. I can find it in the dark."],
			["narrator", "He put a cross where the wood had split. She guided my thumb over it."],
			["daughter", "Now when we get a door in Lahore you start from here. The floor."],
			["tailor", "You’ll have to show me again when we get there."],
			["daughter", "I’m keeping it round my wrist till we get there."],
			["sister", "Close your eyes. See if you know who it is."],
			["narrator", "Four taps on my arm. I kept my eyes shut a little longer."],
			["child", "Grandfather?"],
			["sister", "You knew. You knew on the first one."],
			["sister", "I could see your head the whole time."],
			["child", "Through all those people?"],
			["sister", "I could see where it ought to be."],
			["sister", "Give me your hand. Spread them out."],
			["narrator", "She took my middle finger."],
			["sister", "I’m this one. Just like on the patch."],
			["sister", "This long one’s Grandfather. Like on the patch."],
			["child", "There’s only four of us here."],
			["sister", "I know. Keep your hand open."],
			["sister", "Which one are you?"],
			["child", "The thumb. I can reach everybody."],
			["child", "This little one on the end."],
			["narrator", "She bent my thumb across my palm."],
			["sister", "Go on then. Say goodnight to each of us."],
			["sister", "That one’s mine when we make a promise."],
			["narrator", "She hooked her little finger through mine."]]:
		errand.append({"who": Text.NAMES[line[0]], "words": line[1]})
	const StallClock := preload("res://scripts/world/town_clock.gd")
	for minute in 720:
		var stamp := "%d:%02d" % [12 if minute < 60 else int(minute / 60), minute % 60]
		for cue: String in [Dawn.ANSWERS.teaman_time[1], "Five. Yes. He went towards the steps about %s.", "The little one was counting my cups. They passed here about %s."]:
			var spoken := cue % StallClock.words(minute)
			for writing in [1, 2, 3]:
				t.check(Punjabi.caption("Tea seller", spoken, writing).contains(stamp), "stall time " + stamp)
	t.same(Punjabi.caption("Tea seller", "Five. Yes. He went towards the steps about noon.", 1), "", "unrecognised time stays in English")
	var cover := Punjabi.caption("Grandfather", Text.TALKS.stays.cover[1][1], 1)
	t.check(cover.contains("ਕੰਬਲਾਂ") and not cover.contains("ਰਹਿਣਾ"), "blankets keep the private decision hidden")
	var translated := Punjabi.heard(errand)
	t.same(translated.size(), errand.size(), "each errand cue has one translation")
	for entry in errand:
		for writing in [1, 2, 3]:
			t.check(not Punjabi.caption(entry.who, entry.words, writing).is_empty(), "caption for " + entry.words)
	t.same(Punjabi.caption("Mother", "Last night.", 1), "", "a different speaker cannot inherit the lampman's words")
	t.same(Punjabi.caption("Carter", "( voices )", 2), "", "a murmur reveals no clue")
	# The two panoramas share a sheet with a narrow seam between them.
	for sheet in ["broadcast", "crossing"]:
		var picture: Texture2D = load(StoryFrames.TEXTURES + sheet + ".webp")
		t.same(picture.get_size(), Vector2(1672, 941), "split-screen framing for " + sheet)
	for retired in ["story/delhi.webp", "story/punjab.webp", "story/rail.webp", "story/kafila.webp", "rooftops/layer4.webp"]:
		t.check(not ResourceLoader.exists("res://assets/textures/" + retired), "retired artwork stays out of the build")
	_ledger()
	_facts()
	_script()
	_paths()
	_letters()


## Every letter and sign that the game writes must be in its own fonts: a browser has no others, and
## shows a box instead.
func _letters() -> void:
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
			var code := sign.unicode_at(0)
			var actual := face
			if used[sign] in ["res://scripts/ui/two_cities.gd", "res://scripts/intro/ghar.gd", "res://scripts/intro/phone_call.gd", "res://scripts/story/postcard.gd", "res://scripts/story/radio_punjabi.gd", "res://scripts/world/person.gd"]:
				if (code >= 0x0600 and code <= 0x06ff) or (code >= 0x0750 and code <= 0x077f):
					actual = Lettering.SHAHMUKHI
				elif code >= 0x0a00 and code <= 0x0a7f or code == 0x0964:
					actual = Lettering.GURMUKHI
			if code >= 32 and not actual.has_char(code):
				missing.append("%s in %s" % [sign, used[sign]])
		t.same(missing, [] as Array[String], "no sign is missing")


func _ledger() -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/historical_claims.json"))
	if not t.check(data is Dictionary and data.get("claims") is Array, "the ledger can be read"):
		return
	var ids := {}
	var spoken: Array[String] = []
	var day := RegEx.create_from_string("^[0-9]{4}(-(0[1-9]|1[0-2])(-(0[1-9]|[12][0-9]|3[01]))?)?$")
	for c: Dictionary in data["claims"]:
		var id: String = c.get("id", "")
		t.same(c.keys(), ["id", "claim", "date", "used_in", "to_check", "source", "status", "needs_review"], "fields of claim “%s”" % id)
		t.check(id != "" and not ids.has(id), "claim “%s” has a name of its own" % id)
		ids[id] = true
		# Nothing counts as checked until somebody has supplied a source.
		if str(c["source"]) == "":
			t.check(c["status"] == "UNVERIFIED" and c["needs_review"] == true, "claim “%s” has no source and is flagged" % id)
		var valid_year: bool = (id == "story_phone_call" and c["date"] == "1992") or id.begins_with("history_") or str(c["date"]).begins_with("1947")
		t.check(c["date"] == "" or (valid_year and day.search(c["date"]) != null), "the date of claim “%s”" % id)
		for path: String in c["used_in"]:
			t.check(FileAccess.file_exists("res://" + path), "claim “%s” is used in %s" % [id, path])
		if id.begins_with("caption_"):
			spoken.append(c["claim"])
	var shown: Array[String] = []
	for c: Array in IntroDirector.CAPTIONS:
		shown.append(c[4])
	t.same(spoken, shown, "every caption of the intro is in the ledger, in order")


## Check beliefs against the chapter where they can be learned.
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
	for id: String in Facts.FACTS:
		var f: Dictionary = Facts.FACTS[id]
		for key: String in ["name", "who", "what", "cause", "was"]:
			t.check(str(f.get(key, "")) != "", "“%s” has a %s" % [id, key])
		for month: String in [Facts.JULY, Facts.AUGUST]:
			t.check(f[month]["so"] is bool and str(f[month]["time"]) != "", "“%s” has a time and a truth in %s" % [id, month])
		if id in Facts.OF_THE_MORNING:
			t.check(preload("res://scripts/story/morning_text.gd").STILL_TIED.has(id), "Father remembers " + id)
			t.check(not july.has(id), "no railway clue in July: " + id)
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
	var all := ""
	for line in lines:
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
	var purse := Handkerchief.new()
	t.check(not purse.retie_coins(2), "cannot make money out of nothing")
	purse.put_coins()
	var original := purse.to_save()
	purse.hear("quiet_door", Facts.Part.WHAT, Facts.JULY)
	purse.tie("quiet_door", 1)
	for invalid in [-1, 0, 1, 4]:
		t.check(not purse.retie_coins(invalid), "never replace a knot")
	t.check(purse.retie_coins(3), "move coins")
	t.same(purse.corners, ["", "quiet_door", "", "coins"] as Array[String], "only the coins move")
	purse.from_save(original)
	t.same(purse.corner_of("coins"), 0, "loading an earlier corner replaces a later one")
	var timed := Handkerchief.new()
	timed.hear("train_board", Facts.Part.WHAT, Facts.JULY, 497)
	timed.hear("train_board", Facts.Part.CAUSE, Facts.JULY, 501)
	var restored := Handkerchief.new()
	restored.from_save(JSON.parse_string(JSON.stringify(timed.to_save())))
	t.same(restored.heard["train_board"]["minute"], 497, "remember when the board was first read")
	timed.record_sighting(492, 497, "blue_parcel")
	timed.record_sighting(499, 501)
	restored.from_save(JSON.parse_string(JSON.stringify(timed.to_save())))
	t.same(restored.sighting_age(501, "blue_parcel"), 9, "date Father from the sighting after reload")
	t.same(restored.sighting_age(501), 2, "keep the second sighting separate after reload")
	t.same(restored.sighting_age(498), -1, "hide a future sighting")
	restored.heard.blue_parcel.parts = Facts.Part.WHAT
	t.same(restored.sighting_age(501, "blue_parcel"), -1, "hide a time the child never heard")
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


# ---------------------------------------------------------------- saving

func keeping() -> void:
	SaveGame.erase()
	t.check(not SaveGame.exists() and SaveGame.read().is_empty(), "no story to begin with")
	t.check(SaveGame.write(night_with(["quiet_door", "lamp_man"])), "a story can be kept")
	t.same(SaveGame.read().get("beat"), "august", "and read back")
	var k := Handkerchief.new()
	t.check(k.from_save(SaveGame.read()["knots"]) and k.is_tied("quiet_door") and k.parts("lamp_man") == Facts.ALL, "with its knots")
	t.check(SaveGame.write(night_with([])) and SaveGame.read()["knots"]["heard"].is_empty(), "a later story replaces it")
	# Block the staging path without changing permissions on the player's files.
	var staging := SaveGame.path + ".writing"
	t.same(DirAccess.make_dir_absolute(staging), OK, "simulate unavailable storage")
	var attempt := night_with(["quiet_door"])
	t.check(not SaveGame.write(attempt) and SaveGame.temporary(), "a failed save stays in memory")
	attempt.knots.heard.clear()
	SaveGame.read().knots.heard.clear()
	t.check(SaveGame.read().knots.heard.has("quiet_door"), "the pending snapshot is independent")
	t.check(SaveGame._read(SaveGame.path).knots.heard.is_empty(), "the previous disk checkpoint survives")
	t.check(not SaveGame.retry(), "storage is still unavailable")
	DirAccess.remove_absolute(staging)
	t.check(SaveGame.retry() and not SaveGame.temporary(), "storage returns")
	t.check(SaveGame._read(SaveGame.path).knots.heard.has("quiet_door"), "retry persisted the snapshot")
	var current := SaveGame.path
	var previous := current + ".previous"
	var fresh := current + ".new"
	t.check(SaveGame._read(previous).knots.heard.is_empty(), "retry rotates the last good file")
	var interrupted := FileAccess.open(fresh, FileAccess.WRITE)
	interrupted.store_string(JSON.stringify({"version": 1, "beat": "train", "hour": {"minute": 517}}))
	interrupted.close()
	t.same(SaveGame.read().beat, "train", "verified replacement wins over an older primary")
	t.check(SaveGame.write({"beat": "line"}), "save again after interrupted replacement")
	t.same(SaveGame._read(previous).hour.minute, 517.0, "the interrupted checkpoint becomes the fallback")
	for bad in [current, fresh, staging]:
		var damaged := FileAccess.open(bad, FileAccess.WRITE)
		damaged.store_string("{")
		damaged.close()
	t.same(SaveGame.read().hour.minute, 517.0, "recover the last train minute")
	t.check(SaveGame.recovered, "tell the player the checkpoint is older")
	t.check(SaveGame.write({"beat": "line"}), "writing resumes after recovery")
	t.check(not SaveGame.recovered and SaveGame._read(previous).beat == "train", "a damaged file never replaces a good backup")
	SaveGame.erase()
	t.check(not FileAccess.file_exists(previous) and not SaveGame.exists(), "erase clears the backup too")
	# Broken files are no stories, and no trouble.
	var broken := {
		"unknown part": JSON.stringify({"version": 1, "beat": "nowhere"}),
		"fractional version": JSON.stringify({"version": 1.5, "beat": "train"}),
		"empty": "", "half": "{\"version\": 1, \"beat\": \"aug", "a list": "[1, 2]", "a word": "\"august\"", "another version": "{\"version\": 99, \"beat\": \"august\"}",
		"no version": "{\"beat\": \"august\"}", "a number as part": "{\"version\": 1, \"beat\": 7}", "noise": "\u0001\u0002{{{{",
	}
	for what: String in broken:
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
	t.check(not k.from_save("nonsense") and not k.from_save({"corners": 3, "heard": []}), "knots that make no sense are refused")
	k.from_save({"corners": ["coins", "coins", "quiet_door", "ghost", "lamp_man"], "heard": {"quiet_door": {"parts": 255, "month": "never"}, "ghost": {"parts": 7}, "lamp_man": "?"}, "ever": {"quiet_door": "x", "ghost": 7}})
	t.same(k.corners, ["coins", "", "quiet_door", ""] as Array[String], "corners after reading a half-broken file")
	t.check(k.parts("quiet_door") == Facts.ALL and k.heard.size() == 1 and k.ever.size() == 1, "and only what makes sense is kept")
	# The game itself takes a strange file for no story, too.
	await start_game({"beat": "nowhere"})
	t.check(not main.cover.can_continue, "an unknown part is not offered on the cover")
	t.check(not main.story.restore({"beat": "nowhere"}) and not main.story.restore({}), "and cannot be restored")
	# 17 August is kept with the night before it, and nonsense in it does no harm.
	var line := {"beat": "line", "way": "gate", "answered": ["he_stays", "ghost", 4], "night": night_with(["quiet_door"])}
	t.check(main.story.restore(line) and main.story.way == "gate" and main.story.grandfather_settled() and main.story._night["beat"] == "august", "17 August is taken up again")
	t.check(main.story._answered.has("he_stays"), "the saved reply is present")
	t.check(main.story.restore({"beat": "line", "way": 7, "answered": "x", "night": []}) and main.story.way == "" and main.story._night.is_empty(), "and without what makes no sense")
	t.check(main.story._answered.is_empty(), "an older checkpoint cannot inherit a later answer")
	main.story.recall_endings(["door", "door", 5, "nothing"])
	t.same(main.story.seen, ["door"] as Array[String], "ways through the night that are remembered")
	await end_game()
	# Settings.
	Settings.volume = 0.35
	Settings.text_size = 1.3
	Settings.picture = 1
	Settings.save_all()
	Settings.volume = 1.0
	Settings.text_size = 1.0
	Settings.picture = 0
	Settings.load_all()
	t.check(is_equal_approx(Settings.volume, 0.35) and is_equal_approx(Settings.text_size, 1.3) and Settings.picture == 1, "settings are kept")
	var wrong := ConfigFile.new()
	wrong.set_value("sound", "volume", "loud")
	wrong.set_value("view", "view_angle", 900.0)
	wrong.set_value("view", "picture", -4)
	wrong.save(Settings.path)
	Settings.load_all()
	t.check(is_equal_approx(Settings.volume, 0.35) and Settings.view_angle <= 85.0 and Settings.picture == 0, "settings that make no sense do no harm")
	Settings.volume = 0.85
	Settings.text_size = 1.0
	Settings.view_angle = 62.0
	_lighter()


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
	watch.free()


# ---------------------------------------------------------------- the world

func _footfalls() -> void:
	for figure in ["father", "mother", "girl_up", "elder_up"]:
		for pace: float in [0.64, 1.1, 1.85]:
			var actor := Person.FamilyPerformance.new()
			var angle := actor.step(figure, pace / 60.0, pace)
			var stride := 0.0
			var worst := 0.0
			var swaps := 0
			var previous := actor.feet(stride)
			for tick in 240:
				stride += angle
				var foot := actor.feet(stride)
				if foot.y == 0.0 and previous.y == 0.0:
					worst = maxf(worst, absf(foot.x - previous.x + pace / 60.0))
				elif foot.w == 0.0 and previous.w == 0.0:
					worst = maxf(worst, absf(foot.z - previous.z + pace / 60.0))
				else:
					swaps += 1
				previous = foot
			t.check(worst < 0.00001 and swaps >= 3, "%s plants alternating feet at %.2f m/s" % [figure, pace])
			actor.reset()
			t.same(actor.feet(stride), Vector4.ZERO, "stationary after changing pose")


func world() -> void:
	_footfalls()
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
	t.check(main.stage.court_earth != Looks.of("swept"), "only this yard receives the family’s shadows")
	var rug: MeshInstance3D = main.stage.july.get_node("Dhurrie")
	t.check(rug.material_override == main.stage.court_rug, "the rug shares the floor’s shadow coordinates")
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
	t.check(rug.is_visible_in_tree(), "the rug is out in July")
	var sis: Person = main.story.person("sister")
	var original := sis.position
	sis.position = Vector3(2.9, 0, 0.25)
	await robot.rest(0.15)
	for mat: ShaderMaterial in [main.stage.court_earth, main.stage.court_rug]:
		var pair: Vector4 = mat.get_shader_parameter("kin")
		t.near(pair.x, 2.9, 0.01, "shade follows the sister")
	sis.position = Vector3(2.9, 3.0, 0.25)
	await robot.rest(0.15)
	var high: Vector4 = main.stage.court_rug.get_shader_parameter("kin")
	t.check(high.x > 9.0, "no shadow below a rooftop")
	sis.position = original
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
	if not await robot.until(func() -> bool: return not story.talks.is_empty(), 6.0, "the family gathers"):
		return
	var family: Conversation = story.talks.front()
	main.player.place(Vector3(2.55, 0, 1.25), -90)
	if not await robot.until(func() -> bool: return family.at_line == 1 and family._left < 0.55, 18.0, "Grandfather finishes his first thought"):
		return
	main._pause()
	_button_called("Settings").pressed.emit()
	await robot.rest(0.2)
	for choice in [1, 2]:
		_button_called("Dialogue").pressed.emit()
		t.same(Settings.radio_script, choice, "cycle through scripts")
	_button_called("Back").pressed.emit()
	await robot.rest(0.2)
	Settings.radio_script = 0
	Settings.load_all()
	t.same(Settings.radio_script, 2, "right-to-left choice persists")
	t.check(main.hud.spoken.begins_with("باپُو جی"), "a paused line switches script")
	main._resume()
	Settings.radio_script = 0
	Settings.save_all()
	main.hud.refresh()
	await robot.use("chat_father")
	await robot.rest(1.2)
	t.check(story.speaking and family.at_line == 1, "Father can explain the map without hiding Grandfather’s next line")
	t.same(story.knots.parts("no_one_moves"), 0, "nobody learns the unheard claim")
	const Punjabi := preload("res://scripts/story/radio_punjabi.gd")
	var readings := Punjabi.heard(story.recent)
	t.check(not readings.any(func(pair: Array) -> bool: return pair[1] == Punjabi.LINES[2]), "translation cannot reveal the next clue")
	t.check(readings.back()[1] == Punjabi.CHATS.father[0], "personal reply in both scripts")
	var all_lines: Array[Dictionary] = []
	for line: Array in Text.TALKS.radio.lines:
		all_lines.append({"who": Text.NAMES[line[0]], "words": line[1]})
	for role: String in Text.CHATS.radio:
		for words: String in Text.CHATS.radio[role]:
			all_lines.append({"who": Text.NAMES[role], "words": words})
	t.same(Punjabi.heard(all_lines).size(), 13, "all eight radio lines and five family replies")
	for pair: Array in Punjabi.heard(all_lines):
		t.check(pair[1].size() == 3 and pair[1][0].length() > 5 and pair[1][1].length() > 5 and pair[1][2].length() > 5, "three readings")
	t.check(story.recent.back().words == Text.CHATS.radio.father[0], "the child can reread Father's answer")
	await robot.until(func() -> bool: return family.at_line >= 3, 16.0, "Grandfather continues")
	t.check(story.recent.any(func(entry: Dictionary) -> bool: return entry.words == Text.TALKS.radio.lines[2][1]), "Grandfather’s claim reaches the captions")
	t.check(story.knots.knows("no_one_moves", Facts.Part.WHAT), "the child heard the claim")
	main.player.place(Places.CHILD.radio[0], Places.CHILD.radio[1], Places.CHILD.radio[2])
	await robot.until(func() -> bool: return main.hud.hint_text.contains("Ctrl"), 45.0, "the sister invites the child to hide")
	var sister := story.person("sister")
	t.check(sister.facing().dot(sister.global_position.direction_to(main.player.global_position)) > 0.9, "the sister looks towards the child")
	main.player.place(Vector3(-1.2, 0, 1.8), -70.0)
	robot.press(KEY_CTRL)
	await robot.rest(1.0)
	t.check(main.player.crouching and main.hud.hint_text == Text.HINTS.near_sister, "tell a distant child where to hide")
	t.check(story.beat == "radio" and not story.doings.hid_together, "crouching far away neither skips nor completes the game")
	robot.release(KEY_CTRL)
	await robot.until(func() -> bool: return not main.player.crouching, 2.0, "stand up before approaching")
	main.player.place(Places.CHILD.radio[0], Places.CHILD.radio[1], Places.CHILD.radio[2])
	await robot.rest(0.45)
	t.same(main.hud.hint_text, Text.HINTS.crouch, "the control cue returns within reach")
	robot.press(KEY_CTRL)
	await robot.until(func() -> bool: return main.hud.spoken.contains("two pairs of feet"), 10.0, "Grandfather plays along")
	t.check(sister.gaze == story.person("grandfather"), "she listens to Grandfather first")
	await robot.until(func() -> bool: return sister._expression.x > 0.89, 4.0, "the shared smile")
	t.check(sister.gaze == main.player and sister.facing().dot(sister.global_position.direction_to(main.player.global_position)) > 0.95, "she shares the joke with the child")
	var acting := story.person("grandfather").performance
	t.check(acting.shoulders.y > 0.10 and acting.head.y > 0.2, "Grandfather bends to find the two pairs of feet")
	await robot.rest(0.85)
	t.check(acting.shoulders.y < 0.06 and acting._target == main.player, "he looks back up at the child")
	robot.release(KEY_CTRL)


## The assist supplies attention only. The lane and its sight lines still matter.
func listening() -> void:
	await start_game()
	await jump("errand_out")
	var story: Story = main.story
	var shelter: Conversation = story.talks[0]
	await robot.until(func() -> bool: return not story.speaking, 30.0, "free to walk")
	t.check(not Settings.listen_low, "listening is manual by default")
	main.hud.hint(Text.HINTS.listen)
	main._pause()
	_button_called("Settings").pressed.emit()
	await robot.rest(0.2)
	_button_called("○   Listen while crouching").pressed.emit()
	_button_called("Back").pressed.emit()
	await robot.rest(0.2)
	t.same(main.pause._listen_key.text, "C", "pause shows the crouch toggle")
	t.same(main.hud.hint_text, Text.HINTS.listen_low, "switching modes updates the live hint")
	Settings.listen_low = false
	Settings.load_all()
	t.check(Settings.listen_low, "the listening setting persists")
	main._resume()
	main.player.place(Vector3(-6.4, Lane.GROUND, -9.5), 180.0)
	await robot.tap(KEY_C)
	await robot.rest(1.0)
	t.check(main.player.crouching and not shelter.listening, "outside earshot even when crouched")
	main.player.place(Vector3(-7.5, Lane.GROUND, 1.5), 20.0)
	await robot.rest(0.5)
	t.check(not shelter.listening, "standing still is not enough")
	await robot.tap(KEY_C)
	await robot.until(func() -> bool: return shelter.listening, 10.0, "one tap to listen")
	t.check(not story._use_down and main.hud.prompt_text == "Listening", "hands free with visual feedback")
	await robot.until(func() -> bool: return story.knots.parts("line_known") == Facts.ALL, 110.0, "learn a whole clue without holding use")
	await robot.tap(KEY_TAB)
	await robot.rest(0.4)
	t.check(story.kerchief != null and not shelter.listening, "reading interrupts hands-free listening")
	await robot.tap(KEY_TAB)
	await robot.tap(KEY_C)
	await robot.rest(0.5)
	t.check(not shelter.listening and not main.player.crouching, "stand up to stop")
	Settings.listen_low = false
	Settings.save_all()


func shelter() -> void:
	await start_game()
	await jump("train")
	var s: Story = main.story
	await robot.until(func() -> bool: return s.player.can_move, 80.0, "morning begins")
	var m := s.morning
	var family := m.home
	var near_door := Vector3(-7.25, -0.1, -0.6)
	s.player.place(Vector3(2, 0, 1), 0)
	m.clock.set_to(453)
	await robot.until(func() -> bool: return family.doing.lampman == "rests", 55.0, "the lampman reaches the shelter")
	m.heard_keeper = true
	m.from_keeper = true
	s._on_learned("train_lamp", Facts.Part.WHAT)
	m._talk_to_father()
	await plays.answer("train")
	await plays.answer("ask_him")
	if not await robot.until(func() -> bool: return family.doing.father == "asks_him", 45.0, "Father arrives at the shelter"):
		return
	await robot.rest(4.0)
	t.check(not s.knots.knows("train_lamp", Facts.Part.CAUSE), "the answer cannot be heard back home")
	main._pause()
	var kept := SaveGame.read()
	main._resume()
	await start_game(kept)
	await robot.rest(2.0)
	await robot.tap(KEY_ENTER)
	await plays.beat("train")
	s = main.story
	await robot.until(func() -> bool: return s.morning != null and s.morning.clock.going and s.player.can_move, 60.0, "the question resumes")
	m = s.morning
	family = m.home
	t.same(family.doing.father, "asks_him", "the visit survives a save")
	t.check(m._tea_cup.visible, "the cup is on the bed after Continue")
	s.player.place(near_door, 0)
	await robot.until(func() -> bool: return s.knots.knows("train_lamp", Facts.Part.TIME), 13.0, "the child arrives for the last answer")
	t.check(not m.from_keeper and m.heard_keeper, "the last answer confirms the time directly")
	t.check(not family.knows() and family.doing.father == "asks_him", "Father waits for the whole reply")
	t.same(s.person("father").performance._target, s.person("lampman"), "Father listens to the lampman")
	await robot.until(func() -> bool: return family.knows(), 9.0, "Father accepts the time without the child hearing every line")
	t.check(not s.knots.knows("train_lamp", Facts.Part.CAUSE), "Father does not pass on the missed line automatically")
	t.same(family.doing.father, "back", "Father heads home to tell Mother")
	t.check("Monday" not in m.train_notes()[0][3], "the visit stays private until the child asks")
	main._pause()
	kept = SaveGame.read()
	main._resume()
	await start_game(kept)
	await robot.rest(2.0)
	await robot.tap(KEY_ENTER)
	await plays.beat("train")
	s = main.story
	await robot.until(func() -> bool: return s.morning != null and s.morning.clock.going and s.player.can_move, 60.0, "the return walk resumes")
	m = s.morning
	t.same(m.home.shelter_result, "confirmed", "Father remembers what he found")
	await robot.use("father")
	await plays.answer("shelter")
	await robot.until(func() -> bool: return m.home.held == "", 25.0, "Father tells the child about the lamp")
	t.check("Monday" in m.train_notes()[0][3], "Father reports the date")
	t.check(not s.knots.knows("train_lamp", Facts.Part.CAUSE), "a secondhand account does not become firsthand")
	t.check("shelter_confirmed" in m.to_save().said_once, "the report stays in the notebook")
	t.check("hung the lamp" in m.train_notes()[0][3], "Father can report the reason the child missed")
	main._pause()
	await robot.rest(0.2)
	_button_called("Train times").pressed.emit()
	await robot.rest(0.2)
	var dial = main.pause._page.get_child(0).get_child(1).get_child(0)
	t.same(dial.minutes, 520.0, "Father now gives twenty to nine")
	_button_called("Earlier").pressed.emit()
	t.same(dial.minutes, 560.0, "Father’s old answer remains available")
	_button_called("Father").pressed.emit()
	t.same(dial.minutes, 520.0, "return to the revised account")
	_button_called("Back").pressed.emit()
	main._resume()
	await robot.rest(0.2)
	await start_game()
	await jump("train")
	s = main.story
	await robot.until(func() -> bool: return s.player.can_move, 80.0, "another morning")
	m = s.morning
	family = m.home
	m.clock.set_to(453)
	await robot.until(func() -> bool: return family.doing.lampman == "rests", 55.0, "the lampman stops before going home")
	t.check(m._tea_cup.visible, "the cup appears during the lampman’s rest")
	m.clock.set_to(485)
	await robot.until(func() -> bool: return family.doing.lampman == "gone", 55.0, "the lampman leaves")
	s.player.place(Vector3(-8.55, -0.1, -0.88), -90.0)
	main._pause()
	var untouched := SaveGame.read()
	main._resume()
	await robot.rest(0.2)
	await robot.use("shelter_tea")
	await _hears("skin on the tea moved again")
	await robot.rest(0.45)
	t.check(m._tea_skin.scale.x < 0.95, "the wind wrinkles the cream")
	await robot.until(func() -> bool: return not s.speaking, 8.0, "the child lets out a breath")
	t.same(m.tea_memory(), "saw", "the child has only their own account")
	t.check("tea_skin" in m.to_save().said_once, "the cup is remembered")
	s.player.place(near_door, 0)
	family.begin("father", "asks")
	await robot.until(func() -> bool: return family.doing.father == "empty_shelter", 30.0, "Father finds the shelter empty")
	await _hears("nobody in the shelter")
	t.check(not family.knows() and not s.knots.heard.has("train_lamp"), "an empty shelter cannot confirm a departure")
	await robot.until(func() -> bool: return family.doing.father == "ties", 45.0, "Father comes home")
	s.player.place(Vector3(1.3, 0, 1.9), -90.0)
	await robot.use("father")
	await plays.answer("shelter")
	await _hears("I saw it move too")
	await _hears("he was blowing on it")
	t.check(not family.knows(), "the cup cannot confirm the timetable")
	await robot.until(func() -> bool: return family.held == "", 10.0, "the tea conversation ends")
	t.same(m.tea_memory(), "shared", "Father’s exact words can reach Canada")
	await start_game(untouched)
	await robot.rest(2.0)
	await robot.tap(KEY_ENTER)
	await plays.beat("train")
	s = main.story
	await robot.until(func() -> bool: return s.morning != null and s.player.can_move, 60.0, "return to the untouched cup")
	m = s.morning
	t.check(m._tea_cup.visible and "tea_skin" not in m._said_once, "seeing the cup is not examining it")
	s.player.place(Vector3(1.3, 0, 1.9), -90.0)
	m.home.begin("father", "asks")
	await robot.until(func() -> bool: return m.home.doing.father == "ties", 70.0, "Father returns while the child stays home")
	await robot.use("father")
	await plays.answer("shelter")
	await _hears("wrinkle in the wind")
	t.same(m.tea_memory(), "", "hearing about the cup does not put the child at the shelter")
	s.recall_crossing({"family": "four", "route": "boat", "tea": "shared"})
	t.same(s.last_crossing.get("tea"), "shared", "the conversation survives a saved crossing")
	s.recall_crossing({"family": "four", "route": "boat", "tea": true})
	t.check(not s.last_crossing.has("tea"), "a malformed memory cannot grant the conversation")
	t.check("I saw it move too" not in "\n".join(robot.heard), "the child never claims an unearned memory")


func sources() -> void:
	await start_game()
	await jump("train")
	var s: Story = main.story
	await robot.until(func() -> bool: return s.player.can_move, 80.0, "morning begins")
	var m := s.morning
	m.heard_keeper = true
	m.from_keeper = true
	s._on_learned("train_lamp", Facts.Part.WHAT)
	s._on_learned("train_lamp", Facts.Part.TIME)
	for source in ["shop", "lampman", "both"]:
		robot.heard.clear()
		if source == "lampman":
			m._overheard_time("train_lamp", Facts.Part.WHAT)
		elif source == "both":
			# A second playthrough in which the time came only via the shop.
			m.from_keeper = true
			s._on_learned("train_lamp", Facts.Part.CAUSE)
		m._talk_to_father()
		await plays.answer("train")
		await plays.answer("mother" if source == "both" else "find_out", 65.0)
		await robot.until(func() -> bool: return m.home.held == "", 30.0, "Father finishes weighing the evidence")
		var lines := "\n".join(robot.heard)
		t.check("Monday" in lines and "and since when?" not in lines, "Father remembers the date from " + source)
		t.same("shopkeeper told me" in lines, source != "lampman", "who gave the time")
		t.same("That part I missed" in lines, source != "both", "the child admits what is missing")
		t.same(m.home.knows(), source == "both", "the date alone cannot persuade Father")
	t.same(m.home.said_with, "mother", "the child can choose who to follow")


func minutes() -> void:
	await start_game()
	await jump("train")
	var s: Story = main.story
	await robot.until(func() -> bool: return s.hud.spoken.contains("Up, child"), 60.0, "Mother wakes the child")
	t.check(not s.morning.clock.going and s.morning.clock.minute == 420.0, "the opening does not spend train time")
	t.same(s.hud.hint_text, Text.HINTS.next_line, "the child can advance the opening dialogue")
	var little := s.person("sister")
	var dad := s.person("father")
	await robot.until(func() -> bool: return s.hud.spoken.contains("On the train?"), 10.0, "the little one asks")
	t.check(little.performance._target == dad and dad.performance._target == little, "Father hears his younger child")
	await robot.until(func() -> bool: return s.hud.spoken.contains("twenty past nine"), 5.0, "Father answers")
	t.same(dad.performance._target, little, "he answers her first")
	await robot.until(func() -> bool: return dad.performance._target == s.player, 3.0, "he includes the older child")
	await robot.tap(KEY_E)
	await robot.rest(0.15)
	t.check(dad.performance._target == null and little.performance._target == null, "advancing ends the exchange")
	await robot.until(func() -> bool: return s.player.can_move, 80.0, "morning begins")
	t.same(SaveGame.read().hour.minute, 420.0, "advancing Father’s line keeps the seven o’clock start")
	t.check(s.knots.parts("train_late") != 0, "the time is still learned")
	var chapter := s.morning
	chapter.home.told_at = 495.0
	chapter.cause = "late"
	chapter.how = "missed"
	var father := s.person("father")
	var mother := s.person("mother")
	chapter.clock.set_to(545)
	await robot.until(func() -> bool: return s.hud.spoken.contains("How much"), 18.0, "Mother asks Father")
	await robot.rest(0.48)
	t.check(s.player.can_look and s.player.camera.is_position_in_frustum(father.eyes()) and s.player.camera.is_position_in_frustum(mother.eyes()), "both parents in view before looking around")
	t.same(mother.performance._target, father, "Mother asks Father instead of the child")
	t.same(father.performance._target, mother, "Father listens")
	await robot.until(func() -> bool: return s.hud.spoken.contains("Perhaps four"), 6.0, "Father counts")
	await robot.rest(0.55)
	t.check(father.performance.head.y > 0.32 and father._expression.x < 0.0, "Father looks down while counting")
	await robot.rest(1.35)
	t.check(father.performance.head.y < 0.2, "Father meets her eyes again")
	await robot.until(func() -> bool: return s.hud.spoken.contains("now we know"), 5.0, "Mother answers")
	await robot.rest(0.5)
	t.check(mother._expression.y > 0.4, "Mother answers softly")
	await robot.tap(KEY_E)
	await robot.rest(0.15)
	t.check(father.performance.sight_line == null and mother.performance.sight_line == null, "skip releases both looks")
	t.check(not chapter.clock.going and chapter.clock.minute == 575, "the performance does not advance the timetable")
	await robot.until(func() -> bool: return s.hud.spoken.contains("Today I keep counting"), 32.0, "the next evening remembers the delay")
	for member: Node3D in [s.person("grandfather"), mother, s.person("sister"), s.player]:
		await robot.until(func() -> bool: return father.performance._target == member, 1.0, "count " + member.name)
	await robot.until(func() -> bool: return father.performance._target == null, 1.5, "the count ends with the line")
	var saved := SaveGame.read()
	t.check(saved.beat == "august" and saved.recent.any(func(row: Dictionary) -> bool: return row.words.contains("Perhaps four")), "the previous day survives the night checkpoint")
	await _continue(saved)
	var resumed: Story = main.story
	t.same(resumed.recent, saved.recent, "Continue restores the courtyard before the new conversation")
	await robot.until(func() -> bool: return resumed.hud.spoken.contains("Today I keep counting"), 15.0, "the count plays on Continue")
	t.same(resumed.recent.filter(func(row: Dictionary) -> bool: return row.words.contains("Today I keep counting")).size(), 1, "only one count after Continue")
	await robot.rest(0.5)  # Allow the input guard at the start of a line to expire.
	await robot.tap(KEY_E)
	await robot.rest(0.2)
	t.check(resumed.person("father").performance.sight_line == null, "skip releases the count")


func feet() -> void:
	await start_game()
	await jump("train")
	var story: Story = main.story
	await robot.until(func() -> bool: return main.player.can_move, 80.0, "departure morning")
	var chapter := story.morning
	t.same(SaveGame.read().hour.minute, 420.0, "hearing every line keeps the seven o’clock start")
	await robot.rest(0.5)
	t.check(chapter.clock.going and chapter.clock.minute > 420.0, "time runs once the child is on foot")
	var sister := story.person("sister")
	var light: OmniLight3D = main.stage.plaster_bounce
	t.check(light.visible and light.light_energy > 0.0, "breakfast is lit when the child wakes")
	var initial := light.light_energy
	main.stage.breakfast_light(29.5)
	t.check(light.visible and light.light_energy < initial, "the patch of reflected light fades with the morning")
	main.stage.breakfast_light(40.0)
	t.check(not light.visible and light.light_energy == 0.0, "no extra light once the sun clears the walls")
	main.stage.breakfast_light(-main.stage.sun.rotation_degrees.x)
	main.player.place(Vector3(0.20, 0, -0.10), 0)
	robot.press(KEY_CTRL)
	await robot.rest(0.4)
	await robot.use("sister")
	t.check(not main.hud.spoken.contains("our feet"), "no invented memory")
	await robot.rest(0.3)
	main.hud.hint(Text.HINTS["click"], 0.8)
	await robot.rest(0.1)
	t.check(story.speaking and main.hud._hint.modulate.a == 1.0, "new mouse capture instructions stay readable during conversation")
	await robot.until(func() -> bool: return not story.speaking, 10.0, "ordinary chat")
	story.doings.hid_together = true
	robot.release(KEY_CTRL)
	await robot.rest(0.4)
	await robot.use("sister")
	t.check(main.hud.spoken.contains("Come down low"), "standing invitation")
	await robot.until(func() -> bool: return not story.speaking, 10.0, "invitation ends")
	robot.press(KEY_CTRL)
	await robot.rest(0.4)
	main.hud.hint("Look at the clock", 3.0)
	await robot.use("sister")
	await robot.rest(0.12)
	t.check(sister.performance._target == main.player.global_position and sister._glance.y > 0.02, "eyes drop to the child's feet")
	await robot.rest(0.5)
	t.check(main.hud._aim_box.modulate.a == 0.0 and main.hud._hint.modulate.a == 0.0, "the child sees the gesture without reminders")
	t.check(sister.performance.head.y > 0.32 and sister.performance.shoulders.y > 0.1, "chin and shoulders follow")
	await robot.rest(0.65)
	t.check(sister.performance._target == main.player and sister._glance.y < 0.0, "looks up again to share the joke")
	await robot.until(func() -> bool: return main.hud.spoken.contains("behind the jar"), 12.0, "a clue at her height")
	t.check(sister.performance._target is Vector3, "she looks at the bed")
	t.check(main.hud._hint_left > 2.5, "the conversation preserves time for reading the hint")
	await robot.until(func() -> bool: return not story.speaking, 8.0, "clue ends")
	await robot.rest(0.45)
	t.check(main.hud._aim_box.modulate.a == 1.0 and main.hud._hint.modulate.a == 1.0, "both reminders return after the clue")
	t.check(main.hud._prompt.visible and main.hud._prompt.position.y > main.hud._screen.size.y * 0.67, "the invitation to speak again sits below her face")
	t.check(not chapter.has_shoes and main.stage.shoes.visible and not story.knots.knows("he_stays", Facts.Part.WHAT), "the clue supplies neither the shoes nor his motive")
	var kept := SaveGame.read()
	t.check(kept.doings.hid_together and "point_shoes" in kept.hour.said_once, "keep the memory and the clue")
	await start_game(kept)
	main._go_on()
	story = main.story
	await robot.until(func() -> bool: return main.player.can_move and story.morning != null and story.morning.home != null, 50.0, "resume the clue")
	chapter = story.morning
	t.check(story.doings.hid_together and "point_shoes" in chapter._said_once, "the game and the clue survive Continue")
	robot.press(KEY_CTRL)
	await robot.rest(0.45)
	await robot.use("sister")
	t.check(not main.hud.spoken.contains("our feet"), "no repetition")
	await robot.until(func() -> bool: return not story.speaking, 10.0, "chat ends")
	main.player.place(Vector3(1.08, 0, -0.55), 0)
	await robot.rest(0.4)
	await robot.use("shoes")
	t.check(chapter.has_shoes and not main.stage.shoes.visible, "the child retrieves the pair")
	robot.release(KEY_CTRL)
	await robot.until(func() -> bool: return not story.speaking, 10.0, "pair found")
	# Place the siblings together in their carriage before departure.
	chapter.clock.set_to(8 * 60 + 25)
	chapter.train.stand_at(chapter.clock.minute)
	chapter.home.begin("sister", "aboard")
	story.person("sister").stand(Vector3(-12.75, 1, 55.4), 20.0)
	main.player.place(Vector3(-12.75, 1.0, 54.38), 180.0)
	await robot.rest(0.3)
	await robot.use("sister")
	await robot.until(func() -> bool: return main.hud.spoken.contains("little toe"), 14.0, "recognition in the carriage")
	t.same(main.hud.aim_text, chapter.Words.AIMS.aboard, "the child is not alone when a sibling is aboard")
	chapter.clock.set_to(8 * 60 + 38.97)
	main.hud.hint("Look at the clock", 2.0)
	await robot.rest(0.5)
	var girl := story.person("sister")
	t.check(girl.performance.sight_line != null and girl.performance.head.x * signf(girl.performance.sight_line.x) > 0.28, "the long whistle turns her toward the locomotive")
	t.check(girl._expression.y > 0.3, "she raises her eyebrows at the sound")
	var whistle: String = chapter.Words.HEARD.whistle
	t.check(main.hud._station.visible and main.hud._station.get_child(0).text == whistle, "the whistle appears immediately during dialogue")
	t.check(main.hud.spoken.contains("little toe"), "the whistle leaves the sister's line intact")
	var prior_size := Settings.text_size
	Settings.text_size = 1.6
	main.hud.refresh()
	await robot.rest(0.1)
	_all_inside("large station caption during speech")
	var script_before := Settings.radio_script
	for writing in [1, 2, 3]:
		Settings.radio_script = writing
		main.hud.refresh()
		await robot.rest(0.08)
		var sound: Label = main.hud._station.get_child(0)
		t.check(sound.text.contains(["", "ਸੀਟੀ", "سیٹی", "sīṭī"][writing]), "the live whistle follows the selected script")
		t.same(sound.text_direction == Control.TEXT_DIRECTION_RTL, writing == 2, "whistle reading direction")
		_all_inside("station caption in script " + str(writing))
	Settings.radio_script = script_before
	Settings.text_size = prior_size
	main.hud.refresh()
	t.check(story.recent.back().words == whistle and story.recent.back().place.ends_with("8:39"), "record the whistle at the time heard")
	t.check(not main.hud._hint.visible and main.hud.hint_text == "Look at the clock", "make room without discarding a hint")
	await robot.rest(0.55)
	t.check(girl.performance.sight_line != null and girl.performance.sight_line.y < 0.0, "she looks up at her brother again")
	await robot.until(func() -> bool: return not story.speaking, 10.0, "recognition ends")
	t.check(girl.performance.sight_line == null, "the whistle gesture ends with her own line")
	t.check("feet_aboard" in SaveGame.read().hour.said_once, "save the carriage memory once")

	for adult in ["father", "mother"]:
		chapter.home.begin(adult, "aboard")
		story.person(adult).stand(Vector3(-11.4 if adult == "father" else -10.4, 1, 55.3), 0.0)
	chapter.home.apart = true
	chapter.clock.set_to(519.99)
	await plays.answer("next", 75.0)
	if not await robot.until(func() -> bool: return story.reply != null, 24.0, "after asking about the next carriage"):
		return
	var stop := SaveGame.read()
	var sister_at := story.person("sister").position
	t.check(stop.hour.get("asked_next") == true and not stop.hour.heard_riddle, "only one question asked at the bolt")
	await start_game(stop)
	main._go_on()
	story = main.story
	if not await robot.until(func() -> bool: return story.reply != null, 45.0, "the family resumes at the window"):
		return
	chapter = story.morning
	t.check(chapter.home.apart and chapter.home.travelling.has("mother"), "the neighbouring carriage is remembered")
	t.check(story.person("sister").get_parent() == chapter.train and story.person("sister").position.is_equal_approx(sister_at), "the sister returns to the same carriage position")
	t.same(story.reply._buttons.size(), 3, "the next carriage question stays answered")
	t.check(story.reply.reminder == chapter.Words.WINDOW_REQUEST, "the passenger’s request returns with the choice")


func trunk() -> void:
	for event in ["sister", "watch", "adult", "departure"]:
		await start_game()
		await jump("train")
		var s: Story = main.story
		await robot.until(func() -> bool: return s.player.can_move, 80.0, "awake before boarding")
		var m := s.morning
		m.clock.set_to(8 * 60 + 25)
		m.train.stand_at(m.clock.minute)
		m.station.move_people(m.clock.minute, func(_at: Vector3) -> bool: return false)
		s.player.place(Vector3(-12.75, 1.0, 54.38), 180.0)
		if event == "sister":
			m.home.begin("sister", "aboard")
			s.person("sister").stand(Vector3(-12.75, 1, 55.4), 20.0)
		if not await robot.until(func() -> bool: return s.reply != null, 16.0, "the woman asks who is here"):
			return
		var third: String = s.reply.lines[2][0]
		t.same(third, "sister" if event == "sister" else "nobody", "answer follows who boarded")
		_all_inside("the trunk passenger’s question")
		if event in ["watch", "sister"]:
			var original := Settings.radio_script
			s.reply._buttons[3].grab_focus()
			for writing in [1, 2, 3]:
				Settings.radio_script = writing
				await robot.rest(0.12)
				t.check(s.reply._buttons[3].text.contains(["", "ਬੂਹੇ", "بُوہے", "būhe"][writing]), "all replies translated together")
				t.check(s.reply._buttons[3].has_focus(), "script change preserves reply focus")
				_all_inside("passenger replies in script " + str(writing))
			Settings.radio_script = original
			await robot.rest(0.1)
		t.check(main.hud.in_exchange, "the question keeps exploration reminders out of the way")
		if event == "watch":
			var station := m.station
			t.check(not station._passenger.is_empty(), "the woman has her own pose")
			for part in station._passenger:
				t.same(part.multimesh.instance_count, 1, "no other passenger shares her turn")
			var planted := station.passenger_position()
			var offset := s.player.eyes() - (planted + Vector3.UP * 1.51)
			var pitch := -atan2(offset.y, Vector2(offset.x, offset.z).length())
			t.near(station._turn.y + station._lean.y, pitch, 0.015, "she meets the standing child's eyes")
			for i in 60:
				station.watch_door(1.0 / 60, s.player.eyes() - Vector3.UP * 0.55, true, false)
			t.check(station._turn.y + station._lean.y > pitch + 0.2, "she follows a crouching child")
			await plays.answer("watch")
			await robot.until(func() -> bool: return not s.speaking, 16.0, "the passenger looks out too")
			t.check(station._turn.x > 0.52 and station._lean.x > 0.22, "she turns her head and shoulders to the step")
			t.same(station.passenger_position(), planted, "the turn never moves her feet or voice")
			t.check("woman_watch" in SaveGame.read().hour.said_once, "the promise is saved")
			t.check(not "woman_points" in m._said_once, "no sighting before anyone boards")
			const Train := preload("res://scripts/world/rail/train.gd")
			var door := Train.door(Train.OURS, 0) + Vector3.UP * 1.15
			var aisle := s.player.global_position
			var inside := door + Vector3(0, 0, 0.14)
			s.player.place(Vector3(-12.75, 1.0, 55.45), 180, 0)
			robot.press(KEY_CTRL)
			await robot.rest(0.55)
			s.player.yaw = deg_to_rad(78)
			await robot.rest(0.7)
			t.check(s.player.camera.is_position_in_frustum(inside) and not _ray(s.player.camera.global_position, inside).is_empty(), "the wooden bench hides the far step at crouch height")
			t.check("other_door" not in m._said_once, "the child cannot see through the bench")
			robot.release(KEY_CTRL)
			await robot.rest(0.32)
			t.check(_ray(s.player.camera.global_position, inside).is_empty(), "standing at the same spot clears the bench")
			s.player.place(aisle, 88, 37)
			await robot.rest(0.65)
			t.check(not s.player.camera.is_position_in_frustum(door), "the opposite step is below the picture")
			t.check("other_door" not in m._said_once, "looking above the door does not count")
			s.player.place(s.player.position, 88)
			await robot.rest(0.18)
			await robot.tap(KEY_TAB)
			await robot.rest(0.6)
			t.check(s.kerchief != null and "other_door" not in m._said_once, "reading the handkerchief interrupts the watch")
			await robot.tap(KEY_TAB)
			await robot.rest(0.16)
			s.hud.lids.closure = 1.0
			await robot.rest(0.6)
			t.check("other_door" not in m._said_once, "closed eyes interrupt the watch")
			s.hud.lids.closure = 0.0
			await robot.rest(0.22)
			t.check("other_door" not in m._said_once, "separate glimpses do not add up")
			await robot.rest(0.4)
			t.check("other_door" in SaveGame.read().hour.said_once, "an uninterrupted look reaches the checkpoint")
			m.home.begin("grandfather", "aboard")
			await robot.until(func() -> bool: return main.hud.spoken.contains("one of yours"), 5.0, "she spots someone at the door")
			await robot.rest(0.65)
			t.check(station._speech.x > 0.01, "the woman speaks when she spots the family")
			t.near(station._turn.y + station._lean.y, pitch, 0.02, "she looks back to the child's height")
			t.near(station._turn.x + station._lean.x, atan2(offset.x, offset.z) - deg_to_rad(75), 0.06, "she turns away from the door")
			await robot.rest(6.35)
			t.same(station._speech, Vector2.ZERO, "her mouth rests after the call")
			t.check(station._turn.length() < 0.01 and station._lean.length() < 0.01, "returns to rest")
			t.same(s.recent.filter(func(line: Dictionary) -> bool: return line.words.contains("one of yours")).size(), 1, "only one call from the woman")
		elif event == "sister":
			await plays.answer("sister")
			await robot.until(func() -> bool: return not s.speaking, 18.0, "both children get a seat")
			t.check(s.recent.back().words.contains("both of you"), "she offers room for two")
			var kept := SaveGame.read()
			t.check("woman_asks" in kept.hour.said_once, "the passenger remembers the answer")
			await start_game(kept)
			main._go_on()
			await robot.until(func() -> bool: return main.player.can_move, 80.0, "return aboard")
			await robot.rest(7.0)
			t.check(main.story.reply == null and "woman_asks" in main.story.morning._said_once, "no repeat interview on Continue")
		else:
			if event == "adult":
				m.home.begin("grandfather", "aboard")
			else:
				m.clock.set_to(m.LEAVES - 0.01)
			await robot.rest(0.25)
			t.check(s.reply == null and not m._waiting_with, "the unanswered question closes on " + event)
			t.check(not s.recent.any(func(line: Dictionary) -> bool: return line.words == "With nobody."), "no invented answer")
			t.same(s.player.can_move, event == "adult", "movement follows the train")
			if event == "departure":
				t.check(s.player.vehicle == m.train and m.how == "alone", "the train departs on schedule")
				t.check(SaveGame.read().get("hour", {}).get("minute", 0.0) < m.LEAVES, "departure cannot overwrite the last usable checkpoint")


func talk() -> void:
	var listener := Person.new("sister")
	listener.phrase("Again?", 2.0)
	listener._process(0.656)
	t.check(listener._inflection < -0.08, "the question lifts her chin")
	listener._process(0.6)
	t.near(listener._inflection, 0.0, 0.001, "her head settles between phrases")
	listener.phrase("Again.", 2.0)
	listener._process(0.656)
	t.check(listener._inflection > 0.07, "a statement gets a small nod")
	t.same(listener._look, Vector2.ZERO, "speech alone cannot alter the sight cone")
	listener._until_blink = 0.1
	listener.phrase("Stay here, please.", 3.0)
	t.check(listener._until_blink > 0.5 and listener._until_blink < 1.0, "blink waits for the comma")
	listener._process(listener._until_blink + 0.09)
	t.near(listener._blink, 1.0, 0.001, "eyes closed at the pause")
	listener._process(0.17)
	t.near(listener._blink, 0.0, 0.001, "eyes open again")
	t.check(listener._until_blink >= 2.45 and listener._look == Vector2.ZERO, "a blink leaves sight unchanged")
	t.root.add_child(listener)
	listener.gaze = listener.eyes() + Vector3(1.0, 0.0, 2.0)
	listener._process(0.06)
	t.check(listener._glance.x > listener._look.x and listener._glance.x < 0.24, "eyes lead a turn")
	listener._process(2.0)
	t.check(listener._glance.is_zero_approx(), "eyes settle as the head catches up")
	var child := Person.new("child")
	t.root.add_child(child)
	child.position = Vector3(-0.3, -0.45, 2.0)
	var prior_facing := listener.facing()
	listener._reply_to = child
	listener._process(0.18)
	t.check(listener._glance.x < -0.20 and listener._glance.y > 0.15, "eyes move down to the child")
	t.check(prior_facing.distance_to(listener.facing()) < 0.001, "the child's reply does not change detection")
	child.free()
	listener._process(0.5)
	t.check(listener._glance.is_zero_approx(), "lost target releases the eyes")
	listener.phrase("A", 1.0)
	listener._process(listener._voice.shapes[1].x)
	t.check(listener._speech.x > 0.9 and listener._speech.y == 0.0, "open vowel without punctuation")
	listener.phrase("Oo", 1.0)
	listener._process(listener._voice.shapes[1].x)
	t.check(listener._speech.y > 0.8, "round vowel")
	listener.phrase("", 0.0)
	listener._process(0.25)
	t.check(listener._speech.is_zero_approx(), "skip releases the lips")
	listener.phrase("Mmm", 1.0)
	listener._process(0.2)
	t.check(listener._speech.is_zero_approx(), "a hum stays closed")
	listener.react(Vector3.RIGHT, 1.5, 0.5)
	listener._process(0.4)
	t.check(listener._expression == Vector3.ZERO, "wait for the punchline")
	listener._process(0.45)
	t.check(listener._expression.x > 0.6 and listener._speech.is_zero_approx(), "silent reaction")
	listener._process(1.2)
	t.check(listener._expression == Vector3.ZERO, "release smile")
	listener.phrase("Is it a noise, or is it people?", 2.0)
	listener._process(0.5)
	t.check(listener._expression.y > 0.7 and listener._expression.x < 0, "fear")
	listener.phrase("", 0.0)
	listener._process(0.5)
	t.check(listener._expression == Vector3.ZERO, "skip clears expression")
	listener.free()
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
	var private_words := t_shelter.lines.map(func(line: Array) -> String: return line[1])
	t.check(not story.recent.any(func(entry: Dictionary) -> bool: return entry.words in private_words), "murmurs stay out of recent words")
	# And with E held.
	robot.press(KEY_E)
	await robot.until(func() -> bool: return story.knots.parts("line_known") == Facts.ALL and story.knots.parts("station_road") == Facts.ALL, 110.0, "hearing it all from a hiding place")
	robot.release(KEY_E)
	robot.release(KEY_CTRL)
	t.check(story.recent.any(func(entry: Dictionary) -> bool: return entry.words in private_words), "words heard from cover are available to reread")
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
	t.same(PhysicsServer3D.space_is_active(t.root.world_3d.space), false, "physics when a new player sees the cover")
	t.same(main.player.is_physics_processing(), false, "child when a new player sees the cover")
	await robot.rest(2.0)
	t.same(_marked(), "Begin", "the first line of the menu")
	await robot.tap(KEY_DOWN)
	t.same(_marked(), "Themorningtrain", "the railway chapter is available from the cover")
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
	t.same(_marked(), "Credits", "the fourth line")
	await robot.tap(KEY_ENTER)
	await robot.rest(0.2)
	t.same(_marked(), "Back", "the way out of the credits")
	await robot.tap(KEY_ENTER)
	await robot.rest(0.2)
	await robot.tap(KEY_SPACE)
	await robot.until(func() -> bool: return main.at == INTRO, 5.0, "the intro")
	t.check(not SaveGame.exists(), "nothing is kept before the story begins")
	await robot.rest(4.0)
	t.near(main.intro.clock, 4.0, 1.2, "the intro runs")
	await robot.tap(KEY_SPACE)
	await robot.until(func() -> bool: return main.at == PLAY, 5.0, "the story after the intro is skipped")
	t.check(main.player.is_physics_processing() and not PhysicsServer3D.space_is_active(t.root.world_3d.space), "movement when the story after the intro is skipped")
	t.same(main.player.is_physics_processing(), true, "child when the story after the intro is skipped")
	t.same(main.story.beat, "radio", "the first part")
	t.check(main.player.can_move and main.hud.visible, "the child can walk")
	# Pause with a blocked save destination, then let the game retry.
	await robot.rest(1.0)
	var blocked := SaveGame.path + ".writing"
	t.same(DirAccess.make_dir_absolute(blocked), OK, "block the next checkpoint")
	main.story._keep()
	await robot.tap(KEY_ESCAPE)
	t.check(t.paused and main.pause != null, "Esc stops the world")
	t.check(main.pause.temporary, "pause warns about session-only progress")
	DirAccess.remove_absolute(blocked)
	var going: int = main.story.talks.size()
	var smoke: float = main.stage.smoke_clock
	await robot.rest(5.0)
	t.check(main.story.talks.size() == going and is_equal_approx(main.stage.smoke_clock, smoke), "and it stays stopped")
	await robot.tap(KEY_ENTER)
	await robot.rest(0.2)
	t.check(not t.paused and main.pause == null, "“Go on” goes on")
	await robot.tap(KEY_ESCAPE)
	t.check(not main.pause.temporary and not SaveGame.temporary(), "a later pause saves the waiting checkpoint")
	await robot.tap(KEY_ENTER)
	await robot.rest(0.2)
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
	main.player.place(Vector3(-6.4, -0.1, -5.2), 0)
	await robot.tap(KEY_ESCAPE)
	t.same(SaveGame.read().get("stop"), "lane", "pause saves the walk out")
	await robot.tap(KEY_DOWN)
	await robot.tap(KEY_DOWN)
	t.same(_marked(), "Recentwords", "reread the story")
	await robot.tap(KEY_ENTER)
	await robot.rest(0.2)
	t.check(t.paused and main.pause._page != null, "reading keeps time stopped")
	await robot.tap(KEY_ESCAPE)
	t.check(t.paused and _marked() == "Recentwords", "return to the same button")
	await robot.tap(KEY_DOWN)
	t.same(_marked(), "Punjabin1947", "history follows recent words")
	await robot.tap(KEY_ENTER)
	await robot.rest(0.2)
	t.check(t.paused and main.pause._page.name == "PunjabHistory", "keyboard opens historical context")
	await robot.tap(KEY_ESCAPE)
	t.same(_marked(), "Punjabin1947", "return to the history button")
	await robot.tap(KEY_DOWN)
	t.same(_marked(), "Leavetothecover", "the way out of the pause")
	await robot.tap(KEY_ENTER)
	await robot.rest(2.6)
	t.check(main.at == COVER and not t.paused and main.cover.can_continue, "leaving leads to the cover")
	t.same(PhysicsServer3D.space_is_active(t.root.world_3d.space), false, "physics when leaving leads to the cover")
	t.same(main.player.is_physics_processing(), false, "child when leaving leads to the cover")
	t.same(main.cover.kept_words, Text.PARTS["errand_out"], "the cover names the part that is kept")
	t.same(_marked(), "Continue", "“Continue” comes first")
	await robot.tap(KEY_DOWN)
	await robot.tap(KEY_ENTER)
	await robot.rest(1.2)
	t.check(main.at == COVER and SaveGame.exists(), "“Begin” asks before a kept story goes")
	await robot.tap(KEY_UP)
	await robot.tap(KEY_ENTER)
	await robot.until(func() -> bool: return main.at == PLAY, 5.0, "going on with the story")
	t.check(main.player.is_physics_processing() and not PhysicsServer3D.space_is_active(t.root.world_3d.space), "movement when going on with the story")
	t.same(main.player.is_physics_processing(), true, "child when going on with the story")
	t.same(main.story.beat, "errand_out", "the part after “Continue”")
	t.near(main.player.position.z, -5.0, 0.05, "return to the lane")

	const Call := preload("res://scripts/intro/phone_call.gd")
	for route: String in Call.Words.CROSSING:
		for source in ["train", "bench", "jars"]:
			var entry := {"register": "message", "family": "alone", "route": route, "source": source}
			main.story.recall_crossing(entry)
			var notes := Call.register_notes(main.story.last_crossing)
			t.same(notes.size(), 2, "one clue from the train and its source")
			t.same(notes[0].contains("boat"), route in ["boat", "search"], "knowledge at the bolt")
			t.same(notes[1].contains("bench"), source == "bench", "only the pocket was examined")
			t.same(notes[1].contains("brother"), source == "jars", "only the witness knows her brother")
			t.same(Call.page(entry, "detail")[2].back()[1], "blank_page", "return to the book")
			var question := Call.register_question(main.story.last_crossing)
			t.check(question.ends_with("?") and question.contains("Bittu") == (route not in ["boat", "search"]), "only the closed door gives the mother’s name for him")
			t.check(Call.page(entry, "pencil_line")[1].contains(question), "the notebook question follows the evidence")
			t.check(Call.page(entry, "take_pencil")[1].contains(question), "she reads her own question back")
			t.check(not Call.page(entry, "take_empty")[1].contains(question), "silence does not add a question")
	var partial := {"register": "message", "family": "alone", "route": "call", "source": "train"}
	for choice in ["empty_line", "pencil_line"]:
		var next: String = Call.page(partial, choice)[2][0][1]
		t.check(Call.page(partial, next)[1].contains("on the phone" if choice == "empty_line" else "my question"), "her recording keeps the chosen line")
	for incomplete in [{"register": "message", "route": "boat"}, {"register": "message", "source": "jars"}, {"register": "sail", "route": "boat", "source": "bench"}]:
		t.check(Call.register_notes(incomplete).is_empty(), "do not invent a partial entry")
		t.same(Call.register_question(incomplete), "", "no question without evidence")
	t.check(not Call.available({"family": "alone"}), "older saves need no invented memories")
	var both := {"register": "sail", "family": "five", "postcard": {"night": "dawn", "what": "well", "when": "today", "how": "", "claimed": false}}
	t.same(Call.opening(both), "choose", "either version of August can be revisited")
	t.same(Call.page(both, "aunt")[1], "“%s”" % Text.AFTER_CARD.well.whole, "the five on the card")
	for outcome: String in Call.Words.RETURN:
		var alone := {"reunion": outcome}
		main.story.recall_crossing(alone)
		t.same(main.story.last_crossing, alone, "the walk home survives reload")
		t.same(Call.opening(alone), "spoons", "the reunion opens its own call")
		t.check(Call.Words.RETURN[outcome] in Call.page(alone, "walk_back")[1], "only this child's memory")
		var all_routes := both.duplicate(true)
		all_routes.reunion = outcome
		t.same(Call.page(all_routes, "choose")[2].size(), 3, "three independent endings")
	t.check(not Call.available({"reunion": "invented"}), "reject an unknown family account")
	for memory: String in Call.Words.HOUSE_SEARCH:
		var pair := {"pair": memory}
		main.story.recall_crossing(pair)
		t.same(main.story.last_crossing, pair, "a separate search after the train has gone")
		t.same(Call.opening(pair), "pair", "two parents separated")
		t.same(Call.page(pair, "tree")[1], Call.Words.HOUSE_SEARCH[memory][0], "the remembered directions")
		t.same(Call.page(pair, "months")[0], Call.Words.HOUSE_SEARCH[memory][1], "how long they searched")
	t.check(not Call.available({"pair": "forged"}), "no invented house")
	both.postcard.what = "forged"
	t.same(Call.opening(both), "ring", "invalid card does not hide a valid train")
	for bad: Variant in [null, [], ["key", "key", "pot"], ["key", "pot", 5], ["pot", "key", "blanket", "papers"]]:
		t.check(Doings.left_home(bad).is_empty(), "do not guess what stayed behind")
	t.check(Doings.left_home(["key", "papers", "pot"], "doll").is_empty(), "no contradiction with the platform")
	for packed in [["key", "papers", "doll"], ["pot", "blanket", "seeds"]]:
		main.story.recall_crossing({"family": "alone", "register": "home", "packed": packed})
		var entry: Dictionary = main.story.last_crossing
		t.same(Call.page(entry, "ring")[2].back()[1], "unpacked", "packing reaches Canada")
		t.same(Call.page(entry, "left")[0], Call.page({"family":"alone","register":"home"}, "left")[0], "the Gurmukhi page remains available")
		var choices: Array = Call.page(entry, "unpacked")[2]
		t.same(choices.size(), 4, "three forgotten things and a way back")
		for option in choices.slice(0, 3):
			var id: String = option[1].get_slice("_", 1)
			t.check(not id in packed, "never leave behind a packed object")
			t.check(Call.page(entry, option[1])[1].contains(Text.LEFT_BEHIND[id][1]), "Sunday’s words")
			t.check(Call.page(entry, "sound_" + id)[1].contains(Call.KITCHEN[id][1]), "her kitchen")
			t.check(Call.page(entry, "ask_" + id)[1].contains(Call.KITCHEN[id][3]), "her question")
	for item: String in Text.THINGS:
		var recalled := {"family": "five", "register": "home", "keepsake": item}
		t.check(Call.page(recalled, "family")[2][0][0].contains(Text.THINGS[item][0]), "the call remembers " + item)
		t.check(Call.page(recalled, "object")[1].length() > 60, "a story for " + item)
	t.same(Call.page(both, "ring")[2].size(), 2, "no invented stop in an old save")
	for route: String in Call.Words.CROSSING:
		var train := {"route": route, "register": "home", "family": "five"}
		t.same(Call.page(train, "ring")[2].back()[1], "halt", "the door is remembered")
		var telling: String = Call.page(train, "halt")[1]
		t.same(telling.contains("left it shut"), route in ["window", "address", "call"], "same bolt choice for " + route)
		t.check(Call.page(train, "retell")[1].contains(Call.HALT[route][1]), "a second voice for " + route)
		t.check(not Call.page(train, "silence")[1].contains(Call.HALT[route][1]), "private detail stays out")
		for path in ["retell", "silence"]:
			t.same(Call.page(train, path)[2].back()[1], "train_date", "check the map without sharing the stop")
		for step in ["train_date", "july_list", "ravi", "ticket_words", "map_take"]:
			var lesson := Call.page(train, step)
			t.check(not lesson[1].contains(Call.HALT[route][1]) and not lesson[1].contains("Bittu"), "private passenger stays off the map")
			for option: Array in lesson[2]:
				t.check(not Call.page(train, option[1])[2].is_empty(), "school recording has a way onward")
		t.same(Call.page(train, "ticket_words")[2].size(), 2, "no cup from an unseen shelter")
		var cup := train.duplicate()
		for memory in ["saw", "shared"]:
			cup.tea = memory
			t.same(Call.page(cup, "ticket_words")[2][0][1], "cup", "tea reaches the school call")
			t.same(Call.page(cup, "cup")[1].contains("Father told me"), memory == "shared", "only words actually heard")
			t.check("charpai" in Call.page(cup, "cup_take")[1] and "recorder" in Call.page(cup, "cup_private")[1], "the family chooses what to record")
		t.check(Call.page(train, "map_take")[1].contains("four days earlier"), "publication follows the journey")
		if route == "boat":
			var standing := train.duplicate()
			standing.trunk_place = "stand"
			t.check(not Call.page(standing, "halt")[1].contains("seat"), "no lost seat for a standing child")
	for news: String in Call.Words.NEWS:
		var remembered := {"family": "alone", "register": "home", "news": news}
		main.story.recall_crossing(remembered)
		t.same(main.story.last_crossing.get("news"), news, "Grandfather’s news survives reopening the story")
		t.check(Call.page(remembered, "news")[1].contains(Call.Words.NEWS[news]), "the granddaughter hears the family’s account")
		t.same(Call.page(remembered, "place")[1].contains("can’t tell you"), news == "returned", "a returned card cannot place him in Lahore")
		t.check(Call.page(remembered, "space")[1].contains("one leg"), "the drawing can leave a space")
		remembered.family = "five"
		main.story.recall_crossing(remembered)
		t.check(not main.story.last_crossing.has("news"), "no separation when all five arrived")
	main.story.recall_crossing({"family": "four", "register": "home", "news": "invented"})
	t.check(not main.story.last_crossing.has("news"), "unknown news is discarded")
	for first_print in ["courtyard", "veranda"]:
		var draft := {}
		t.same(Call.album_step(draft, "album"), "prints", "a private album")
		t.same(Call.album_step(draft, "write_" + first_print), "prints", "one print remains")
		var other: String = Call.page(draft, "prints")[2][0][1]
		t.check(other != first_print, "the second photograph is distinct")
		t.same(Call.album_step(draft, "blank_" + other), "proof", "both backs are ready")
		var proof := " ".join(Call.album_lines(draft.captions))
		t.check(Call.album_lines(draft.captions)[0].begins_with("Amritsar" if first_print == "courtyard" else "The bicycle"), "captions match the print order")
		t.check(proof.contains(Call.ALBUM[first_print][2]) and not proof.contains(Call.ALBUM[other][2]), "only the selected caption appears")
		t.check(not Call.page(draft, "dates")[1].contains(Call.ALBUM[first_print][2]), "private captions stay out of school notes")
		Call.album_step(draft, "album")
		t.check(draft.captions.is_empty(), "revising clears both backs")
	for result: String in Call.MEMORIES:
		for family: String in Call.FAMILY:
			var record := {"register": result, "family": family, "apart": true}
			t.check(Call.available(record), "the conversation is available after " + result)
			t.check(Call.page(record, "family")[1].contains(Call.FAMILY[family]), "the passengers remembered")
			for i in 3:
				t.check(Call.page(record, ["ring", "detail", "station"][i])[1].contains(Call.MEMORIES[result][i]), "the clerk's book remembered")
	for invalid in [{"family": "alone", "middle": "sister", "father_memory": "sleeve"}, {"family": "five", "middle": "sister", "father_memory": "knock"}, {"family": "five", "father_memory": "sleeve"}]:
		invalid.register = "home"
		t.same(Call.page(invalid, "family")[2].size(), 1, "no invented memory of Father")
	for family in ["four", "five", "alone", "with_him"]:
		main.story.recall_crossing({"family": family, "register": "home", "platform_feet": true})
		var recalled: Dictionary = main.story.last_crossing
		t.same(Call.page(recalled, "shoes")[2].has(["Tell her about our feet", "hall"]), family in ["four", "five"], "only the siblings together remember the platform")
		if family == "four":
			for path in ["find_us", "curtain"]:
				t.same(Call.page(recalled, path)[2][0][1], "count_hall", "both versions lead to the brother")
			t.check(Call.page(recalled, "count_hall")[1].contains("Tinn"), "the next generation plays in Punjabi")
	var saved := {"beat": "train", "last_crossing": {"middle": "grandfather", "father_memory": "knock", "register": "sail", "route": "boat", "family": "five", "rhythm": [0.0, 0.3, 0.7, 0.2]}}
	await start_game(saved)
	await robot.rest(2.0)
	for i in 3:
		await robot.tap(KEY_DOWN)
	for mark: String in ["AcallfromCanada", "Tellherwhatyouremember", "Askaboutthedisappearance", "Tellherabouthismother", "Keepitinthefamily", "Hearthenewbeginning", "Askwherehershoesare", "Teachherourknock"]:
		t.same(_marked(), mark, "phone conversation")
		await robot.tap(KEY_ENTER)
		await robot.rest(0.2)
	await robot.rest(4.4)
	t.same(main.sounds.played.count("cup_tap"), 4, "four taps across the phone")
	t.check(not Doings.valid_taps([0, 0.2, -1.0, 0.3]) and not Doings.valid_taps([0, 0.2, 9.0, 0.3]), "invalid waits stay out of the call")
	t.same(main.sounds.played.count("knock_low"), 4, "the granddaughter answers on the door")
	await robot.tap(KEY_ENTER)
	await robot.rest(0.65)
	_button_called("Hang up").pressed.emit()
	await robot.rest(0.2)
	var after: int = main.sounds.played.size()
	await robot.rest(4.0)
	t.same(main.sounds.played.size(), after, "hanging up stops the reply")
	t.same(_marked(), "Continue", "hanging up returns to the cover")
	_button_called("A call from Canada").pressed.emit()
	await robot.rest(0.2)
	_button_called("Go back to the carriage").pressed.emit()
	await robot.rest(2.05)
	var mugs := main.cover._side.find_child("MugTrain", true, false) as Control
	t.check(mugs != null and mugs.strikes == 6 and not mugs.knocked and is_zero_approx(mugs._swing), "the spoon comes to rest before the knock")
	await robot.rest(1.25)
	t.check(mugs != null and mugs.knocked, "the knock remains visible after the sound")
	t.same(main.sounds.played.slice(-7), ["cup_tap", "cup_tap", "cup_tap", "cup_tap", "cup_tap", "cup_tap", "knock"], "the train stops before the knock")
	_button_called("Keep the stop").pressed.emit()
	await robot.rest(0.2)
	for action in ["Check the date", "Read the July", "Follow the Ravi", "Compare with July", "Follow the Ravi", "Record what changed"]:
		_button_called(action).pressed.emit()
		await robot.rest(0.25)
		_all_inside(action)
		var banks: Node = main.cover._side.find_child("RaviNotes", true, false)
		if banks != null:
			t.same(banks.published, action == "Follow the Ravi", "one provisional list becomes two countries")
	_button_called("Hang up").pressed.emit()
	await robot.rest(0.2)
	main.cover._call_page("ring")
	main.cover._call_page("halt")
	await robot.rest(0.65)
	var interrupted: Node = main.cover._side.find_child("MugTrain", true, false)
	_button_called("Hang up").pressed.emit()
	var heard: int = main.sounds.played.size()
	await robot.rest(2.5)
	t.check(not is_instance_valid(interrupted) and main.sounds.played.size() == heard, "hanging up stops the spoon and cancels the knock")
	for action in ["A call from Canada", "Tell her what", "Stay with the station", "Show her how", "Start from the right", "Write from the left", "Point to ‘home’", "Point to ‘we’", "Ask who she meant", "Ask her to try", "Answer in Punjabi", "Hang up"]:
		_button_called(action).pressed.emit()
		await robot.rest(0.2)
	main.cover.crossing["platform_feet"] = true
	main.cover._call_page("ring")
	main.cover._call_page("shoes")
	await robot.rest(0.2)
	for action in ["Tell her about our feet", "Let her work it out"]:
		_button_called(action).pressed.emit()
		await robot.rest(0.2)
	var sock: Node = main.cover.find_child("HallCurtain", true, false)
	t.check(sock != null and sock.reach == 0.0, "the brother waits behind the curtain")
	await robot.rest(1.4)
	t.check(sock != null and sock.reach == 1.0, "one foot gives him away")
	_all_inside("hallway")
	_button_called("Ask her to go and look").pressed.emit()
	await robot.rest(2.1)
	sock = main.cover.find_child("HallCurtain", true, false)
	t.check(sock != null and is_equal_approx(sock.reach, 0.4), "a little sock still shows")
	_all_inside("counting")
	_button_called("Hang up").pressed.emit()
	await robot.rest(0.2)
	main.cover.crossing.erase("platform_feet")
	var previous_taps: int = main.sounds.played.count("knock_low")
	for action in ["A call from Canada", "Ask who else", "Tell her about Father", "Try it with her", "Let him try alone", "Hang up"]:
		_button_called(action).pressed.emit()
		if action == "Let him try alone":
			await robot.rest(1.9)
			var telling := main.cover.find_child("HisTurn", true, false) as Label
			t.check(telling != null and telling.visible_characters == telling.text.find("\n"), "wait for the fourth tap before answering")
			t.same(main.sounds.played.count("knock_low") - previous_taps, 7, "the little brother pauses")
			await robot.rest(2.0)
			t.check(telling != null and telling.visible_characters == -1, "the answer appears with the last tap")
			t.same(main.cover._pattern, saved.last_crossing.rhythm, "the brother has his own timing")
		else:
			await robot.rest(5.0 if action == "Try it with her" else 0.2)
	t.same(main.sounds.played.count("knock_low") - previous_taps, 8, "the children take turns")
	var earlier := {"family": "four", "register": "home", "postcard": "damaged"}
	main.story.recall_crossing(earlier)
	t.check(Call.railway(main.story.last_crossing) and not main.story.last_crossing.has("route"), "a register without a halt survives replay")
	t.same(Call.page(earlier, "ring")[2].size(), 2, "a damaged postcard cannot break a valid train call")
	for why in ["half", "late", "nobody", "knew", "invalid", ""]:
		var deeds := Doings.new()
		deeds.missed = why
		deeds.card = {"what": "well", "when": "today", "how": ""}
		var letter := preload("res://scripts/story/postcard.gd").capture("gate", deeds)
		var known: bool = why != "" and why != "invalid"
		t.same(Call.page({"postcard": letter}, "night")[2].size(), 2 if known else 1, "clock availability " + why)
		if known:
			t.same(letter.get("missed"), why, "departure memory " + why)
			t.same(Call.page({"postcard": letter}, "minutes")[0], "What we knew", "clock answer " + why)
			var actions: Array = Call.page({"postcard": letter}, "minutes")[2]
			t.same(actions.size(), 2 if why == "late" else 1, "only the late family asks for four minutes")
			if why == "late":
				var before := letter.duplicate(true)
				for action in Call.page({"postcard": letter}, "four_minutes")[2]:
					var answer := Call.page({"postcard": letter}, action[1])
					t.check(answer[1].contains("laces" if action[1] == "take_bundle" else "other one off") and answer[2][0][1] == "reading", "the imagined morning returns to the card")
				t.same(letter, before, "paper time cannot change the journey")
	var dial := preload("res://scripts/intro/kitchen_clock.gd").new()
	main.add_child(dial)
	dial.set_back(true)
	t.same(dial.minutes, 520.0, "start at the real departure")
	await robot.rest(1.3)
	t.near(dial.minutes, 516.0, 0.001, "four minutes back")
	dial.queue_free()
	for night in ["gate", "door", "dawn"]:
		var note := {"night": night, "what": "well", "when": "today", "how": "", "claimed": false, "rhythm": [0.0, 0.8, 0.6, 0.2]}
		var both_routes: Dictionary = saved.last_crossing.duplicate(true)
		both_routes.postcard = note
		both_routes.reunion = "waited"
		both_routes.pair = "loose"
		both_routes.middle = "sister"
		note.middle = "grandfather"
		main.story.recall_crossing(both_routes)
		t.same(main.story.last_crossing.get("middle"), "sister", "train stitch survives replay")
		t.check("great-aunt" in Call.page(both_routes, "patch")[1], "train remembers sister")
		t.check("feet" in Call.page({"postcard": note}, "patch")[1], "postcard remembers Grandfather")
		main.cover.crossing = both_routes.duplicate(true)
		if night == "gate":
			for route in ["ring", "envelope"]:
				main.cover._call_page(route)
				for step in ["patch", "ends" if route == "ring" else "row"]:
					main.cover._call_page(step)
					await robot.rest(1.1)
					var sketch: Node = main.cover._side.find_child("StitchDrawing", true, false)
					t.same(sketch.middle, "sister" if route == "ring" else "grandfather", "the drawing follows the selected memory")
					t.same(sketch.progress, 5.0 if step == "patch" else 7.0, "one mark per family member")
					_all_inside(step)
		main.cover._call_page("choose")
		await robot.rest(0.15)
		_button_called("Father stays").pressed.emit()
		for action in ["Move Mother", "Tell her about", "Follow the search", "Leave the spoons", "Bring us"]:
			await robot.rest(0.2)
			_button_called(action).pressed.emit()
		await robot.rest(2.0)
		t.same(main.sounds.played.slice(-2), ["knock", "knock"], "brother arrives with two knocks")
		main.cover._call_page("choose")
		await robot.rest(0.2)
		_button_called("Father walks back").pressed.emit()
		t.same(main.cover._call_record, {"reunion": "waited"}, "the spoons are a separate story")
		for action in ["Show her who", "Bring Father", "Let her move" if night == "door" else "Leave them"]:
			await robot.rest(0.2)
			_button_called(action).pressed.emit()
		await robot.rest(1.5)
		main.cover._call_page("envelope")
		t.same(main.cover._pattern, note.rhythm, "the rhythm on the card")
		t.check(not main.cover._call_record.has("register"), "the train stays out of the postcard")
		main.cover._call_page("first_night")
		var cue: Array = Call.NIGHT_SOUNDS[night]
		_button_called(cue[0]).pressed.emit()
		await robot.rest(5.6)
		var expected: Array = {"door": ["cabinet_tap", "cabinet_tap"], "gate": ["chair", "cupboard"], "dawn": ["puff", "spoon", "clock", "clock", "clock"]}[night]
		t.same(main.sounds.played.slice(-expected.size()), expected, "the sounds of " + night)
		for sound in expected:
			t.check(sound in main.sounds.IDS, "available to the browser mix " + sound)
		_button_called("Hear it again").pressed.emit()
		await robot.rest(0.1)
		_button_called("Hang up").pressed.emit()
		var before_hang: Array = main.sounds.played.duplicate()
		await robot.rest(2.1)
		t.same(main.sounds.played, before_hang, "no more sounds after hanging up")
		main.cover._call_page("ring")
		t.same(main.cover._pattern, saved.last_crossing.rhythm, "train rhythm returns")
		t.check(not main.cover._call_record.has("postcard"), "the card stays out of the train story")
		t.check(Call.page(main.cover._call_record, "first_night")[1].contains("shoes"), "train keeps the shoe memory")
		main.cover._call_page("end")
		t.same(main.cover.crossing, both_routes, "selecting a route preserves both memories")
		await robot.rest(0.2)
	t.same(SaveGame.read().last_crossing, saved.last_crossing, "the conversation leaves the crossing intact")
	var several: Dictionary = saved.duplicate(true)
	several.last_crossing.merge({"pair": "loose", "reunion": "waited"})
	SaveGame.write(several)
	for route in ["pair", "spoons", "envelope", ""]:
		main._close_cover()
		main._show_cover(route)
		await robot.rest(2.2)
		if route in ["pair", "spoons"]:
			t.same(_marked(), "Callherback", "the Lahore invitation")
			await robot.tap(KEY_ENTER)
			await robot.rest(0.2)
			t.same(_marked(), "MoveMotherandmysister" if route == "pair" else "Showherwhogotaboard", "only the most recent Lahore ending")
			t.check(not main.cover._call_record.has("register"), "no train memories in the Lahore invitation")
		else:
			t.same(_marked(), "Continue", "no automatic invitation on ordinary return or a missing route")
	t.same(SaveGame.read().last_crossing, several.last_crossing, "earlier journeys stay accessible")


## A gamepad does what the keys do, and what is written names its buttons.
func pad() -> void:
	await start_game()
	await robot.rest(2.0)
	await robot.button(JOY_BUTTON_DPAD_DOWN)
	t.same(_marked(), "Themorningtrain", "the cross moves the mark on the cover")
	await robot.button(JOY_BUTTON_DPAD_UP)
	await robot.button(JOY_BUTTON_A)
	await robot.until(func() -> bool: return main.at == INTRO, 5.0, "the intro")
	await robot.rest(0.5)
	t.same(main.intro._skip_hint.text, "A / Start: skip", "the intro says")
	await robot.button(JOY_BUTTON_A)
	await robot.until(func() -> bool: return main.at == PLAY, 5.0, "the story")
	await robot.rest(0.5)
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
	await robot.button(JOY_BUTTON_DPAD_DOWN)
	await robot.button(JOY_BUTTON_DPAD_DOWN)
	await robot.button(JOY_BUTTON_A)
	t.check(main.pause._page != null, "A opens recent words")
	await robot.button(JOY_BUTTON_B)
	t.check(main.pause._page == null and _marked() == "Recentwords", "B closes the page without unpausing")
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
	t.same(Controls.words(Text.HINTS["crouch"]), "Hold L, or press A to hide with your sister", "words for another")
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
	await robot.touch_on(_button_called("Begin"))
	await robot.until(func() -> bool: return main.at == INTRO, 5.0, "the intro")
	await robot.rest(0.5)
	t.check(Controls.touching(), "a finger was noticed")
	t.same(main.intro._skip_hint.text, "Tap here: skip", "the intro says")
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
	main._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	t.check(main.pause != null and not Input.is_action_pressed("move_forward"), "suspension releases the thumb before another frame")
	main._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await robot.rest(0.25)
	t.check(t.root.get_tree().paused, "bringing the phone back does not start the child walking")
	main._resume()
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
	# A menu under a thumb that still walks.
	robot.finger(0, Vector2(210, 520), true)
	robot.slide(0, Vector2(210, 520), Vector2(210, 440))
	await robot.touch(_touch_button("pause"))
	await robot.rest(0.2)
	t.check(main.pause != null and not fingers.shown(), "“Pause” pauses, and the buttons go")
	t.check(not Input.is_action_pressed("move_forward"), "nobody walks on behind the menu")
	robot.finger(0, Vector2(210, 440), false)
	await robot.touch_on(_button_called("Recent words"))
	await robot.rest(0.2)
	await robot.touch_on(_button_called("Back"))
	await robot.rest(0.2)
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
	SaveGame.write({"beat": "train", "last_crossing": {"family": "four", "register": "home", "route": "search", "tea": "shared", "father_memory": "sleeve", "keepsake": "blanket", "packed": ["pot", "blanket", "seeds"], "stitch": "height", "wake_sound": "bell", "lane_game": "chickpeas_tree", "news": "returned", "apart": true, "middle": "grandfather", "finger": "little", "postcard": {"missed": "half", "what": "gate", "how": "gate", "when": "thursday", "night": "gate", "claimed": false}}})
	main._show_cover("ring")
	await robot.rest(2.5)
	_all_inside("Canada invitation, " + name)
	t.same(_marked(), "Callherback", "call is ready after the fade")
	var original: Dictionary = main.cover.crossing.duplicate(true)
	main.cover.crossing = {"register": "message", "family": "alone", "route": "search", "source": "jars"}
	_button_called("Call her back").pressed.emit()
	for action in ["Tell her what", "Rebuild the clerk", "Give her a question", "Try the page", "Let her leave", "Hear her second", "Hang up"]:
		await robot.rest(0.2)
		_all_inside("partial entry before " + action + ", " + name)
		_button_called(action).pressed.emit()
	await robot.rest(0.2)
	main.cover.crossing = original
	main.cover._call_page("ring")
	for step in ["ticket_words", "map_take", "object", "born"]:
		main.cover._call_page(step)
		await robot.rest(0.2)
		_all_inside("reading link " + step + ", " + name)
		var link: Button = main.cover._side.find_child("CallReading", true, false)
		var button_text := link.text
		var record: Dictionary = main.cover._call_record.duplicate(true)
		link.pressed.emit()
		await robot.rest(0.2)
		var heading: Label = main.cover._side.get_child(0).get_child(0).get_child(0)
		t.check(heading.text.ends_with(main.cover.CALL_READING[step][1]), "correct source for " + step)
		_all_inside("reading from " + step + ", " + name)
		if step == "ticket_words":
			_button_called("Next").pressed.emit()
			await robot.rest(0.2)
			await robot.tap(KEY_ESCAPE)
		else:
			_button_called("Return to call").pressed.emit()
		await robot.rest(0.2)
		t.check(_button_called(button_text).has_focus(), "return focus to " + step)
		t.same(main.cover._call_record, record, "reading preserves the family memory")
	for date_step in ["train_date", "july_list", "ravi", "ticket_words", "cup", "cup_take", "cup_private"]:
		main.cover._call_page(date_step)
		await robot.rest(0.2)
		_all_inside("Gurdaspur " + date_step + ", " + name)
		if date_step == "cup_private":
			var before_stir: int = main.sounds.played.count("spoon")
			await robot.rest(0.65)
			t.same(main.sounds.played.count("spoon"), before_stir + 1, "the granddaughter stirs her tea off tape")
	main.cover._call_page("ring")
	await robot.rest(0.2)
	for action in ["Remember what", "Ask about the rag", "Let her make", "Turn the page", "Ask about the papers", "Ask her to record", "Go back to the train"]:
		_button_called(action).pressed.emit()
		await robot.rest(0.4)
		_all_inside("Sunday memory after " + action + ", " + name)
	t.check("chair" in main.sounds.played, "the chair beside the granddaughter")
	main.cover._call_page("choose")
	await robot.rest(0.2)
	_button_called("The train to Amritsar").pressed.emit()
	await robot.rest(0.2)
	t.same(_marked(), "Tellherwhatyouremember", "the train is the latest memory even when the postcard is available")
	_button_called("Hang up").pressed.emit()
	await robot.rest(0.2)
	_all_inside("after Amritsar, " + name)
	for action in ["A call from Canada", "The train to Amritsar", "Tell her what", "Stay with the station", "Show her how", "Find two old", "Read the newer", "Lay the other", "Keep both dates", "Ask why the state", "History of Punjab", "Next", "Return to call", "Go back to the word", "Hang up"]:
		_button_called(action).pressed.emit()
		await robot.rest(0.2)
		_all_inside("Karnal after " + action + ", " + name)
	for action in ["A call from Canada", "The train to Amritsar", "Tell her what", "Stay with the station", "Ask where her shoes", "Ask her to draw", "Start another row", "Hang up"]:
		_button_called(action).pressed.emit()
		await robot.rest(0.2)
		_all_inside("stitch drawing after " + action + ", " + name)
	for action in ["A call from Canada", "The postcard", "Tell her where", "Go back to Wednesday", "Turn it back", "Tell her what you remember", "Ask her to read", "Hang up"]:
		_button_called(action).pressed.emit()
		await robot.rest(0.2)
		_all_inside("clock after " + action + ", " + name)
	var original_card: Dictionary = main.cover.crossing.postcard
	main.cover.crossing.postcard = original_card.duplicate(true)
	main.cover.crossing.postcard.missed = "late"
	main.cover.crossing.postcard.stepped_off = true
	main.cover._call_page("envelope")
	for action in ["Tell her where", "Go back to Wednesday", "Turn it back", "Tell her what you remember", "Tell her you were", "Tell her about the next morning", "Ask her to read", "Hang up"]:
		await robot.rest(0.2)
		_button_called(action).pressed.emit()
		await robot.rest(0.1)
		_all_inside("the jump after " + action + ", " + name)
	main.cover.crossing.postcard.erase("stepped_off")
	for choice in ["Take your sister", "Take Father’s bundle"]:
		main.cover._call_page("envelope")
		for action in ["Tell her where", "Go back to Wednesday", "Turn it back", "Tell her what you remember", "Give us four", choice, "Ask her to read", "Hang up"]:
			await robot.rest(0.2)
			_button_called(action).pressed.emit()
			await robot.rest(0.08)
			_all_inside("paper clock after " + action + ", " + name)
	var original_script := Settings.radio_script
	Settings.radio_script = 2
	main.cover.crossing.postcard.address = "told"
	main.cover._call_page("envelope")
	for action in ["Ask what she", "Look at the date", "Explain what changed", "Copy the address", "Tell her what Mother", "Read the message again", "Tell her how you knew", "Ask her to add", "Let her read it", "Hang up"]:
		await robot.rest(0.18)
		_button_called(action).pressed.emit()
		await robot.rest(0.12)
		_all_inside("remembered address after " + action + ", " + name)
		if action == "Copy the address":
			var paper: Node = main.cover.find_child("RememberedAddress", true, false)
			t.check(paper != null and paper.find_children("*", "Label", true, false).size() == 3, "three address lines")
			var address_rows := paper.find_children("*", "Label", true, false)
			t.same(address_rows[2].text, "ہندوستان", "the address inherits the dialogue script")
			var spoken := main.cover._side.find_child("PostcardDialogue", true, false) as Label
			t.check("پینسل" in spoken.text, "Mother repeats the address for the pencil")
			for next_script in ["Roman Punjabi", "English", "Gurmukhi", "Shahmukhi"]:
				_button_called("Read in " + next_script).pressed.emit()
				t.check("پینسل" in spoken.text, "dialogue stays in Shahmukhi")
			await robot.rest(0.2)
			t.same(address_rows[2].text, "ہندوستان", "the address switches without leaving the page")
			_all_inside("address in Shahmukhi " + name)
		if action == "Read the message again":
			var message: Node = main.cover.find_child("Postcard", true, false)
			var rows := message.find_children("*", "Label", true, false)
			t.same(rows[0].text_direction, Control.TEXT_DIRECTION_RTL, "the front follows the address")
			for script_name in ["Roman Punjabi", "English", "Gurmukhi", "Shahmukhi"]:
				_button_called("Read in " + script_name).pressed.emit()
				await robot.rest(0.2)
				_all_inside("granddaughter reads " + script_name + ", " + name)
				if script_name == "English":
					t.same(rows[0].text, Text.CARD.what.gate, "the same gate in English")
			t.same(Settings.radio_script, 2, "comparing scripts does not change settings")
	Settings.radio_script = original_script
	main.cover.crossing.postcard = original_card
	for action in ["A call from Canada", "The postcard", "Ask what she", "Look at the date", "Explain what changed", "Tell her what happened", "Talk about the second", "Keep the conversation", "Show her how", "Find two old", "Read the one", "Lay the other", "Use the newer", "Ask why the state", "Go back to the word", "Start from the left", "Write from the right", "Point to ‘home’", "Point to ‘we’", "Ask who she meant", "Tell her about the night", "Lift the bar", "Ask her to try", "Let her answer", "Hang up"]:
		_button_called(action).pressed.emit()
		await robot.rest(0.2)
		if action.begins_with("Point to"):
			var book = main.cover.find_child("Notebook", true, false)
			for i in 2:
				var label: Label = book._strokes[i]
				var mark: ColorRect = label.get_parent().get_node("Word")
				var a := label.get_character_bounds(0).get_center().x
				var b := label.get_character_bounds(label.text.find(" ") + 1).get_center().x
				var home: bool = action.contains("home")
				t.check(mark.position.x <= (b if home else a) and mark.position.x + mark.size.x >= (b if home else a), "correct word marked in " + label.name)
				t.check(not mark.get_rect().has_point(Vector2(a if home else b, 1)), "other word unmarked in " + label.name)
				t.check((a < b) == (i == 0), "script reads from its leading edge in " + label.name)
		_all_inside("postcard after " + action + ", " + name)
	for action in ["A call from Canada", "The train to Amritsar", "Ask who else", "Tell her about ", "Tell her about Father", "Ask what she remembers", "Ask her to keep both", "Hang up"]:
		_button_called(action).pressed.emit()
		await robot.rest(0.2)
		_all_inside("two arrivals after " + action + ", " + name)
	for action in ["A call from Canada", "The train to Amritsar", "Ask who else", "Tell her who was", "Tell her what the girl", "Listen to her try", "Go back to the map", "Keep her question", "Try the other ending", "Hang up"]:
		_button_called(action).pressed.emit()
		await robot.rest(0.2)
		_all_inside("tailor memory after " + action + ", " + name)
	for action in ["A call from Canada", "The train to Amritsar", "Ask who else", "Help her draw", "Ask where she would", "Hang up"]:
		_button_called(action).pressed.emit()
		await robot.rest(0.2)
		_all_inside("drawing after " + action + ", " + name)
	for action in ["A call from Canada", "The train to Amritsar", "Tell her what", "Ask about the disappearance", "Ask her to stop", "Look through", "Turn over the print with the bell", "Draft a family", "Turn over the print with Mum", "Draft a family", "Explain the two", "Read the report", "Read about June", "Next", "Return to call", "Hear the new", "Hang up"]:
		_button_called(action).pressed.emit()
		await robot.rest(0.2)
		if action == "Read about June":
			var heading: Label = main.cover._side.get_child(0).get_child(0).get_child(0)
			t.check(heading.text.contains("June 1984"), "the source opens at the army assault")
		if action == "Return to call":
			t.same(main.cover._call_record.captions.size(), 2, "the family captions survive reading the report")
		var album: ColorRect = main.cover._album
		if action.begins_with("Turn over") or action in ["Draft a family", "Look through"]:
			t.check(is_instance_valid(album), "the album is open")
			for photo: TextureRect in album.get_children():
				var frame := photo.get_global_rect().grow(8)
				var sign := Rect2(t.root.get_visible_rect().size - Lettering.corner, Lettering.corner)
				t.check(photo.size.x > 60 and not frame.intersects(main.cover._side.get_child(0).get_global_rect()) and not frame.intersects(sign), "print clear of dialogue and sign in %s at %s" % [name, frame])
				if action.begins_with("Turn over"):
					t.same(photo.name, &"courtyard" if action.ends_with("Mum") else &"veranda", "the chosen print is shown")
		else:
			t.check(album == null, "the prints stay out of the school notes")
		_all_inside("album after " + action + ", " + name)
	t.check(main.cover._call_record.is_empty(), "hanging up clears the captions")
	t.check(not SaveGame.read().last_crossing.has("captions"), "the album stays off the record")
	for action in ["A call from Canada", "The train to Amritsar", "Ask who else", "Ask about Grandfather", "Tell her what you know", "Hang up"]:
		_button_called(action).pressed.emit()
		await robot.rest(0.2)
		_all_inside("news after " + action + ", " + name)
	for version in ["Ask her to tell", "Keep the stop"]:
		for action in ["A call from Canada", "The train to Amritsar", "Go back to the carriage", version, "Go back to her first", "Hang up"]:
			_button_called(action).pressed.emit()
			await robot.rest(0.2)
			_all_inside("carriage memory after " + action + ", " + name)
	for action in ["A call from Canada", "The train to Amritsar", "Ask who else", "Tell her about the checked blanket", "Go back", "Ask about", "History of Punjab", "Next", "Next", "Next", "Next", "Next", "Return to call", "Tell her about", "Ask his family", "Look at the space", "Use the published", "Read about enforced", "Next", "Return to call", "Try the other page", "Leave a question", "Hear the new", "Show her how", "Start from the right", "Write from the left", "Ask where she", "Hang up"]:
		_button_called(action).pressed.emit()
		await robot.rest(0.2)
		if action == "Read about enforced":
			var heading: Label = main.cover._side.get_child(0).get_child(0).get_child(0)
			t.check(heading.text.contains("1984–1995"), "the school note opens at the disappearances")
		if action == "Write from the left":
			await robot.rest(2.0)
			var notebook = main.cover.find_child("Notebook", true, false)
			for i in 2:
				var writing: Label = notebook._strokes[i]
				var clip: Control = writing.get_parent()
				t.check(clip.size.y >= writing.size.y and clip.size.x + 1 >= writing.size.x, "complete line visible in " + writing.name)
				t.check(writing.visible and is_equal_approx(notebook._progress[i], 1.0), "ink settled in " + writing.name)
		_all_inside("call after " + action + ", " + name)
	SaveGame.erase()
	main._close_cover()
	main._show_cover()
	await robot.rest(2.5)
	_all_inside("the cover, " + name)
	for line: String in ["Settings", "Credits", "History"]:
		_button_called(line).pressed.emit()
		await robot.rest(0.3)
		_all_inside("the cover's %s, %s" % [line.to_lower(), name])
		if line == "Settings":
			t.check(not main.cover._title.visible, "no title behind the sliders")
			t.check(t.root.get_visible_rect().encloses(main.cover._side.get_child(0).get_global_rect()), "complete settings panel, " + name)
		if line == "History":
			for turn in main.cover.HISTORY.size():
				var step := "Previous" if turn == main.cover.HISTORY.size() - 1 else "Next"
				_button_called(step).pressed.emit()
				await robot.rest(0.2)
				_all_inside("history after " + step + ", " + name)
		_button_called("Back").pressed.emit()
		await robot.rest(0.3)
	main._begin()
	var intro: IntroDirector = main.intro
	await robot.until(func() -> bool: return intro.clock > 0.0, 5.0, "the first picture of the intro")
	for at: float in [3.0, 15.0, 26.0, 33.0, 45.0, 50.0, 60.0, 80.0, 88.0]:
		intro.clock = at
		await robot.rest(0.1)
		_all_inside("the intro after %.0f s, %s" % [at, name])
		if at == 15.0:
			t.check(intro.map.lettering["plan"] > 0.9 and intro.map.lettering["cities"] > 0.9 and intro.map.whole_spread > 0.99, "June plan shows both cities in one wash")
		if at < 27.0:
			var sheet: Vector4 = MapPainting.SHEET_RECT
			var from: Vector2 = intro.map.to_screen(Vector2(sheet.x, sheet.y))
			var to: Vector2 = intro.map.to_screen(Vector2(sheet.x + sheet.z, sheet.y - sheet.w))
			t.check(from.x <= 1.0 and from.y <= 1.0 and to.x >= intro.map.size.x - 1.0 and to.y >= intro.map.size.y - 1.0, "the map fills the window after %.0f s, %s: %s to %s" % [at, name, from, to])
	var frames: StoryFrames = intro.story
	for i in StoryFrames.SCENES.size():
		var view: Vector4 = (frames._paintings[i].material as ShaderMaterial).get_shader_parameter("view")
		var half: Vector2 = frames._halves[0].size
		t.near(view.z / view.w * StoryFrames.SHAPE, half.x / half.y, 0.05, "the shape of the scene “%s”, %s" % [StoryFrames.SCENES[i][1], name])
		t.check(view.x > -0.001 and view.y > -0.001 and view.x + view.z < 1.001 and view.y + view.w < 1.001, "and it is filled")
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
	# A long line right after a short one gets its place at once.
	var captions: CaptionDisplay = main.hud.captions
	for line: String in ["( voices )", "Grandfather: “Lines on paper. I have seen four faces on the rupee, and not one of them asked me to leave my house.”", "Yes."]:
		captions.show_caption(line, 1.0)
		t.same(captions.text, line, "the caption")
		t.check(captions._box.size.y < t.root.get_visible_rect().size.y * 0.4, "and its box of %s for “%s”, %s" % [captions._box.size, line.left(20), name])
	_all_inside("a caption, " + name)
	for choice in [1, 2, 3]:
		Settings.radio_script = choice
		for item: Array in Text.TALKS.radio.lines:
			main.hud.say(Text.NAMES[item[0]], item[1], 3.0)
			main.hud._process(0.0)
			t.check(captions.text != "" and not captions.text.contains(item[1]), "translated dialogue")
			t.same(captions._label.text_direction == Control.TEXT_DIRECTION_RTL, choice == 2, "reading direction")
			_all_inside("live caption %d, %s" % [choice, name])
		main.hud.say("Father", "Another day.", 2.0)
		main.hud._process(0.0)
		t.same(captions.text, "Father: “Another day.”", "untranslated dialogue stays readable")
	Settings.radio_script = 0
	main.hud.hush()
	for i in 40:
		main.story.caption("Grandfather", "Lines on paper. I have seen four faces on the rupee, and not one of them asked me to leave my house. " + str(i), 1.0)
	main.hud.murmur(1.0)
	t.same(main.story.recent.size(), 36, "recent words are bounded")
	t.check(main.story.recent.front().words.ends_with("4"), "the oldest lines roll off")
	main._pause()
	await robot.rest(0.2)
	_all_inside("the pause, " + name)
	t.check(main.pause._map_button == null, "the station routes stay out of June")
	for action in ["Punjab in 1947", "18 July", "Two cities", "13 Aug east", "13 Aug west", "17 Aug", "1948", "Return to 18 July", "13 Aug", "14 Aug", "15 Aug", "17 Aug", "Follow Gurdaspur", "3 June", "18 July", "13 Aug", "14 Aug", "15 Aug", "17 Aug", "Return to the family", "Back"]:
		_button_called(action).pressed.emit()
		await robot.rest(0.2)
		_all_inside("history after " + action + ", " + name)
	t.check(main.pause._history_button.has_focus(), "history returns to its place")

	main._resume()
	await robot.rest(0.2)
	# Wait for the sliding chapter title to leave before measuring static menus.
	await robot.until(func() -> bool: return main.hud._plate_age < 0.0, 8.0, "the chapter title clears")
	var sketch := preload("res://scripts/ui/pause_menu.gd").new()
	sketch.map_position = Vector3(0,0,1.7)
	sketch.times = [
		["Father", 520, "8:40   ·   Father after the shelter", "Father told me the lampman said twenty to nine, since Monday. He said the lampman hung the lamp himself."],
		["Earlier", 560, "9:20   ·   Father’s first answer", "Father said twenty past nine. The clerk told him at the window. That was last Wednesday."],
		["Shop", 520, "8:40   ·   Shop", "The shopkeeper said the lampman told him twenty to nine. I heard the lampman say he hung the lamp himself. I heard him say since Monday."],
		["Lampman", 520, "8:40   ·   Lampman", "I heard the lampman say twenty to nine. He hung the lamp on the last carriage himself. Since Monday."],
		["Board", 520, "8:40   ·   Station hall", "I read Amritsar on the board. Under the new time I could still see 9:20."],
	]
	main.add_child(sketch)
	await robot.rest(0.2)
	_all_inside("pause in August, " + name)
	var lahore_back := Rect2()
	for action in ["Train times", "Earlier", "Shop", "Lampman", "Board", "Father", "Back"]:
		_button_called(action).pressed.emit()
		await robot.rest(0.2)
		_all_inside("comparing times after " + action + ", " + name)
		if action == "Train times":
			lahore_back = _button_called("Back").get_global_rect()
		elif action != "Back":
			t.same(_button_called("Back").get_global_rect(), lahore_back, "Lahore buttons stay put after " + action + ", " + name)
	sketch.parcel_age = 104
	sketch.sighting_age = 101
	sketch._open_map()
	await robot.rest(0.25)
	_all_inside("lane sketch, " + name)
	_button_called("Tea").pressed.emit()
	await robot.rest(0.2)
	_all_inside("two sightings at the stall, " + name)
	sketch.queue_free()
	await robot.rest(0.2)
	var ledger := preload("res://scripts/ui/pause_menu.gd").new()
	var source := preload("res://scripts/story/morning.gd").new(main.story)
	source.crossing = "call"
	source.heard_riddle = true
	source._water_seen = true
	source._shirt_seen = true
	ledger.notes = source.platform_notes()
	ledger.report = source.report_words()
	source.free()
	main.add_child(ledger)
	await robot.rest(0.2)
	var amritsar_back := Rect2()
	for action in ["What I know", "Jars", "Bench", "Train", "Back"]:
		_button_called(action).pressed.emit()
		await robot.rest(0.25)
		_all_inside("Amritsar notes after " + action + ", " + name)
		if action == "What I know":
			amritsar_back = _button_called("Back").get_global_rect()
		elif action != "Back":
			t.same(_button_called("Back").get_global_rect(), amritsar_back, "Amritsar buttons stay put after " + action + ", " + name)
	t.check(ledger._notes_button.has_focus(), "the notes return focus")
	ledger.queue_free()
	await robot.rest(0.2)
	main._pause()
	await robot.rest(0.2)
	for line: Array in Text.TALKS.radio.lines.slice(0, 3):
		main.story.caption(Text.NAMES[line[0]], line[1], 1.0)
	for action in ["Recent words", "Punjabi", "Earlier", "Later", "Back", "Earlier", "Later", "Back"]:
		_button_called(action).pressed.emit()
		await robot.rest(0.2)
		_all_inside("recent words after " + action + ", " + name)
	_button_called("Settings").pressed.emit()
	await robot.rest(0.2)
	_all_inside("the settings, " + name)
	_button_called("Back").pressed.emit()
	main._resume()
	var lesson := preload("res://scripts/ui/handkerchief_view.gd").new()
	lesson.knots = Handkerchief.new()
	lesson.knots.put_coins()
	lesson.lesson = true
	main.add_child(lesson)
	await robot.rest(0.2)
	lesson._marks[2].grab_focus()
	await robot.rest(0.2)
	_all_inside("choosing a corner, " + name)
	lesson.tie_or_untie()
	await robot.rest(0.2)
	t.same(lesson.knots.corner_of("coins"), 2, "the money moves, " + name)
	_all_inside("the child’s knot, " + name)
	lesson.queue_free()
	await robot.rest(0.2)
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
	var prior_script := Settings.radio_script
	reply = ReplyView.new()
	reply.lines = [["family", "Have you seen my mother and a little girl?"], ["signal", "May I tap on a cup for my sister?"], ["parcel", "Did a man pass with a blue bundle?"]] + preload("res://scripts/story/morning_text.gd").REPLIES.teaman
	main.add_child(reply)
	reply._buttons[2].grab_focus()
	for language in [1, 2, 3, 0]:
		Settings.radio_script = language
		await robot.rest(0.2)
		_all_inside("tea replies %d, " % language + name)
		t.check(reply._buttons[2].has_focus(), "keep the parcel choice marked")
		t.check(reply._buttons[2].text.contains(["blue bundle", "ਨੀਲੀ", "نیلی", "Nīlī"][language]), "preview the parcel question")
		t.same(reply._buttons[2].text_direction == Control.TEXT_DIRECTION_RTL, language == 2, "read from the correct edge")
	Settings.radio_script = prior_script
	reply.free()
	reply = ReplyView.new()
	const StationWords := preload("res://scripts/story/morning_text.gd")
	reply.lines = StationWords.REPLIES.who_with
	main.add_child(reply)
	reply._buttons[3].grab_focus()
	var old_size := Settings.text_size
	var cue: PanelContainer = main.hud._station
	var label: Label = cue.get_child(0)
	main.hud.station_sound(StationWords.HEARD.handbell)
	var previous := 0
	for setting in range(8, 17):
		Settings.text_size = setting / 10.0
		main.hud.refresh()
		var pixels := label.get_theme_font_size("font_size")
		t.check(pixels > previous, "the bell grows with each caption setting, " + name)
		previous = pixels
	for language in [0, 1, 2, 3]:
		Settings.radio_script = language
		main.hud.station_sound(StationWords.HEARD.handbell)
		await robot.rest(0.2)
		_all_inside("station bell with passenger replies %d, " % language + name)
		t.check(cue.visible and cue.get_global_rect().end.y < reply._box.get_global_rect().position.y, "bell above the replies %d, " % language + name)
		t.check(reply._buttons[3].has_focus(), "station sounds leave the reply selected")
	main.hud._station_left = 0.0
	Settings.radio_script = prior_script
	Settings.text_size = old_size
	main.hud.refresh()
	reply.free()
	reply = ReplyView.new()
	reply.lines = preload("res://scripts/story/morning.gd").halt_replies(true, false)
	reply.reminder = preload("res://scripts/story/morning_text.gd").WINDOW_REQUEST
	main.add_child(reply)
	reply._buttons[1].grab_focus()
	for language in [1, 2, 3, 0]:
		Settings.radio_script = language
		await robot.rest(0.2)
		_all_inside("resumed door %d, " % language + name)
		t.check(reply._note.text.contains(["My boy", "ਮੁੰਡਾ", "مُنڈا", "muṇḍā"][language]), "the voice returns in the selected script")
		t.check(reply._buttons[1].has_focus(), "the bolt choice stays focused")
	Settings.radio_script = prior_script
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
	reply._buttons[2].grab_focus()
	for writing in [1, 2, 3, 0]:
		Settings.radio_script = writing
		await robot.rest(0.25)
		_all_inside("postcard message " + str(writing) + ", " + name)
		t.check(card._card.get_global_rect().end.y <= reply._box.get_global_rect().position.y, "room for message " + str(writing) + ", " + name)
		t.check(reply._buttons[2].has_focus(), "preserve the chosen message")
		t.check(reply._buttons[0].text.contains(card._rows[0].text), "the first choice matches the ink")
	reply.free()
	card.turn_over()
	card.write(0, Text.ADDRESS[0])
	Settings.radio_script = 2
	await robot.rest(0.2)
	t.same(card._rows[1].text, " ", "changing scripts leaves unwritten lines blank")
	for i in [1, 2]:
		card.write(i, Text.ADDRESS[i])
	for writing in [1, 2, 3, 0]:
		Settings.radio_script = writing
		await robot.rest(0.15)
		_all_inside("address in script " + str(writing) + ", " + name)
		t.same(card._rows[2].text, ["India", "ਹਿੰਦੁਸਤਾਨ", "ہندوستان", "Hindustān"][writing], "the last address line")
		t.same(card._rows[0].text_direction == Control.TEXT_DIRECTION_RTL, writing == 2, "address direction")
	Settings.radio_script = prior_script
	card.free()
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
		await robot.rest(0.1)
		_all_inside("the last pages, %d, %s" % [number, name])
		if number == 2:
			var total := 0
			while true:
				var grid := pages._leaf.find_child("Beliefs", true, false)
				total += grid.get_child_count() / 3 - 1
				if pages._next_fact == 0:
					break
				t.same(pages._next_fact, total, "the next page starts after the last fact")
				pages._show(2, pages._next_fact)
				await robot.rest(0.1)
				_all_inside("continued beliefs, %s" % name)
			var known := 0
			for bits: int in pages.knots.ever.values():
				if bits & Facts.Part.WHAT:
					known += 1
			t.same(total, known, "every report fits across the pages")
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
	await plays.beat("errand_out", 80.0)
	await robot.go([Vector2(-2.25, 3.05)])
	await robot.use("indigo")
	await robot.rest(1.0)
	t.near(story.stage.washing.get_shader_parameter("hold"), 1.0, 0.001, "lift the lane side to reveal the mend")
	var aim := story.player.yaw
	t.check(not story.player.can_look and not story.player.can_move, "hold position while inspecting the repair")
	t.near(story.player.camera.fov, 42.0, 0.01, "close view of the five stitches")
	t.check(story.player.camera.global_position.z > 2.15, "stay on the lane side")
	await plays.answer("sister")
	await _hears("Give me yours first")
	_check_mend_hand(story)
	await robot.until(func() -> bool: return story.player.can_move and not story.speaking, 12.0, "release the cloth")
	t.check(not story.player.camera.has_node("MiddleStitch"), "the hand leaves with the cloth")
	t.same(story.doings.middle, "sister", "the middle stitch")
	await robot.rest(1.0)
	t.near(story.stage.washing.get_shader_parameter("hold"), 0.0, 0.001, "the two folds fall together again")
	t.near(story.player.camera.fov, Settings.view_angle, 0.01, "restore field of view")
	t.near(story.player.yaw, aim, 0.001, "restore aim")
	t.check(story.player.can_look, "release camera")
	await plays.errand()
	for id: String in ["line_known", "station_road", "lamp_man", "dyers_gate"]:
		t.same(story.knots.parts(id), Facts.ALL, "parts heard of “%s”" % id)
	await plays.tie("lamp_man")
	await plays.tie("dyers_gate")
	await plays.buy()
	t.check(not story.spots.any(func(spot: RefCounted) -> bool: return spot.id == "indigo"), "the same stitch cannot be assigned twice")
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
	t.same(SaveGame.read().doings.get("middle"), "sister", "the middle stitch survives July")
	await plays.three_things(["doll", "pot", "seeds"])
	await _hears("Put your finger under the fold")
	await plays.goodbyes({"neighbour": "nothing", "reader": "noise_passes"}, false)
	await plays.home_on_sunday()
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
	t.same(SaveGame.read().get("beat"), "august", "where the story is kept afterwards")
	t.check(main.cover.can_continue and main.cover.kept_words.contains("1 of 3"), "the cover says so: “%s”" % main.cover.kept_words)


func _check_mend_hand(story: Story) -> void:
	var camera := story.player.camera
	var tip := camera.get_node_or_null("MiddleStitch/Palm/Digit0/Tip") as Node3D
	t.check(tip != null, "the child points to the chosen stitch")
	if tip != null:
		var point := camera.to_local(tip.to_global(Vector3.UP * 0.032))
		t.near(point.x, 0.0, 0.006, "point at the middle thread")
		t.check(point.y > 0.010 and point.y < 0.030, "leave room for the thread above the fingertip")


func fold() -> void:
	await start_game({"beat": "errand_back", "doings": {"coin": "coin"}})
	await robot.rest(2.0)
	await robot.tap(KEY_ENTER)
	await plays.beat("errand_back")
	var story: Story = main.story
	await plays.way_home(false)
	t.same(SaveGame.read().get("stop"), "gate", "auto-save at the gate before delivery")
	await robot.use("chat_sister")
	await _hears("Look under the fold")
	await robot.until(func() -> bool: return not story.speaking, 12.0, "the sister points out the mend")
	var steady := Settings.steady_view
	Settings.steady_view = true
	story.player.place(Vector3(-2.0, 0.02, 1.53), 180, -10)
	await robot.rest(0.3)
	await robot.use("indigo")
	await robot.rest(0.2)
	t.check(story.player.lean > 0 and story.player.lean < 0.92, "the cloth is still rising")
	t.near(story.player.camera.fov, Settings.view_angle, 0.01, "steady view skips the zoom")
	await robot.rest(1.0)
	t.check(story.player.camera.global_position.z < 2.15, "stay on the courtyard side")
	t.near(story.player.camera.fov, 42.0, 0.01, "steady view still shows the mend")
	await plays.answer("grandfather")
	await _hears("feet on me")
	_check_mend_hand(story)
	await robot.until(func() -> bool: return not story._lifting, 12.0, "the patch settles")
	Settings.steady_view = steady
	var saved := SaveGame.read()
	t.same(saved.beat, "errand_back", "return trip remains the checkpoint")
	t.same(saved.doings.get("middle"), "grandfather", "the mend is remembered before delivery")
	t.same(saved.doings.get("coin"), "coin", "the errand still counts")
	await start_game(saved)
	await robot.rest(2.0)
	await robot.tap(KEY_ENTER)
	await plays.beat("errand_back")
	t.same(main.story.doings.middle, "grandfather", "the middle stitch survives reload")
	t.check(not main.story.spots.any(func(spot: RefCounted) -> bool: return spot.id == "indigo"), "no repeated choice")
	t.same(main.story._chats.get("errand_backsister"), 1, "sister already pointed out the fold")
	t.same(main.story.player.position.x, -2.25, "resume beside the washing")
	t.check(main.story.recent.any(func(line: Dictionary) -> bool: return line.words.contains("feet on me")), "sister’s last words on return")
	await plays.listen("mother", 24.0)
	t.same(main.story.knots.parts("noise_passes"), Facts.ALL, "the evening conversation remains available")
	await plays.deliver()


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
	await robot.rest(61.0)
	t.same(story.beat, "handkerchief", "no timeout while reading")
	story.kerchief._marks[3].grab_focus()
	await robot.rest(0.2)
	t.check(story.kerchief.keys_text().contains("tie coins here"), "the free corner can hold the coins")
	await robot.tap(KEY_R)
	t.same(story.knots.corner_of("coins"), 3, "the child ties the coins")
	story.kerchief._marks[0].grab_focus()
	await robot.rest(0.2)
	await robot.tap(KEY_R)
	t.same(story.knots.corner_of("coins"), 0, "the child can use the original corner again")
	await robot.tap(KEY_TAB)
	await plays.errand(false)
	var errand := SaveGame.read()
	t.same(errand.knots.corners[0], "coins", "the right corner survives the errand checkpoint")
	var remembered := Doings.new()
	remembered.from_save(errand.doings)
	t.check(remembered.retied, "the knot is still the child’s after a reload")
	await plays.buy("coin")
	await _hears("That one’s mine")
	t.same(story.knots.corner_of("coins"), -1, "the keeper frees the right corner")
	await plays.way_home(false)
	await plays.deliver()
	t.check(story.knots.tied().is_empty(), "nothing is tied")
	story.kerchief._pick("nothing")
	await plays.beat("bundle", 60.0)
	t.same(story.told, "", "what Father was told")
	await plays.three_things(["papers", "blanket", "key"])
	await plays.goodbyes({}, false)
	await plays.home_on_sunday()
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
	var old := Doings.new()
	for bad: Variant in [{"middle": 1}, {"middle": "stranger"}, {}]:
		old.middle = "sister"
		old.from_save(bad)
		t.same(old.middle, "", "unrecorded middle stitch stays unassigned")
	var d := Doings.new()
	t.same(d.outcome("carter"), "", "somebody who was told nothing")
	d.tell("carter", "road_shut", false)
	t.same(d.outcome("carter"), "", "a thing known only by half moves nobody")
	d.tell("carter", "road_shut", true)
	t.same(d.outcome("carter"), "waits", "and a whole one does")
	d.carried.assign(["key", "doll"])
	d.coin = "coin"
	var again := Doings.new()
	again.from_save(JSON.parse_string(JSON.stringify(d.to_save())))
	t.check(again.carried == d.carried and again.outcome("carter") == "waits" and again.coin == "coin", "doings are kept and read back")
	t.same(again.first_of(["pot", "doll"] as Array[String]), "doll", "the first thing that was carried")
	for nonsense: Variant in [null, 5, [], {"carried": "key", "told": [1], "coin": 7}, {"told": {"carter": "x", "nobody": {"fact": "road_shut"}, "reader": {"fact": "ghost", "whole": 1}}}]:
		again.from_save(nonsense)
		t.check(again.carried.is_empty() and again.told.is_empty() and again.coin == "", "doings that make no sense are dropped: %s" % [nonsense])
	again.from_save({"carried": ["key", "key", "radio", "doll", "pot", "seeds"]})
	t.same(again.carried, ["key", "doll", "pot"] as Array[String], "no more in the bundle than fits")
	# Everybody makes something of everything, and everything that comes of it is told afterwards.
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
	t.check(d.card.is_empty() and not d.claimed, "the card is written anew each time")
	var known := Handkerchief.new()
	known.hear("he_stays", Facts.Part.WHAT, Facts.JULY)
	t.check(Text.AFTER_GRANDFATHER in Aftermath.lines("dawn", d, known) and not Text.AFTER_GRANDFATHER in Aftermath.lines("dawn", d, known, true)
			and not Text.AFTER_GRANDFATHER in Aftermath.lines("gate", d, known), "Grandfather's secret is only told where nobody found it out")


## The whole Sunday with every key that belongs to it, and then the neighbour's door, where somebody
## knocks who was told how to.
func sunday() -> void:
	var kept := night_with(["quiet_door", "dyers_gate", "station_road"])
	kept["beat"] = "bundle"
	kept["doings"] = {"middle": "grandfather"}
	await start_game(kept)
	await robot.rest(2.4)
	t.same(main.cover.kept_words, Text.PARTS["bundle"], "the cover names the part")
	await robot.tap(KEY_ENTER)
	var story: Story = main.story
	await plays.beat("bundle", 10.0)
	await _hears("his feet are sticking out")
	t.check(story.stage.indigo_parcel.is_visible_in_tree() and not story.stage.indigo_sheet.is_visible_in_tree(), "the parcel is off the line on Sunday")
	t.same(story.stage.indigo_screen.process_mode, Node.PROCESS_MODE_DISABLED, "the missing sheet cannot hide anyone")
	await robot.until(func() -> bool: return main.hud.aim_text.contains("0 of 3"), 40.0, "Mother's question")
	await robot.go([Plays.YARD])
	await robot.go([Vector2(-1.65, 1.72)])
	await robot.use("parcel_mend")
	var before: Vector3 = main.player.global_position
	await _hears("Grandfather still had the most room", 5.0)
	t.check(main.player.lean == 1.0 and not main.player.can_move, "the mend fills the view")
	main._pause()
	await robot.rest(0.35)
	t.same(main.player.lean, 1.0, "pausing holds the inspection")
	var count: int = main.pause.recent.size()
	_button_called("Recent words").pressed.emit()
	await robot.rest(0.2)
	_button_called("Punjabi").pressed.emit()
	await robot.rest(0.2)
	t.same(main.pause._page.get_child(0).get_child(1).text, Text.PARCEL_MEMORY.grandfather, "the parcel opens at the remembered stitch")
	_button_called("Back").pressed.emit()
	await robot.rest(0.2)
	_button_called("Earlier").pressed.emit()
	await robot.rest(0.2)
	_button_called("Punjabi").pressed.emit()
	await robot.rest(0.2)
	var earlier: Dictionary = main.pause.recent[count - main.pause._count - 1]
	t.same(main.pause._page.get_child(0).get_child(1).text, earlier.words, "Punjabi opens on the page being read")
	t.same(story.recent.size(), count, "reading the translation adds no dialogue")
	main._resume()
	await robot.until(func() -> bool: return main.player.can_move, 15.0, "release the parcel")
	t.check(main.player.lean == 0.0 and main.player.global_position.distance_to(before) < 0.05, "return to the same place")
	t.check(story.doings.carried.is_empty() and story.doings.middle == "grandfather", "no slot spent or stitch changed")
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
	var opened := SaveGame.read()
	t.same(opened.sunday.held, "blanket", "the removed blanket stays in hand")
	await start_game(opened)
	await robot.rest(2.4)
	await robot.tap(KEY_ENTER)
	await robot.until(func() -> bool: return main.hud.aim_text.contains("2 of 3"), 10.0, "resume packing")
	story = main.story
	packing = story.get_node("Packing")
	t.same(packing.held, "blanket", "the child still has the blanket")
	t.check(packing._things["blanket"].get_parent() == main.player.camera, "the blanket travels with the child")
	t.same(packing._things["key"].position, Places.CLOTH + Places.IN_CLOTH[1], "the key lies second")
	t.check("doll" in packing._spoken_of, "the sister already spoke about the doll")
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
	var tied := SaveGame.read()
	t.same(tied.sunday.phase, "tied", "Mother has tied the cloth")
	await start_game(tied)
	await robot.rest(2.4)
	await robot.tap(KEY_ENTER)
	await robot.until(func() -> bool: return main.stage.lane.home_door.is_open and main.player.can_move, 10.0, "ready for goodbyes")
	story = main.story
	t.same(story.doings.carried, ["pot", "key", "seeds"] as Array[String], "no repacking")
	t.check(not story.spots.any(func(spot: RefCounted) -> bool: return spot.id == "out"), "a tied cloth stays shut")
	await robot.go(Plays.OUT_ON_SUNDAY)
	await robot.go(Plays.TO_NEIGHBOUR)
	await plays.tell("neighbour", "nothing")
	await robot.go(Plays.TO_READER)
	await plays.tell("reader", "quiet_door")
	var outside := SaveGame.read()
	t.same(outside.sunday.phase, "away", "the child left the yard")
	await start_game(outside)
	await robot.rest(2.4)
	await robot.tap(KEY_ENTER)
	await robot.until(func() -> bool: return main.stage.lane.home_door.is_open, 12.0, "Sunday lane restored")
	t.near(main.player.position.x, -6.4, 0.01, "already outside before the scene fades in")
	await robot.until(func() -> bool: return main.player.can_move, 8.0, "morning fades in")
	story = main.story
	packing = story.get_node("Packing")
	t.check("neighbour" in packing._asked and not story.doings.told.has("neighbour"), "the child kept quiet")
	t.same(story.doings.outcome("reader"), "door", "what the reader learned")
	await robot.go(Plays.TO_READER)
	await robot.go(Plays.TO_CARTER)
	await plays.tell("carter", "dyers_gate")
	await robot.go(Plays.HOME_FROM_CARTER)
	await plays.listen("mother", 55.0)
	t.same([story.doings.outcome("neighbour"), story.doings.outcome("reader"), story.doings.outcome("carter")], ["", "door", "wheels"], "what comes of the words in the lane")
	t.same(story.knots.parts("he_stays"), Facts.ALL, "parts heard of what Grandfather says to Mother")
	await plays.tie("he_stays")
	await plays.home_on_sunday()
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
	t.same(story._ending.open_pages.after.size(), 7, "aftermath includes the missed train")
	await plays.last_pages()


func _hears(words: String, limit := 40.0) -> bool:
	return await robot.until(func() -> bool: return "\n".join(robot.heard).contains(words), limit, "“%s”" % words)


## A child who does not get up when it knocks: the neighbour opens. And whoever was told nothing at all
## by an older game still gets to the end.
func knock() -> void:
	await _continue(night_with(["quiet_door"], {"carried": ["doll"], "told": {"reader": {"fact": "quiet_door", "whole": true}}}))
	await plays.father_asks()
	await plays.show("quiet_door")
	await plays.quiet_door()
	await plays.answer("people", 60.0)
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
	await plays.until_reading()
	var night := "\n".join(robot.heard)
	t.check(night.contains("I noticed it only when it was over") and night.contains("Do you know now?"), "the sister helps herself")
	t.check(not main.story.spots.any(func(s: RefCounted) -> bool: return s.id == "hand"), "and the hand is not offered for ever")
	await plays.last_pages()


## 17 August at home, taken up from the cover. The child goes and looks at everything first, and writes
## what is so today.
func address() -> void:
	for way: String in ["door", "gate"]:
		await start_game()
		main.story.recall_endings([way])
		await jump("line")
		await plays.look_round()
		var story: Story = main.story
		var day: Node = story.get_node("Seventeenth")
		var home := way == "door"
		if home:
			story.knots.hear("aunt_house", Facts.Part.WHAT, Facts.AUGUST)
			story.knots.tie("aunt_house")
		var before: Array = day._could_say()
		main.player.place(Vector3(2.4, 0, 1.23) if home else Vector3(19.0, -0.1, -18.95), 0)
		await robot.rest(0.2)
		for id in (["later", "cities", "district"] if home else ["district", "cities"]):
			await robot.use("chat_father")
			if id == "later":
				await robot.until(func() -> bool: return story.reply != null, 10.0, "the boundary questions")
				var prior := Settings.radio_script
				story.reply._buttons[1].grab_focus()
				for writing in [1, 2, 3]:
					Settings.radio_script = writing
					await robot.rest(0.15)
					t.check(story.reply._buttons[1].text.contains(["", "ਜ਼ਿਲ੍ਹੇ", "ضلعے", "zilhe"][writing]), "Father’s questions switch together")
					t.check(story.reply._buttons[1].has_focus(), "district question stays focused")
					_all_inside("the boundary questions in script " + str(writing))
				Settings.radio_script = prior
				await robot.rest(0.15)
			await plays.answer(id)
			await robot.until(func() -> bool: return not story.speaking and story.reply == null, 40.0, "Father finishes")
			if id == "later":
				t.check(not day._address and day._asked.is_empty(), "declining leaves the card unchanged")
		t.check("district" in day._asked and "cities" in day._asked, "both questions available")
		t.check(not story.spots.any(func(spot: RefCounted) -> bool: return spot.id == "chat_father"), "Father has answered both")
		t.check(day._could_say().all(func(line: Array) -> bool: return line in before or line[0] == "road"), "no route knowledge from the boundary")
		await plays.write_card(["well", "", "today"])
		await _hears("You kept it." if home else "Say it again while I write.")
		await _hears("first time I have put")
		t.same(day._view._rows.map(func(row: Label) -> String: return row.text), ["Third door, Quilt-makers’ lane", "Amritsar, Punjab", "India"], "the address")
		t.same(story.doings.card, {"what": "well", "how": "", "when": "today"}, "the message stays intact")
		await robot.until(func() -> bool: return main.hud.aim_text.contains("to the lampman"), 40.0, "Mother still has the pencil")
		await robot.use("review_card")
		await robot.until(func() -> bool: return story.reply != null, 5.0, "review the family message")
		t.same(story.reply._buttons.size(), 2, "five needs no witness")
		for edit in ["when", "none", "when", "today", "done"]:
			await plays.answer(edit)
		await plays.give_card()
		await plays.until_reading()
		t.check(Text.AFTER_CARD.well.whole in story._ending.open_pages.after, "the aunt still reads five")
		var record: Dictionary = SaveGame.read().last_crossing
		const FamilyCall := preload("res://scripts/intro/phone_call.gd")
		t.same(record.postcard.address, "known" if home else "told", "how the address was written survives replay")
		t.same(FamilyCall.page(record, "boundary")[2][0][1], "address_copy", "the question opens the address")
		t.check(FamilyCall.page(record, "address_copy")[1].contains("handkerchief" if home else "twice"), "remember whose words they were")
		t.check(FamilyCall.page(record, "last_line")[1].contains("India"), "remember the new line")
		t.same(FamilyCall.Postcard.lines(record.postcard), [Text.CARD.what.well, "", Text.CARD.when.today], "the message stays on its own side")


func card() -> void:
	var night := night_with(["quiet_door", "dyers_gate", "station_road"], {"middle": "grandfather", "missed": "half", "told": {"carter": {"fact": "road_shut", "whole": true}}})
	var kept := night.duplicate(true)
	kept.merge({"beat": "line", "way": "door", "answered": ["quiet_door"], "night": night, "seen": ["door"]}, true)
	night["recent"] = [{"who": Text.NAMES.father, "words": "Three minutes. Perhaps four.", "place": "Lahore  ·  9:35"}]
	kept["recent"] = [{"who": Text.NAMES.father, "words": "The road is shut.", "place": "14 August"}]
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
	t.check(story.recent.has(kept.recent[0]), "Continue on 17 August keeps the night’s conversation")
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
	await plays.write_card(["shut", "", ""])
	await _hears("One does not wash such things out")
	await robot.until(func() -> bool: return main.hud.aim_text.contains("to the lampman"), 40.0, "Mother keeps the pencil")
	await robot.use("review_card")
	for answer in ["how", "seen", "when", "today", "done"]:
		await plays.answer(answer)
	t.same([story.doings.card, story.doings.claimed, story.doings.card_worth()], [{"what": "shut", "how": "seen", "when": "today"}, false, "whole"], "the card")
	await _hears("One does not wash such things out")
	await plays.give_card()
	await _hears("had been as old as that")
	await plays.until_reading()
	t.same(story._ending.open_pages.page, 1, "the page that comes after 17 August")
	t.check(Text.AFTER_CARD["shut"]["whole"] in story._ending.open_pages.after, "what became of the card")
	var again := SaveGame.read()
	t.check(again["beat"] == "august" and again["knots"]["corners"] == night["knots"]["corners"] and again["seen"] == ["door"], "“Continue” leads back to the beginning of the night, with all its knots")
	t.same(again.get("recent"), night.recent, "rewinding the night drops all later dialogue")
	t.same(again.last_crossing.get("postcard"), {"middle": "grandfather", "missed": "half", "what": "shut", "how": "seen", "when": "today", "night": "door", "claimed": false}, "a dated eyewitness card survives the replay save")
	await plays.last_pages()
	await robot.rest(2.2)
	t.same(_marked(), "Callherback", "an invitation after the final leaf")
	var saved_card := SaveGame.read()
	_button_called("Later, from the cover").pressed.emit()
	await robot.rest(0.25)
	t.same(_marked(), "Continue", "declining returns to the ordinary cover")
	t.same(saved_card, SaveGame.read(), "declining leaves the postcard untouched")
	t.check(_button_called("A call from Canada").is_visible_in_tree(), "the call remains available")


## The same day by the carts. The child has not gone back to the gate, and writes more than it knows.
func card_carts() -> void:
	const Call := preload("res://scripts/intro/phone_call.gd")
	for language in [1, 2, 3]:
		var replies := {}
		var drafts := {}
		for choice in [["gate", "seen", true], ["gate", "seen", false], ["gate", "gate", false], ["gate", "", false], ["well", "", false]]:
			var note := {"what": choice[0], "how": choice[1], "claimed": choice[2], "when": "today" if choice[0] == "well" or choice[1] != "" else ""}
			replies[Call.card_talk("witness", note, language)] = true
			drafts[Call.card_talk("draft", note, language)] = true
		t.check(replies.size() == 5 and not replies.has(""), "five different accounts of the second line")
		t.check(drafts.size() == 4 and not drafts.has(""), "four school drafts in each script")
		for date in ["", "before", "today", "thursday"]:
			t.check(Call.card_talk("date", {"when": date}, language) != "", "date question in each script")
		var remembered := Call.card_talk("boundary", {"address": "known"}, language)
		var uncertain := Call.card_talk("boundary", {"when": ""}, language)
		t.check(remembered != "" and uncertain != "" and remembered != uncertain, "a photograph with no reverse keeps the uncertainty")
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
	await robot.until(func() -> bool: return main.hud.aim_text.contains("to the lampman"), 40.0, "a second look by the carts")
	await robot.use("review_card")
	await plays.answer("how")
	await plays.answer("road")
	t.check(not story.doings.claimed and story.doings.card.how == "road", "crediting the lampman retracts the claim")
	for answer in ["how", "seen", "done"]:
		await plays.answer(answer)
	t.check(story.doings.claimed, "the final pencil mark determines the claim")
	await plays.give_card()
	await plays.until_reading()
	var page: Array[String] = story._ending.open_pages.after
	t.check(Text.AFTER_CARD["road"]["undated"] in page and Text.AFTER_CLAIM in page, "both are told afterwards")
	await plays.last_pages()
	var before := SaveGame.read()
	await robot.rest(2.0)
	t.same(_marked(), "Callherback", "the last postcard page leads to the granddaughter")
	for line in ["Call her back", "Tell her where", "Ask her to read"]:
		_button_called(line).pressed.emit()
		await robot.rest(0.3)
	var copy := main.cover.find_child("Postcard", true, false) as PanelContainer
	if t.check(copy != null, "the card is on the granddaughter’s desk"):
		var rows := copy.find_children("*", "Label", true, false)
		t.same(rows.map(func(l: Label) -> String: return l.text), [Text.CARD.what.road, Text.CARD.how.seen, ""], "the missing date stays missing")
		_button_called("Read in Gurmukhi").pressed.emit()
		t.check(rows[0].text != Text.CARD.what.road and rows[2].text == "", "changing script preserves a blank date")
	for line in ["Look at the date", "Explain what changed", "Tell her what happened", "Talk about the second", "Ask her to add"]:
		_button_called(line).pressed.emit()
		await robot.rest(0.3)
	var labels: Array = main.cover._side.find_children("*", "Label", true, false)
	t.check(labels.any(func(l: Label) -> bool: return "took those words back" in l.text), "an eyewitness claim can be corrected")
	t.check(main.cover._side.find_child("Postcard", true, false) != null, "review the proposed correction beside the original")
	_button_called("Keep the conversation").pressed.emit()
	await robot.rest(0.3)
	t.check(main.cover._side.find_child("Postcard", true, false) == null, "the granddaughter puts the private card away")
	_button_called("Hang up").pressed.emit()
	await robot.rest(0.3)
	t.same(SaveGame.read(), before, "an annotation never overwrites the original")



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


func rail() -> void:
	const Train := preload("res://scripts/world/rail/train.gd")
	const Morning := preload("res://scripts/story/morning.gd")
	for ask in [true, false]:
		for heard in [true, false]:
			var options := Morning.halt_replies(ask, heard).map(func(item: Array): return item[0])
			t.same(options.has("next"), ask, "only ask about the other carriage once when separated")
			t.same(options.has("riddle"), not heard, "only ask for a family saying once")
			t.check(options.has("open") and options.has("closed"), "asking never moves the bolt")
	var stop := Train.beyond_station(Train.HALT, INF)
	t.same(stop.y, 0.0, "the train comes to rest")
	t.same(Train.beyond_station(120.0, INF), stop, "no creeping during the halt")
	var moving := Train.beyond_station(122.0, 120.0)
	t.check(moving.x > stop.x and moving.y > 0.0, "the train starts again")
	for apart in [true, false]:
		for tied in [true, false]:
			var open := Morning.next_stop("open", apart, tied)
			var closed := Morning.next_stop("closed", apart, tied)
			t.check(open != closed and Morning.Words.CROSSING.has(open) and Morning.Words.CROSSING.has(closed), "both decisions have a continuation")


func backstep() -> void:
	const Train := preload("res://scripts/world/rail/train.gd")
	const Call := preload("res://scripts/intro/phone_call.gd")
	await start_game()
	await jump("train")
	var s: Story = main.story
	if not await robot.until(func() -> bool: return s.morning != null and s.morning.clock.going and s.player.can_move, 90.0, "awake"):
		return
	var m := s.morning
	m.clock.rush = 12.0
	await robot.until(func() -> bool: return m.clock.minute >= Train.LEAVES - 0.2, 85.0, "departure approaches")
	m.clock.rush = 1.0
	s.player.place(Train.door(Train.OURS, 1) + Vector3(0, 0.12, 0.8), 0.0)
	var at_door := m.clock.minute
	main._visibility_changed([{"target": {"hidden": true}}])
	await robot.rest(2.0)
	main._visibility_changed([{"target": {"hidden": false}}])
	t.same(m.clock.minute, at_door, "switching tabs at the door preserves the last seconds")
	t.check(m.how == "" and main.pause != null, "departure waits for an explicit return")
	_button_called("Go on").pressed.emit()
	if not await robot.until(func() -> bool: return s.spots.any(func(point): return point.id == "jump"), 6.0, "a chance to get down"):
		return
	await robot.use("jump")
	if not await _hears("Both my knees", 8.0):
		return
	t.check(m._jumped and not m._rides, "the child is back on the platform")
	m.clock.rush = 12.0
	if not await plays.beat("august", 95.0):
		return
	await _hears("Let me see your knees")
	var mother := s.person("mother")
	t.same(mother.performance._target, s.player.global_position + Vector3.UP * 0.42, "Mother looks at the child’s knees")
	await _hears("tie your shoes")
	t.same(mother.performance._target, s.player.global_position + Vector3.UP * 0.06, "Mother looks at the laces")
	await robot.until(func() -> bool: return mother.performance._target == null, 8.0, "the glance ends with the line")
	var saved := Doings.new()
	saved.from_save(s.doings.to_save())
	t.check(saved.stepped_off and saved.missed != "", "the decision and the reason survive together")
	saved.card = {"what": "gate", "how": "gate", "when": "thursday"}
	var call := {"postcard": Call.Postcard.capture("door", saved)}
	t.same(Call.page(call, "minutes")[2][0][1], "knees", "the granddaughter can ask about boarding")
	t.check("double knot" in Call.page(call, "laces")[1], "Mother’s hands reach Canada")
	saved.from_save({"missed": "late"})
	t.check(not saved.stepped_off, "old saves never inherit the jump")


func aboard() -> void:
	await _ride("closed", "call")


func open_carriage() -> void:
	await _ride("open", "boat")


func rhythm() -> void:
	var invalid := Doings.new()
	invalid.from_save({"signal_game": "ours", "taps": [0, 0.5, 0.4, 9999]})
	t.same(invalid.signal_game, "", "a corrupt rhythm cannot stall the train")
	await _ride("open", "boat", true)


func riddle() -> void:
	await _ride("closed", "call", false, true, "stand")
	await _ride("closed", "call", false, true)


func _count_contacts(hand: Node3D) -> void:
	for i in 4:
		if not await robot.until(func() -> bool: return is_instance_valid(hand) and hand.counted == i + 1, 15.0, "one goodnight for each finger"):
			return
		var thumb := hand.get_node("Palm/Digit4/Tip") as Node3D
		var finger := hand.get_node("Palm/Digit%d/Tip" % i) as Node3D
		var length: float = [0.068, 0.074, 0.070, 0.055][i]
		var distance := thumb.to_global(Vector3.UP * 0.057 * 0.47).distance_to(finger.to_global(Vector3.UP * length * 0.47))
		t.near(distance, 0.014 if i == 3 else 0.015, 0.002, "pads meet without passing through")


func _middle_contact(m: Node) -> void:
	if not await robot.until(func() -> bool: return main.story.recent.back().words == "She took my middle finger.", 45.0, "the sister takes the middle stitch"):
		return
	var hand: Node3D = m._held_object
	var middle := (hand.get_node("Palm/Digit1/Tip") as Node3D).to_global(Vector3.UP * 0.033)
	for i in [0, 4]:
		var tip := hand.get_node("Sister/Digit%d/Tip" % i) as Node3D
		var point := tip.to_global(Vector3.UP * (0.032 if i == 0 else 0.027))
		t.near(point.distance_to(middle), 0.013, 0.003, "her fingertip rests on the child's")
		t.check((hand.to_local(point).z > hand.to_local(middle).z) == (i == 4), "thumb and index on opposite sides")


func _ride(choice: String, route: String, custom := false, ask_first := false, place := "sit") -> void:
	const Train := preload("res://scripts/world/rail/train.gd")
	await start_game()
	await robot.rest(2.0)
	await robot.tap(KEY_DOWN)
	await robot.tap(KEY_ENTER)
	await plays.beat("train")
	var s: Story = main.story
	if not await robot.until(func() -> bool: return s.morning != null and s.morning.clock.going and s.player.can_move, 90.0, "awake"):
		return
	var m := s.morning
	s.doings.middle = "sister"
	var game := "ours" if custom else ("rain" if choice == "open" else "feet")
	s.player.place(Vector3(-0.5, 0, -0.05), 0.0)
	t.check(s.person("sister").seated, "she sits by the plate")
	t.check(m._blister.visible, "the face in the bread has a nose")
	t.check(s.stage.indigo_parcel.is_visible_in_tree() and not s.stage.indigo_sheet.is_visible_in_tree(), "the parcel waits by the door at breakfast")
	await robot.use("breakfast")
	await plays.answer(game)
	if custom:
		t.check(s.tap_prompt != "", "the player can tap a rhythm")
		for gap in [0.0, 0.2, 0.55, 0.2]:
			await robot.rest(gap)
			await robot.tap(KEY_E)
		t.same(s.doings.taps.size(), 4, "four presses recorded")
		if s.doings.taps.size() == 4:
			t.check(s.doings.taps[2] > s.doings.taps[1] + 0.25, "the longer pause is preserved")
	await robot.until(func() -> bool: return not m._eating, 25.0, "the siblings finish breakfast")
	t.same(s.doings.signal_game, game, "the children share a signal")
	t.same(s.sounds.played.count("cup_tap"), 8, "two cups answer one another")
	t.check(not m._roti.visible, "the bread is eaten")
	t.check(not m._blister.visible, "the child ate the nose")
	for cup: Node3D in m._cups:
		t.near(cup.rotation.z, 0.0, 0.001, "the cup settles after its last tap")
	main._pause()
	var restored := Doings.new()
	restored.from_save(SaveGame.read().doings)
	var when := m.clock.minute
	_button_called("Recent words").pressed.emit()
	await robot.rest(1.5)
	t.near(m.clock.minute, when, 0.0001, "rereading does not advance the train")
	t.check(main.story.recent.any(func(line: Dictionary) -> bool: return line.place.begins_with("Lahore")), "the child remembers when people spoke")
	_button_called("Back").pressed.emit()
	t.same(restored.signal_game, game, "breakfast remembered on reload")
	if custom:
		t.same(restored.taps.size(), 4, "the family remembers four taps")
		for i in mini(restored.taps.size(), s.doings.taps.size()):
			t.near(restored.taps[i], s.doings.taps[i], 0.00001, "the family remembers each pause")
	var saved: Dictionary = SaveGame.read().get("hour", {})
	t.near(saved.get("minute", -1.0), m.clock.minute, 0.001, "pause keeps the exact minute")
	main._resume()
	var expected_news := "returned"
	if not custom:
		expected_news = "burnt" if choice == "open" else "lamp"
		s.player.place(Vector3(-6.5, -0.1, 4.35), 90)
		await robot.use("neighbour")
		await plays.answer(expected_news)
		await robot.until(func() -> bool: return s.player.can_move and not s.speaking, 18.0, "the neighbour remembers")
		t.same(m.request_home, expected_news, "the child leaves a message")
	if ask_first:
		m.clock.set_to(505)
		m.train.stand_at(505)
		m.station.move_people(505, func(_at: Vector3) -> bool: return false)
		s.player.place(Vector3(-12.75, 1, 54.38), 88.0 if place == "sit" else -88.0)
		await plays.answer("watch")
		await robot.until(func() -> bool: return not s.speaking, 16.0, "watch both doors")
		await robot.rest(0.7)
		t.same("other_door" in m._said_once, place == "sit", "the child has to look in the agreed direction")
		t.same(s.hud.aim_text, m.Words.AIMS["watching" if place == "sit" else "watch_door"], "the far door cue follows the glance")
	m.clock.rush = 12.0
	await robot.until(func() -> bool: return m.clock.minute >= Train.LEAVES - 0.2, 85.0, "departure approaches")
	m.clock.rush = 1.0
	s.player.place(Vector3(Train.middle(Train.OURS), 1.12, Train.TRACK), 0.0)
	if ask_first:
		await plays.answer(place, 60.0)
		t.check(s.recent.any(func(line: Dictionary) -> bool: return line.words == ("So did I." if place == "sit" else m.Words.WATCH_REPLY[1])), "the child remembers what happened at the door")
		await robot.rest(1.65)
		var passenger: Node = m.station
		var toward: Vector3 = s.player.eyes() - passenger.passenger_position()
		var facing: float = deg_to_rad(75) + passenger._pivot + passenger._turn.x + passenger._lean.x
		t.near(wrapf(facing - atan2(toward.x, toward.z), -PI, PI), 0.0, 0.06, "the passenger faces the child after departure")
		for piece in passenger._passenger:
			var feet: Vector3 = piece.get_parent().to_local(passenger.passenger_position())
			t.check(piece.to_global(feet).distance_to(passenger.passenger_position()) < 0.001, "turn on the spot in the moving carriage")
		await plays.answer("riddle", 100.0)
		var trunk := m.train.get_node_or_null("PassengerTrunk") as Node3D
		t.same(s.player.seat_eye < 1.2, place == "sit", "only sit if invited and accepted")
		if place == "sit":
			t.check(trunk != null and trunk.global_position.distance_to(s.player.global_position) < 0.05, "seat travels with child")
		t.check("watched_both_ends" in m._said_once, "the passenger remembers watching for the family")
		t.check(s.voices.woman.global_position.is_equal_approx(m.station.passenger_position()), "the passenger's voice travelled with the train")
		await robot.until(func() -> bool: return m._counting_hand != null and m._count_time >= 0.26, 35.0, "a count for the child")
		if m._counting_hand != null:
			var grip: Node3D = m._counting_hand.get_node("Palm")
			t.check(grip.get_node("Finger0").rotation.x < -0.8 and is_zero_approx(grip.get_node("Finger1").rotation.x), "one buffalo first")
			await robot.rest(0.42)
			t.check(grip.get_node("Finger1/Tip").rotation.x < -1.0 and is_zero_approx(grip.get_node("Finger2").rotation.x), "two buffaloes with a secure grip")
		await robot.until(func() -> bool: return s.reply != null, 35.0, "the bolt still needs an answer")
		t.check(m.heard_riddle and m.crossing == "", "the riddle does not decide the door")
		var hand := m.train.get_node_or_null("AtTheBars") as Node3D
		t.check(hand != null and hand.visible, "the hand stays while the child asks")
		if hand != null:
			var palm := hand.get_node("Palm") as Node3D
			var first := palm.get_node("Finger0") as Node3D
			var last := palm.get_node("Finger3") as Node3D
			t.check(palm.position.is_zero_approx() and is_zero_approx(last.rotation.x), "full grip while speaking")
			t.check(is_zero_approx(first.get_node("Tip").rotation.x), "the finger curls around the bar again")
			Train.pose_hand(hand, 0.84)
			t.check(first.rotation.x > last.rotation.x and palm.position.is_zero_approx(), "little finger releases before the palm moves")
			Train.pose_hand(hand, 0.55)
			t.check(palm.position.z < -0.05 and is_zero_approx(palm.position.y), "pull clear before lowering")
			Train.pose_hand(hand, 0.0)
			t.check(palm.position.y < -0.4, "hand below the sill")
			Train.pose_hand(hand, 1.0)
			t.near(absf(hand.position.x - Train.middle(Train.OURS)), 0.59, 0.001, "the nearest window")
		t.same(s.reply._buttons.size(), 2, "both choices remain")
		await robot.rest(6.0)
		t.check(is_zero_approx(m.train.speed), "the wheels stay still while deciding")
	if ask_first:
		t.check(robot.heard.any(func(line: String) -> bool: return line.contains("I left her enough time")), "the child tries the signal alone")
		var halted := SaveGame.read()
		t.same(halted.hour.get("halt"), "alone", "checkpoint before choosing the bolt")
		await start_game(halted)
		await robot.rest(2.0)
		await robot.tap(KEY_ENTER)
		await plays.beat("train")
		s = main.story
		if not await robot.until(func() -> bool: return s.reply != null, 30.0, "continue facing the bolt"):
			return
		m = s.morning
		t.check(s.player.vehicle == m.train and not s.player.can_move and is_zero_approx(m.train.speed), "child remains aboard at rest")
		t.same(m.train.has_node("PassengerTrunk"), place == "sit", "the seat choice survives Continue")
		t.same(s.reply._buttons.size(), 2, "the riddle is not asked twice")
		t.check(m.heard_riddle and m.crossing == "" and m.train.has_node("AtTheBars"), "the decision is still open")
	if not ask_first:
		if not await robot.until(func() -> bool: return s.reply != null, 100.0, "the question at the window"):
			return
		await robot.rest(0.6)
		await robot.tap(KEY_DOWN)
		t.same(_marked(), "Say_closed", "highlight talking through the bars")
		var before_pause: Array = s.recent.duplicate(true)
		main._visibility_changed([{"target": {"hidden": true}}])
		await robot.rest(0.2)
		if custom:
			# A delayed activation from the suspended window must not count.
			s.reply._buttons[0].pressed.emit()
			t.check(s.reply != null and m.crossing == "", "ignore a stray activation during Pause")
		_button_called("Recent words").pressed.emit()
		await robot.rest(0.2)
		await robot.tap(KEY_ESCAPE)
		_button_called("Go on").grab_focus()
		await robot.tap(KEY_ENTER)
		await robot.rest(0.3)
		t.check(s.reply != null and m.crossing == "", "Go on cannot answer the passenger")
		t.same(_marked(), "Say_closed", "return to the same choice after reading")
		t.same(s.recent, before_pause, "rereading never repeats the passenger’s words")
	if not ask_first and choice == "closed":
		# Confirm with the keyboard without the test helper reselecting the answer.
		await robot.tap(KEY_E)
		await robot.rest(0.2)
	else:
		await plays.answer(choice, 100.0)
	if not ask_first:
		t.check(robot.heard.any(func(line: String) -> bool: return line.contains("I left her enough time")), "the child tries the signal alone")
	t.check(m.train.visible and is_zero_approx(m.train.speed), "the carriage remains visible at the halt")
	await robot.until(func() -> bool: return is_finite(m.train.resumed_at) and m.train.speed > 0.0, 40.0, "the train moves on towards Amritsar")
	t.check(not m.train.has_node("AtTheBars"), "the hand releases the bar before departure")
	var approach := SaveGame.read()
	t.check(approach.hour.get("approach") == true and approach.hour.get("crossing") == route, "the door decision is kept while the train moves")
	if choice == "closed":
		await start_game(approach)
		await robot.rest(2.0)
		await robot.tap(KEY_ENTER)
		await plays.beat("train")
		s = main.story
		if not await robot.until(func() -> bool: return s.morning != null and s.morning.arrival != null, 40.0, "continue at the platform entrance"):
			return
		m = s.morning
	if not await robot.until(func() -> bool: return m.arrival != null and s.player.can_move, 55.0, "the platform at Amritsar"):
		return
	t.same(m.crossing, route, "the decision follows the child to Amritsar")
	t.same(m.heard_riddle, ask_first, "only a question asked survives the approach")
	t.check(s.player.vehicle == null and m.train.speed == 0, "the child leaves the train")
	t.check(not SaveGame.read().hour.has("approach"), "the introduction plays only once")
	t.check(robot.heard.any(func(line: String) -> bool: return line.contains("Who are you looking for")), "the clerk greets the child after the crossing")
	var family_save := SaveGame.read()
	var result := "home" if custom else ("sail" if choice == "open" else "message")
	if ask_first:
		result = "buffaloes"
	var x: float = m.arrival.global_position.x
	var train_only: Array = m.platform_notes()
	t.same(train_only.size(), 1, "only the train on arrival")
	t.same(train_only[0][3].contains("boat"), choice == "open", "the mother only describes the boat inside")
	t.same(train_only[0][3].contains("buffaloes"), m.heard_riddle, "only remember a riddle that was told")
	var sewn := "door" if choice == "closed" else "height"
	var wake := "feet" if choice == "closed" else "bell"
	if not custom:
		await robot.go([Vector2(x, -0.85), Vector2(x + 2.5, -1.22)])
		var prior := Settings.radio_script
		Settings.radio_script = 3 if ask_first else (2 if choice == "closed" else 1)
		await robot.use("tailor")
		await robot.until(func() -> bool: return s.reply != null, 50.0, "the daughter shows her kitchen door")
		if s.reply != null:
			t.check(s.reply._buttons[0].text.contains(["", "ਕੱਦ", "قد", "kadd"][Settings.radio_script]), "the height question is translated")
			_all_inside("tailor replies")
		if choice == "closed":
			await plays.answer("later")
			await robot.until(func() -> bool: return m._held_object == null, 10.0, "leave the strip with the family")
			t.same(m.stitch, "", "declining leaves the story open")
			await robot.use("tailor")
		await plays.answer(sewn)
		await robot.until(func() -> bool: return m._held_object != null and m._held_object.has_node("NewStitch"), 12.0, "sew the chosen mark")
		if sewn == "height":
			await robot.until(func() -> bool: return m._held_object != null and m._held_object.has_node("Barefoot"), 20.0, "second mark after removing shoes")
		await robot.until(func() -> bool: return m.stitch == sewn, 40.0, "the daughter takes the strip")
		Settings.radio_script = prior
		t.same(SaveGame.read().hour.get("stitch"), sewn, "the platform remembers her door")
		t.check(m._held_object == null, "the child gives the cloth back")
		t.check(m.arrival.daughter.has_node("WristStrip"), "she wears the cloth")
		if not ask_first:
			Settings.radio_script = 2 if wake == "bell" else 1
			await robot.use("tailor")
			await robot.until(func() -> bool: return s.reply != null, 30.0, "her question about Lahore")
			if s.reply != null:
				t.check(s.reply._buttons[0].text.contains("گھنٹی" if wake == "bell" else "ਘੰਟੀ"), "the bell in Punjabi")
				_all_inside("the girl listens")
			await plays.answer(wake)
			await robot.until(func() -> bool: return m.wake_sound == wake, 25.0, "the girl keeps a sound")
			t.same(SaveGame.read().hour.get("wake_sound"), wake, "her question survives the platform")
			Settings.radio_script = prior
	await robot.go([Vector2(x, -0.85)])
	if ask_first:
		await robot.use("register")
		await robot.until(func() -> bool: return s.reply != null, 20.0, "first desk visit")
		t.same(s.reply._buttons.size(), 3, "a story alone cannot locate the boy")
		await plays.answer("look")
		await robot.until(func() -> bool: return s.player.can_move, 10.0, "return to platform")
		await robot.go([Vector2(x - 4.8, -0.85)])
		await robot.use("water_here")
		await robot.until(func() -> bool: return m._water_seen, 35.0, "the second cup")
		t.check(SaveGame.read().hour.heard_riddle and not m._shirt_seen, "a second route without the shirt")
		await robot.go([Vector2(x, -0.85)])
	if result == "sail":
		await robot.use("register")
		await plays.answer("look")
		await robot.until(func() -> bool: return s.player.can_move, 10.0, "back from the desk")
		await robot.go([Vector2(x - 4.8, -0.85)])
		await robot.use("water_here")
		await robot.until(func() -> bool: return m._water_seen, 25.0, "a name at the jars")
		main._pause()
		var checkpoint := SaveGame.read()
		t.same(main._where(checkpoint), "Amritsar", "resume label")
		main._resume()
		await start_game(checkpoint)
		await robot.rest(2.0)
		await robot.tap(KEY_ENTER)
		await plays.beat("train")
		s = main.story
		if not await robot.until(func() -> bool: return s.morning != null and s.morning.arrival != null and s.player.can_move, 90.0, "return to the jars"):
			return
		m = s.morning
		t.check(s.recent.any(func(line: Dictionary) -> bool: return line.words.contains("spilt the whole cup") and line.place == "Amritsar"), "a witness stays in recent words")
		t.same(m.stitch, sewn, "the tailor’s marks survive the journey back to the water")
		t.check(m.arrival.daughter.has_node("WristStrip"), "she wears the strip after reload")
		t.same(m.wake_sound, wake, "her answer after reload")
		t.check(m._water_seen and not m._shirt_seen and m.crossing == route, "resume preserves just the evidence learned")
		t.near(s.player.position.x, x - 4.8, 0.45, "back at the water")
		await robot.go([Vector2(x + 4.8, -0.85)])
		await robot.use("shirt")
		await plays.answer("leave")
		await robot.until(func() -> bool: return m._held_object == null, 8.0, "the shirt is back on the bench")
		t.check(not m._shirt_seen and m.arrival.thread.visible, "putting it down leaves the thread loose")
		t.same(m.platform_notes().back()[1], "bench", "dampness alone reveals no embroidery")
		t.same(SaveGame.read().hour.get("lifted"), true, "remember the first look")
		main._pause()
		main.pause._notes_button.pressed.emit()
		await robot.rest(0.2)
		t.same(main.pause.notes.size(), 3, "three places in the notebook")
		t.check(not main.pause.report.contains("bench"), "touching a shirt does not confirm a match")
		main.pause._close_words()
		main._resume()
		await robot.rest(0.2)
		var damp := SaveGame.read()
		await start_game(damp)
		await robot.rest(2.0)
		await robot.tap(KEY_ENTER)
		await plays.beat("train")
		s = main.story
		if not await robot.until(func() -> bool: return s.morning != null and s.morning.arrival != null and s.player.can_move, 90.0, "return to the bench"):
			return
		m = s.morning
		t.same(m.platform_notes().back()[1], "bench", "a reload cannot reveal the boat")
		t.check(not m._shirt_seen and m.arrival.thread.visible, "the sail is still loose")
		await robot.use("shirt")
		await plays.answer("pocket")
		await robot.until(func() -> bool: return m._shirt_seen and m._held_object == null, 20.0, "the pocket")
		t.check(not m.arrival.thread.visible and m.arrival.shirt.get_parent() == m.arrival, "the thread is tucked in")
		t.same(m.platform_notes().back()[1], "pocket", "seeing the embroidery changes the drawing")
		await robot.rest(0.2)
		t.check(not m.arrival.shirt.has_node("ReflectedDaylight"), "the inspection light leaves with the child")
		await robot.go([Vector2(x, -0.85)])
	await robot.use("register")
	await plays.answer("riddle" if ask_first else ("mine" if custom else "report"))
	if ask_first:
		t.check(m.arrival.paper.get_parent() == m.arrival and m.arrival.paper.scale.z < 0.1 and is_equal_approx(m.arrival.paper.rotation_degrees.x, -90.0), "the clerk puts the paper aside")
		var elbows: Vector2 = m.arrival.clerk._parts[0].get_instance_shader_parameter(&"lower_paper")
		t.check(elbows.x > elbows.y and elbows.y > 1.0, "both hands release the newspaper")
		var messenger: Node3D = m.arrival.carrier
		await robot.until(func() -> bool: return messenger.position.z > 1.8, 20.0, "the woman goes to the front")
		await robot.until(func() -> bool: return main.hud.spoken.contains("Two buffaloes, he says"), 26.0, "the answer reaches the desk")
		t.check(messenger.position.distance_to(m.arrival.clerk.position) < 1.1, "the answer comes from beside the book")
		t.check(m.arrival.clerk.gaze == messenger and m.arrival.carrier.gaze == s.player, "the clerk listens while she tells the child")
	await robot.until(func() -> bool: return m.arrival_result != "", 50.0, "the clerk finishes the entry")
	t.near(absf(m.arrival.cover.rotation.z), PI, 0.01, "the book opens flat")
	t.same(m.arrival.register.get_node("Sheet").get_meta("entry"), "mine" if custom else result, "the entry reflects the report")
	# Headless runs cannot always read textures back from the renderer.
	const Arrival := preload("res://scripts/world/rail/arrival.gd")
	var sheet := Arrival.ruled_sheet(m.arrival.register.get_node("Sheet").get_meta("entry"))
	var written := 0
	for y in range(50, 185, 3):
		for col in range(145, 240, 3):
			if sheet.get_pixel(col, y).r < 0.4:
				written += 1
	t.same(written > 0, result != "message", "an unanswered account leaves the second column blank")
	t.same(sheet.get_pixel(74, 260).g < 0.3, result == "sail", "only the embroidered boat gets a red sail")
	await plays.until_reading()
	t.same(m.arrival_result, result, "the desk remembers the evidence")
	var journey: Dictionary = SaveGame.read().last_crossing
	var delays: Array = journey.get("rhythm", [])
	t.same(delays.size(), 4, "the four taps reach Canada")
	for i in mini(delays.size(), 4):
		t.near(delays[i], s.doings.signal_delays()[i], 0.00001, "the recording keeps each pause")
	journey.erase("rhythm")
	t.same(journey.get("middle"), "sister", "the middle stitch reaches the train call")
	journey.erase("middle")
	t.same(journey.get("news"), expected_news, "the right letter reaches Canada")
	t.check(m.lines_after().has(m.Words.AFTER["stayed_unseen"] if custom else m.Words.NEWS[expected_news]), "the letter remembers the message")
	journey.erase("news")
	if result == "message":
		t.same(journey.get("source"), "train", "the child took only the mother's words to the clerk")
		journey.erase("source")
	if not custom:
		const Phone := preload("res://scripts/intro/phone_call.gd")
		t.same(journey.get("stitch"), sewn, "the tailor’s story reaches the next generation")
		t.same(Phone.page(journey, "family")[2].back()[1], "strip", "the granddaughter can ask")
		if journey.has("stitch"):
			t.same(Phone.page(journey, "strip")[2][0][1], "other_way", "a second route on the school map")
			t.check(Phone.page(journey, "cart_words")[1].contains("shoes" if sewn == "height" else "in the dark"), "only the words heard on the platform")
			t.check(Phone.page(journey, "cart_question")[1].contains("Did she get"), "her arrival stays unknown")
			t.check(Phone.page(journey, "strip")[1].contains(Phone.Words.STITCH[sewn][1]), "the correct memory is retold")
		if not ask_first:
			t.same(journey.get("wake_sound"), wake, "the girl’s question reaches Canada")
			t.same(Phone.page(journey, "strip")[2][1][1], "her_morning", "replay her question")
			t.check(Phone.page(journey, "her_try")[1].contains("mug" if wake == "bell" else "upstairs"), "the granddaughter tries it too")
			journey.erase("wake_sound")
		journey.erase("stitch")
	if ask_first:
		const PassengerCall := preload("res://scripts/intro/phone_call.gd")
		t.check(journey.get("watched_both_ends", false), "her promise survives the Amritsar checkpoint")
		t.check(PassengerCall.page(journey, "family")[2].has(["Tell her about the woman with the trunk", "trunk"]), "a place on the passenger list")
		for ending in ["blank_name", "we_go"]:
			t.same(PassengerCall.page(journey, ending)[2][0][1], "detail", "return from the passenger's story")
		s.recall_crossing(journey)
		t.check(s.last_crossing.get("watched_both_ends", false), "Continue preserves her words")
		t.same(s.last_crossing.get("trunk_place"), place, "remember the answer after Continue")
		t.check(PassengerCall.page(journey, "trunk")[1].contains("quilt" if place == "sit" else "on my feet"), "tell the granddaughter what happened")
		t.same(s.last_crossing.has("other_door"), place == "sit", "only the played glance survives Continue")
		t.check(PassengerCall.page(s.last_crossing, "trunk")[1].contains("opposite ends" if place == "sit" else "She kept watch"), "the granddaughter hears the right memory")
		journey.erase("other_door")
		journey.erase("trunk_place")
		t.check(PassengerCall.page(journey, "trunk")[1].contains("offered"), "older saves remember the offer")
		journey.erase("watched_both_ends")
		t.check(not PassengerCall.page(journey, "family")[2].has(["Tell her about the woman with the trunk", "trunk"]), "an older crossing invents no promise")
		for other in ["five", "four", "with_him"]:
			s.recall_crossing({"family": other, "register": "home", "watched_both_ends": true})
			t.check(not s.last_crossing.has("watched_both_ends"), "a different departure cannot inherit the exchange")
	t.same(journey, {"route": route, "family": "alone", "apart": false, "register": result}, "the journey survives the replay checkpoint")
	if ask_first:
		const Call := preload("res://scripts/intro/phone_call.gd")
		t.check(Call.railway(journey) and Call.page(journey, "detail")[1].contains("grass"), "the granddaughter hears whose story it was")
		return
	if choice == "open" and not custom:
		family_save.hour.arrival = "four"
		family_save.doings.hid_together = true
		family_save.doings.middle = "grandfather"
		for role: String in ["father", "mother", "sister"]:
			family_save.hour.house.people[role].doing = "aboard"
		family_save.hour.house.people.sister.figure = "girl_up"
		await start_game(family_save)
		await robot.rest(2.0)
		await robot.tap(KEY_ENTER)
		await plays.beat("train")
		s = main.story
		if not await robot.until(func() -> bool: return s.morning != null and s.morning.arrival != null and s.player.can_move, 90.0, "four arrive"):
			return
		m = s.morning
		s.player.place(Vector3(x + 1.49, 0.02, 2.5), 0)
		var prior_writing := Settings.radio_script
		Settings.radio_script = 3 if not custom and choice == "open" else (1 if custom else 2)
		await robot.use("together")
		await _middle_contact(m)
		await robot.until(func() -> bool: return s.reply != null, 55.0, "the sister asks which finger")
		t.check(not m._held_object.has_node("Sister"), "her hand withdraws before the choice")
		if s.reply != null:
			t.check(s.reply._buttons[0].text.contains(["", "ਅੰਗੂਠਾ", "انگوٹھا", "Aṅgūṭhā"][Settings.radio_script]), "thumb reply in the selected script")
			t.check(s.reply._buttons[1].text.contains(["", "ਚੀਚੀ", "چیچی", "chīchī"][Settings.radio_script]), "little finger in the selected script")
			_all_inside("Amritsar sibling replies")
		await plays.answer("thumb", 60.0)
		for words in ["She bent my thumb", "Go on then. Say goodnight"]:
			await robot.until(func() -> bool: return s.recent.back().words.begins_with(words), 10.0, "skip the hand dialogue")
			await robot.rest(0.24)
			await robot.tap(KEY_E)
		await _count_contacts(m._held_object)
		await robot.until(func() -> bool: return m._met_sister, 25.0, "the hand stays open")
		Settings.radio_script = prior_writing
		t.check(s.recent.any(func(line: Dictionary) -> bool: return line.words.contains("Keep your hand open")), "Grandfather is counted across the border")
		t.check(s.recent.any(func(line: Dictionary) -> bool: return line.words.contains("easy to find")), "the hiding game changes meaning at Amritsar")
		t.check("platform_feet" in SaveGame.read().hour.said_once, "only the played scene reaches the next generation")
		t.check("finger_thumb" in SaveGame.read().hour.said_once, "the platform saves the thumb")
		# Return to the same arrival with neither childhood game in the save.
		family_save.doings.hid_together = false
		family_save.doings.signal_game = ""
		family_save.doings.taps = []
		family_save.doings.middle = ""
		await start_game(family_save)
		await robot.rest(2.0)
		await robot.tap(KEY_ENTER)
		await plays.beat("train")
		s = main.story
		if not await robot.until(func() -> bool: return s.morning != null and s.morning.arrival != null and s.player.can_move, 90.0, "return without the games"):
			return
		m = s.morning
		s.player.place(Vector3(x + 1.49, 0.02, 2.5), 0)
		await robot.use("together")
		await robot.until(func() -> bool: return m._met_sister, 30.0, "the siblings find one another in the crowd")
		t.check(s.recent.any(func(line: Dictionary) -> bool: return line.words == "Through all those people?"), "no invented crouch or taps")
		t.check("platform_feet" not in SaveGame.read().hour.said_once, "no hiding memory for the granddaughter")
		return
	if custom or choice == "closed":
		# A second run from the same platform with all four relatives on the train.
		family_save.hour.arrival = "five"
		family_save.doings.middle = "grandfather" if custom else "sister"
		family_save.doings.carried = ["key", "papers", "doll"]
		var expected := "coin_door" if custom else "chickpeas_tree"
		family_save.doings.coin = "coin" if custom else "chickpeas"
		for role: String in ["father", "mother", "sister", "grandfather"]:
			family_save.hour.house.people[role].doing = "aboard"
		family_save.hour.house.people.sister.figure = "girl_up"
		family_save.hour.house.people.grandfather.figure = "elder_up"
		await start_game(family_save)
		await robot.rest(2.0)
		await robot.tap(KEY_ENTER)
		await plays.beat("train")
		s = main.story
		if not await robot.until(func() -> bool: return s.morning != null and s.morning.arrival != null and s.player.can_move, 90.0, "family arrival"):
			return
		m = s.morning
		t.same(m.home.travelling.size(), 4, "every relative gets off")
		for role: String in m.home.travelling:
			t.check(s.person(role).get_parent() == m.arrival, role + " is on the platform")
		s.player.place(Vector3(x - 3.68, 0.02, 1.87), 180)
		await robot.use("watch")
		await plays.answer("stay" if custom else "boy")
		await robot.until(func() -> bool: return s.player.can_move and not s.speaking, 15.0, "Grandfather keeps watch")
		var phrase := "one foot" if custom else "water jars"
		t.check(s.recent.any(func(line: Dictionary) -> bool: return line.words.contains(phrase)), "Grandfather answers the child")
		t.check(not m._water_seen and not m._shirt_seen, "a hint is not evidence")
		s.player.place(Vector3(x + 2.65, 0.02, 1.04), 150)
		await robot.use("sketch")
		await plays.answer("later")
		await robot.until(func() -> bool: return m._held_object == null, 12.0, "Mother keeps the drawing")
		t.same(m.lane_game, "", "the first offer can be declined")
		await robot.use("sketch")
		await plays.answer("door" if custom else "tree")
		await robot.until(func() -> bool: return m.lane_game != "", 28.0, "the child finds home")
		t.same(SaveGame.read().hour.get("lane_game"), expected, "the chosen place is saved")
		var again := SaveGame.read()
		await start_game(again)
		await robot.rest(2.0)
		await robot.tap(KEY_ENTER)
		await plays.beat("train")
		s = main.story
		if not await robot.until(func() -> bool: return s.morning != null and s.morning.arrival != null and s.player.can_move, 90.0, "back to the drawing"):
			return
		m = s.morning
		t.same(m.lane_game, expected, "the paper lane survives a restart")
		if not custom and not ask_first:
			s.player.place(Vector3(x - 1.92, 0.02, 0.95), 180)
			s.knots.record_sighting(473, 480, "blue_parcel")
			await robot.use("unwrap")
			await plays.answer("open")
			await plays.answer("later")
			await robot.until(func() -> bool: return s.player.can_move and not s.speaking, 10.0, "leave without a signal")
			var declined := SaveGame.read()
			t.check("father_open" in declined.hour.said_once, "Father remembers the child changed the subject")
			await start_game(declined)
			await robot.rest(2.0)
			await robot.tap(KEY_ENTER)
			await plays.beat("train")
			s = main.story
			if not await robot.until(func() -> bool: return s.morning != null and s.morning.arrival != null and s.player.can_move, 90.0, "return to the tied parcel"):
				return
			await robot.use("unwrap")
			await plays.answer("later")
			await robot.until(func() -> bool: return s.player.can_move and not s.speaking, 10.0, "go straight to the contents")
			t.check(not s.morning._said_once.has("father_sleeve") and not s.morning._said_once.has("father_knock"), "no gesture invented")
			await start_game(again)
			await robot.rest(2.0)
			await robot.tap(KEY_ENTER)
			await plays.beat("train")
			s = main.story
			if not await robot.until(func() -> bool: return s.morning != null and s.morning.arrival != null and s.player.can_move, 90.0, "return before the question"):
				return
			m = s.morning
		_check_parcel(s)
		t.check(not s.spots.any(func(spot: RefCounted) -> bool: return spot.id == "sketch"), "the child already played")
		s.player.place(Vector3(x - 1.92, 0.02, 0.95), 180)
		s.knots.record_sighting(473, 480, "blue_parcel")
		var before := s.sounds.played.count("knock_low")
		await robot.use("unwrap")
		await plays.answer("knock" if custom else "sleeve")
		await plays.answer("later")
		await robot.until(func() -> bool: return s.player.can_move and not s.speaking, 10.0, "leave the bundle tied")
		t.same(m.keepsake, "", "nothing is chosen yet")
		var held := SaveGame.read()
		t.check(("father_knock" if custom else "father_sleeve") in held.hour.said_once, "Father remembers how to find the child")
		t.same(s.sounds.played.count("knock_low") - before, 4 if custom else 0, "Father learns only the offered rhythm")
		await start_game(held)
		await robot.rest(2.0)
		await robot.tap(KEY_ENTER)
		await plays.beat("train")
		s = main.story
		if not await robot.until(func() -> bool: return s.morning != null and s.morning.arrival != null and s.player.can_move, 90.0, "back to Father"):
			return
		m = s.morning
		before = s.sounds.played.count("knock_low")
		await robot.use("unwrap")
		await plays.answer("papers")
		t.check(s.recent.any(func(line: Dictionary) -> bool: return line.words.contains("gap long enough" if custom else "fold of my sleeve")), "Father remembers after reload")
		t.same(s.sounds.played.count("knock_low") - before, 4 if custom else 0, "Father answers independently after reload")
		await robot.until(func() -> bool: return m._held_object != null, 10.0, "letters in hand")
		if m._held_object != null:
			t.same(m._held_object.get_parent(), s.player.camera, "the child holds the letters")
		await robot.until(func() -> bool: return m.keepsake == "papers", 20.0, "Father remembers the writing")
		t.same(SaveGame.read().hour.get("keepsake"), "papers", "the platform remembers the letters")
		before = s.sounds.played.count("knock_low")
		s.player.place(Vector3(x + 1.49, 0.02, 2.5), 0)
		var prior_writing := Settings.radio_script
		Settings.radio_script = 3 if not custom and choice == "open" else (1 if custom else 2)
		await robot.use("together")
		if custom:
			for count in range(1, 5):
				await robot.until(func() -> bool: return s.hud.stitches.visible and s.hud._marks.size() == count, 10.0, "one stitch per tap")
				t.same(s.sounds.played.count("knock_low") - before, count, "touch follows the sound")
			t.check(s.hud.lids.closure > 0.98 and s.hud.stitches.get_index() > s.hud.lids.get_index(), "feel the rhythm with eyes shut")
			var marks := s.hud._marks
			if marks.size() == 4:
				t.check(marks[2] - marks[1] > marks[1] - marks[0] + 10.0, "long gap between the pairs")
		await _middle_contact(m)
		await robot.until(func() -> bool: return s.reply != null, 55.0, "the sister asks which finger")
		t.check(not m._held_object.has_node("Sister"), "her hand withdraws before the choice")
		if s.reply != null:
			t.check(s.reply._buttons[0].text.contains(["", "ਅੰਗੂਠਾ", "انگوٹھا", "Aṅgūṭhā"][Settings.radio_script]), "thumb reply in the selected script")
			t.check(s.reply._buttons[1].text.contains(["", "ਚੀਚੀ", "چیچی", "chīchī"][Settings.radio_script]), "little finger in the selected script")
			_all_inside("Amritsar sibling replies")
		t.check(not s.hud.stitches.visible, "the signal clears before choosing a finger")
		var finger := "thumb" if custom else "little"
		var raised := m._held_object
		t.check(raised != null and raised.has_node("Palm/Digit4/Tip"), "an open hand at the choice")
		await plays.answer(finger)
		await robot.until(func() -> bool: return raised.has_node("Sister") if not custom else raised.get_node("Palm/Digit4").rotation.z < -1.0, 15.0, "the child answers with their hand")
		await robot.rest(1.0)
		if custom:
			await _count_contacts(raised)
		else:
			var first := raised.get_node("Palm/Digit3/Tip") as Node3D
			var second := raised.get_node("Sister/Digit3/Tip") as Node3D
			t.check(first.global_position.distance_to(second.global_position) < 0.021, "little fingers meet")
		await robot.until(func() -> bool: return m._met_sister, 25.0, "sister answers at Amritsar")
		Settings.radio_script = prior_writing
		t.check(m._held_object == null and not is_instance_valid(raised), "the hands leave the view")
		if custom:
			t.same(s.sounds.played.count("knock_low") - before, 4, "sister remembers all four taps")
		t.check(SaveGame.read().hour.get("sister") == true, "the reunion is remembered")
		s.player.place(Vector3(x, 0.02, -0.85), 0)
		await robot.use("register")
		await plays.answer("mine")
		await plays.until_reading()
		var memory: Dictionary = SaveGame.read().last_crossing
		t.same(memory.get("packed"), ["key", "papers", "doll"], "all three choices reach Canada")
		t.same(memory.get("keepsake"), "papers", "the letters reach the granddaughter")
		const Call := preload("res://scripts/intro/phone_call.gd")
		s.recall_crossing(memory)
		t.same(s.last_crossing.get("finger"), finger, "the sister’s game survives reload")
		t.check(Call.page(s.last_crossing, "patch")[1].contains("goodnight" if custom else "her nail"), "the fingers reach Brampton")
		t.same(s.last_crossing.get("father_memory"), "knock" if custom else "sleeve", "Father’s hands reach Canada")
		t.same(Call.page(memory, "object")[2][0][1], "cuff", "the memory follows the letters")
		t.same(Call.page(memory, "cuff")[2][0][1], "pass_knock" if custom else "airport", "the granddaughter remembers")
		t.same(memory.get("lane_game"), expected, "the drawing reaches Canada")
		t.check(Call.page(memory, "detail")[1].contains("My mother drew"), "the call credits Mother for her drawing")
		t.same(Call.page(memory, "family")[2].back()[1], "drawing", "the granddaughter asks about the drawing")
		t.check(Call.page(memory, "drawing")[1].contains("knocked back" if custom else "first fruit"), "she hears the right memory")
		t.same(Call.page(memory, "family")[2][0][1], "object", "the granddaughter can ask about the letters")
		if memory.has("keepsake"):
			t.check(Call.page(memory, "object")[1].contains("numbers"), "the granddaughter hears about her mother's writing")

		for i in 4 + Facts.FACTS.size():
			if main.at == COVER:
				break
			await plays.turn_page()
		await robot.rest(2.2)
		t.same(_marked(), "Callherback", "the train's last leaf leads to the call")
		await robot.tap(KEY_ENTER)
		await robot.rest(0.3)
		t.same(_marked(), "Tellherwhatyouremember", "answering goes straight to the train")
		t.same(SaveGame.read().last_crossing, memory, "answering does not reset the ending")


func court() -> void:
	t.check(Settings.software_adapter("llvmpipe (LLVM 19.1.7)") and Settings.software_adapter("Google SwiftShader"), "software adapters begin on the lightest picture")
	t.check(not Settings.software_adapter("AMD Radeon Graphics"), "hardware retains shadows")
	const Station := preload("res://scripts/world/rail/station.gd")
	await start_game({"beat": "train", "world_seed": 30847})
	var space := t.root.world_3d.space
	main._go_on()
	await robot.rest(0.08)
	t.check(main.story.morning != null and main.story.morning._building, "in the hidden station build")
	t.check(not PhysicsServer3D.space_is_active(space) and not main.player.is_physics_processing(), "no physics behind closed eyes")
	main._pause()
	await robot.rest(0.15)
	main._leave()
	await robot.rest(2.0)
	t.check(main.cover != null and not PhysicsServer3D.space_is_active(space), "cancelled build leaves the cover asleep")
	t.check(main.stage.find_child("Station", false, false) == null, "cancelled station is gone")
	var prior_steady := Settings.steady_view
	Settings.steady_view = true
	main._go_on()
	await robot.rest(0.08)
	t.check(not PhysicsServer3D.space_is_active(space), "resume starts with a suspended station")
	await robot.until(func() -> bool: return main.story.morning.home != null, 30.0, "the child starts to wake")
	await robot.rest(1.5)
	t.near(main.player.pitch, deg_to_rad(-3.0), 0.001, "no tilt on waking with steady view")
	t.near(main.player.eye, 1.06, 0.01, "no upward sweep")
	if not await robot.until(func() -> bool: return main.player.can_move, 90.0, "awake after interrupted build"):
		return
	t.check(not PhysicsServer3D.space_is_active(space) and main.player.is_physics_processing(), "the child can walk after cancelling and resuming")
	Settings.steady_view = prior_steady
	var saved_wake := SaveGame.read()
	t.check(saved_wake.hour.has("child"), "standing saves before the next conversation")
	var lines: Array = main.story.recent.duplicate(true)
	t.check(not lines.is_empty() and not lines[0].place.contains("0:00"), "no midnight timestamp before waking")
	await start_game(saved_wake)
	await robot.rest(2.0)
	await robot.tap(KEY_ENTER)
	await plays.beat("train")
	var s: Story = main.story
	if not await robot.until(func() -> bool: return s.morning != null and s.morning.clock.going and s.player.can_move, 90.0, "in the yard"):
		return
	var m := s.morning
	t.check(not main.get_viewport().disable_3d, "the world is visible after the station is built")
	t.same(s.recent, lines, "continue restores the conversation without repeating it")
	t.near(m.clock.minute, saved_wake.hour.minute, 0.1, "resume at the saved minute")
	var known := s.knots.to_save().duplicate(true)
	var damaged := [false, {}, {"who": "Me", "words": 42, "place": "Lahore"}]
	s.restore_recent(damaged)
	t.check(s.recent.is_empty(), "ignore damaged captions")
	s.restore_recent(lines)
	t.same(s.knots.to_save(), known, "restoring captions teaches nothing")
	var paused_at := m.clock.minute
	main._visibility_changed([{"target": {"hidden": true}}])
	var menu = main.pause
	main._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	main._visibility_changed([{"target": {"hidden": false}}])
	await robot.rest(0.25)
	t.check(menu != null and main.pause == menu, "visibility and suspension share one pause until Resume")
	t.same(m.clock.minute, paused_at, "the train cannot leave in a hidden tab")
	t.near(SaveGame.read().hour.minute, paused_at, 0.001, "suspension saves the current train minute")
	var before_reading := s.knots.to_save().duplicate(true)
	_button_called("Punjab in 1947").pressed.emit()
	await robot.rest(0.2)
	t.same(main.pause._page.get_child(0).get_child(0).text, "Before the boundary was public", "the traveller starts before the award")
	_button_called("Follow Gurdaspur").pressed.emit()
	await robot.rest(0.2)
	t.same(main.pause._page.get_child(0).get_child(0).text, "A ticket for the family", "same date on the other bank")
	_button_called("Two cities").pressed.emit()
	await robot.rest(0.2)
	for stop in 5:
		var cities = main.pause._page.get_child(0).get_child(0)
		t.same(cities.stop, stop, "the next date or direction is focused")
		await robot.rest(1.4)
		if stop in [1, 2, 3]:
			t.same(cities._ink, 1.0, "history moves while the train waits")
		await robot.tap(KEY_ENTER)
		await robot.rest(0.2)
	t.same(main.pause._page.get_child(0).get_child(0).text, "A ticket for the family", "return to the same district and date")
	_button_called("15 Aug").pressed.emit()
	await robot.rest(0.2)
	t.same(main.pause._page.get_child(0).get_child(0).text, "A flag over Gurdaspur", "before publication")
	_button_called("17 Aug").pressed.emit()
	await robot.rest(0.2)
	t.same(main.pause._page.get_child(0).get_child(0).text, "Two banks of the Ravi", "the district is divided")
	_button_called("Return to the family").pressed.emit()
	await robot.rest(0.2)
	_button_called("Back").pressed.emit()
	await robot.rest(0.2)
	t.same(s.knots.to_save(), before_reading, "a reader cannot teach the child the future")
	t.same(m.clock.minute, paused_at, "the train waits while reading history")
	_button_called("Lane sketch").pressed.emit()
	await robot.rest(0.25)
	var sheet = main.pause._page.get_child(0).get_child(1)
	t.same(sheet.here, s.player.global_position, "the arrow is the child")
	t.same(main.pause.sighting_age, -1, "no sightings from unseen movement")
	for destination in ["Shop", "Home", "Tea", "Clock", "Platform"]:
		_button_called(destination).pressed.emit()
		await robot.rest(0.2)
		t.same(sheet.target, "court" if destination == "Home" else destination.to_lower(), "route to " + destination)
	t.same(m.clock.minute, paused_at, "reading the lane costs no time")
	_button_called("Back").pressed.emit()
	await robot.rest(0.2)
	t.check(main.pause._map_button.has_focus(), "back to the sketch button")
	main._resume()
	await robot.rest(0.2)
	t.check(m.train_notes().is_empty(), "no timetable spoiler before hearing another time")
	m.clock.set_to(427)
	s.player.place(Vector3(6.9, -0.1, -12.2), -90)
	await robot.use("keeper")
	await plays.answer("train")
	await robot.until(func() -> bool: return m.heard_keeper and not s.speaking, 18.0, "the shopkeeper gives the departure time")
	var half := m.train_notes()
	t.check(half.size() == 2 and half[1][0] == "Shop" and not str(half).contains("Monday") and not str(half).contains("Wednesday"), "a second-hand time has no hidden dates")
	s._on_learned("train_lamp", Facts.Part.CAUSE)
	s._on_learned("train_lamp", Facts.Part.TIME)
	t.same(m.train_notes().size(), 2, "hearing why is not hearing the departure time")
	t.check("Monday" in m.train_notes()[1][3], "a partial conversation preserves the date")
	await robot.until(func() -> bool: return not m.from_keeper, 55.0, "the lampman gives his own account at the counter")
	s._on_learned("train_board", Facts.Part.WHAT)
	var accounts := m.train_notes()
	t.same(accounts.map(func(a: Array): return a[0]), ["Father", "Shop", "Lampman", "Board"], "the first witness stays in the notebook")
	t.check("Monday" not in accounts[1][3] and "Monday" in accounts[2][3], "the date belongs to the lampman")
	var evidence := s.knots.to_save().duplicate(true)
	var stopped := m.clock.minute
	main._pause()
	await robot.rest(0.2)
	_button_called("Train times").pressed.emit()
	await robot.rest(0.2)
	var dial = main.pause._page.get_child(0).get_child(1).get_child(0)
	t.same(dial.minutes, 560.0, "Father remembers twenty past nine")
	for tab in ["Shop", "Lampman", "Board"]:
		_button_called(tab).pressed.emit()
		await robot.rest(0.2)
		t.same(dial.minutes, 520.0, "twenty to nine on the paper clock")
	_button_called("Back").pressed.emit()
	await robot.rest(0.2)
	t.check(main.pause._notes_button.has_focus(), "focus returns to Train times")
	t.same(s.knots.to_save(), evidence, "the notebook cannot complete a clue")
	t.same(m.clock.minute, stopped, "the real timetable waits")
	main._resume()
	await robot.rest(0.2)
	var figures := m.station.sellers.find_children("*", "MultiMeshInstance3D", false, false)
	t.check(figures.size() >= 3, "three people stand at the stalls")
	for figure: MultiMeshInstance3D in figures:
		var batch := figure.multimesh
		t.check(batch.use_colors, "crowd colours enabled for Compatibility")
		# The dummy rendering server returns black for every colour query.
		if batch.use_colors and DisplayServer.get_name() != "headless":
			t.same(batch.get_instance_color(0), Color.WHITE, "skin and cloth keep their vertex tones")
	var closes := m.closes
	t.check(closes >= 486 and closes <= 504, "the cart has a morning departure")
	s.player.place(Vector3(30, 0, 24.35), -90)
	await robot.go([Vector2(33, 24.35), Vector2(39.5, 24.35)])
	await robot.use("fruit")
	await plays.answer("help")
	await robot.until(func() -> bool: return m.guava == "kept" and not s.speaking, 35.0, "the guava is wrapped")
	t.check(m.lost > 5.9, "sorting fruit takes time")
	await robot.go([Vector2(37.5, 30.85), Vector2(30, 30.85), Vector2(32.1, 30.85), Vector2(32.1, 34.5), Vector2(42.4, 34.5)])
	t.near(s.player.position.y, Station.ROOF, 0.12, "up the steps")
	await robot.use("roof")
	await robot.until(func() -> bool: return m.lost > 9.9 and s.player.can_move and not s.speaking, 25.0, "watched the railway")
	main._pause()
	var kept := SaveGame.read()
	await robot.rest(0.2)
	_button_called("Lane sketch").pressed.emit()
	await robot.rest(0.2)
	sheet = main.pause._page.get_child(0).get_child(1)
	t.check(Rect2(Vector2.ZERO, sheet.size).has_point(sheet.point(s.player.global_position)), "the arrow fits on the roof")
	main._resume()
	t.same(int(kept.world_seed), 30847, "save carries the seed")
	await start_game(kept)
	await robot.rest(2.0)
	await robot.tap(KEY_ENTER)
	await plays.beat("train")
	s = main.story
	if not await robot.until(func() -> bool: return s.morning != null and s.morning.clock.going and s.player.can_move, 90.0, "continued on the roof"):
		return
	m = s.morning
	t.same(m.train_notes(), accounts, "all four accounts survive a reload")
	t.same(m.closes, closes, "the cart keeps its original schedule")
	t.same(m.guava, "kept", "fruit survived the reload")
	t.near(s.player.position.y, Station.ROOF, 0.12, "still on the roof")
	await robot.go([Vector2(42.4, 34.5), Vector2(32.2, 34.5), Vector2(32.2, 30.8), Vector2(30, 30.8)])
	t.near(s.player.position.y, -0.1, 0.12, "back down to the road")
	s.player.place(s.person("sister").position + Vector3(0.0, 0.05, 1.1), 0.0)
	await robot.use("sister")
	await robot.until(func() -> bool: return m.guava == "shared" and not s.speaking, 30.0, "the sister chooses a half")
	t.same(SaveGame.read().hour.guava, "shared", "sharing is remembered")
	m.clock.rush = 20.0
	await robot.until(func() -> bool: return not m.station.produce.visible, 45.0, "the fruit seller leaves offscreen")
	t.check(m.clock.minute >= closes, "the baskets empty on schedule")


func _check_parcel(s: Story) -> void:
	t.check(not s.stage.indigo_sheet.is_visible_in_tree() and not s.stage.indigo_parcel.is_visible_in_tree(), "no second blue cloth in the courtyard")
	var parcel: Node3D = s.person("father")._carried.get("bundle")
	var cloth := parcel.get_node_or_null("indigo") as MeshInstance3D if parcel != null else null
	t.check(cloth != null and cloth.material_override is ShaderMaterial and cloth.material_override.get_shader_parameter("carried") == true, "five stitches travel with Father")


## One save, several routes to the clock. Time passes with the cloth open.
func rendezvous() -> void:
	await start_game({"beat": "train", "world_seed": 1947})
	await robot.rest(2.0)
	await robot.tap(KEY_ENTER)
	await plays.beat("train")
	var s: Story = main.story
	if not await robot.until(func() -> bool: return s.morning != null and s.morning.clock.going and s.player.can_move, 90.0, "a morning at home"):
		return
	var m := s.morning
	s.doings.signal_game = "ours"
	s.doings.taps.assign([0.0, 0.2, 0.5, 0.3])
	s.player.place(Vector3(-10.35, -0.1, 30.95), 90.0)
	await robot.use("teaman")
	await plays.answer("signal")
	await robot.until(func() -> bool: return s.player.can_move and not s.speaking, 24.0, "the child listens from the tea stall")
	t.same(s.sounds.played.count("cup_tap"), 4, "a cup carries the four breakfast taps")
	s.doings.middle = "sister"
	await robot.use("teaman")
	await plays.answer("parcel")
	await robot.until(func() -> bool: return not s.speaking and s.player.can_move, 35.0, "the patch has not passed")
	t.check(not s.knots.heard.has("blue_parcel"), "no sighting before Father leaves")
	t.same(s.sounds.played.count("knock_low"), 0, "no reply from the distant courtyard")
	s.player.place(Vector3(-13.6, 0.80, 42.5), 180.0)
	await robot.use("window")
	await plays.answer("signal")
	await robot.until(func() -> bool: return s.player.can_move and not s.speaking, 18.0, "the shutter goes quiet")
	t.same(s.sounds.played.count("knock"), 4, "the shutter can carry the same rhythm")
	t.same(s.sounds.played.count("knock_low"), 0, "the hall is too far from home")
	m.home.tell_father()
	s.player.place(Vector3(-10.35, -0.1, 30.95), 90.0)
	await robot.use("teaman")
	await plays.answer("family")
	await plays.answer("clock")
	await robot.until(func() -> bool: return m.home.message_at >= 0 and not s.speaking, 30.0, "a message for Mother")
	s.player.place(Vector3(34, -0.1, 30.85), 90.0)
	m.clock.rush = 20.0
	await robot.until(func() -> bool: return m.home.doing.mother == "goes" and s.person("mother").position.z > 16.0, 50.0, "Mother has left the lane")
	m.clock.rush = 1.0
	main._pause()
	var kept := SaveGame.read()
	t.check(main.pause.left_message and main.pause.sighting_age == -1, "message without a sighting")
	main._resume()
	# Exercise the pause controls with the same position and different memories.
	var saved_message: float = m.home.message_at
	m.how = "found"
	for route in ["platform", "clock", "clock", ""]:
		m.search_route = route
		if route == "platform":
			m.home.message_at = -1.0
		main._pause()
		if route == "":
			t.check(main.pause._map_button == null, "no walking route during the ending")
			break
		main.pause._map_button.pressed.emit()
		var column = main.pause._page.get_child(0)
		t.same(column.get_child(1).target, route, "search route without a family tracker")
		t.check(column.get_viewport().gui_get_focus_owner().text.strip_edges() == route.capitalize(), "keyboard starts on the traced destination")
		if route == "clock":
			var hint := "I left word" if m.home.message_at >= 0 else "Mother said"
			t.check(hint in column.get_child(0).text, "only the remembered reason for waiting")
			m.home.message_at = saved_message
		main._resume()
	m.how = ""
	main._resume()
	var path: Array = kept.hour.house.people.mother.route.points
	t.check(not path.is_empty(), "the way to the platform is kept")
	t.check(kept.hour.house.people.father.bundle and kept.hour.house.people.mother.bundle, "both parents took their bundles")
	_check_parcel(s)
	for mode: String in ["parcel", "together", "stay", "close", "knot", "return"]:
		var late := mode != "together"
		await start_game(kept)
		await robot.rest(2.0)
		await robot.tap(KEY_ENTER)
		await plays.beat("train")
		s = main.story
		if not await robot.until(func() -> bool: return s.morning != null and s.morning.clock.going and s.player.can_move, 90.0, "the same walk on reload"):
			return
		m = s.morning
		t.check(s.person("father").has_bundle() and s.person("mother").has_bundle(), "the bundles stay in hand")
		_check_parcel(s)
		t.check(m.home.message_at >= 0 and m.home.passed_stall < 0, "the seller remembers before she arrives")
		if mode == "parcel":
			t.check(m.home.parcel_passed > 0 and m.home.parcel_passed < m.clock.minute, "Father passed the stall before Mother")
			t.check(not s.knots.heard.has("blue_parcel"), "a witness is not a tracker")
			main._pause()
			t.same(main.pause.parcel_age, -1, "the sketch never sees Father pass on its own")
			main._resume()
			await robot.rest(0.15)
			s.player.place(Vector3(-10.35, -0.1, 30.95), 90.0)
			await robot.use("teaman")
			await plays.answer("parcel")
			await robot.until(func() -> bool: return s.knots.heard.has("blue_parcel") and not s.speaking, 35.0, "the tea seller recognises the patch")
			t.check(not s.knots.heard.has("tea_sighting"), "asking about Father does not reveal Mother")
			var restored := Handkerchief.new()
			restored.from_save(JSON.parse_string(JSON.stringify(s.knots.to_save())))
			t.same(restored.heard.get("blue_parcel", {}).get("seen"), int(m.home.parcel_passed), "the sighting is dated independently")
			t.check(restored.sighting_old(m.clock.minute, "blue_parcel"), "the sighting can already be stale")
			main._pause()
			var elapsed := int(m.clock.minute) - int(m.home.parcel_passed)
			t.same(main.pause.parcel_age, elapsed, "the map dates Father from the sighting")
			_button_called("Lane sketch").pressed.emit()
			_button_called("Tea").pressed.emit()
			var title: String = main.pause._page.get_child(0).get_child(0).text
			t.check("blue parcel" in title and "Mother" not in title, "the seller has only reported Father")
			main._resume()
			await robot.rest(0.2)
			await robot.until(func() -> bool: return m.home.passed_stall >= 0, 20.0, "Mother walks past the stall too")
			await robot.use("teaman")
			await plays.answer("family")
			await robot.until(func() -> bool: return s.knots.heard.has("tea_sighting") and not s.speaking, 20.0, "the second report")
			main._pause()
			_button_called("Lane sketch").pressed.emit()
			_button_called("Tea").pressed.emit()
			title = main.pause._page.get_child(0).get_child(0).text
			t.check("Father" in title and "Mother and sister" in title, "both reports fit on the sketch")
			t.check(main.pause.parcel_age > main.pause.sighting_age and main.pause.sighting_age >= 0, "Father’s earlier crossing stays distinct")
			main._resume()
			continue
		await robot.until(func() -> bool: return m.home.passed_stall >= 0, 20.0, "Mother passed the tea stall")
		s.player.place(Vector3(-10.35, -0.1, 30.95), 90.0)
		await robot.use("teaman")
		await plays.answer("family")
		await robot.until(func() -> bool: return s.knots.heard.has("tea_sighting") and not s.speaking, 20.0, "the tea seller tells what he saw")
		t.check(not s.knots.sighting_old(m.clock.minute), "a recent sighting")
		main._pause()
		t.same(main.pause.sighting_age, int(m.clock.minute) - int(m.home.passed_stall), "age since passing, not since asking")
		_button_called("Lane sketch").pressed.emit()
		_button_called("Tea").pressed.emit()
		t.check("Mother and my sister passed" in main.pause._page.get_child(0).get_child(0).text, "reported crossing on sketch")
		main._resume()
		if late:
			await robot.tap(KEY_TAB)
			s.kerchief._choose("tea_sighting")
			await robot.until(func() -> bool: return s.kerchief._old_report, 40.0, "a report ages in the open cloth")
			await robot.tap(KEY_TAB)
			await robot.until(func() -> bool: return m.home.doing.mother != "at_clock", 12.0, "the family continues")
			t.check(not m.home.reunited and m.home.waited_at >= 0, "waiting ends without a reunion")
			var copy := Handkerchief.new()
			copy.from_save(JSON.parse_string(JSON.stringify(s.knots.to_save())))
			t.same(copy.heard.tea_sighting.seen, int(m.home.passed_stall), "time of sighting survives separately")
			t.check(copy.sighting_old(m.clock.minute), "a reload cannot refresh old news")
			main._pause()
			t.same(main.pause.sighting_age, int(m.clock.minute) - int(copy.heard.tea_sighting.seen), "old report keeps aging on sketch")
			main._resume()
			s.player.place(Vector3(34, -0.1, 30.85), 90.0)
			if mode in ["knot", "close"]:
				m.from_mother.append("aunt_house")
				for fact in ["meeting", "aunt_house"]:
					for part in Facts.PARTS:
						s.knots.hear(fact, part, Facts.AUGUST)
					t.check(s.knots.tie(fact), "a knot for " + fact)
			# Stage separate carriages so Father assumes the child is with Mother.
			m.home.apart = mode == "return"
			m.clock.rush = 3.0
			await robot.until(func() -> bool: return m.how != "", 100.0, "the train departs without the child")
			m.clock.rush = 1.0
			if mode in ["stay", "close", "knot"]:
				t.same(m.how, "two", "Father steps off to look for the child")
				s.player.place(Vector3(-8.0, -0.1, 36.45), 90.0)
				await robot.until(func() -> bool: return m.search_route == "platform", 35.0, "can read the sketch while looking for Father")
				if mode in ["knot", "close"]:
					await plays.answer("hand", 100.0)
					if not await robot.until(func() -> bool: return s.kerchief != null, 4.0, "the cloth in Father's hands"):
						return
					var before := s.knots.to_save()
					s.kerchief._marks[s.knots.corner_of("meeting")].grab_focus()
					await robot.tap(KEY_R)
					await robot.tap(KEY_E)
					t.check(s.kerchief != null, "the meeting place cannot supply the address")
					s.kerchief._marks[s.knots.corner_of("aunt_house")].grab_focus()
					await robot.tap(KEY_TAB if mode == "close" else KEY_E)
					t.same(s.knots.to_save(), before, "Father leaves every knot tied")
				await robot.until(func() -> bool: return s.last_crossing.has("pair"), 100.0, "the house search reaches the call")
				t.same(SaveGame.read().last_crossing.get("pair"), "tied" if mode in ["knot", "close"] else "never", "only the actual address survives reopening")
				t.same(robot.heard.any(func(line: String) -> bool: return "Third door. A tree" in line), mode == "knot", "Father repeats only directions he was given")
				t.same(robot.heard.any(func(line: String) -> bool: return "They are only not here" in line), mode == "close", "closing the cloth tells Father aloud")
				continue
			t.same(m.how, "found", "parents aboard while the child stays behind")
			if m.how == "found":
				await robot.until(func() -> bool: return m.search_route != "" and s.player.can_move, 65.0, "free to search after departure")
				main._pause()
				t.same(main.pause.map_start, "clock", "the request survives departure")
				t.check(main.pause._map_button != null, "the sketch is still available on foot")
				main._resume()
				s.player.place(Vector3(-9.1, -0.1, 36.45), 90.0)
				t.check(not m.waited_under_clock, "passing the clock is not a promise to stay")
				await robot.use("stand")
				await robot.rest(1.0)
				await robot.use("get_up")
				await robot.until(func() -> bool: return s.player.can_move, 3.0, "free to continue searching")
				t.check(m.waited_under_clock and not m.stayed_under_clock, "a wait that ended early")
				t.check(m.Words.AFTER.walked_on in m.lines_after(), "the child remembers leaving")
				await robot.use("stand")
				m.clock.minute = m.FATHER_BACK - 0.1
				await robot.until(func() -> bool: return m.home.met, 35.0, "Father walks back to the clock")
				await robot.until(func() -> bool: return robot.heard.any(func(line: String) -> bool: return "I stood still." in line), 15.0, "the child tells Father about waiting")
				t.check(m.stayed_under_clock and m.Words.AFTER.clock in m.lines_after(), "the final wait is the one remembered")
				await robot.until(func() -> bool: return s.last_crossing.get("reunion") == "waited", 65.0, "the reunion reaches the family call")
				t.same(SaveGame.read().last_crossing.get("reunion"), "waited", "the clock memory survives leaving the game")
		else:
			await robot.until(func() -> bool: return m.home.doing.mother == "at_clock", 18.0, "mother waits under the clock")
			var deadline: float = m.home.clock_deadline()
			var before: float = m.clock.minute
			await robot.use("teaman")
			await plays.answer("signal")
			await robot.until(func() -> bool: return m.home.heard_signal and not s.speaking and s.player.can_move, 20.0, "an answer from the clock")
			t.same(s.sounds.played.count("knock_low"), 4, "four taps return from the little girl")
			t.check(m.clock.minute > before, "signalling costs real station time")
			t.near(m.home.clock_deadline(), deadline + 1.0, 0.001, "the sister asks Mother to wait one minute longer")
			t.check(SaveGame.read().hour.house.get("heard_signal") == true, "the extra minute survives a checkpoint")
			t.check(robot.heard.any(func(line: String) -> bool: return "from under the clock" in line), "the answer has a location even without sound")
			await robot.go([Vector2(-9.25, 32.5), Vector2(-8, 36.4)])
			await robot.until(func() -> bool: return m.home.reunited, 12.0, "together under the clock")
			t.same(m.home.doing.mother, "goes", "Mother goes on towards the platform")
