extends Control
## Caption box at the bottom centre of whatever it is added to. Spoken lines are shown as captions
## until recordings exist.

const Punjabi := preload("res://scripts/language/punjabi.gd")
const ClockSpeech := preload("res://scripts/language/clock_speech.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Lettering := preload("res://scripts/core/lettering.gd")

## Set before adding to the tree.
var font_size := 28
## In the pause menu one already seen line gets the entire reading area.
var in_reader := false
var reading := -1
## Gap between the box and the bottom edge, in parts of the height.
var gap := 0.085
## How much of the width a line may take.
var room := 0.86:
	set(value):
		if not is_equal_approx(room, value):
			room = value
			if _label != null:
				_place()

var _box: PanelContainer
var _label: Label
var _punjabi: Label
var _original := ""
var _script := -1
var _fonts: Array[FontVariation] = []
var _readings: Array = []

## The line as it was given, without the breaks that the box needs.
var text := ""
var alpha: float:
	get:
		return modulate.a if text != "" else 0.0


func _ready() -> void:
	if not in_reader:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group(Lettering.IN_CORNER)
	_box = PanelContainer.new()
	_box.name = "CaptionBox"
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	_label = Lettering.label("", Lettering.sans(480), font_size, Lettering.CREAM)
	_label.name = "CaptionLabel"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 1)
	_box.add_child(column)
	# The Latin face starts at ExtraLight. Use explicit weights so that
	# each script holds up against the street in the smallest view.
	for i in Punjabi.FACES.size():
		var face := FontVariation.new()
		face.base_font = Punjabi.FACES[i]
		face.variation_opentype = {"weight": [490, 530, 540][i]}
		_fonts.append(face)
	_punjabi = Label.new()
	_punjabi.name = "Punjabi"
	_punjabi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_punjabi.add_theme_color_override("font_color", Lettering.GOLD)
	column.add_child(_punjabi)
	column.add_child(_label)
	set_size_now(font_size)
	resized.connect(_place)
	clear_caption()


func show_caption(new_text: String, new_alpha: float, original := "") -> void:
	if _label == null:
		return
	if text != new_text or _original != original or _script != _which():
		if _original != original:
			_readings = Punjabi.LINES[original] if Punjabi.LINES.has(original) else ClockSpeech.readings(original)
		_original = original
		text = new_text
		_place()
	modulate.a = clampf(new_alpha, 0.0, 1.0)
	visible = modulate.a > 0.0 and new_text != ""


## Changes the size of the lettering while it is in use.
func set_size_now(pixels: int) -> void:
	font_size = pixels
	if _label == null:
		return
	_label.add_theme_font_size_override("font_size", _pixels())
	_box.add_theme_stylebox_override("panel", Lettering.box_for(_pixels()))
	_place()


## Captions of every size grow on a small screen.
func _pixels() -> int:
	return roundi(font_size * Lettering.grow)


func clear_caption() -> void:
	show_caption("", 0.0)


## A prompt has to move above a tall caption, even during its fade.
func free_height() -> float:
	return _box.position.y + position.y if visible else INF


func _which() -> int:
	return reading if reading >= 0 else Settings.punjabi


## Break lines here. A label that does this by itself cannot tell us
## its height until the next frame.
func _place() -> void:
	if size.x < 10 or size.y < 10:
		return
	var pixels := _pixels()
	var widest := minf(size.x * room, size.x - pixels - 6.0)
	var baseline := size.y if in_reader else minf(size.y * (1.0 - gap), _floor(widest))
	_script = _which()
	_punjabi.visible = _script < 3 and not _readings.is_empty()
	if _punjabi.visible:
		_punjabi.text_direction = Control.TEXT_DIRECTION_RTL if _script == 1 else Control.TEXT_DIRECTION_LTR
		_punjabi.language = ["pa_Guru", "pa_Arab", "pa_Latn"][_script]
		_punjabi.add_theme_font_override("font", _fonts[_script])
	# The width of a phone between two thumbs can be quite small. Set
	# type at the requested size, reducing only exceptionally deep lines.
	var available := baseline if in_reader else minf(baseline, size.y * 0.47)
	while true:
		_line_size(pixels, widest)
		if _box.size.y <= available or pixels <= 21:
			break
		pixels = maxi(21, pixels - maxi(2, ceili(pixels * .5 * (1.0 - available / _box.size.y))))
	var top := (baseline - _box.size.y) * .5 if in_reader else baseline - _box.size.y
	_box.position = Vector2((size.x - _box.size.x) * 0.5, top).round()


func _line_size(pixels: int, widest: float) -> void:
	_label.add_theme_font_size_override("font_size", pixels)
	_label.text = broken_lines(text, _label.get_theme_font("font"), pixels, widest)
	if _punjabi.visible:
		var second := pixels if in_reader else mini(pixels, roundi(32 * Lettering.grow))
		_punjabi.add_theme_font_size_override("font_size", second)
		_punjabi.text = broken_lines(_readings[_script], _fonts[_script], second, widest)
	_box.reset_size()


## The lowest that captions may stand. All of them stand above a taken corner if the longest line would
## reach it, so that they do not hop up and down.
func _floor(widest: float) -> float:
	if Lettering.corner == Vector2.ZERO or not is_inside_tree():
		return size.y
	var here := get_global_rect()
	var window := get_viewport_rect().size
	if here.get_center().x + widest * 0.5 + Lettering.box_for(_pixels()).content_margin_right < window.x - Lettering.corner.x:
		return size.y
	return size.y - maxf(here.end.y - (window.y - Lettering.corner.y - 6.0), 0.0)


func clear_corner() -> void:
	_place()


static func broken_lines(words: String, face: Font, pixels: int, widest: float) -> String:
	if widest <= 0.0 or face.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x <= widest:
		return words
	var lines := TextParagraph.new()
	lines.add_string(words, face, pixels)
	lines.width = Lettering.even_width(words, face, pixels, widest)
	var broken := PackedStringArray()
	for i in lines.get_line_count():
		var part := lines.get_line_range(i)
		broken.append(words.substr(part.x, part.y - part.x).strip_edges())
	return "\n".join(broken)
