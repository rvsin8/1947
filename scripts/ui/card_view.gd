extends CanvasLayer
## The card to Mother's sister, while the child writes it: three ruled lines, filled one by one.

const Settings := preload("res://scripts/core/settings.gd")
const Punjabi := preload("res://scripts/language/punjabi.gd")
const Lettering := preload("res://scripts/core/lettering.gd")

const PAPER := Color(0.89, 0.83, 0.69)
const INK := Color(0.13, 0.12, 0.22)
const RULE := Color(0.13, 0.12, 0.22, 0.30)
const ROWS := 3
## Letters this large, unless a line would not fit into the window.
const SIZE := 24

var _root: Control
var _card: PanelContainer
var _rows: Array[Label] = []
var _original: Array[String] = [" ", " ", " "]
var _script := -1
var _fonts: Array[Font] = []
var _shown := 0.0
var _going := false


func _init() -> void:
	# Above the shade that lies behind the answers.
	layer = 9


func _ready() -> void:
	add_to_group("writing_card")
	for i in 3:
		_fonts.append(Punjabi.typeface(i))
	_fonts.append(Lettering.serif(480, 0))
	_script = Settings.punjabi
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_card = PanelContainer.new()
	_card.name = "Card"
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paper := StyleBoxFlat.new()
	paper.bg_color = PAPER
	paper.set_corner_radius_all(3)
	paper.shadow_color = Color(0, 0, 0, 0.35)
	paper.shadow_size = 9
	paper.content_margin_left = 26
	paper.content_margin_right = 26
	paper.content_margin_top = 10
	paper.content_margin_bottom = 14
	_card.add_theme_stylebox_override("panel", paper)
	_root.add_child(_card)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 3)
	_card.add_child(list)
	var wide := minf(920.0 * Lettering.grow, Lettering.across * 0.91)
	for i in ROWS:
		var row := Lettering.label(" ", Lettering.serif(480, 0), SIZE, INK)
		row.name = "Row%d" % i
		row.custom_minimum_size.x = wide
		var rule := StyleBoxFlat.new()
		rule.bg_color = Color(PAPER, 0.0)
		rule.border_color = RULE
		rule.border_width_bottom = 1
		row.add_theme_stylebox_override("normal", rule)
		list.add_child(row)
		_rows.append(row)
	_root.resized.connect(_fit)
	_card.resized.connect(_lay_out)
	_card.modulate.a = 0.0
	_fit()


## At the top, above whatever the child is just being asked.
func _lay_out() -> void:
	_card.position = Vector2((_root.size.x - _card.size.x) * 0.5, 16.0).round()


func _fit() -> void:
	for row in _rows.size():
		_rows[row].custom_minimum_size.x = minf(920.0 * Lettering.grow, _root.size.x * .91)
		_set_ink(row, _rows[row].visible_ratio)
	_card.reset_size()
	_lay_out()


func write(row: int, words: String, already := false) -> void:
	_original[row] = words
	_set_ink(row, 1.0 if already else 0.0)


func _set_ink(row: int, amount: float) -> void:
	var line := _rows[row]
	var words := _original[row]
	var script := _script if words == " " or Punjabi.LINES.has(words) else 3
	var face := _fonts[script]
	var rtl := script == 1
	if words != " " and script != 3:
		words = Punjabi.LINES[words][script]
	line.add_theme_font_override("font", face)
	line.language = ["pa_Guru", "pa_Arab", "pa_Latn", "en"][script]
	line.text_direction = Control.TEXT_DIRECTION_RTL if rtl else Control.TEXT_DIRECTION_LTR
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if rtl else HORIZONTAL_ALIGNMENT_LEFT
	# Show the complete glyphs in writing order after shaping, without
	# re-forming the previous character each time the pencil moves.
	line.visible_characters_behavior = TextServer.VC_GLYPHS_RTL if rtl else TextServer.VC_GLYPHS_LTR
	var size := mini(Lettering.grown(SIZE), 30)
	while size > 15 and (face.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > line.custom_minimum_size.x or face.get_height(size) > 43):
		size -= 1
	line.add_theme_font_size_override("font_size", size)
	line.text = words
	line.visible_ratio = amount


func lower_edge() -> float:
	return _card.position.y + _card.size.y


func put_away() -> void:
	_going = true


func _process(delta: float) -> void:
	if Settings.punjabi != _script:
		_script = Settings.punjabi
		_fit()
	_shown = move_toward(_shown, 0.0 if _going else 1.0, delta / 0.4)
	_card.modulate.a = _shown
	for line in _rows:
		line.visible_ratio = move_toward(line.visible_ratio, 1.0, delta / 1.3)
	if _going and _shown <= 0.0:
		queue_free()
