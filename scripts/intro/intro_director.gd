extends Node
## Phase 1 cinematic intro (about 86 s, skippable with Space / Enter / Esc).
## The whole timeline is a pure function of the clock `t`, so it is deterministic,
## skippable, and testable headless via advance(dt).

signal finished

const AssetFactory := preload("res://scripts/core/asset_factory.gd")
const LahoreStage := preload("res://scripts/intro/lahore_stage.gd")
const MapPainting := preload("res://scripts/intro/map_painting.gd")
const RooftopsView := preload("res://scripts/intro/rooftops_view.gd")
const CaptionDisplay := preload("res://scripts/core/caption_display.gd")
const ProceduralAudio := preload("res://scripts/audio/procedural_audio.gd")
const PaintPost: Shader = preload("res://shaders/paint_post.gdshader")

const TOTAL := 86.0
const CHILD_EYE_HEIGHT := 1.40
const CHILD_POS := Vector3(1.0, CHILD_EYE_HEIGHT, 1.8)
const FADE := 0.8

const MAP_FADE_START := 37.0
const MAP_FADE_END := 40.0
const BRUSH_START := 24.0
# The rooftops shot: when it starts running (under the map) and its dissolve into the courtyard.
const ROOFS_START := 36.5
const ROOFS_FADE_START := 56.6
const ROOFS_FADE_END := 59.2
const TITLE_START := 76.0
const TITLE_END := 83.5

# [start, end, text]. Wording follows the project brief; no quotes or invented facts.
const CAPTIONS: Array = [
	[3.0, 10.0, "1947. After nearly two centuries, British rule is ending."],
	[12.5, 21.5, "June 3: a plan is announced to divide the country in two, India and Pakistan."],
	[25.0, 32.5, "Punjab will be split. No one knows where."],
	[40.0, 47.5, "Since spring, violence has torn through neighborhoods."],
	[48.0, 56.5, "In July, lawyers argue over the line."],
]

# [t, closure 0..1]: eyelids close, stay shut, then open in two tries.
const LID_KEYS: Array = [
	[68.0, 0.0], [70.5, 1.0], [72.0, 1.0], [73.0, 0.55], [73.6, 0.8], [75.6, 0.0],
]

var autoplay := true
var with_audio := true
var clock := 0.0
var is_finished := false

var stage: LahoreStage
var camera: Camera3D
var map: Control
var rooftops: RooftopsView
var captions: Control
var audio: ProceduralAudio

var _roofs_layer: CanvasLayer
var _map_layer: CanvasLayer
var _post_layer: CanvasLayer
var _ui_layer: CanvasLayer
var _black: ColorRect
var _dim: ColorRect
var _post: ColorRect
var _lid_top: Polygon2D
var _lid_bottom: Polygon2D
var _lid_top_soft: Polygon2D
var _lid_bottom_soft: Polygon2D
var _title: Label
var _subtitle: Label
var _skip_hint: Label
var _yaw := 0.0
var _pitch := 0.0
var _started := false


func start() -> void:
	if _started:
		return
	_started = true
	_build()
	_apply(0.0)
	set_process(autoplay)


func _build() -> void:
	stage = LahoreStage.new()
	stage.name = "Stage"
	add_child(stage)
	stage.build()

	camera = Camera3D.new()
	camera.name = "IntroCamera"
	camera.fov = 62.0
	camera.near = 0.05
	camera.far = 300.0
	add_child(camera)
	camera.current = true

	_roofs_layer = CanvasLayer.new()
	_roofs_layer.layer = 0
	add_child(_roofs_layer)
	rooftops = RooftopsView.new()
	rooftops.name = "Rooftops"
	_roofs_layer.add_child(rooftops)

	_map_layer = CanvasLayer.new()
	_map_layer.layer = 1
	add_child(_map_layer)
	map = MapPainting.new()
	map.name = "Map"
	_map_layer.add_child(map)

	_post_layer = CanvasLayer.new()
	_post_layer.layer = 2
	add_child(_post_layer)
	_post = ColorRect.new()
	_post.name = "PaintPost"
	_post.set_anchors_preset(Control.PRESET_FULL_RECT)
	_post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pm := ShaderMaterial.new()
	pm.shader = PaintPost
	_post.material = pm
	_post_layer.add_child(_post)

	_ui_layer = CanvasLayer.new()
	_ui_layer.layer = 3
	add_child(_ui_layer)

	_dim = _full_rect(Color(0.04, 0.03, 0.07, 0.0))
	_ui_layer.add_child(_dim)

	_lid_top_soft = _lid_poly(Color(0.05, 0.02, 0.03, 0.45))
	_lid_bottom_soft = _lid_poly(Color(0.05, 0.02, 0.03, 0.45))
	_lid_top = _lid_poly(Color(0.045, 0.025, 0.03, 1.0))
	_lid_bottom = _lid_poly(Color(0.045, 0.025, 0.03, 1.0))

	captions = CaptionDisplay.new()
	captions.name = "Captions"
	_ui_layer.add_child(captions)

	_title = _make_label("PUNJAB, 1947", 78, 0.34)
	_subtitle = _make_label("The Crossing", 44, 0.5)
	_skip_hint = Label.new()
	_skip_hint.text = "Space / Enter / Esc: skip"
	_skip_hint.add_theme_font_size_override("font_size", 16)
	_skip_hint.add_theme_color_override("font_color", Color(0.95, 0.9, 0.8, 0.55))
	_skip_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_skip_hint.offset_left = -260.0
	_skip_hint.offset_top = -34.0
	_skip_hint.offset_right = -14.0
	_ui_layer.add_child(_skip_hint)

	_black = _full_rect(Color(0, 0, 0, 1))
	_ui_layer.add_child(_black)

	if with_audio:
		audio = ProceduralAudio.new()
		audio.name = "Audio"
		add_child(audio)


func _full_rect(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _lid_poly(c: Color) -> Polygon2D:
	var p := Polygon2D.new()
	p.color = c
	_ui_layer.add_child(p)
	return p


func _make_label(text: String, font_size: int, top_anchor: float) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.anchor_top = top_anchor
	l.anchor_bottom = top_anchor + 0.15
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color(0.97, 0.88, 0.68))
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.1))
	l.add_theme_constant_override("outline_size", 10)
	l.modulate.a = 0.0
	_ui_layer.add_child(l)
	return l


func _process(delta: float) -> void:
	advance(delta)


func advance(dt: float) -> void:
	if is_finished or not _started:
		return
	clock = minf(clock + dt, TOTAL)
	_apply(clock)
	if clock >= TOTAL:
		_finish()


func skip() -> void:
	if is_finished or not _started:
		return
	clock = TOTAL
	_apply(TOTAL)
	_finish()


func _finish() -> void:
	is_finished = true
	set_process(false)
	_black.color.a = 0.0
	_skip_hint.visible = false
	_map_layer.visible = false
	rooftops.show_at(0.0, 0.0, 0.0)
	_set_lids(0.0)
	_place_child_camera(0.0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	finished.emit()


func _input(event: InputEvent) -> void:
	if is_finished or not _started:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
			skip()
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	# Control after the intro: look around only (movement arrives in Phase 2).
	if not is_finished or camera == null:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_yaw -= event.relative.x * 0.0025
		_pitch = clampf(_pitch - event.relative.y * 0.0025, -1.2, 1.2)
		_apply_look()


func _apply_look() -> void:
	camera.rotation = Vector3(_pitch, _yaw, 0.0)


# ---------------------------------------------------------------- timeline

func _apply(t: float) -> void:
	_apply_map(t)
	_apply_rooftops(t)
	_apply_camera(t)
	_apply_captions(t)
	_apply_overlays(t)
	_apply_audio(t)


func _ease(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


func _seg(t: float, a: float, b: float) -> float:
	return _ease(inverse_lerp(a, b, t))


func _apply_map(t: float) -> void:
	var m := map as MapPainting
	var center := Vector2(80.0, 22.0)
	var zoom := 0.52
	# 0-12 s: whole subcontinent, slow push.
	var u1 := _seg(t, 0.0, 12.0)
	center = Vector2(80.0, 22.0).lerp(Vector2(79.0, 24.0), u1)
	zoom = lerpf(0.52, 0.60, u1)
	# 12-22 s: drift toward the north-west.
	var u2 := _seg(t, 12.0, 22.0)
	center = center.lerp(Vector2(77.0, 26.0), u2)
	zoom = lerpf(zoom, 0.78, u2)
	# 22-31 s: settle on Punjab.
	var u3 := _seg(t, 22.0, 31.0)
	center = center.lerp(Vector2(74.2, 31.4), u3)
	zoom = lerpf(zoom, 3.2, u3)
	zoom += _seg(t, 31.0, 38.0) * 0.15
	m.view_center = center
	m.zoom = zoom
	m.lettering["title"] = _seg(t, 1.5, 4.0) * (1.0 - _seg(t, 19.0, 22.5))
	m.lettering["places"] = _seg(t, 1.5, 4.0) * (1.0 - _seg(t, 20.0, 23.0))
	# June 3: the plan. Punjab is painted in two halves with a red line between them.
	m.divided_spread = _seg(t, 12.2, 14.9)
	m.line_drawn = _seg(t, 12.6, 14.9)
	m.lettering["divided"] = _seg(t, 13.2, 14.8) * (1.0 - _seg(t, 21.2, 23.4))
	m.lettering["cities"] = _seg(t, 13.2, 14.8) * (1.0 - _seg(t, 22.5, 24.0))
	# Then it washes out to one undivided province: no one knows where the line will fall.
	m.divided_strength = 1.0 - _seg(t, 21.8, 25.0)
	m.line_strength = 1.0 - _seg(t, 21.8, 24.4)
	m.whole_spread = _seg(t, 21.8, 28.0)
	m.whole_strength = 1.0
	m.lettering["whole"] = _seg(t, 25.5, 28.0)
	m.brush_t = t - BRUSH_START if t >= BRUSH_START and t <= BRUSH_START + m.brush_duration() + 3.0 else -1.0
	var fade := 1.0 - _seg(t, MAP_FADE_START, MAP_FADE_END)
	m.modulate.a = fade
	_map_layer.visible = fade > 0.001


func _apply_rooftops(t: float) -> void:
	var opacity := 0.0 if t < ROOFS_START else 1.0 - _seg(t, ROOFS_FADE_START, ROOFS_FADE_END)
	# Holds on the picture while the map clears, then glides until the dissolve is over.
	rooftops.show_at(t - ROOFS_START, _seg(t, 38.5, ROOFS_FADE_END + 1.0), opacity)


func _apply_camera(t: float) -> void:
	if t < 68.0 + 2.5:
		var pos: Vector3
		var look: Vector3
		if t < 58.0:
			var u := _seg(t, 38.0, 58.0)
			pos = Vector3(-26, 9.0, 26).lerp(Vector3(-4, 8.5, 12), u)
			look = Vector3(0, 6.0, -10).lerp(Vector3(0, 5.5, -14), u)
		elif t < 64.0:
			var u := _seg(t, 58.0, 64.0)
			pos = Vector3(-4, 8.5, 12).lerp(Vector3(0.5, 6.5, 3.0), u)
			look = Vector3(0, 5.5, -14).lerp(Vector3(2.0, 3.0, 0.0), u)
		else:
			var u := _seg(t, 64.0, 70.5)
			pos = Vector3(0.5, 6.5, 3.0).lerp(Vector3(1.3, 2.4, 1.6), u)
			look = Vector3(2.0, 3.0, 0.0).lerp(stage.radio_pos, u)
		camera.position = pos
		camera.look_at(look, Vector3.UP)
	else:
		_place_child_camera(t)


func _place_child_camera(t: float) -> void:
	camera.position = CHILD_POS + Vector3(0, sin(t * 1.3) * 0.006, 0)
	if is_finished:
		return
	camera.look_at(stage.radio_pos + Vector3(0, 0.2, 0), Vector3.UP)
	_yaw = camera.rotation.y
	_pitch = camera.rotation.x


func _apply_captions(t: float) -> void:
	for c in CAPTIONS:
		if t >= c[0] and t <= c[1]:
			var a := minf(inverse_lerp(float(c[0]), float(c[0]) + FADE, t), inverse_lerp(float(c[1]), float(c[1]) - FADE, t))
			(captions as CaptionDisplay).show_caption(c[2], a)
			return
	(captions as CaptionDisplay).clear_caption()


func caption_at(t: float) -> String:
	for c in CAPTIONS:
		if t >= c[0] and t <= c[1]:
			return c[2]
	return ""


func lid_closure(t: float) -> float:
	if t <= LID_KEYS[0][0]:
		return 0.0
	for i in range(LID_KEYS.size() - 1):
		var a: Array = LID_KEYS[i]
		var b: Array = LID_KEYS[i + 1]
		if t <= b[0]:
			return lerpf(float(a[1]), float(b[1]), _seg(t, a[0], b[0]))
	return 0.0


func _apply_overlays(t: float) -> void:
	_black.color.a = 1.0 - _seg(t, 0.0, 2.5)
	_set_lids(lid_closure(t))
	# The rooftop picture carries its own light, so the paper grain and dark corners ease off for it.
	var roofs := _seg(t, MAP_FADE_START, MAP_FADE_END) * (1.0 - _seg(t, ROOFS_FADE_START, ROOFS_FADE_END))
	var finish := _post.material as ShaderMaterial
	finish.set_shader_parameter("vignette", lerpf(lerpf(0.20, 0.32, _seg(t, 50.0, 60.0)), 0.04, roofs))
	finish.set_shader_parameter("grain", lerpf(0.030, 0.012, roofs))
	var title_a := _seg(t, TITLE_START, TITLE_START + 1.4) * (1.0 - _seg(t, TITLE_END, TOTAL - 0.5))
	_title.modulate.a = title_a
	_subtitle.modulate.a = _seg(t, TITLE_START + 0.8, TITLE_START + 2.4) * (1.0 - _seg(t, TITLE_END, TOTAL - 0.5))
	_dim.color.a = 0.55 * title_a
	_skip_hint.modulate.a = 1.0 - _seg(t, 8.0, 10.0) * 0.5


func _set_lids(c: float) -> void:
	var vp := get_viewport().get_visible_rect().size
	var w := vp.x
	var h := vp.y
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	var top_soft := PackedVector2Array()
	var bottom_soft := PackedVector2Array()
	if c <= 0.001:
		_lid_top.polygon = top
		_lid_bottom.polygon = bottom
		_lid_top_soft.polygon = top_soft
		_lid_bottom_soft.polygon = bottom_soft
		return
	# The opening is an almond: the lids meet at the sides first and at the centre last, at c = 1.
	var steps := 32
	top.append(Vector2(0, 0))
	top.append(Vector2(w, 0))
	bottom.append(Vector2(0, h))
	bottom.append(Vector2(w, h))
	top_soft.append(Vector2(0, 0))
	top_soft.append(Vector2(w, 0))
	bottom_soft.append(Vector2(0, h))
	bottom_soft.append(Vector2(w, h))
	for i in range(steps, -1, -1):
		var u := float(i) / steps
		var side := pow(2.0 * u - 1.0, 2.0)  # 0 at the centre, 1 at the sides.
		var x := u * w
		var y := h * 0.5 * minf(c * (1.0 + 0.6 * side), 1.0)
		top.append(Vector2(x, y))
		bottom.append(Vector2(x, h - y))
		var soft := 26.0 * c
		top_soft.append(Vector2(x, y + soft))
		bottom_soft.append(Vector2(x, h - y - soft))
	_lid_top.polygon = top
	_lid_bottom.polygon = bottom
	_lid_top_soft.polygon = top_soft
	_lid_bottom_soft.polygon = bottom_soft


func _apply_audio(t: float) -> void:
	if audio == null:
		return
	var brush_active := t >= BRUSH_START and t <= BRUSH_START + (map as MapPainting).brush_duration()
	var a := audio
	a.master = _seg(t, 0.0, 3.0)
	a.breeze = 0.22 + 0.5 * _seg(t, 36.0, 44.0) - 0.15 * _seg(t, 64.0, 70.0)
	a.city_hum = 0.65 * _seg(t, 34.0, 44.0)
	a.brush = 0.7 if brush_active else 0.0
	a.radio = 0.9 * _seg(t, 60.0, 66.0) * (1.0 - 0.7 * _seg(t, 78.0, TOTAL))
	a.heartbeat = 0.8 * _seg(t, 67.0, 70.0) * (1.0 - _seg(t, 72.0, 80.0))
	var closed := lid_closure(t)
	a.muffle = clampf(closed, 0.0, 1.0)
