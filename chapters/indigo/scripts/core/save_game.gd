extends RefCounted
## One Continue slot. Keep the last readable checkpoint during replacement.
const PARTS := preload("res://scripts/story/script_text.gd").PARTS

const VERSION := 1

static var path := "user://story.json"
static var recovered := false
static var _pending := {}
static var _pending_path := ""


static func temporary() -> bool:
	return path == _pending_path and not _pending.is_empty()


static func retry() -> bool:
	return not temporary() or write(_pending)


static func write(state: Dictionary) -> bool:
	if not PARTS.has(state.get("beat")):
		return false
	recovered = false
	var data := state.duplicate(true)
	data["version"] = VERSION
	# Continue can still use this checkpoint if storage fills up. Keep a snapshot,
	# not references to the live family's changing plans.
	_pending = data
	_pending_path = path
	var staging := path + ".writing"
	var fresh := path + ".new"
	var file := FileAccess.open(staging, FileAccess.WRITE)
	if file == null:
		return false
	var words := JSON.stringify(data, "\t")
	var written := file.store_string(words)
	file.close()
	# Check the bytes after close, before touching either recoverable file.
	if not written or FileAccess.get_file_as_string(staging) != words:
		return false
	# Finish a previous interrupted promotion before reusing its name.
	if not _read(fresh).is_empty() and not _promote(fresh):
		return false
	if DirAccess.rename_absolute(staging, fresh) != OK:
		return false
	if not _promote(fresh):
		return false
	_pending = {}
	return true


static func _promote(fresh: String) -> bool:
	# Never rotate a corrupt primary over the only usable backup.
	if not _read(path).is_empty():
		if DirAccess.rename_absolute(path, path + ".previous") != OK:
			return false
	return DirAccess.rename_absolute(fresh, path) == OK


## Only .new passed the byte check. A .writing file may still be incomplete.
static func read() -> Dictionary:
	recovered = false
	if temporary():
		return _pending.duplicate(true)
	for place: String in [path + ".new", path, path + ".previous"]:
		var kept := _read(place)
		if not kept.is_empty():
			recovered = place == path + ".previous"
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
	if not (version is float or version is int) or version != VERSION or not PARTS.has(data.get("beat")):
		return {}
	return data


static func exists() -> bool:
	return not read().is_empty()


static func erase() -> void:
	recovered = false
	if temporary():
		_pending = {}
	for place: String in [path, path + ".new", path + ".writing", path + ".previous"]:
		if FileAccess.file_exists(place):
			DirAccess.remove_absolute(place)
