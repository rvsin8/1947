extends CanvasLayer
## Somebody waits for an answer: the lines the child could say, one under the other. Arrow keys, mouse,
## stick or finger choose; E, Enter or a click says it. There is no hurry, and no line is marked as right.

const Lettering := preload("res://scripts/core/lettering.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Punjabi := preload("res://scripts/story/radio_punjabi.gd")
const MenuKit := preload("res://scripts/ui/menu_kit.gd")

signal said(id: String)

## For so long the key that ended the last line does not yet choose an answer.
const BREATH := 0.35

## [name of the answer, words].
var lines: Array = []
var reminder := ""
var _note: Label

var _root: Control
var _box: PanelContainer
var _buttons: Array[Button] = []
var _writing := -1
var _age := 0.0
var _done := false
var _marked := 0


func _init() -> void:
	layer = 8


func _ready() -> void:
	add_to_group(Lettering.IN_CORNER)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	_root.add_child(MenuKit.shade(0.28))
	_box = MenuKit.panel(16)
	_root.add_child(_box)
	var list := MenuKit.column(4)
	_box.add_child(list)
	if reminder != "":
		_note = MenuKit.text("", 19, 0, Lettering.GOLD)
		_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		list.add_child(_note)
	for line: Array in lines:
		var id: String = line[0]
		var b := MenuKit.button("", func() -> void: _say(id), 22)
		b.name = "Say_" + id
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		list.add_child(b)
		b.focus_entered.connect(_remember.bind(_buttons.size()))
		_buttons.append(b)
	_read_choices()
	_root.resized.connect(_lay_out)
	_box.resized.connect(_lay_out)
	_box.minimum_size_changed.connect(_box.reset_size, CONNECT_DEFERRED)
	_box.modulate.a = 0.0
	_lay_out()
	_buttons[0].grab_focus()


## Keep a whole question in one language. Leave the story and the focused button intact.
func _read_choices() -> void:
	_writing = Settings.radio_script
	var script_id := _writing
	var choices: Array[String] = []
	if script_id in [1, 2, 3]:
		for line: Array in lines:
			if not Punjabi.LANE.child.has(line[1]):
				script_id = 0
				choices.clear()
				break
			choices.append(Punjabi.LANE.child[line[1]][script_id - 1])
	if choices.is_empty():
		for line: Array in lines:
			choices.append(line[1])
	var context := ""
	if reminder != "":
		context = Punjabi.caption(Punjabi.Text.NAMES.outside, reminder, script_id)
		if context == "":
			context = Punjabi.Text.NAMES.outside + ": " + reminder
	var face: Font = Lettering.GURMUKHI if script_id == 1 else (Lettering.SHAHMUKHI if script_id == 2 else Lettering.sans(520))
	var size := Lettering.grown(22)
	if script_id == 2 and _crowded_card():
		size = Lettering.grown(20)
	var most := minf(820.0 * Lettering.grow, Lettering.across * 0.86)
	var wide := 0.0
	for words in choices:
		wide = maxf(wide, minf(face.get_string_size(_said(words), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 40.0, most))
	if _note != null:
		wide = maxf(wide, minf(605.0 * Lettering.grow, most))
		_note.custom_minimum_size.x = wide
		_note.add_theme_font_override("font", face)
		_note.text_direction = Control.TEXT_DIRECTION_RTL if script_id == 2 else Control.TEXT_DIRECTION_LTR
		_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if script_id == 2 else HORIZONTAL_ALIGNMENT_LEFT
		_note.text = context
	for i in _buttons.size():
		var b := _buttons[i]
		b.add_theme_font_override("font", face)
		b.add_theme_font_size_override("font_size", size)
		b.text_direction = Control.TEXT_DIRECTION_RTL if script_id == 2 else Control.TEXT_DIRECTION_LTR
		b.alignment = HORIZONTAL_ALIGNMENT_RIGHT if script_id == 2 else HORIZONTAL_ALIGNMENT_LEFT
		for state in ["focus", "hover", "hover_pressed"]:
			var mark := b.get_theme_stylebox(state) as StyleBoxFlat
			mark.border_width_right = 3 if script_id == 2 else 0
			mark.border_width_left = 0 if script_id == 2 else 3
		b.text = _said(choices[i])
		b.custom_minimum_size.x = wide
	_box.reset_size()


## What is said stands in quotation marks; what is only done, in brackets.
func _said(words: String) -> String:
	return words if words.begins_with("(") else "“%s”" % words


func _crowded_card() -> bool:
	return lines.size() >= 5 and Lettering.grow > 1.0 and lines[0][1] in Punjabi.Text.CARD.what.values()


## In the lower middle, where the captions stand, so that the face above stays free. It moves to the left
## of what else lies in the lower right corner.
func _lay_out() -> void:
	# Five postcard choices already leave a tall touch target. On short
	# screens use the bottom margin to keep the paper above the list.
	var margin := 10.0 if _crowded_card() else 46.0 * Lettering.grow
	var at := Vector2((_root.size.x - _box.size.x) * 0.5, maxf(_root.size.y - _box.size.y - margin, 8.0))
	var free := _root.size - Lettering.corner - Vector2(6, 6)
	if Lettering.corner != Vector2.ZERO and at.y + _box.size.y > free.y:
		at.x = maxf(minf(at.x, free.x - _box.size.x), 8.0)
	_box.position = at.round()


func clear_corner() -> void:
	_lay_out()


func _remember(index: int) -> void:
	_marked = index


func _process(delta: float) -> void:
	if _writing != Settings.radio_script:
		_read_choices()
	_age += delta
	_box.modulate.a = clampf(_age / 0.25, 0.0, 1.0)
	# Pause and Recent words borrow focus. Keep the reply even if the player
	# switches scripts while reading.
	if get_viewport().gui_get_focus_owner() == null:
		_buttons[_marked].grab_focus()


func _say(id: String) -> void:
	if _done or _age < BREATH or get_tree().paused:
		return
	_done = true
	said.emit(id)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("use"):
		var now := get_viewport().gui_get_focus_owner()
		if now is Button and now in _buttons:
			(now as Button).pressed.emit()
	elif not (event.is_action_pressed("handkerchief") or event.is_action_pressed("knot") or event.is_action_pressed("crouch_toggle")):
		return
	get_viewport().set_input_as_handled()
