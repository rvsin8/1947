extends RefCounted
## One playable story. The safety copy is considered only if the newer
## records cannot be read. There is no way to choose an earlier time.

const VERSION := 1
const LIMIT := 1048576
static var path := "user://story.json"
static var recovered := false
static var _protect := ""


static func write(state: Dictionary) -> bool:
	if not state.get("beat") is String or state.beat.is_empty():
		return false
	var data := state.duplicate(true)
	data["version"] = VERSION
	var words := JSON.stringify(data, "\t")
	var expected := words.to_utf8_buffer().size()
	if expected > LIMIT:
		return false
	# Staging is separate from .new. A valid .new left during a power
	# failure may still be the only complete record when this runs.
	var staging := path + ".writing"
	var file := FileAccess.open(staging, FileAccess.WRITE)
	if file == null:
		return false
	var written := file.store_string(words)
	file.flush()
	written = written and file.get_error() == OK and file.get_length() == expected
	file.close()
	if not written or FileAccess.get_file_as_string(staging) != words:
		return false
	if DirAccess.rename_absolute(staging, path + ".new") != OK:
		return false
	# When continuing a rescued story, keep the readable copy until
	# a full exchange has succeeded. Never rotate corruption over it.
	if _protect != path and not _read(path).is_empty():
		if DirAccess.rename_absolute(path, path + ".previous") != OK:
			return false
	if DirAccess.rename_absolute(path + ".new", path) != OK:
		return false
	_protect = ""
	recovered = false
	return true


## The game can reject a syntactically valid record if its chapter
## cannot be played. A completed .new is the most recent record.
static func read(accept: Callable = Callable()) -> Dictionary:
	recovered = false
	for candidate: String in [path + ".new", path, path + ".previous"]:
		var kept := _read(candidate)
		if kept.is_empty() or (accept.is_valid() and not accept.call(kept)):
			continue
		recovered = candidate != path
		if candidate == path + ".previous":
			_protect = path
		return kept
	return {}


static func _read(place: String) -> Dictionary:
	if not FileAccess.file_exists(place):
		return {}
	var file := FileAccess.open(place, FileAccess.READ)
	if file == null or file.get_length() == 0 or file.get_length() > LIMIT:
		return {}
	var words := file.get_as_text()
	file.close()
	var reader := JSON.new()
	if reader.parse(words) != OK or not (reader.data is Dictionary):
		return {}
	var data: Dictionary = reader.data
	var version: Variant = data.get("version")
	if not (version is float or version is int) or version != VERSION:
		return {}
	if not data.get("beat") is String or data.beat.is_empty():
		return {}
	return data


static func exists() -> bool:
	return not read().is_empty()


static func has_files() -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + ".new") or FileAccess.file_exists(path + ".previous")


static func erase() -> void:
	for place: String in [path, path + ".new", path + ".previous", path + ".writing"]:
		if FileAccess.file_exists(place):
			DirAccess.remove_absolute(place)
	recovered = false
	_protect = ""
