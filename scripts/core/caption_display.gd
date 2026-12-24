extends Control
## Bottom-centre caption strip. Spoken lines are shown as captions until recordings exist.

const CaptionFont: FontFile = preload("res://assets/fonts/SourceSans3.ttf")

var _label: Label
var text: String:
	get:
		return _label.text if _label != null else ""
var alpha: float:
	get:
		return _label.modulate.a if _label != null else 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = Label.new()
	_label.name = "CaptionLabel"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.anchor_left = 0.12
	_label.anchor_right = 0.88
	_label.anchor_top = 0.74
	_label.anchor_bottom = 0.92
	var face := FontVariation.new()
	face.base_font = CaptionFont
	face.variation_opentype = {"wght": 560}
	_label.add_theme_font_override("font", face)
	_label.add_theme_font_size_override("font_size", 32)
	_label.add_theme_color_override("font_color", Color(0.98, 0.93, 0.80))
	_label.add_theme_color_override("font_outline_color", Color(0.10, 0.07, 0.05))
	_label.add_theme_constant_override("outline_size", 8)
	_label.modulate.a = 0.0
	add_child(_label)


func show_caption(new_text: String, new_alpha: float) -> void:
	if _label == null:
		return
	_label.text = new_text
	_label.modulate.a = clampf(new_alpha, 0.0, 1.0)


func clear_caption() -> void:
	if _label != null:
		_label.text = ""
		_label.modulate.a = 0.0
