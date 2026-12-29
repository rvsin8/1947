extends Node
## Phase 1 cinematic intro (90 s, skippable with Space, Enter or Esc, or A or Start on a gamepad).
## The whole timeline is a pure function of the clock `t`, so it is deterministic,
## skippable, and testable headless via advance(dt).

signal finished

const ShortLens := preload("res://scripts/ui/short_lens.gd")
const Settings := preload("res://scripts/core/settings.gd")
const AssetFactory := preload("res://scripts/core/asset_factory.gd")
const Controls := preload("res://scripts/core/controls.gd")
const LahoreStage := preload("res://scripts/world/lahore_stage.gd")
const MapPainting := preload("res://scripts/intro/map_painting.gd")
const CaptionDisplay := preload("res://scripts/core/caption_display.gd")
const ProceduralAudio := preload("res://scripts/audio/procedural_audio.gd")
const PaintPost: Shader = preload("res://shaders/paint_post.gdshader")
const Lettering := preload("res://scripts/core/lettering.gd")
const Person := preload("res://scripts/world/person.gd")
const Tea := preload("res://scripts/story/tea.gd")
const Eyelids := preload("res://scripts/core/eyelids.gd")

const TOTAL := 90.0
const CHILD_EYE_HEIGHT := 1.40
const CHILD_POS := Vector3(1.0, CHILD_EYE_HEIGHT, 1.8)
const FADE := 0.8

# The map moves to its own clock, which runs this much faster than the intro's.
const MAP_PACE := 1.28
const BRUSH_START := 24.0  # On the map's clock.
const STORY_START := 28.6
const ROOFS_START := 52.0
const ROOFS_FADE_START := 64.0

# Before the descent, four fragments of the child's lane. Each is a camera move in
# the same space the player is about to enter. [cut, from, to, subject, vertical FOV]
const MEMORIES: Array = [
	[STORY_START, Vector3(-6.46, 1.38, 5.2), Vector3(-6.49, 1.34, 3.6), Vector3(-6.4, 1.7, -7), 46.0],
	[35.0, Vector3(-3.45, 1.2, 3.05), Vector3(-3.08, 1.28, 2.78), Vector3(1.1, 1.15, -1), 42.0],
	[41.0, Vector3(3.5, 1.32, -12.3), Vector3(4.6, 1.24, -12.9), Vector3(8.5, 1.1, -12.15), 39.0],
	[46.5, Vector3(3.45, 1.28, -0.34), Vector3(3.54, 1.34, -0.51), Vector3(4.64, 1.37, -0.8), 36.0],
]
# Down over the roofs to the family listening. Time, position, yaw and pitch, lens.
const COURT_KEYS: Array = [
	[52.0, Vector3(-4.0, 10.3, 16.0), Vector2(-5.0, -7.0), 41.0],
	[56.8, Vector3(-2.75, 8.95, 14.2), Vector2(-2.0, -5.9), 48.0],
	[61.5, Vector3(-1.75, 7.65, 12.3), Vector2(0.0, -4.9), 55.0],
	[65.9, Vector3(-1.25, 7.35, 10.4), Vector2(0.0, -6.5), 55.0],
	[69.7, Vector3(0.0, 6.15, 6.6), Vector2(-13.0, -26.0), 56.5],
	[73.5, Vector3(0.95, 3.9, 3.5), Vector2(-41.0, -30.0), 60.0],
	[77.2, Vector3(1.2, 2.3, 2.1), Vector2(-49.9, -13.5), 62.0],
	[81.0, Vector3(1.2, 1.5, 1.9), Vector2(-51.0, -2.0), 62.0],
]
# While the eyes are shut the sky turns, so that the tallest smoke stands over the child's wall.
const CHILD_SKY_TURN := LahoreStage.CHILD_SKY_TURN
const TITLE_START := 82.3
const TITLE_END := 88.0

# Time in, time out, cue ID, speaker and text. Recollections belong to a fictional child.
const CAPTIONS: Array = [
	[2.2, 8.6, "independence", "", "In 1947 British rule in India is ending."],
	[9.3, 17.2, "plan", "", "3 June. A plan for partition is announced. Two countries will emerge, India and Pakistan."],
	[18.6, 26.8, "punjab", "", "23 June. Assembly votes settle the division of Punjab. The boundary is still undecided."],
	[29.3, 34.6, "count", "Kiran", "I could have drawn our lane with my eyes shut."],
	[35.4, 40.6, "wash", "Kiran", "On washing days it was narrower by two sheets."],
	[41.3, 46.2, "shop", "Kiran", "At the bend you could smell the shop before you saw it."],
	[46.8, 51.6, "radio", "Kiran", "Then Father bought a radio. Our house got very crowded."],
	[53.3, 59.6, "march", "", "In March, violence broke out in Lahore and Amritsar."],
	[60.4, 66.0, "july", "Kiran", "By July we knew who had a radio in every street."],
	[67.2, 73.9, "tea", "Kiran", "Mother said we should start charging for the tea."],
]
const LAHORE_PLATE := "LAHORE   ·   JULY 1947"

# [t, closure 0..1]: eyelids close, stay shut, then open in two tries.
const LID_KEYS: Array = [
	[74.9, 0.0], [77.2, 1.0], [78.6, 1.0], [79.5, 0.55], [80.1, 0.8], [82.0, 0.0],
]

var autoplay := true
var with_audio := true
var clock := 0.0
var is_finished := false

## The world and the sound may be given before prepare(); otherwise the director makes its own.
var stage: LahoreStage
var camera: Camera3D
var map: Control
var captions: CaptionDisplay
var audio: ProceduralAudio

# The map lasts longer than the music. Let the paper fall quiet before Kiran speaks.
const FOUR_KNOTS: AudioStream = preload("res://assets/music/four_knots.ogg")
var _score: AudioStreamPlayer
var _still_life: Tea
var _lens: ShortLens
var sister: Person
var _glanced := false
var _listening := false
var _previous_gaze: Variant
var _map_layer: CanvasLayer
var _post_layer: CanvasLayer
var _ui_layer: CanvasLayer
var _black: ColorRect
var _dim: ColorRect
var _post: ColorRect
var _lids: Eyelids
var _title: Label
var _subtitle: Label
var _lahore_plate: Control
var _skip_hint: Label
var _built := false
var _started := false


## Keep the world behind the title out of the render queue. The map opens
## first and the stage draws just before the first change of scene.
func prepare() -> void:
	if _built:
		return
	_built = true
	_build()
	_apply(0.0)
	set_process(false)


func start() -> void:
	if _started:
		return
	prepare()
	_skip_hint.text = Controls.words("Space / Enter / Esc: skip")
	_started = true
	if autoplay and DisplayServer.get_name() != "headless":
		_score = AudioStreamPlayer.new()
		_score.stream = FOUR_KNOTS
		_score.volume_db = 3.0
		add_child(_score)
		_score.finished.connect(_score.queue_free)
		_score.play()
	set_process(autoplay)


func _build() -> void:
	if stage == null:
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
	_lens = ShortLens.new(0.44)
	_lens.visible = false
	camera.add_child(_lens)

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

	_lids = Eyelids.new()
	_lids.name = "Eyelids"
	_ui_layer.add_child(_lids)

	_lahore_plate = Lettering.plate(LAHORE_PLATE)
	_lahore_plate.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_lahore_plate.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_lahore_plate.offset_left = 44.0
	_lahore_plate.offset_bottom = -34.0
	_ui_layer.add_child(_lahore_plate)

	captions = CaptionDisplay.new()
	captions.name = "Captions"
	_ui_layer.add_child(captions)

	_title = _make_title("PUNJAB, 1947", 92, 0.33, 9)
	_subtitle = _make_title("The Crossing", 48, 0.5, 3)
	_skip_hint = Lettering.hint("")
	_ui_layer.add_child(_skip_hint)
	add_to_group(Lettering.IN_CORNER)

	_black = _full_rect(Color(0, 0, 0, 1))
	_ui_layer.add_child(_black)

	if with_audio and audio == null:
		audio = ProceduralAudio.new()
		audio.name = "Audio"
		add_child(audio)


func _full_rect(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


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
	if _still_life:
		_still_life.hide()
	if is_instance_valid(_score) and _score.playing:
		var fade := _score.create_tween()
		fade.tween_property(_score, "volume_linear", 0.0, 0.32)
		fade.tween_callback(_score.queue_free)
	set_process(false)
	_black.color.a = 0.0
	_skip_hint.visible = false
	_map_layer.visible = false
	_lids.closure = 0.0
	_show_stage(true)
	_place_child_camera(0.0)
	finished.emit()


func clear_corner() -> void:
	Lettering.set_aside(_skip_hint)


func _input(event: InputEvent) -> void:
	if is_finished or not _started:
		return
	var on: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]
	if event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_A, JOY_BUTTON_START]:
		on = true
	if event is InputEventScreenTouch and event.pressed:
		# Only on the words themselves: a finger that rests on the picture must not end it.
		on = _skip_hint.get_global_rect().grow(28.0).has_point(event.position)
	if on:
		skip()
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- timeline

func _apply(t: float) -> void:
	_apply_map(t)
	_apply_rooftops(t)
	_apply_camera(t)
	_apply_captions(t)
	_apply_overlays(t)
	_apply_audio(t)
	_show_stage(_stage_needed(t))


func _stage_needed(t: float) -> bool:
	return t >= STORY_START - 0.3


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
	m.view_center = center
	m.zoom = zoom
	m.lettering["title"] = _seg(t, 1.5, 4.0) * (1.0 - _seg(t, 19.0, 22.5))
	m.lettering["places"] = _seg(t, 1.5, 4.0) * (1.0 - _seg(t, 20.0, 23.0))
	# A final boundary over the 3 June announcement would give the child
	# knowledge that even the adults do not have. Only show the river country.
	m.lettering["cities"] = _seg(t, 13.2, 14.8) * (1.0 - _seg(t, 22.5, 24.0))
	m.stain = _seg(t, 13.5, 23.0)
	m.flow = _seg(t, 15.0, 25.5)
	m.lettering["whole"] = _seg(t, 24.8, 27.8)
	m.brush_t = t - BRUSH_START if t >= BRUSH_START and t <= BRUSH_START + m.brush_duration() + 3.0 else -1.0
	_map_layer.visible = now < STORY_START


func _apply_rooftops(t: float) -> void:
	var out := _seg(t, ROOFS_START + 0.4, ROOFS_START + 1.4) * (1.0 - _seg(t, 64.0, 65.0))
	_lahore_plate.visible = out > 0.0
	_lahore_plate.modulate.a = out
	stage.smoke_clock = maxf(t - STORY_START, 0.0)


func _apply_camera(t: float) -> void:
	_lens.visible = t >= 69.35 and t < LID_KEYS[1][0]
	if _lens.visible:
		_lens.focus(0.83 if t >= 72.15 else 0.44)
	if t >= ROOFS_START and t < TOTAL and not _still_life:
		_still_life = Tea.new()
		_still_life.name = "BeforeTheFirstCustomer"
		add_child(_still_life)
		_still_life.lay_table([])
	# The child has just had an idea. Her eyes leave the set for the first
	# customer, then return to the radio as the view changes hands.
	if is_instance_valid(sister):
		if t >= 70.0 and t < 77.2:
			if not _listening:
				_previous_gaze = sister.gaze
				_listening = true
			var towards_cup := stage.radio_pos.lerp(Vector3(3.56, .36, .61), _seg(t, 73.26, 74.10))
			# Share the joke just as Kiran starts to blink.
			sister.gaze = towards_cup.lerp(Vector3(3.89, .712, .47), _seg(t, 74.44, 75.06))
			if t >= 73.52 and not _glanced:
				_glanced = true
				sister.react(Vector3(.77, .20, 0), 2.85, .96)
		elif _listening:
			sister.gaze = _previous_gaze
			sister.react(Vector3.ZERO, 0.0)
			_listening = false
	if t < ROOFS_START:
		for i in MEMORIES.size():
			var shot: Array = MEMORIES[i]
			var end: float = MEMORIES[i+1][0] if i+1 < MEMORIES.size() else ROOFS_START
			if t < end:
				var u := 0.5 if Settings.steady_view else _seg(t, shot[0], end)
				camera.position = (shot[1] as Vector3).lerp(shot[2], u)
				camera.look_at(shot[3])
				camera.fov = shot[4]
				return
	# Behind closed eyelids the view changes over to the child's.
	if t >= LID_KEYS[1][0]:
		_place_child_camera(t)
		return
	stage.sky_turn = 0.0
	# Let the joke about charging for tea land on the three empty cups.
	# A reverse angle finds their owner, listening to the radio, before
	# the lids close and Kiran's own view takes over.
	if t >= 72.15:
		var hold := 0.5 if Settings.steady_view else _seg(t, 72.15, 77.2)
		camera.position = Vector3(3.98, .77, .30).lerp(Vector3(3.86, .703, .495), hold)
		camera.look_at(Vector3(3.09, .486, .25))
		camera.fov = 27.0
		return
	if t >= 69.35:
		var lift := 0.5 if Settings.steady_view else _seg(t, 69.35, 72.15)
		camera.position = Vector3(2.34,.31,1.09).lerp(Vector3(2.31,.225,1.02), lift)
		camera.look_at(Tea.TRAY + Vector3(0,.059,0))
		camera.fov = 32.0
		return
	if Settings.steady_view:
		t = 61.5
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
	camera.position = CHILD_POS + Vector3(0, 0.0 if Settings.steady_view else sin(t * 1.3) * 0.006, 0)
	camera.fov = 62.0
	stage.sky_turn = CHILD_SKY_TURN
	camera.look_at(stage.radio_pos + Vector3(0, 0.2, 0), Vector3.UP)


func _apply_captions(t: float) -> void:
	for c: Array in CAPTIONS:
		if t >= c[0] and t <= c[1]:
			var text: String = c[4] if c[3] == "" else "%s  ·  %s" % [c[3], c[4]]
			captions.show_caption(text, minf((t - c[0]) / FADE, (c[1] - t) / FADE))
			return
	captions.clear_caption()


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
	for cut: float in [STORY_START, ROOFS_START]:
		_black.color.a = maxf(_black.color.a, 1.0 - _seg(absf(t - cut), 0.0, 0.9))
	_lids.closure = lid_closure(t)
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


func _apply_audio(t: float) -> void:
	if audio == null:
		return
	var brushing := t * MAP_PACE - BRUSH_START
	var brush_active := brushing >= 0.0 and brushing <= (map as MapPainting).brush_duration()
	var a := audio
	a.master = _seg(t, 0.0, 3.0)
	# The courtyard is audible a little before the map gives way to Lahore.
	a.courtyard = _seg(t, 32.5, 40.0)
	a.breeze = 0.14 + 0.10 * _seg(t, 34.5, 40.0) - 0.11 * _seg(t, 71.0, 77.0)
	a.city_hum = 0.24 * _seg(t, 34.5, 40.0)
	a.birds = 0.28 * _seg(t, 27.0, 32.0) * (1.0 - _seg(t, 34.0, 44.0))
	a.brush = 0.7 if brush_active else 0.0
	a.radio = 0.48 * _seg(t, 46.1, 47.2) * (1.0 - _seg(t, 50.4, 53.1)) + 0.36 * _seg(t, 67.0, 73.0) * (1.0 - 0.7 * _seg(t, 83.5, TOTAL))
	a.heartbeat = 0.8 * _seg(t, 73.9, 76.7) * (1.0 - _seg(t, 78.6, 85.5))
	var closed := lid_closure(t)
	a.muffle = clampf(closed, 0.0, 1.0)
