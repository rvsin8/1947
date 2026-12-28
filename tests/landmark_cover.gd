extends SceneTree
const Save := preload("res://scripts/core/save_game.gd")
const Settings := preload("res://scripts/core/settings.gd")


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	Save.path = "user://visit_test_%d.json" % OS.get_process_id()
	Settings.path = "user://visit_settings_%d.cfg" % OS.get_process_id()
	if not Save.write({"beat": "radio", "sentinel": "keep"}):
		quit(1)
		return
	var before := FileAccess.get_sha256(Save.path)
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	while not current_scene.world_ready:
		await process_frame
	var visits: Array[Button] = []
	for item: Button in current_scene.cover.find_children("*", "Button", true, false):
		if item.text == "Places of refuge":
			visits.append(item)
	if visits.size() != 1:
		finish(false)
		return
	visits[0].pressed.emit()
	for i in 150:
		await process_frame
		if current_scene != null and current_scene.name == "LandmarkReview":
			break
	if current_scene == null or current_scene.name != "LandmarkReview":
		finish(false)
		return
	current_scene.set_menu(true)
	current_scene.find_child("Returntothecover", true, false).pressed.emit()
	await scene_changed
	while not current_scene.world_ready:
		await process_frame
	finish(current_scene.cover.can_continue and FileAccess.get_sha256(Save.path) == before)


func finish(ok: bool) -> void:
	Save.erase()
	if FileAccess.file_exists(Settings.path):
		DirAccess.remove_absolute(Settings.path)
	print("Cover round trip preserves Continue and save contents: ", ok)
	quit(int(not ok))
