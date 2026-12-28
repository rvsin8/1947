extends SceneTree
## Pictures of the showroom: each prop in the afternoon light, and its levels of detail side by side.
##   godot --path . --resolution 1600x900 --script res://tests/props/pictures.gd -- /ABSOLUTE/OUT [name ...]

const Showroom := preload("res://tests/props/showroom.gd")

var room: Showroom
var out := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() == "headless" or args.is_empty() or not args[0].is_absolute_path():
		printerr("Run with a display and an absolute output directory.")
		quit(2)
		return
	out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	room = Showroom.new()
	root.add_child(room)
	var wanted: Array = args.slice(1) if args.size() > 1 else Showroom.HOME + Showroom.STATION
	for which: String in wanted:
		for only: int in [0, 1, 2]:
			room.show_prop(which, only)
			await _shot("%s_%d" % [which, only])
	quit()


func _shot(title: String) -> void:
	# The light from all round is worked out anew over a few drawn frames.
	for i in 6:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(title + ".png"))
