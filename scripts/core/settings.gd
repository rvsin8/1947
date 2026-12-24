extends RefCounted
## What the player has set. Kept in user://settings.cfg, apart from the saved story.

const PATH := "user://settings.cfg"

static var volume := 0.85
static var mouse_speed := 1.0
static var invert_look := false
static var view_angle := 62.0
static var text_size := 1.0
static var steady_view := false
static var ink := false
static var full_screen := false
static var path := PATH


static func load_all() -> void:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return
	volume = clampf(_number(file, "sound", "volume", volume), 0.0, 1.0)
	mouse_speed = clampf(_number(file, "view", "mouse_speed", mouse_speed), 0.2, 3.0)
	invert_look = bool(file.get_value("view", "invert_look", invert_look))
	view_angle = clampf(_number(file, "view", "view_angle", view_angle), 55.0, 85.0)
	steady_view = bool(file.get_value("view", "steady_view", steady_view))
	text_size = clampf(_number(file, "text", "text_size", text_size), 0.8, 1.6)
	ink = bool(file.get_value("view", "ink", ink))
	full_screen = bool(file.get_value("view", "full_screen", full_screen))


static func _number(file: ConfigFile, section: String, key: String, otherwise: float) -> float:
	var v: Variant = file.get_value(section, key, otherwise)
	return float(v) if v is float or v is int else otherwise


static func save_all() -> void:
	var file := ConfigFile.new()
	file.set_value("sound", "volume", volume)
	file.set_value("view", "mouse_speed", mouse_speed)
	file.set_value("view", "invert_look", invert_look)
	file.set_value("view", "view_angle", view_angle)
	file.set_value("view", "steady_view", steady_view)
	file.set_value("view", "ink", ink)
	file.set_value("view", "full_screen", full_screen)
	file.set_value("text", "text_size", text_size)
	file.save(path)


## Puts the settings that concern the whole window into force.
static func apply(window: Window) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(0, volume <= 0.001)
	if DisplayServer.get_name() == "headless" or window == null:
		return
	var wanted := Window.MODE_FULLSCREEN if full_screen else Window.MODE_WINDOWED
	if (window.mode == Window.MODE_FULLSCREEN) != full_screen:
		window.mode = wanted
