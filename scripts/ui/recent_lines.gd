extends PanelContainer
## Reread only what reached Kiran in this session. This view has no path
## back to a conversation, a decision, a handkerchief knot or a clock.

const MenuKit := preload("res://scripts/ui/menu_kit.gd")
const Caption := preload("res://scripts/core/caption_display.gd")
const Settings := preload("res://scripts/core/settings.gd")

signal closed

var lines: Array[Array] = []
var _at := 0
var _words: Caption
var _name: Label
var _count: Label
var _back: Button
var _earlier: Button
var _later: Button


func _ready() -> void:
	name = "Reader"
	add_theme_stylebox_override("panel", MenuKit.frame(24))
	var stack := MenuKit.column(14)
	add_child(stack)
	var top := HBoxContainer.new()
	stack.add_child(top)
	_name = MenuKit.title("", 32)
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_count = MenuKit.text("", 21)
	top.add_child(_name)
	top.add_child(_count)
	_words = Caption.new()
	_words.in_reader = true
	_words.reading = Settings.punjabi
	_words.room = .98
	_words.font_size = roundi(34.0 * maxf(1.0, Settings.text_size))
	stack.add_child(_words)
	_words._box.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 9)
	stack.add_child(foot)
	_back = MenuKit.button("Back", close, 22)
	_earlier = MenuKit.button("Earlier", _turn.bind(-1), 22)
	_later = MenuKit.button("Later", _turn.bind(1), 22)
	foot.add_child(_back)
	foot.add_child(_earlier)
	foot.add_child(_later)
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(space)
	foot.add_child(MenuKit.choice("Read", ["Gurmukhi", "Shahmukhi", "Latin", "English"],
			_words.reading, _read_in))
	add_to_group(MenuKit.Lettering.IN_CORNER)
	get_viewport().size_changed.connect(_fit)
	_fit()
	_turn(lines.size() - 1)
	_back.grab_focus()


func clear_corner() -> void:
	_fit()


func _fit() -> void:
	var window := get_viewport_rect().size
	var available := window.x - MenuKit.Lettering.corner.x - 80.0
	_words.custom_minimum_size = Vector2(minf(available, window.x * .78), minf(window.y * .55, 510.0))
	if is_inside_tree():
		MenuKit.keep_clear(get_parent(), self)


func _turn(step: int) -> void:
	_at = clampi(_at + step, 0, lines.size() - 1)
	var who: String = lines[_at][0]
	if who == "":
		who = "Scene" if str(lines[_at][1]).begins_with("(") else "Kiran"
	_name.text = who
	_count.text = "Recent lines     %d / %d" % [_at + 1, lines.size()]
	var at_edge := (_at == 0 and _earlier.has_focus()) or (_at == lines.size() - 1 and _later.has_focus())
	_earlier.disabled = _at == 0
	_later.disabled = _at == lines.size() - 1
	if at_edge:
		_back.grab_focus()
	_read_in(_words.reading)


func _read_in(which: int) -> void:
	var words: String = lines[_at][1]
	_words.reading = which
	_words.show_caption(words, 1.0, words)


func close() -> void:
	hide()
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		close()
	elif event.is_action_pressed("ui_up", true) or event.is_action_pressed("ui_page_up"):
		_turn(-1)
	elif event.is_action_pressed("ui_down", true) or event.is_action_pressed("ui_page_down"):
		_turn(1)
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_turn(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
	else:
		return
	get_viewport().set_input_as_handled()
