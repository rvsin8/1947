extends CanvasLayer
## The card to Mother's sister, while the child writes it: three ruled lines, filled one by one.

const Lettering := preload("res://scripts/core/lettering.gd")

const Settings := preload("res://scripts/core/settings.gd")
const Punjabi := preload("res://scripts/story/radio_punjabi.gd")

const PAPER := Color(0.89, 0.83, 0.69)
const INK := Color(0.13, 0.12, 0.22)
const RULE := Color(0.13, 0.12, 0.22, 0.30)
const ROWS := 3
## Letters this large, unless a line would not fit into the window.
const SIZE := 24

var _root: Control
var _card: PanelContainer
var _rows: Array[Label] = []
var _original: Array[String] = ["", "", ""]
var _back := false
var _writing := 0
var _shown := 0.0
var _going := false


func _init() -> void:
	# Above the shade that lies behind the answers.
	layer = 9


func _ready() -> void:
	_writing = Settings.radio_script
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
	var wide := minf(780.0 * Lettering.grow, Lettering.across * 0.90)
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
	_root.resized.connect(_lay_out)
	_card.resized.connect(_lay_out)
	_card.minimum_size_changed.connect(_card.reset_size, CONNECT_DEFERRED)
	_card.modulate.a = 0.0
	_lay_out()


## At the top, above whatever the child is just being asked.
func _lay_out() -> void:
	_card.position = Vector2((_root.size.x - _card.size.x) * 0.5, minf(_root.size.y * 0.085, 60.0) / Lettering.grow / Lettering.grow).round()


func write(row: int, words: String) -> void:
	var line := _rows[row]
	_original[row] = words
	var translations: Array = Punjabi.ADDRESS[row] if _back else Punjabi.LANE.child.get(words, [])
	var script_id := _writing if not translations.is_empty() else 0
	var ink_face: Font = Lettering.GURMUKHI if script_id == 1 else (Lettering.SHAHMUKHI if script_id == 2 else Lettering.serif(480, 0))
	line.add_theme_font_override("font", ink_face)
	line.text_direction = Control.TEXT_DIRECTION_RTL if script_id == 2 else Control.TEXT_DIRECTION_LTR
	if not _back:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if script_id == 2 else HORIZONTAL_ALIGNMENT_LEFT
	if script_id in [1, 2, 3]:
		words = translations[script_id - 1]
	var size := Lettering.grown(SIZE)
	var face := line.get_theme_font("font")
	while size > 12 and face.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > line.custom_minimum_size.x:
		size -= 1
	line.add_theme_font_size_override("font_size", size)
	line.text = words
	line.visible_ratio = 0.0


func turn_over() -> void:
	_original.fill("")
	_back = true
	_writing = Settings.radio_script
	_shown = 0.0
	_card.modulate.a = 0.0
	for line in _rows:
		line.text = " "
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func put_away() -> void:
	_going = true


func _process(delta: float) -> void:
	if _writing != Settings.radio_script:
		_writing = Settings.radio_script
		for i in ROWS:
			if _original[i] != "":
				var progress := _rows[i].visible_ratio
				write(i, _original[i])
				_rows[i].visible_ratio = progress
	_shown = move_toward(_shown, 0.0 if _going else 1.0, delta / 0.4)
	_card.modulate.a = _shown
	for line in _rows:
		line.visible_ratio = move_toward(line.visible_ratio, 1.0, delta / 1.3)
	if _going and _shown <= 0.0:
		queue_free()
