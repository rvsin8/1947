extends RefCounted
## What the player has set. Kept in user://settings.cfg, apart from the saved story.

const Controls := preload("res://scripts/core/controls.gd")

const PATH := "user://settings.cfg"
## The group of all lights that throw shadows.
const SHADOWS := "throws_shadows"
const LIGHTEST := 2
## The layer of what is too small to throw a shadow by lamplight. Cameras see it like all the rest.
const TRIFLES := 1 << 9
## Which share of the window's points, along each side, the world is drawn with. One step for each
## picture, and further ones for a computer that cannot keep up even so.
const SHARES: Array[float] = [1.0, 0.8, 0.62, 0.48]

static var volume := 0.85
static var mouse_speed := 1.0
static var invert_look := false
static var view_angle := 62.0
static var brightness := 1.0
static var text_size := 1.0
static var punjabi := 0
static var steady_view := false
static var tap_listen := false
static var ink := false
static var full_screen := false
## How much work the picture may make: 0 fine, 1 lighter, 2 lightest.
static var picture := 0
## True once the player has set the picture; until then the game may make it lighter by itself.
static var picture_chosen := false
## How many steps the game has gone beyond the lightest picture by itself: the world is then drawn
## with still fewer points.
static var extra := 0
## A temporary allowance measured from completed desktop browser frames.
## Re-test each session. Do not write a fast computer's result into a save.
static var web_detail := 0
const CANVAS_WIDTHS: Array[float] = [640.0, 960.0, 1280.0]
static var path := PATH


static func load_all() -> void:
	web_detail = 0
	var file := ConfigFile.new()
	if file.load(path) != OK:
		picture = _fitting_picture()
		if Controls.hand_held():
			# Telephones are looked at out of doors, too.
			brightness = 1.15
		return
	volume = clampf(_number(file, "sound", "volume", volume), 0.0, 1.0)
	mouse_speed = clampf(_number(file, "view", "mouse_speed", mouse_speed), 0.2, 3.0)
	invert_look = bool(file.get_value("view", "invert_look", invert_look))
	view_angle = clampf(_number(file, "view", "view_angle", view_angle), 55.0, 85.0)
	brightness = clampf(_number(file, "view", "brightness", brightness), 0.7, 1.6)
	tap_listen = bool(file.get_value("controls", "tap_listen", false))
	steady_view = bool(file.get_value("view", "steady_view", steady_view))
	punjabi = clampi(int(_number(file, "text", "punjabi", punjabi)), 0, 3)
	text_size = clampf(_number(file, "text", "text_size", text_size), 0.8, 1.6)
	ink = bool(file.get_value("view", "ink", ink))
	# A browser fills the screen only when it is asked to by a click or a tap, never at the start.
	full_screen = bool(file.get_value("view", "full_screen", full_screen)) and not Controls.in_browser
	picture = clampi(int(_number(file, "view", "picture", picture)), 0, LIGHTEST)
	picture_chosen = bool(file.get_value("view", "picture_chosen", false))
	extra = clampi(int(_number(file, "view", "extra", 0)), 0, SHARES.size())


static func _number(file: ConfigFile, section: String, key: String, otherwise: float) -> float:
	var v: Variant = file.get_value(section, key, otherwise)
	return float(v) if v is float or v is int else otherwise


## What to start with on this computer, until the player says otherwise.
## A Mesa CPU rasterizer pays heavily for each shadow cascade. Keep
## the player's explicit choice of detail even on these machines.
static func software() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	var device := RenderingServer.get_video_adapter_name().to_lower()
	return device.contains("llvmpipe") or device.contains("softpipe") or device.contains("lavapipe") or device.contains("swiftshader")


static func _fitting_picture() -> int:
	if Controls.in_browser or Controls.hand_held() or software():
		return LIGHTEST
	if on_opengl():
		return 1
	# Written as numbers, because the names (RenderingDevice.DEVICE_TYPE_…) do not exist in a browser.
	match RenderingServer.get_video_adapter_type():
		1:  # A chip that shares its memory with the computer.
			return 0 if RenderingServer.get_video_adapter_name().contains("Apple") else 1
		3, 4:  # A virtual one, or none at all.
			return 2
	return 0


## OpenGL starts further up, because it loses the dark tones as soon as the points are fewer than the
## window's. A telephone has few enough to begin with.
static func _share() -> int:
	var start := picture
	if on_opengl():
		start = 1 if picture == LIGHTEST and not Controls.hand_held() else 0
	return mini(start + extra, SHARES.size() - 1)


static func can_go_lighter() -> bool:
	return not picture_chosen and (picture < LIGHTEST or _share() < SHARES.size() - 1)


static func go_lighter() -> void:
	if picture < LIGHTEST:
		picture += 1
	else:
		extra += 1


## OpenGL is what Godot falls back to on computers without Vulkan.
static func on_opengl() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"


static func save_all() -> void:
	var file := ConfigFile.new()
	file.set_value("sound", "volume", volume)
	file.set_value("view", "mouse_speed", mouse_speed)
	file.set_value("view", "invert_look", invert_look)
	file.set_value("view", "view_angle", view_angle)
	file.set_value("view", "brightness", brightness)
	file.set_value("controls", "tap_listen", tap_listen)
	file.set_value("view", "steady_view", steady_view)
	file.set_value("view", "ink", ink)
	file.set_value("view", "full_screen", full_screen)
	file.set_value("view", "picture", picture)
	file.set_value("view", "picture_chosen", picture_chosen)
	file.set_value("view", "extra", extra)
	file.set_value("text", "text_size", text_size)
	file.set_value("text", "punjabi", punjabi)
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
	if not Controls.in_browser:
		window.use_occlusion_culling = true
	window.msaa_3d = [Viewport.MSAA_4X, Viewport.MSAA_2X, Viewport.MSAA_DISABLED][picture]
	# OpenGL knows neither of these two finer tools.
	window.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if picture == 2 and not on_opengl() else Viewport.SCREEN_SPACE_AA_DISABLED
	window.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if picture == 0 or on_opengl() else Viewport.SCALING_3D_MODE_FSR
	apply_render_scale(window)
	if Controls.in_browser:
		window.msaa_3d = Viewport.MSAA_DISABLED
	RenderingServer.global_shader_parameter_set("brightness", brightness)
	RenderingServer.global_shader_parameter_set("lost_darks", 0.027 if on_opengl() and _share() > 0 else 0.0)
	# People have simpler shapes for further away. The lightest picture changes over to them sooner.
	window.mesh_lod_threshold = 3.0 if picture == LIGHTEST else 1.0
	var atlas: int = [4096, 3072, 3072 if Controls.hand_held() else 2048][picture]
	if Controls.in_browser or (software() and picture == LIGHTEST):
		atlas = 1024
	RenderingServer.directional_shadow_atlas_set_size(atlas, true)
	var smooth := RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM if picture == 0 else RenderingServer.SHADOW_QUALITY_SOFT_LOW
	RenderingServer.directional_soft_shadow_filter_set_quality(smooth)
	RenderingServer.positional_soft_shadow_filter_set_quality(smooth)
	for light: Node in window.get_tree().get_nodes_in_group(SHADOWS):
		fit_shadows(light as Light3D)


## Preserve the first-frame budget on phones. Choosing a finer picture
## should sharpen the world too, even on a high-density display.
static func web_scale(size: Vector2i, share: float) -> float:
	var budget := CANVAS_WIDTHS[web_detail]
	if picture_chosen:
		budget = CANVAS_WIDTHS[LIGHTEST - picture]
	elif extra > 0:
		# Even on a large display the safety step must actually reduce pixels.
		budget = maxf(416.0, 640.0 - 112.0 * extra)
	return minf(share, budget / maxi(maxi(size.x, size.y), 1))


## The interface stays at display resolution. Recalculate the 3D budget after rotation.
static func apply_render_scale(window: Window) -> void:
	var scale_3d := SHARES[_share()]
	if Controls.in_browser:
		if web_detail > 0 and not picture_chosen and extra == 0:
			scale_3d = 1.0
		scale_3d = web_scale(window.size, scale_3d)
	window.scaling_3d_scale = scale_3d


## Every light that throws shadows gets them through here and joins the group SHADOWS, so that it
## follows the setting. The coarser filter leaves dots if the edges melt far.
static func fit_shadows(light: Light3D) -> void:
	light.add_to_group(SHADOWS)
	light.shadow_enabled = not Controls.in_browser or light is DirectionalLight3D
	light.shadow_blur = 1.8 if picture == 0 else 1.0
	if light is OmniLight3D:
		# A lamp has all that is near drawn six times, once for every side. See gather.gd.
		light.shadow_caster_mask = ~TRIFLES
	if light is DirectionalLight3D:
		# The sun draws the whole neighbourhood once more for each split.
		var sun := light as DirectionalLight3D
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if picture == 2 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		if picture == 2 and sun.get_meta("moon", false):
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance = [52.0, 44.0, 36.0][picture]
		# The first split holds what is near: with only two, the whole courtyard.
		sun.directional_shadow_split_1 = 0.30 if picture == 2 else 0.13
		if Controls.in_browser or (picture == LIGHTEST and software()):
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			sun.directional_shadow_max_distance = 18.0
			sun.shadow_blur = 0.82
