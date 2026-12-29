extends SceneTree
## Makes a lighter copy of the project for the browser version, which has to come through the net and
## to fit into the memory of a telephone: smaller pictures, and sounds that are ready-made. The project
## itself stays as it is. See "The browser version" in README.md.
##
##   godot --headless --path . --script res://tools/web_copy.gd -- build/web_copy

const ProceduralAudio := preload("res://scripts/audio/procedural_audio.gd")
const SpotSounds := preload("res://scripts/audio/spot_sounds.gd")

const LEFT_OUT: Array[String] = [".git", ".godot", ".github", ".vscode", "build", "docs", "tests", "tools", "archive", "festival", "chapters"]
## Replace the full set of light volumes with just the two numbers a point that save_sky() writes below. Of the cast a
## browser gets the compact figures only (scripts/cast/figure.gd), with a head's colours and the prints: not the full
## ones, their .blend files, their pores, or the weaves that nobody sees on a telephone.
const NOT_FOR_BROWSERS: Array[String] = ["res://assets/light", "res://assets/cast/source", "res://scenes/cast_preview.tscn", "res://scripts/cast/preview.gd"]
const FULL_CAST: Array[String] = ["res://assets/cast/textures/*_normal.*", "res://assets/cast/textures/*_orm.*", "res://assets/cast/textures/comb.*",
		"res://assets/cast/textures/khaddar.*", "res://assets/cast/textures/mulmul.*", "res://assets/cast/textures/lash.*"]
## Not pictures but numbers (depth, movement, chance): the smallest change would tear what they shape.
const EXACT: Array[String] = ["*/depth*.png", "*/motion.png", "*_map.png", "*_drift.png", "*/noise.png"]
## The longest side a picture may have, and how closely it keeps to the original (0..1). The first line
## that fits counts.
const PICTURES: Array = [
	["assets/cover/mark*", 512, 0.90],
	["assets/cover/*", 2048, 0.86],
	["assets/handkerchief/*", 900, 0.88],
	["assets/textures/map/*", 2048, 0.84],
	["assets/cast/textures/*", 512, 0.86],
	# Of the figures from before the cast only sizes and places are still used. Nobody sees their skin or cloth, but for the two
	# pictures that world/detail/looks.gd borrows.
	["assets/textures/people/dots.*", 512, 0.86],
	["assets/textures/people/cotton_normal.*", 512, 0.88],
	["assets/textures/people/*", 32, 0.80],
	["assets/textures/materials/*_normal.*", 512, 0.88],
	["assets/textures/materials/*", 1024, 0.84],
	["assets/textures/detail/*_normal.*", 512, 0.90],
	["assets/textures/detail/*", 1024, 0.88],
]

var _target := ""
var _pictures := 0


func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	if words.size() != 1:
		printerr("Name the folder for the copy, for example: -- build/web_copy")
		quit(1)
		return
	_target = words[0] if words[0].is_absolute_path() else ProjectSettings.globalize_path("res://").path_join(words[0])
	if DirAccess.dir_exists_absolute(_target) and not FileAccess.file_exists(_target.path_join("project.godot")) \
			and not DirAccess.get_files_at(_target).is_empty():
		printerr("%s holds something else. Nothing was written." % _target)
		quit(1)
		return
	_copy("res://", _target)
	# Godot is not to take what lies beside the copy, and the exported page, for a part of the project.
	var beside := _target.get_base_dir()
	if beside.begins_with(ProjectSettings.globalize_path("res://")) and beside.path_join("") != ProjectSettings.globalize_path("res://"):
		_write(beside.path_join(".gdignore"), PackedByteArray())
	var Sky := preload("res://scripts/world/lane_light.gd")
	if not Sky.save_sky(_target.path_join("assets/light")):
		printerr("Could not prepare the quarter's sky field")
		quit(1)
		return
	_make_sounds()
	print("Copied to %s: %d pictures made lighter, %d sounds made." % [_target, _pictures, ProceduralAudio.PARTS.size() + SpotSounds.IDS.size()])
	quit()


func _copy(from: String, to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	for file in DirAccess.get_files_at(from):
		if _stays_here(from, file):
			continue
		var bytes := FileAccess.get_file_as_bytes(from.path_join(file))
		if file.ends_with(".import"):
			bytes = _lighter(from.path_join(file).trim_prefix("res://"), bytes.get_string_from_utf8()).to_utf8_buffer()
		_write(to.path_join(file), bytes)
	for folder in DirAccess.get_directories_at(from):
		if not (from == "res://" and folder in LEFT_OUT) and not from.path_join(folder) in NOT_FOR_BROWSERS:
			_copy(from.path_join(folder), to.path_join(folder))


func _stays_here(from: String, file: String) -> bool:
	var path := from.path_join(file)
	return path in NOT_FOR_BROWSERS or (from == "res://assets/cast" and file.contains(".glb")) or FULL_CAST.any(func(kind: String) -> bool: return path.match(kind))


func _write(path: String, bytes: PackedByteArray) -> void:
	var out := FileAccess.open(path, FileAccess.WRITE)
	if out == null or not out.store_buffer(bytes):
		printerr("Could not write %s" % path)
		quit(1)


## How a picture is to be read into the game, with a limit to its size.
func _lighter(path: String, words: String) -> String:
	var picture := path.trim_suffix(".import")
	if not words.contains("importer=\"texture\"") or EXACT.any(func(kind: String) -> bool: return picture.match(kind)):
		return words
	for rule: Array in PICTURES:
		if picture.match(rule[0]):
			_pictures += 1
			for change: Array in [["process/size_limit", str(rule[1])], ["compress/mode", "1"], ["compress/lossy_quality", str(rule[2])]]:
				words = RegEx.create_from_string("(?m)^%s=.*$" % change[0]).sub(words, "%s=%s" % change)
			return words
	return words


# ---------------------------------------------------------------- sounds

func _make_sounds() -> void:
	DirAccess.make_dir_recursive_absolute(_target.path_join("assets/sounds"))
	var air := ProceduralAudio.new()
	for part: String in ProceduralAudio.PARTS:
		var length: float = ProceduralAudio.PARTS[part][0]
		var melt: float = ProceduralAudio.PARTS[part][1]
		var clear := air.part_alone(part, length + melt)
		var dull := air.part_alone(part, length + melt, true)
		var stream := _pressed(_round(clear, melt), true)
		stream.set_meta("dulled", _strength(dull) / maxf(_strength(clear), 0.000001))
		_keep(stream, "air_" + part)
	air.free()
	var spots := SpotSounds.new()
	var made := spots.make()
	for id: String in made:
		_keep(_pressed(made[id], false), id)
	spots.free()


## Bends a sound into a ring: its last part melts into the first.
func _round(sound: PackedFloat32Array, melt: float) -> PackedFloat32Array:
	var n := roundi(melt * ProceduralAudio.MIX_RATE)
	var out := sound.slice(0, sound.size() - n)
	for i in n:
		var u := (i + 0.5) / n
		out[i] = sound[i] * sqrt(u) + sound[out.size() + i] * sqrt(1.0 - u)
	return out


func _strength(sound: PackedFloat32Array) -> float:
	var sum := 0.0
	for v in sound:
		sum += v * v
	return sqrt(sum / sound.size())


## As a WAV file in memory, which Godot then packs to a fifth.
func _pressed(sound: PackedFloat32Array, loops: bool) -> AudioStreamWAV:
	var rate := roundi(ProceduralAudio.MIX_RATE)
	var wav := StreamPeerBuffer.new()
	wav.put_data("RIFF".to_ascii_buffer())
	wav.put_u32(36 + sound.size() * 2)
	wav.put_data("WAVEfmt ".to_ascii_buffer())
	wav.put_u32(16)
	for v: int in [1, 1]:
		wav.put_u16(v)
	wav.put_u32(rate)
	wav.put_u32(rate * 2)
	for v: int in [2, 16]:
		wav.put_u16(v)
	wav.put_data("data".to_ascii_buffer())
	wav.put_u32(sound.size() * 2)
	for v in sound:
		wav.put_16(roundi(clampf(v, -1.0, 1.0) * 32000.0))
	return AudioStreamWAV.load_from_buffer(wav.data_array, {
		"compress/mode": 2, "edit/loop_mode": 2 if loops else 1, "edit/loop_begin": 0, "edit/loop_end": -1,
	})


func _keep(stream: AudioStreamWAV, id: String) -> void:
	var trouble := ResourceSaver.save(stream, _target.path_join("assets/sounds/%s.res" % id), ResourceSaver.FLAG_COMPRESS)
	if trouble != OK:
		printerr("Could not keep the sound %s: %s" % [id, error_string(trouble)])
		quit(1)
