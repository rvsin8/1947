extends Control
## Caption box at the bottom centre of whatever it is added to. Spoken lines are shown as captions
## until recordings exist.

const Punjabi := preload("res://scripts/language/punjabi.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Lettering := preload("res://scripts/core/lettering.gd")

## Set before adding to the tree.
var font_size := 28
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

## The line as it was given, without the breaks that the box needs.
var text := ""
var alpha: float:
	get:
		return modulate.a if text != "" else 0.0


func _ready() -> void:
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
	column.add_theme_constant_override("separation", 4)
	_box.add_child(column)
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
	if text != new_text or _original != original or _script != Settings.punjabi:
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
	var backing := Lettering.box_for(_pixels())
	backing.content_margin_top = _pixels() * 0.24
	backing.content_margin_bottom = _pixels() * 0.28
	_box.add_theme_stylebox_override("panel", backing)
	_place()


## Captions of every size grow on a small screen.
func _pixels() -> int:
	return roundi(font_size * Lettering.grow)


func clear_caption() -> void:
	show_caption("", 0.0)


## Fits the box to the text on one line, or on as few even lines as the window allows. The lines are
## broken here, because a label that does it by itself does not know its height until it is drawn.
func _place() -> void:
	var widest := minf(size.x * room, size.x - _pixels() - 6.0)
	_label.text = broken_lines(text, _label.get_theme_font("font"), _pixels(), widest)
	var which := Settings.punjabi
	_script = which
	_punjabi.visible = which < 3 and Punjabi.LINES.has(_original)
	if _punjabi.visible:
		var face: FontFile = Punjabi.FACES[which]
		_punjabi.text_direction = Control.TEXT_DIRECTION_RTL if which == 1 else Control.TEXT_DIRECTION_LTR
		_punjabi.language = ["pa_Guru", "pa_Arab", "pa_Latn"][which]
		var pixels := mini(_pixels(), roundi(32 * Lettering.grow))
		_punjabi.add_theme_font_override("font", face)
		_punjabi.add_theme_font_size_override("font_size", pixels)
		_punjabi.text = broken_lines(Punjabi.LINES[_original][which], face, pixels, widest)
	_box.reset_size()
	_box.position = Vector2((size.x - _box.size.x) * 0.5, minf(size.y * (1.0 - gap), _floor(widest)) - _box.size.y).round()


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
