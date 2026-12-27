extends SceneTree
## Bake the original effects for desktop, or compare the checked-in bank
## with a fresh synthesis. Web builds apply their own compression instead.
const Effects := preload("res://scripts/audio/spot_sounds.gd")


func _initialize() -> void:
	var effects := Effects.new()
	var made := effects.make()
	var check := "--check" in OS.get_cmdline_user_args()
	var failed := false
	if not check:
		DirAccess.make_dir_recursive_absolute("res://assets/sounds")
	for id: String in Effects.IDS:
		var path := Effects.READY_MADE % id
		var expected := effects._stream(made[id])
		if not check and ResourceSaver.save(expected, path, ResourceSaver.FLAG_COMPRESS) != OK:
			printerr("Could not save ", path)
			failed = true
			continue
		var actual := ResourceLoader.load(path, "AudioStreamWAV", ResourceLoader.CACHE_MODE_IGNORE) as AudioStreamWAV
		if actual == null or actual.format != expected.format or actual.mix_rate != expected.mix_rate \
				or actual.stereo or actual.loop_mode != expected.loop_mode or actual.data != expected.data:
			printerr("Effect differs from recipe: ", id)
			failed = true
	effects.free()
	if not failed:
		print("Verified %d desktop effects against freshly synthesized PCM" % Effects.IDS.size())
	quit(1 if failed else 0)
