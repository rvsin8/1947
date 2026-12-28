extends Control
## Caption box at the bottom centre of whatever it is added to. Spoken lines are shown as captions
## until recordings exist.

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
var _script := 0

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
	_box.add_child(_label)
	set_size_now(font_size)
	resized.connect(_place)
	clear_caption()


func show_caption(new_text: String, new_alpha: float, writing := 0) -> void:
	if _label == null:
		return
	if text != new_text or writing != _script:
		if writing != _script:
			_script = writing
			var font: Font = Lettering.GURMUKHI if writing == 1 else (Lettering.SHAHMUKHI if writing == 2 else Lettering.sans(480))
			_label.add_theme_font_override("font", font)
			_label.text_direction = Control.TEXT_DIRECTION_RTL if writing == 2 else Control.TEXT_DIRECTION_LTR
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
	# Theme changes invalidate the label's minimum size at the end of the frame.
	# Centre again once its parent has received the new dimensions.
	_place.call_deferred()


## Captions of every size grow on a small screen.
func _pixels() -> int:
	return roundi(font_size * Lettering.grow)


func clear_caption() -> void:
	show_caption("", 0.0)


## Fits the box to the text on one line, or on as few even lines as the window allows. The lines are
## broken here, because a label that does it by itself does not know its height until it is drawn.
func _place() -> void:
	var widest := size.x * room
	var face := _label.get_theme_font("font")
	var broken: PackedStringArray = [text]
	if face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _pixels()).x > widest and widest > 0.0:
		var lines := TextParagraph.new()
		lines.add_string(text, face, _pixels())
		lines.width = Lettering.even_width(text, face, _pixels(), widest)
		broken.clear()
		for i in lines.get_line_count():
			var part := lines.get_line_range(i)
			broken.append(text.substr(part.x, part.y - part.x).strip_edges())
	_label.text = "\n".join(broken)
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
