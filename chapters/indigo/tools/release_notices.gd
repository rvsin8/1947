extends SceneTree
## Run with the same engine used to export the game. Keep notices readable
## outside the pack so they are available before the first launch.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("Supply one or more exported build directories.")
		quit(1)
		return
	var lines := PackedStringArray(["Punjab, 1947 — The Crossing", "", "Made with Godot Engine", Engine.get_license_text(), "", "Godot third-party components"])
	for component: Dictionary in Engine.get_copyright_info():
		lines.append("\n" + component.name)
		for part: Dictionary in component.parts:
			lines.append("\n".join(part.copyright))
			lines.append(part.license)
	var licenses := Engine.get_license_info()
	for key: String in licenses:
		lines.append("\n" + key + "\n" + licenses[key])
	for file in DirAccess.get_files_at("res://assets/fonts"):
		if file.ends_with("-OFL.txt"):
			var body := FileAccess.get_file_as_string("res://assets/fonts/" + file)
			if body.is_empty():
				printerr("Missing font notice ", file)
				quit(1)
				return
			lines.append("\n" + file + "\n" + body)
	for folder in args:
		var guide := folder.path_join("HISTORY.txt")
		if DirAccess.copy_absolute(ProjectSettings.globalize_path("res://HISTORY.txt"), ProjectSettings.globalize_path(guide)) != OK:
			printerr("Could not write ", guide)
			quit(1)
			return
		var path := folder.path_join("NOTICES.txt")
		var out := FileAccess.open(path, FileAccess.WRITE)
		if out == null or not out.store_string("\n".join(lines)):
			printerr("Could not write ", path)
			quit(1)
			return
		out.close()
		print("Wrote ", path)
	quit()
