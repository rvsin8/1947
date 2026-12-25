extends CanvasLayer
## Somebody waits for an answer: the lines the child could say, one under the other. Arrow keys, mouse,
## stick or finger choose; E, Enter or a click says it. There is no hurry, and no line is marked as right.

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
	var face := Lettering.sans(520)
	var size := Lettering.grown(22)
	var most := minf(820.0 * Lettering.grow, Lettering.across * 0.86)
	var wide := 0.0
	for line: Array in lines:
		wide = maxf(wide, minf(face.get_string_size(_said(line[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 40.0, most))
	for line: Array in lines:
		var id: String = line[0]
		var b := MenuKit.button(_said(line[1]), func() -> void: _say(id), 22)
		b.name = "Say_" + id
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.x = wide
		list.add_child(b)
		_buttons.append(b)
	_root.resized.connect(_lay_out)
	_box.resized.connect(_lay_out)
	_box.modulate.a = 0.0
	_lay_out()
	_buttons[0].grab_focus()


## What is said stands in quotation marks; what is only done, in brackets.
func _said(words: String) -> String:
	return words if words.begins_with("(") else "“%s”" % words


## In the lower middle, where the captions stand, so that the face above stays free. It moves to the left
## of what else lies in the lower right corner.
func _lay_out() -> void:
	var at := Vector2((_root.size.x - _box.size.x) * 0.5, maxf(_root.size.y - _box.size.y - 46.0 * Lettering.grow, 8.0))
	var free := _root.size - Lettering.corner - Vector2(6, 6)
	if Lettering.corner != Vector2.ZERO and at.y + _box.size.y > free.y:
		at.x = maxf(minf(at.x, free.x - _box.size.x), 8.0)
	_box.position = at.round()


func clear_corner() -> void:
	_lay_out()


func _process(delta: float) -> void:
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
