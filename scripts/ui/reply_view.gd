extends CanvasLayer
## Somebody waits for an answer: the lines the child could say, one under the other. Arrow keys, mouse,
## stick or finger choose; E, Enter or a click says it. There is no hurry, and no line is marked as right.

const Choices := preload("res://scripts/ui/choice_readings.gd")
const Lettering := preload("res://scripts/core/lettering.gd")
const MenuKit := preload("res://scripts/ui/menu_kit.gd")

signal said(id: String)

## For so long the key that ended the last line does not yet choose an answer.
const BREATH := 0.35

## [name of the answer, words].
var lines: Array = []

var _root: Control
var _box: PanelContainer
var _buttons: Array[Button] = []
var _age := 0.0
var _done := false
var _readings: Choices
var _writing: CanvasLayer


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
	for line: Array in lines:
		var id: String = line[0]
		var b := MenuKit.button(_said(line[1]), func() -> void: _say(id), 22)
		b.name = "Say_" + id
		list.add_child(b)
		_buttons.append(b)
	_readings = Choices.new(_buttons, lines)
	_writing = get_tree().get_first_node_in_group("writing_card")
	_root.resized.connect(_lay_out)
	_box.resized.connect(_lay_out)
	_box.modulate.a = 0.0
	_lay_out()
	_buttons[0].grab_focus()


## What is said stands in quotation marks; what is only done, in brackets.
func _said(words: String) -> String:
	if words == "Say nothing.":
		return "(Say nothing.)"
	if "“" in words:
		return words
	return words if words.begins_with("(") else "“%s”" % words


## In the lower middle, where the captions stand, so that the face above stays free. It moves to the left
## of what else lies in the lower right corner.
func _above() -> float:
	return _writing.lower_edge() if is_instance_valid(_writing) else 0.0


func _lay_out() -> void:
	var taken := _above()
	if _readings.fit(_root.size, taken):
		_box.reset_size()
	var foot := 16.0 if taken > 0 else 46.0 * Lettering.grow
	var at := Vector2((_root.size.x - _box.size.x) * 0.5, maxf(_root.size.y - _box.size.y - foot, taken + 8.0))
	var free := _root.size - Lettering.corner - Vector2(6, 6)
	if Lettering.corner != Vector2.ZERO and at.y + _box.size.y > free.y:
		at.x = maxf(minf(at.x, free.x - _box.size.x), 8.0)
	_box.position = at.round()


func clear_corner() -> void:
	_lay_out()


func _process(delta: float) -> void:
	if _readings != null and _readings.fit(_root.size, _above()):
		_box.reset_size()
		_lay_out()
	_age += delta
	_box.modulate.a = clampf(_age / 0.25, 0.0, 1.0)
	# The pause menu takes the mark with it when it closes.
	if get_viewport().gui_get_focus_owner() == null:
		_buttons[0].grab_focus()


func _say(id: String) -> void:
	if _done or _age < BREATH:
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
