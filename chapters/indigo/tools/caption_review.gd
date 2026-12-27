extends SceneTree
## Build a standalone review copy from the same dictionaries as the running game.
const Punjabi := preload("res://scripts/story/radio_punjabi.gd")
const Text := Punjabi.Text
var rows: Array = []
var references := {}


func _index(value: Variant, context: String) -> void:
	if value is String:
		if not references.has(value):
			references[value] = []
		if context not in references[value]:
			references[value].append(context)
	elif value is Array:
		for item in value:
			_index(item, context)
	elif value is Dictionary:
		for key in value:
			_index(value[key], context + " / " + str(key) if context.count("/") < 2 else context)


func _find_scene(words: String) -> Array:
	var found := []
	for file in DirAccess.get_files_at("res://scripts/story"):
		if not file.ends_with(".gd") or file == "radio_punjabi.gd":
			continue
		var scene := file.get_basename()
		for line in FileAccess.get_file_as_string("res://scripts/story/" + file).split("\n"):
			if line.begins_with("func "):
				scene = file.get_basename() + " / " + line.get_slice("(", 0).trim_prefix("func ").trim_prefix("_")
			if words in line and scene not in found:
				found.append(scene)
	return found


func _add(section: String, who: String, words: String, readings: Array) -> void:
	var source: Array = references.get(words, []).duplicate()
	if section == "Speaker labels":
		source = ["Caption speaker"]
	elif section == "Station clock":
		source = ["Tea seller / time supplied during play"]
	elif words in Text.PARCEL_MEMORY.values():
		var middle: String = Text.PARCEL_MEMORY.find_key(words)
		source = ["10 August / indigo parcel / " + ("no July choice" if middle == "" else middle)]
	source.sort()
	if section == "Dialogue" and source.is_empty():
		if words.begins_with("The station clock strikes "):
			source = ["Station clock / hour strike"]
		else:
			source = _find_scene(words)
	rows.append([section, who if who != "" else "Narrator", words, readings, source])


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or FileAccess.file_exists(args[0]):
		printerr("Supply one unused output HTML path.")
		quit(1)
		return
	for script: Script in [Text, preload("res://scripts/story/morning_text.gd")]:
		var book := "Story" if script == Text else "Train"
		var constants := script.get_script_constant_map()
		for key: String in constants:
			_index(constants[key], book + " / " + key)
	for i in Punjabi.LINES.size():
		var line: Array = Text.TALKS.radio.lines[i]
		_add("Radio", Text.NAMES[line[0]], line[1], Punjabi.LINES[i])
	for role: String in Punjabi.CHATS:
		for i in Punjabi.CHATS[role].size():
			_add("Radio", Text.NAMES[role], Text.CHATS.radio[role][i], Punjabi.CHATS[role][i])
	for role: String in Punjabi.LANE:
		for words: String in Punjabi.LANE[role]:
			_add("Dialogue", Text.NAMES[role], words, Punjabi.LANE[role][words])
	for words: String in Punjabi.TIMED:
		_add("Station clock", Text.NAMES.teaman, words, Punjabi.TIMED[words])
	for i in Punjabi.ADDRESS.size():
		_add("Postcard", "Address", Text.ADDRESS[i], Punjabi.ADDRESS[i])
	for name: String in Punjabi.FAMILY:
		_add("Speaker labels", "Label", name, Punjabi.FAMILY[name])
	for row: Array in rows:
		for translation: String in row[3]:
			if translation.count("%s") != row[2].count("%s"):
				printerr("Time placeholder mismatch in ", row[2])
				quit(1)
				return
		if row[3].size() != 3 or "" in row[3] or (row[0] == "Dialogue" and row[4].is_empty()):
			printerr("Check caption ", row[2])
			quit(1)
			return
	var page := FileAccess.get_file_as_string("res://tools/caption_review.html")
	var output := FileAccess.open(args[0], FileAccess.WRITE)
	if output == null or not page.contains("[]/*DATA*/"):
		quit(1)
		return
	output.store_string(page.replace("[]/*DATA*/", JSON.stringify(rows).replace("<", "\\u003c")))
	output.close()
	print("Exported ", rows.size(), " caption records")
	quit()
