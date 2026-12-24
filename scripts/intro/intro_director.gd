extends Node
## Phase 1 cinematic intro (90 s, skippable with Space / Enter / Esc).
## The whole timeline is a pure function of the clock `t`, so it is deterministic,
## skippable, and testable headless via advance(dt).

signal finished

const AssetFactory := preload("res://scripts/core/asset_factory.gd")
const LahoreStage := preload("res://scripts/intro/lahore_stage.gd")
const MapPainting := preload("res://scripts/intro/map_painting.gd")
const RooftopsView := preload("res://scripts/intro/rooftops_view.gd")
const StoryFrames := preload("res://scripts/intro/story_frames.gd")
const CaptionDisplay := preload("res://scripts/core/caption_display.gd")
const ProceduralAudio := preload("res://scripts/audio/procedural_audio.gd")
const PaintPost: Shader = preload("res://shaders/paint_post.gdshader")
const Lettering := preload("res://scripts/core/lettering.gd")

const TOTAL := 90.0
const CHILD_EYE_HEIGHT := 1.40
const CHILD_POS := Vector3(1.0, CHILD_EYE_HEIGHT, 1.8)
const FADE := 0.8

# The map moves to its own clock, which runs this much faster than the intro's.
const MAP_PACE := 1.28
const BRUSH_START := 24.0  # On the map's clock.
# The split screen of painted scenes opens over the map, first the upper half, then the lower (its
# timing is in story_frames.gd). Punjab slides down into the lower half to make room.
const STORY_START := 28.6
const STORY_FADE_START := 52.2
const STORY_FADE_END := 53.8
# The rooftops shot: when it starts running (under the split screen) and its dissolve into the courtyard.
const ROOFS_START := 51.9
const ROOFS_FADE_START := 64.0
const ROOFS_FADE_END := 66.5
# The way down from the roofs into the courtyard, flown as one smooth curve: time, position,
# [yaw, pitch] in degrees, field of view. The first key looks out as the rooftops picture does,
# with the horizon at the same height, so the dissolve joins up.
const COURT_KEYS: Array = [
	[61.5, Vector3(-1.75, 7.65, 12.3), Vector2(0.0, -4.9), 55.0],
	[65.9, Vector3(-1.25, 7.35, 10.4), Vector2(0.0, -6.5), 55.0],
	[69.7, Vector3(0.0, 6.15, 6.6), Vector2(-13.0, -26.0), 56.5],
	[73.5, Vector3(0.95, 3.9, 3.5), Vector2(-41.0, -30.0), 60.0],
	[77.2, Vector3(1.2, 2.3, 2.1), Vector2(-49.9, -13.5), 62.0],
	[81.0, Vector3(1.2, 1.5, 1.9), Vector2(-51.0, -2.0), 62.0],
]
# While the eyes are shut the sky turns, so that the tallest smoke stands over the child's wall.
const CHILD_SKY_TURN := 54.0
const TITLE_START := 82.3
const TITLE_END := 88.0

## Which caption box a line belongs to: the whole screen's, or one half of the split screen.
enum { SCREEN, UPPER, LOWER }

# [start, end, box, speaker, text]. The narrator's wording follows the project brief and its reference
# pictures. A named person is only ever given words on record: see data/historical_claims.json.
const CAPTIONS: Array = [
	[2.4, 8.0, SCREEN, "Narrator", "1947. After nearly two centuries, British rule is ending."],
	[9.8, 16.9, SCREEN, "Narrator", "June 3: a plan is announced to divide the country in two, India and Pakistan."],
	[19.4, 25.6, SCREEN, "Narrator", "Punjab will be split. No one knows where."],
	[31.0, 41.6, UPPER, "Mountbatten", "…the only alternative to coercion is partition."],
	[36.0, 47.0, LOWER, "Narrator", "A migration of millions begins across the newly drawn borders, leaving ancestral homes behind."],
	[42.2, 53.0, UPPER, "Narrator", "Overcrowded trains became the desperate lifeline for families crossing the new borders."],
	[47.4, 53.0, LOWER, "Narrator", "For millions of others, the migration was an arduous trek on foot and bullock carts."],
	[54.4, 59.0, SCREEN, "Narrator", "Since spring, violence has torn through neighborhoods."],
	[59.6, 63.9, SCREEN, "Narrator", "In July, lawyers argue over the line."],
]
const LAHORE_PLATE := "JULY 1947 — LAHORE"

# [t, closure 0..1]: eyelids close, stay shut, then open in two tries.
const LID_KEYS: Array = [
	[74.9, 0.0], [77.2, 1.0], [78.6, 1.0], [79.5, 0.55], [80.1, 0.8], [82.0, 0.0],
]

var autoplay := true
var with_audio := true
var clock := 0.0
var is_finished := false

var stage: LahoreStage
var camera: Camera3D
var map: Control
var story: StoryFrames
var rooftops: RooftopsView
var captions: CaptionDisplay
var audio: ProceduralAudio

var _roofs_layer: CanvasLayer
var _story_layer: CanvasLayer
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
var _lahore_plate: PanelContainer
var _skip_hint: Label
var _yaw := 0.0
var _pitch := 0.0
var _built := false
var _warming := false
var _started := false


## Builds everything and waits on the first frame. start() does this too if it has not been done.
func prepare() -> void:
	if _built:
		return
	_built = true
	_build()
	_apply(0.0)
	set_process(false)
	# Draw the courtyard once behind the black opening, so that its shaders are ready when it is needed.
	_warming = true
	_show_stage(true)
	await RenderingServer.frame_post_draw
	_warming = false
	if is_inside_tree():
		_show_stage(is_finished or _stage_needed(clock))


func start() -> void:
	if _started:
		return
	prepare()
	_started = true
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

	_story_layer = CanvasLayer.new()
	_story_layer.layer = 2
	add_child(_story_layer)
	story = StoryFrames.new()
	story.name = "StoryFrames"
	_story_layer.add_child(story)

	_map_layer = CanvasLayer.new()
	_map_layer.layer = 1
	add_child(_map_layer)
	map = MapPainting.new()
	map.name = "Map"
	_map_layer.add_child(map)

	_post_layer = CanvasLayer.new()
	_post_layer.layer = 3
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
	_ui_layer.layer = 4
	add_child(_ui_layer)

	_dim = _full_rect(Color(0.04, 0.03, 0.07, 0.0))
	_ui_layer.add_child(_dim)

	_lid_top_soft = _lid_poly(Color(0.05, 0.02, 0.03, 0.45))
	_lid_bottom_soft = _lid_poly(Color(0.05, 0.02, 0.03, 0.45))
	_lid_top = _lid_poly(Color(0.045, 0.025, 0.03, 1.0))
	_lid_bottom = _lid_poly(Color(0.045, 0.025, 0.03, 1.0))

	_lahore_plate = Lettering.plate(LAHORE_PLATE)
	_lahore_plate.position.y = 16.0
	_ui_layer.add_child(_lahore_plate)

	captions = CaptionDisplay.new()
	captions.name = "Captions"
	_ui_layer.add_child(captions)

	_title = _make_title("PUNJAB, 1947", 92, 0.33, 9)
	_subtitle = _make_title("The Crossing", 48, 0.5, 3)
	_skip_hint = Lettering.hint("Space / Enter / Esc: skip")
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


func _make_title(text: String, font_size: int, top_anchor: float, spacing: int) -> Label:
	var l := Lettering.label(text, Lettering.serif(560, spacing), font_size, Color(0.97, 0.88, 0.68), 9)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.anchor_top = top_anchor
	l.anchor_bottom = top_anchor + 0.15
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
	story.show_at(0.0, 0.0)
	rooftops.show_at(0.0, 0.0, 0.0)
	_set_lids(0.0)
	_show_stage(true)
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
	_apply_story(t)
	_apply_rooftops(t)
	_apply_camera(t)
	_apply_captions(t)
	_apply_overlays(t)
	_apply_audio(t)
	if not _warming:
		_show_stage(_stage_needed(t))


## The courtyard is far heavier to draw than the paintings, so it is drawn only from just before the
## rooftops picture starts to dissolve into it.
func _stage_needed(t: float) -> bool:
	return t >= ROOFS_FADE_START - 0.25


func _show_stage(on: bool) -> void:
	get_viewport().disable_3d = not on


func _ease(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


func _seg(t: float, a: float, b: float) -> float:
	return _ease(inverse_lerp(a, b, t))


func _apply_map(now: float) -> void:
	var t := now * MAP_PACE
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
	center.y += 1.72 * _seg(now, STORY_START - 0.6, STORY_START + 2.4)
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
	_map_layer.visible = not StoryFrames.covers_at(now)


func _apply_story(t: float) -> void:
	story.show_at(t, 0.0 if t < STORY_START else 1.0 - _seg(t, STORY_FADE_START, STORY_FADE_END))


func _apply_rooftops(t: float) -> void:
	var opacity := 0.0 if t < ROOFS_START else 1.0 - _seg(t, ROOFS_FADE_START, ROOFS_FADE_END)
	# Holds on the picture while the split screen clears, then glides until the dissolve is over.
	rooftops.show_at(t - ROOFS_START, _seg(t, STORY_FADE_START + 0.6, ROOFS_FADE_END + 1.0), opacity)
	var out := _seg(t, STORY_FADE_END - 0.4, STORY_FADE_END + 0.5) * (1.0 - _seg(t, ROOFS_FADE_START - 0.6, ROOFS_FADE_START + 0.4))
	_lahore_plate.visible = out > 0.0
	_lahore_plate.position.x = (out - 1.0) * (_lahore_plate.size.x + 8.0)
	# The courtyard stands under the same smoke, at the same moment of its drift.
	stage.smoke_clock = maxf(t - ROOFS_START, 0.0)


func _apply_camera(t: float) -> void:
	# Behind closed eyelids the view changes over to the child's.
	if t >= LID_KEYS[1][0]:
		_place_child_camera(t)
		return
	stage.sky_turn = 0.0
	var last := COURT_KEYS.size() - 1
	var i := 0
	while i < last - 1 and t > COURT_KEYS[i + 1][0]:
		i += 1
	var before: Array = COURT_KEYS[maxi(i - 1, 0)]
	var a: Array = COURT_KEYS[i]
	var b: Array = COURT_KEYS[i + 1]
	var after: Array = COURT_KEYS[mini(i + 2, last)]
	var span: float = b[0] - a[0]
	var u := clampf((t - a[0]) / span, 0.0, 1.0)
	var times := [span, before[0] - a[0], after[0] - a[0]]
	camera.position = (a[1] as Vector3).cubic_interpolate_in_time(b[1], before[1], after[1], u, times[0], times[1], times[2])
	var turn := (a[2] as Vector2).cubic_interpolate_in_time(b[2], before[2], after[2], u, times[0], times[1], times[2])
	camera.rotation_degrees = Vector3(turn.y, turn.x, 0.0)
	camera.fov = cubic_interpolate_in_time(a[3], b[3], before[3], after[3], u, times[0], times[1], times[2])


func _place_child_camera(t: float) -> void:
	camera.position = CHILD_POS + Vector3(0, sin(t * 1.3) * 0.006, 0)
	camera.fov = 62.0
	stage.sky_turn = CHILD_SKY_TURN
	if is_finished:
		return
	camera.look_at(stage.radio_pos + Vector3(0, 0.2, 0), Vector3.UP)
	_yaw = camera.rotation.y
	_pitch = camera.rotation.x


func _apply_captions(t: float) -> void:
	var boxes: Array[CaptionDisplay] = [captions, story.captions[0], story.captions[1]]
	for i in boxes.size():
		var text := ""
		var a := 0.0
		for c: Array in CAPTIONS:
			if c[2] == i and t >= c[0] and t <= c[1]:
				text = "%s: \"%s\"" % [c[3], c[4]]
				a = minf((t - c[0]) / FADE, (c[1] - t) / FADE)
		boxes[i].show_caption(text, a)


## The newest line on screen at `t`, without its speaker.
func caption_at(t: float) -> String:
	var newest := ""
	for c: Array in CAPTIONS:
		if t >= c[0] and t <= c[1]:
			newest = c[4]
	return newest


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
	# Paper grain and dark corners belong to the map. They ease off for the painted scenes, which
	# carry their own light, and stay faint in the courtyard.
	var after_map := _seg(t, STORY_START, STORY_START + 2.4)
	var finish := _post.material as ShaderMaterial
	finish.set_shader_parameter("vignette", lerpf(lerpf(0.20, 0.03, after_map), 0.16, _seg(t, ROOFS_FADE_START, 73.0)))
	finish.set_shader_parameter("grain", lerpf(0.030, 0.012, after_map))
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
	var brushing := t * MAP_PACE - BRUSH_START
	var brush_active := brushing >= 0.0 and brushing <= (map as MapPainting).brush_duration()
	var a := audio
	a.master = _seg(t, 0.0, 3.0)
	a.breeze = 0.22 + 0.5 * _seg(t, 34.5, 40.0) - 0.15 * _seg(t, 71.0, 77.0)
	a.city_hum = 0.65 * _seg(t, 34.5, 40.0)
	a.steam = 0.8 * _seg(t, 41.4, 43.0) * (1.0 - _seg(t, 47.5, 53.5))
	a.brush = 0.7 if brush_active else 0.0
	a.radio = 0.9 * _seg(t, 67.0, 73.0) * (1.0 - 0.7 * _seg(t, 83.5, TOTAL))
	a.heartbeat = 0.8 * _seg(t, 73.9, 76.7) * (1.0 - _seg(t, 78.6, 85.5))
	var closed := lid_closure(t)
	a.muffle = clampf(closed, 0.0, 1.0)
