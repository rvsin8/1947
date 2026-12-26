extends SceneTree
## Packs an exported browser version, so that it comes through the net as small as it can: the page
## (web/page.html) unpacks the two large files itself, whatever the server does or does not do.
##
##   godot --headless --path . --script res://tools/web_pack.gd -- build/web


func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	var folder := words[0] if words.size() == 1 else "build/web"
	if not folder.is_absolute_path():
		folder = ProjectSettings.globalize_path("res://").path_join(folder)
	var before := 0
	var after := 0
	for file: String in ["index.wasm", "index.pck"]:
		var path := folder.path_join(file)
		var bytes := FileAccess.get_file_as_bytes(path)
		if bytes.is_empty():
			printerr("%s is not there. Export the browser version first." % path)
			quit(1)
			return
		var packed := bytes.compress(FileAccess.COMPRESSION_GZIP)
		var out := FileAccess.open(path + ".gz", FileAccess.WRITE)
		if out == null or not out.store_buffer(packed):
			printerr("Could not write %s.gz" % path)
			quit(1)
			return
		out.close()
		DirAccess.remove_absolute(path)
		before += bytes.size()
		after += packed.size()
	DirAccess.copy_absolute(ProjectSettings.globalize_path("res://web/_headers"), folder.path_join("_headers"))
	DirAccess.copy_absolute(ProjectSettings.globalize_path("res://web/PLAY.txt"), folder.path_join("PLAY.txt"))
	print("Packed: %.1f MB instead of %.1f MB" % [after / 1e6, before / 1e6])
	quit()
