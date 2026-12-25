extends RefCounted
## What the player has set. Kept in user://settings.cfg, apart from the saved story.

const PATH := "user://settings.cfg"
## The group of all lights that throw shadows.
const SHADOWS := "throws_shadows"
const LIGHTEST := 2

static var volume := 0.85
static var mouse_speed := 1.0
static var invert_look := false
static var view_angle := 62.0
static var text_size := 1.0
static var steady_view := false
static var ink := false
static var full_screen := false
## How much work the picture may make: 0 fine, 1 lighter, 2 lightest.
static var picture := 0
## True once the player has set the picture; until then the game may make it lighter by itself.
static var picture_chosen := false
static var path := PATH


static func load_all() -> void:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		picture = _fitting_picture()
		return
	volume = clampf(_number(file, "sound", "volume", volume), 0.0, 1.0)
	mouse_speed = clampf(_number(file, "view", "mouse_speed", mouse_speed), 0.2, 3.0)
	invert_look = bool(file.get_value("view", "invert_look", invert_look))
	view_angle = clampf(_number(file, "view", "view_angle", view_angle), 55.0, 85.0)
	steady_view = bool(file.get_value("view", "steady_view", steady_view))
	text_size = clampf(_number(file, "text", "text_size", text_size), 0.8, 1.6)
	ink = bool(file.get_value("view", "ink", ink))
	full_screen = bool(file.get_value("view", "full_screen", full_screen))
	picture = clampi(int(_number(file, "view", "picture", picture)), 0, LIGHTEST)
	picture_chosen = bool(file.get_value("view", "picture_chosen", false))


static func _number(file: ConfigFile, section: String, key: String, otherwise: float) -> float:
	var v: Variant = file.get_value(section, key, otherwise)
	return float(v) if v is float or v is int else otherwise


## What to start with on this computer, until the player says otherwise.
static func _fitting_picture() -> int:
	if _on_opengl():
		return 1
	match RenderingServer.get_video_adapter_type():
		RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU:
			return 0 if RenderingServer.get_video_adapter_name().contains("Apple") else 1
		RenderingDevice.DEVICE_TYPE_CPU, RenderingDevice.DEVICE_TYPE_VIRTUAL_GPU:
			return 2
	return 0


## OpenGL is what Godot falls back to on computers without Vulkan.
static func _on_opengl() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"


static func save_all() -> void:
	var file := ConfigFile.new()
	file.set_value("sound", "volume", volume)
	file.set_value("view", "mouse_speed", mouse_speed)
	file.set_value("view", "invert_look", invert_look)
	file.set_value("view", "view_angle", view_angle)
	file.set_value("view", "steady_view", steady_view)
	file.set_value("view", "ink", ink)
	file.set_value("view", "full_screen", full_screen)
	file.set_value("view", "picture", picture)
	file.set_value("view", "picture_chosen", picture_chosen)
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
	window.msaa_3d = [Viewport.MSAA_4X, Viewport.MSAA_2X, Viewport.MSAA_DISABLED][picture]
	# OpenGL knows neither of these two finer tools.
	window.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if picture == 2 and not _on_opengl() else Viewport.SCREEN_SPACE_AA_DISABLED
	window.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if picture == 0 or _on_opengl() else Viewport.SCALING_3D_MODE_FSR
	window.scaling_3d_scale = [1.0, 0.8, 0.62][picture]
	RenderingServer.directional_shadow_atlas_set_size([4096, 3072, 2048][picture], true)
	var smooth := RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM if picture == 0 else RenderingServer.SHADOW_QUALITY_SOFT_LOW
	RenderingServer.directional_soft_shadow_filter_set_quality(smooth)
	RenderingServer.positional_soft_shadow_filter_set_quality(smooth)
	for light: Node in window.get_tree().get_nodes_in_group(SHADOWS):
		fit_shadows(light as Light3D)


## Every light that throws shadows gets them through here and joins the group SHADOWS, so that it
## follows the setting. The coarser filter leaves dots if the edges melt far.
static func fit_shadows(light: Light3D) -> void:
	light.add_to_group(SHADOWS)
	light.shadow_enabled = true
	light.shadow_blur = 1.8 if picture == 0 else 1.0
	if light is DirectionalLight3D:
		# The sun draws the whole neighbourhood once more for each split.
		var sun := light as DirectionalLight3D
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if picture == 2 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		sun.directional_shadow_max_distance = [52.0, 44.0, 36.0][picture]
		# The first split holds what is near: with only two, the whole courtyard.
		sun.directional_shadow_split_1 = 0.30 if picture == 2 else 0.13
