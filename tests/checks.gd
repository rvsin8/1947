extends RefCounted
## The tests themselves. Each group is one function; run_tests.gd calls them by name.

const CaptionDisplay := preload("res://scripts/core/caption_display.gd")
const Controls := preload("res://scripts/core/controls.gd")
const Conversation := preload("res://scripts/story/conversation.gd")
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

const GROUPS: Array[String] = ["words", "knots", "keeping", "world", "talk", "menus", "pad", "touch", "shapes", "corner", "july", "silent",
		"door", "gate", "dawn", "late_door", "late_gate", "late_stay",
		"turned_door", "turned_dawn", "hurried_gate", "wild_july", "wild_august"]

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


## A story kept at the beginning of 14 August, with these things tied.
func night_with(ids: Array) -> Dictionary:
	var heard := {}
	var corners := ["", "", "", ""]
	for i in ids.size():
		heard[ids[i]] = {"parts": Facts.ALL, "month": Facts.JULY}
		corners[i] = ids[i]
	return {"beat": "august", "told": "", "seen": [], "knots": {"corners": corners, "heard": heard, "ever": {}}}


# ---------------------------------------------------------------- words and data

func words() -> void:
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
		# Nothing counts as checked until somebody has supplied a source.
		if str(c["source"]) == "":
			t.check(c["status"] == "UNVERIFIED" and c["needs_review"] == true, "claim “%s” has no source and is flagged" % id)
		t.check(c["date"] == "" or day.search(c["date"]) != null, "the date of claim “%s”" % id)
		for path: String in c["used_in"]:
			t.check(FileAccess.file_exists("res://" + path), "claim “%s” is used in %s" % [id, path])
		if id.begins_with("caption_"):
			spoken.append(c["claim"])
	var shown: Array[String] = []
	for c: Array in IntroDirector.CAPTIONS:
		shown.append(c[4])
	t.same(spoken, shown, "every caption of the intro is in the ledger, in order")


## Every belief has all its parts, can be overheard in July, and is kept apart from the truth.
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
		t.same(int(july.get(id, 0)), Facts.ALL, "parts of “%s” that can be heard in July" % id)
		t.check(Text.TOLD.has(id), "Father has an answer to “%s” in July" % id)
	for id: String in ["quiet_door", "dyers_gate", "lamp_man", "noise_passes"]:
		t.same(int(august.get(id, 0)), Facts.ALL, "parts of “%s” that can be heard in August" % id)


func _script() -> void:
	var lines: Array[Array] = []
	for talk: String in Text.TALKS:
		lines.append_array(Text.TALKS[talk]["lines"])
		lines.append_array(Text.TALKS[talk].get("cover", []))
	for part: Dictionary in [Text.SCENES, Text.TOLD, Text.ANSWERS]:
		for key: String in part:
			lines.append_array(part[key])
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
	all = (all + Text.LAST_WORDS + Text.OTHER_WAYS).to_lower()
	for word: String in NEVER_SAID:
		t.check(RegEx.create_from_string("\\b" + word).search(all) == null, "the story never says “%s”" % word)
	t.same(Text.PARTS.keys(), Story.BEATS as Array, "every part of the story has a name for the cover")
	# Aims, hints and scenes that the code asks for by name.
	var code := FileAccess.get_file_as_string("res://scripts/story/story.gd") + FileAccess.get_file_as_string("res://scripts/story/endings.gd")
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


# ---------------------------------------------------------------- saving

func keeping() -> void:
	SaveGame.erase()
	t.check(not SaveGame.exists() and SaveGame.read().is_empty(), "no story to begin with")
	t.check(SaveGame.write(night_with(["quiet_door", "lamp_man"])), "a story can be kept")
	t.same(SaveGame.read().get("beat"), "august", "and read back")
	var k := Handkerchief.new()
	t.check(k.from_save(SaveGame.read()["knots"]) and k.is_tied("quiet_door") and k.parts("lamp_man") == Facts.ALL, "with its knots")
	t.check(SaveGame.write(night_with([])) and SaveGame.read()["knots"]["heard"].is_empty(), "a later story replaces it")
	# Broken files are no stories, and no trouble.
	var broken := {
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
	t.same(_marked(), "Credits", "the third line")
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
	t.same(main.story.beat, "radio", "the first part")
	t.check(main.player.can_move and main.hud.visible, "the child can walk")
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
	t.same(main.cover.kept_words, Text.PARTS["errand_out"], "the cover names the part that is kept")
	t.same(_marked(), "Continue", "“Continue” comes first")
	await robot.tap(KEY_DOWN)
	await robot.tap(KEY_ENTER)
	await robot.rest(1.2)
	t.check(main.at == COVER and SaveGame.exists(), "“Begin” asks before a kept story goes")
	await robot.tap(KEY_UP)
	await robot.tap(KEY_ENTER)
	await robot.until(func() -> bool: return main.at == PLAY, 5.0, "going on with the story")
	t.same(main.story.beat, "errand_out", "the part after “Continue”")


## A gamepad does what the keys do, and what is written names its buttons.
func pad() -> void:
	await start_game()
	await robot.rest(2.0)
	await robot.button(JOY_BUTTON_DPAD_DOWN)
	t.same(_marked(), "Settings", "the cross moves the mark on the cover")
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
	main._show_cover()
	await robot.rest(2.5)
	_all_inside("the cover, " + name)
	for line: String in ["Settings", "Credits"]:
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
	main._pause()
	await robot.rest(0.2)
	_all_inside("the pause, " + name)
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
	var pages := EndingPages.new()
	pages.knots = main.story.knots
	main.add_child(pages)
	for number in EndingPages.PAGES:
		pages._show(number)
		await robot.rest(0.1)
		_all_inside("the last pages, %d, %s" % [number, name])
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
	await plays.beat("august", 60.0)
	t.same(story.told, "quiet_door", "what Father was told")
	t.same(story.knots.heard.size(), 4, "things left by August")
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
	await plays.buy()
	await plays.way_home(false)
	await plays.deliver()
	t.check(story.knots.tied().is_empty(), "nothing is tied")
	story.kerchief._pick("nothing")
	await plays.beat("august", 60.0)
	t.same(story.told, "", "what Father was told")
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
	await robot.until(func() -> bool: return main.story.reading(), 200.0, "the last pages")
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


# ---------------------------------------------------------------- without sense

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
			KEY_ENTER, KEY_UP, KEY_DOWN, KEY_ESCAPE, KEY_F8, KEY_F9, KEY_F10, KEY_7, KEY_4, KEY_0]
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
