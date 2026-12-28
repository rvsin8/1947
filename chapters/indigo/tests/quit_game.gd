extends SceneTree
## Standalone because this checks the actual game exit, including the paused tree.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if change_scene_to_file("res://scenes/main.tscn") != OK:
		quit(1)
		return
	await scene_changed
	if auto_accept_quit or not current_scene.audio.is_ready():
		push_error("The game did not install its close handler or start audio.")
		quit(1)
		return
	for i in 60:
		await process_frame
	if "menu" in OS.get_cmdline_user_args():
		current_scene.cover._leave(current_scene.cover.quitted)
	else:
		paused = true
		root.close_requested.emit()
	# A failed close should fail the test rather than leave a process running.
	var deadline := Time.get_ticks_msec() + 10000
	while Time.get_ticks_msec() < deadline:
		await process_frame
	push_error("The game did not close.")
	quit(1)
