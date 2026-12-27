extends RefCounted
## Version 1 checkpoint with a recoverable exchange. A completed .new is newer
## than the primary; .writing is never a published checkpoint. A previous valid
## checkpoint is kept until a newer exchange succeeds. No save schema changes.

const VERSION := 1
const Text := preload("res://scripts/story/script_text.gd")

static var path := "user://story.json"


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
	if not _read(fresh).is_empty():
		if not _promote(fresh):
			return false
	if DirAccess.rename_absolute(staging, fresh) != OK:
		return false
	return _promote(fresh)


static func _promote(fresh: String) -> bool:
	# Do not overwrite the previous readable checkpoint with a corrupt primary.
	if not _read(path).is_empty():
		if DirAccess.rename_absolute(path, path + ".previous") != OK:
			return false
	return DirAccess.rename_absolute(fresh, path) == OK


## Consider only published records, in descending recency. The staging file
## may contain a partial or uncommitted write even when its JSON is readable.
static func read() -> Dictionary:
	for place: String in [path + ".new", path, path + ".previous"]:
		var kept := _read(place)
		if not kept.is_empty():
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


static func erase() -> void:
	for place: String in [path, path + ".new", path + ".previous", path + ".writing"]:
		if FileAccess.file_exists(place):
			DirAccess.remove_absolute(place)
