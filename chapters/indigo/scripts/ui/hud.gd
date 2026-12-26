extends CanvasLayer
## What is drawn over the world while playing: captions, the child's aim, key hints, what has just
## been heard, the plate with date and place, and the eyelids.

const CaptionDisplay := preload("res://scripts/core/caption_display.gd")
const Controls := preload("res://scripts/core/controls.gd")
const Eyelids := preload("res://scripts/core/eyelids.gd")
const Facts := preload("res://scripts/story/facts.gd")
const Lettering := preload("res://scripts/core/lettering.gd")
const Settings := preload("res://scripts/core/settings.gd")
const TouchControls := preload("res://scripts/ui/touch_controls.gd")
const PaintPost: Shader = preload("res://shaders/paint_post.gdshader")

const FADE := 0.35

var captions: CaptionDisplay
var lids: Eyelids
var stitches: Control
var _stitch_span := 0.0
var _marks := PackedFloat32Array()
## The line on screen, for tests and for the debug page.
var spoken := ""
var _original := ""
var _speaker := ""
var _writing := 0
var aim_text := ""
var hint_text := ""
var prompt_text := ""
var heard_text := ""

var _screen: Control
var _post: ShaderMaterial
var _aim: Label
var _aim_box: PanelContainer
var _hint: PanelContainer
var _hint_label: Label
var _station: PanelContainer
var _station_left := 0.0
var _station_words := ""
var _prompt: PanelContainer
var _prompt_label: Label
var _bar: ColorRect
var _dot: Panel
var _heard: VBoxContainer
var _plate_home: Control
var _plate: PanelContainer
var _spoken_left := 0.0
var _spoken_for := 0.0
var _aim_fresh := 0.0
var in_exchange := false
var _guidance := 1.0
var _new_hint := false
var _hint_left := 0.0
var _heard_left := 0.0
var _plate_age := -1.0
var _hold := 0.0
var _attention := 0.0
var _shade := -1.0
var _laid: Dictionary = {}
var _pad := ""


func _init() -> void:
	layer = 4


func _ready() -> void:
	_screen = _full(Control.new())
	add_child(_screen)
	var paint := _full(ColorRect.new()) as ColorRect
	paint.name = "PaintPost"
	_post = ShaderMaterial.new()
	_post.shader = PaintPost
	_post.set_shader_parameter("vignette", 0.16)
	_post.set_shader_parameter("grain", 0.012)
	paint.material = _post
	_screen.add_child(paint)

	_dot = Panel.new()
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var round_dot := StyleBoxFlat.new()
	round_dot.bg_color = Color(Lettering.CREAM, 0.75)
	round_dot.set_corner_radius_all(4)
	_dot.add_theme_stylebox_override("panel", round_dot)
	_dot.custom_minimum_size = Vector2(5, 5)
	_dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_screen.add_child(_dot)

	_aim_box = PanelContainer.new()
	_aim_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aim_box.add_theme_stylebox_override("panel", Lettering.box(20))
	_aim_box.position = Vector2(16, 14)
	_aim = Lettering.label("", Lettering.sans(500), 20, Lettering.GOLD)
	_aim_box.add_child(_aim)
	_screen.add_child(_aim_box)

	_station = _note(20)
	_station.hide()
	_screen.resized.connect(_size_station)
	(_station.get_child(0) as Label).add_theme_color_override("font_color", Lettering.GOLD)
	_hint = _note(19)
	_hint_label = _hint.get_child(0)
	_prompt = _note(22)
	_prompt_label = _prompt.get_child(0)
	_bar = ColorRect.new()
	_bar.color = Lettering.GOLD
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(_bar)

	_heard = VBoxContainer.new()
	_heard.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heard.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_heard.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_heard.offset_right = -16
	_heard.offset_top = 14
	_screen.add_child(_heard)

	_plate_home = _full(Control.new())
	_screen.add_child(_plate_home)

	captions = CaptionDisplay.new()
	captions.name = "Captions"
	captions.font_size = roundi(27 * Settings.text_size)
	_screen.add_child(captions)

	lids = Eyelids.new()
	lids.name = "Eyelids"
	_screen.add_child(lids)
	# Touch remains perceptible with the child's eyes closed.
	stitches = _full(Control.new())
	stitches.name = "Stitches"
	stitches.draw.connect(_draw_stitches)
	stitches.hide()
	_screen.add_child(stitches)
	for box: Control in [_aim_box, _hint, _station, _prompt, _bar, _dot]:
		box.visible = false
	_make_room()


func feel_tap(delay: float, span: float) -> void:
	if delay == 0.0:
		_marks.clear()
		_stitch_span = span
		_marks.append(0.0)
	else:
		_marks.append(_marks[-1] + 24.0 + 46.0 * delay)
	stitches.show()
	stitches.queue_redraw()


func _draw_stitches() -> void:
	var scale_by := minf(1.0, stitches.size.x / 440.0)
	var start := stitches.size * Vector2(0.5, 0.59)
	# Keep the first stitch fixed and reveal the rhythm only as it happens.
	start.x -= (86.0 + 46.0 * _stitch_span) * 0.5 * scale_by
	for i in _marks.size():
		var a := start + Vector2(_marks[i], 2.0 if i % 2 else 0.0) * scale_by
		var b := a + Vector2(14, -4) * scale_by
		stitches.draw_line(a, b, Color(0.08, 0.04, 0.03, 0.85), 7.0 * scale_by, true)
		stitches.draw_line(a, b, Lettering.CREAM if i == _marks.size() - 1 else Lettering.GOLD, 4.0 * scale_by, true)


func _full(c: Control) -> Control:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _note(font_size: int) -> PanelContainer:
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel", Lettering.box(font_size))
	box.add_child(Lettering.label("", Lettering.sans(500), font_size, Lettering.CREAM))
	_screen.add_child(box)
	return box


## The thumbs lie on the lower corners of the screen, and a button in the upper right one.
func _make_room() -> void:
	var taken := TouchControls.taken() if Controls.touching() else Vector2.ZERO
	captions.offset_left = taken.x
	captions.offset_right = -taken.y
	captions.room = 0.98 if Controls.touching() else 0.86
	_heard.offset_right = -16.0 - (84.0 * Lettering.grow if Controls.touching() else 0.0)


## Shows or hides everything but the eyelids, for example under the pause menu.
func show_play(on: bool) -> void:
	for box: Control in [_aim_box, _hint, _station, _prompt, _bar, _dot, _heard, _plate_home, captions, stitches]:
		box.modulate.a = 1.0 if on else 0.0


# ---------------------------------------------------------------- lines and hints

## One spoken line. `who` may be empty for the child's own thoughts.
func say(who: String, text: String, seconds: float) -> void:
	_original = text
	_speaker = who
	_render_line()
	_spoken_for = seconds
	_spoken_left = seconds


func _render_line() -> void:
	_writing = Settings.radio_script
	spoken = preload("res://scripts/story/radio_punjabi.gd").caption(_speaker, _original, _writing)
	if spoken.is_empty():
		_writing = 0
		spoken = _original if _speaker == "" else "%s: “%s”" % [_speaker, _original]


## Somebody is talking, but it cannot be made out.
func murmur(seconds: float) -> void:
	if _spoken_left <= 0.1 or spoken == "( voices )":
		_original = ""
		_writing = 0
		spoken = "( voices )"
		_spoken_for = seconds
		_spoken_left = seconds


func hush() -> void:
	_spoken_left = 0.0
	spoken = ""


func aim(text: String) -> void:
	if text == aim_text:
		return
	aim_text = text
	_aim.text = text
	_aim_box.reset_size()
	_aim_box.visible = text != ""
	_aim_fresh = 7.0


## Brings the aim back to full strength, for example when the handkerchief is opened.
func remind() -> void:
	_aim_fresh = 4.0


func hint(text: String, seconds := 9.0) -> void:
	# New requests during a conversation (including browser mouse capture)
	# take precedence over hiding an earlier instruction.
	_new_hint = in_exchange
	hint_text = text
	_hint_label.text = Controls.words(text)
	_hint_left = seconds


## The train never waits for a speaker to finish. Share the reminder slot
## so a railway sound and the words being spoken can be read together.
func station_sound(words: String) -> void:
	_station_words = words
	_station_left = 3.6
	_size_station()


func _size_station() -> void:
	if _station_left <= 0.0 or _screen.size.x <= 0:
		return
	var label := _station.get_child(0) as Label
	var pixels := roundi(23 * Settings.text_size * Lettering.grow)
	var writing := Settings.radio_script
	var translated := preload("res://scripts/story/radio_punjabi.gd").caption("", _station_words, writing)
	if translated.is_empty():
		writing = 0
	label.text = _station_words if writing == 0 else translated
	var face: Font = Lettering.GURMUKHI if writing == 1 else (Lettering.SHAHMUKHI if writing == 2 else Lettering.sans(500))
	label.add_theme_font_override("font", face)
	label.text_direction = Control.TEXT_DIRECTION_RTL if writing == 2 else Control.TEXT_DIRECTION_LTR
	label.add_theme_font_size_override("font_size", pixels)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.custom_minimum_size.x = Lettering.even_width(label.text, face, pixels, _screen.size.x * 0.8)
	_laid.erase(_station)


func drop_hint() -> void:
	_hint_left = minf(_hint_left, FADE)


## What E does here. `hold` 0..1 shows how far a held key has got; below 0, it is only pressed.
func prompt(text: String, hold := -1.0) -> void:
	_hold = hold
	if text != prompt_text:
		prompt_text = text
		_prompt_label.text = Controls.words(text)


## Something was heard: its name, and which of its three parts are known.
func show_heard(id: String, parts: int, renewed := false) -> void:
	for old in _heard.get_children():
		old.queue_free()
	heard_text = Facts.name_of(id)
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel", Lettering.box(20))
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", -2)
	row.add_child(Lettering.label(("Heard again: " if renewed else "Heard: ") + Facts.name_of(id), Lettering.sans(560), 20, Lettering.GOLD))
	var words := ""
	for part: int in Facts.PARTS:
		words += ("●  " if parts & part else "○  ") + str(Facts.PART_NAMES[part]).to_lower() + "     "
	row.add_child(Lettering.label(words.strip_edges(), Lettering.sans(480), 16, Lettering.CREAM))
	box.add_child(row)
	_heard.add_child(box)
	_heard_left = 6.0


func plate(text: String) -> void:
	for old in _plate_home.get_children():
		old.queue_free()
	_plate = Lettering.plate(text)
	_plate.position = Vector2(-600, 62.0 * Lettering.grow)
	_plate_home.add_child(_plate)
	_plate_age = 0.0


## 0..1: how closely the child is listening. The edges of the view darken.
func attend(amount: float) -> void:
	_attention = amount


func _process(delta: float) -> void:
	_spoken_left = maxf(_spoken_left - delta, 0.0)
	var a := minf(_spoken_left / FADE, 1.0) * minf((_spoken_for - _spoken_left) / 0.18 + 0.15, 1.0)
	captions.show_caption(spoken if _spoken_left > 0.0 else "", a, _writing)
	if _spoken_left <= 0.0:
		spoken = ""

	# Leave the subtitle clear between successive lines. Only the two
	# reminders fade. The town clock and all interaction controls stay live.
	if not in_exchange:
		_new_hint = false
	_guidance = move_toward(_guidance, 0.0 if in_exchange else 1.0, delta * (5.0 if in_exchange else 3.0))
	_aim_box.modulate.a = _guidance
	if not in_exchange:
		_aim_fresh = maxf(_aim_fresh - delta, 0.0)
	_aim.modulate.a = lerpf(_aim.modulate.a, 1.0 if _aim_fresh > 0.0 else 0.62, minf(delta * 3.0, 1.0))

	if _pad != Controls.pad:
		_pad = Controls.pad
		_make_room()
		_hint_label.text = Controls.words(hint_text)
		_prompt_label.text = Controls.words(prompt_text)
	_station_left = maxf(_station_left - delta, 0.0)
	_station.visible = _station_left > 0.0
	if _station.visible:
		_station.modulate.a = minf(_station_left / FADE, 1.0)
		_centre(_station, 96.0)
	if (not _station.visible and (not in_exchange or _new_hint)) or _hint_left <= FADE:
		_hint_left = maxf(_hint_left - delta, 0.0)
	_hint.visible = _hint_left > 0.0 and not _station.visible
	_hint.modulate.a = minf(_hint_left / FADE, 1.0) * (1.0 if _new_hint else _guidance)
	if _hint_left <= 0.0:
		hint_text = ""
	_centre(_hint, 96.0)

	_prompt.visible = prompt_text != ""
	_dot.visible = _prompt.visible
	# Keep the interaction label below a seated face. Leave room for live captions.
	var prompt_y := _screen.size.y * 0.70
	if _prompt.visible and _spoken_left > 0.0:
		var top := captions._box.get_global_rect().position.y - _screen.get_global_rect().position.y
		var available := top - _prompt.get_combined_minimum_size().y - 8.0
		prompt_y = clampf(available, _screen.size.y * 0.60, prompt_y)
	_centre(_prompt, prompt_y)
	_bar.visible = _prompt.visible and _hold >= 0.0
	_bar.size = Vector2(maxf(_prompt.size.x - 12.0, 0.0) * clampf(_hold, 0.0, 1.0), 3.0)
	_bar.position = _prompt.position + Vector2(6.0, _prompt.size.y - 4.0)

	_heard_left = maxf(_heard_left - delta, 0.0)
	_heard.visible = _heard_left > 0.0
	_heard.modulate.a = minf(_heard_left / FADE, 1.0)
	if _heard_left <= 0.0:
		heard_text = ""

	if _plate_age >= 0.0 and is_instance_valid(_plate):
		_plate_age += delta
		var out := smoothstep(0.0, 0.8, _plate_age) * (1.0 - smoothstep(6.0, 6.8, _plate_age))
		_plate.position.x = (out - 1.0) * (_plate.size.x + 8.0)
		if _plate_age > 7.0:
			_plate_age = -1.0
			_plate.queue_free()
	if not is_equal_approx(_shade, _attention):
		_shade = _attention
		_post.set_shader_parameter("vignette", lerpf(0.16, 0.52, _attention))


## Lays a box out anew only when its words or the window have changed: this is costly.
func _centre(box: PanelContainer, y: float) -> void:
	var now := [(box.get_child(0) as Label).text, _screen.size, y]
	if _laid.get(box) == now:
		return
	_laid[box] = now
	box.reset_size()
	box.position = Vector2((_screen.size.x - box.size.x) * 0.5, y).round()


## The caption size follows the settings.
func refresh() -> void:
	_size_station()
	if _spoken_left > 0.0 and not _original.is_empty():
		_render_line()
	captions.set_size_now(roundi(27 * Settings.text_size))
