extends CanvasLayer
## Everything a finger needs on a screen without keys. The left thumb walks from wherever it comes
## down, a finger on the right looks about, and round buttons stand for the keys; the hints call them
## by the words written on them. Nothing of this is seen until the screen is touched.

const Controls := preload("res://scripts/core/controls.gd")
const Lettering := preload("res://scripts/core/lettering.gd")

## How far the thumb goes for a full walk, how far out it hurries, and how far it can stray before the
## middle follows. All lengths here grow with the lettering.
const REACH := 60.0
const HURRY_FROM := 98.0
const LEASH := 116.0
## A finger's way turns the view this much further than a mouse's.
const TURN := 1.5
## Left of this part of the width a finger walks, right of it a finger looks.
const HALVES := 0.45
## [action, word, distance from the right, distance from the bottom or, below 0, from the top, radius].
const BUTTONS: Array = [
	["use", "Use", 112.0, 122.0, 56.0],
	["crouch_toggle", "Low", 236.0, 76.0, 42.0],
	["handkerchief", "Cloth", 88.0, 246.0, 42.0],
	["pause", "Pause", 54.0, -48.0, 36.0],
]
## Where the thumb is expected, seen from the bottom left corner.
const REST := Vector2(138.0, 142.0)
const NOBODY := -1
## A close shot still allows Pause and advancing the current line.
var watch_only := false:
	set(value):
		if value and not watch_only:
			let_go()
		watch_only = value

var game: Node  # main.gd

var _face := Lettering.sans(560)
var _sheet: Control
var _walker := NOBODY
var _looker := NOBODY
var _from := Vector2.ZERO
var _thumb := Vector2.ZERO
## Which finger holds which button.
var _held: Dictionary = {}
var _drawn: Array = []


## How much of the width the thumbs need on the left and on the right.
static func taken() -> Vector2:
	return Vector2((REST.x + REACH + 8.0) * Lettering.grow, maxf(292.0 * Lettering.grow, Lettering.corner.x + 14.0))


func _init() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_sheet = Control.new()
	_sheet.name = "Sheet"
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.visible = false
	_sheet.draw.connect(_draw_all)
	add_child(_sheet)


func shown() -> bool:
	return _sheet.visible


func _process(_delta: float) -> void:
	_show_or_hide()


func _show_or_hide() -> void:
	var on: bool = Controls.touching() and game.touch_active()
	if not on:
		if _sheet.visible:
			let_go()
			_sheet.visible = false
		return
	_sheet.visible = true
	var now := [_sheet.size, _from, _thumb, _walker, _held.values(), Lettering.grow, Lettering.corner]
	for b: Array in BUTTONS:
		now.append(is_offered(b[0]))
		now.append(is_lit(b[0]))
	if now != _drawn:
		_drawn = now
		_sheet.queue_redraw()


## The handkerchief is Mother's until she gives it.
func is_offered(action: String) -> bool:
	if watch_only:
		return action == "pause" or (action == "use" and game.story.speaking)
	return action != "handkerchief" or game.touch_cloth()


## The button would do something, or is doing it.
func is_lit(action: String) -> bool:
	match action:
		"use":
			return game.touch_prompt()
		"crouch_toggle":
			return game.player.crouching
	return false


func middle_of(button: Array) -> Vector2:
	var from_edge := Vector2(button[2], button[3]) * Lettering.grow
	if from_edge.y < 0.0:
		return Vector2(_sheet.size.x - from_edge.x, -from_edge.y)
	# All of them stand above what else lies in this corner: the lowest is 34 from the edge.
	var lift := maxf(Lettering.corner.y + 4.0 - 34.0 * Lettering.grow, 0.0)
	return Vector2(_sheet.size.x - from_edge.x, _sheet.size.y - from_edge.y - lift)


# ---------------------------------------------------------------- fingers

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not Controls.touching():
		# The first finger after a key counts at once.
		Controls.notice(event)
		_show_or_hide()
	if not _sheet.visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_down(event.index, event.position)
		else:
			_up(event.index)
	elif event is InputEventScreenDrag:
		_move(event.index, event.position, event.relative)
	else:
		return
	get_viewport().set_input_as_handled()


func _down(finger: int, at: Vector2) -> void:
	_up(finger)
	for b: Array in BUTTONS:
		if is_offered(b[0]) and at.distance_to(middle_of(b)) < b[4] * Lettering.grow * 1.2:
			_held[finger] = b[0]
			_send(b[0], true)
			return
	if watch_only:
		return
	if at.x < _sheet.size.x * HALVES:
		if _walker == NOBODY:
			_walker = finger
			_from = at
			_thumb = at
	elif _looker == NOBODY:
		_looker = finger


func _move(finger: int, at: Vector2, by: Vector2) -> void:
	if finger == _walker:
		_thumb = at
		var leash := LEASH * Lettering.grow
		if _from.distance_to(_thumb) > leash:
			_from = _thumb + _thumb.direction_to(_from) * leash
		_walk(_thumb - _from)
	elif finger == _looker or _held.get(finger, "") == "use":
		# The thumb that listens can look about too.
		game.player.turn(by * TURN)


func _up(finger: int) -> void:
	if finger == _walker:
		_walker = NOBODY
		_walk(Vector2.ZERO)
	elif finger == _looker:
		_looker = NOBODY
	elif _held.has(finger):
		var action: String = _held[finger]
		_held.erase(finger)
		_send(action, false)


## Every finger counts as lifted, for example when a menu opens under it.
func let_go() -> void:
	for finger: int in _held.keys():
		_up(finger)
	_up(_walker)
	_looker = NOBODY


func _walk(push: Vector2) -> void:
	var way := (push / (REACH * Lettering.grow)).limit_length(1.0)
	for side: Array in [["move_left", -way.x], ["move_right", way.x], ["move_forward", -way.y], ["move_back", way.y]]:
		if side[1] > 0.0:
			Input.action_press(side[0], side[1])
		else:
			Input.action_release(side[0])
	if push.length() > HURRY_FROM * Lettering.grow:
		Input.action_press("hurry")
	else:
		Input.action_release("hurry")


func _send(action: String, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)


# ---------------------------------------------------------------- drawing

func _draw_all() -> void:
	var g := Lettering.grow
	if not watch_only:
		var walking := _walker != NOBODY
		var middle := _from if walking else Vector2(REST.x * g, _sheet.size.y - REST.y * g)
		_ring(middle, REACH * g, Color(Lettering.CREAM, 0.40 if walking else 0.22), 0.16)
		var knob := middle + (_thumb - _from).limit_length(HURRY_FROM * g) if walking else middle
		_sheet.draw_circle(knob, 25.0 * g, Color(Lettering.CREAM, 0.42 if walking else 0.18), true, -1.0, true)
	for b: Array in BUTTONS:
		if not is_offered(b[0]):
			continue
		var at := middle_of(b)
		var held: bool = b[0] in _held.values()
		var lit := is_lit(b[0])
		var color := Lettering.GOLD if lit or held else Lettering.CREAM
		_ring(at, b[4] * g, Color(color, 0.95 if lit or held else 0.45), 0.80 if held else 0.58)
		var size := roundi((21.0 if b[4] > 50.0 else 17.0) * g)
		var wide := _face.get_string_size(b[1], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		_sheet.draw_string(_face, at + Vector2(-wide * 0.5, size * 0.34), b[1], HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(color, 1.0 if lit or held else 0.95))


func _ring(at: Vector2, radius: float, edge: Color, dark: float) -> void:
	_sheet.draw_circle(at, radius, Color(Lettering.BOX, dark), true, -1.0, true)
	_sheet.draw_arc(at, radius, 0.0, TAU, 56, edge, 2.2 * Lettering.grow, true)
