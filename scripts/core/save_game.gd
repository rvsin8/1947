extends RefCounted
## Version 1 checkpoint with a recoverable exchange. A completed .new is newer
## than the primary; .writing is never a published checkpoint. A previous valid
## checkpoint is kept until a newer exchange succeeds. No save schema changes.

const VERSION := 1
const Text := preload("res://scripts/story/script_text.gd")

static var path := "user://story.json"
static var recovered := false
static var _validator := Callable()
static var _validator_path := ""


static func _valid_beat(beat: Variant) -> bool:
	return beat is String and Text.PARTS.has(beat)


static func write(state: Dictionary) -> bool:
	if not _valid_beat(state.get("beat")):
		return false
	var data := state.duplicate(true)
	data["version"] = VERSION
	var words := JSON.stringify(data, "\t")
	var staging := path + ".writing"
	var fresh := path + ".new"
	var file := FileAccess.open(staging, FileAccess.WRITE)
	if file == null:
		return false
	var written := file.store_string(words)
	file.flush()
	written = written and file.get_error() == OK and file.get_length() == words.to_utf8_buffer().size()
	file.close()
	if not written or FileAccess.get_file_as_string(staging) != words:
		return false

	# A recovered .new can be the only complete latest checkpoint. Promote it
	# before reusing that name for the next exchange. Each rename can fail, but
	# a failure leaves the readable record in one of the recovery locations.
	if _accepted(_read(fresh)):
		if not _promote(fresh):
			return false
	if DirAccess.rename_absolute(staging, fresh) != OK:
		return false
	var ok := _promote(fresh)
	if ok:
		recovered = false
	return ok


static func _accepted(record: Dictionary) -> bool:
	return not record.is_empty() and (_validator_path != path or not _validator.is_valid() or _validator.call(record))


static func _promote(fresh: String) -> bool:
	# Do not overwrite the previous readable checkpoint with a corrupt primary.
	if _accepted(_read(path)):
		if DirAccess.rename_absolute(path, path + ".previous") != OK:
			return false
	return DirAccess.rename_absolute(fresh, path) == OK


## Consider only published records, in descending recency. The staging file
## may contain a partial or uncommitted write even when its JSON is readable.
static func read(accept := Callable()) -> Dictionary:
	recovered = false
	if accept.is_valid():
		_validator = accept
		_validator_path = path
	for place: String in [path + ".new", path, path + ".previous"]:
		var kept := _read(place)
		if not kept.is_empty() and (not accept.is_valid() or accept.call(kept)):
			recovered = place != path
			return kept
	return {}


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
	if not (version is float or version is int) or version != VERSION or not _valid_beat(data.get("beat")):
		return {}
	return data


static func exists() -> bool:
	return not read().is_empty()


static func has_files() -> bool:
	return ["", ".new", ".previous", ".writing"].any(func(suffix: String) -> bool: return FileAccess.file_exists(path + suffix))


static func erase() -> void:
	recovered = false
	if _validator_path == path:
		_validator = Callable()
		_validator_path = ""
	for place: String in [path, path + ".new", path + ".previous", path + ".writing"]:
		if FileAccess.file_exists(place):
			DirAccess.remove_absolute(place)
