extends RefCounted
## The saved story: one small file, written at the beginning of each part. A file that is missing,
## broken or from another version counts as no story at all; it never stops the game.

const VERSION := 1

static var path := "user://story.json"


static func write(state: Dictionary) -> bool:
	var data := state.duplicate(true)
	data["version"] = VERSION
	# First a new file, then the exchange, so that a crash cannot leave half a story behind.
	var fresh := path + ".new"
	var file := FileAccess.open(fresh, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	return DirAccess.rename_absolute(fresh, path) == OK


## The saved state, or an empty dictionary. If the game was stopped in the middle of the exchange, the
## new file is there and whole.
static func read() -> Dictionary:
	var kept := _read(path)
	return kept if not kept.is_empty() else _read(path + ".new")


static func _read(place: String) -> Dictionary:
	if not FileAccess.file_exists(place):
		return {}
	var file := FileAccess.open(place, FileAccess.READ)
	if file == null:
		return {}
	var words := file.get_as_text()
	file.close()
	var reader := JSON.new()
	if reader.parse(words) != OK or not (reader.data is Dictionary):
		return {}
	var data: Dictionary = reader.data
	var version: Variant = data.get("version", 0)
	if not (version is float or version is int) or int(version) != VERSION or not (data.get("beat") is String):
		return {}
	return data


static func exists() -> bool:
	return not read().is_empty()


static func erase() -> void:
	for place: String in [path, path + ".new"]:
		if FileAccess.file_exists(place):
			DirAccess.remove_absolute(place)
