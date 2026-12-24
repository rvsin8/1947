extends Control
## The game's cover: the project's cover picture with the title in its sky. It waits for the player,
## then fades to black and hands over. The picture is only framed and slowly closed in on, never altered.

signal begun

const Lettering := preload("res://scripts/core/lettering.gd")
const Picture: Texture2D = preload("res://assets/cover/cover.webp")

## Where the view closes in, in parts of the picture: the boy's face.
const HEART := Vector2(0.155, 0.175)
const FADE_IN := 1.8
const FADE_OUT := 0.9

var leaving := false

var _picture: TextureRect
var _title: Label
var _subtitle: Label
var _hint: PanelContainer
var _black: ColorRect
var _seconds := 0.0
var _left := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	_picture = TextureRect.new()
	_picture.texture = Picture
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)

	_title = Lettering.label("PUNJAB, 1947", Lettering.serif(600, 9), 88, Color(0.150, 0.100, 0.070))
	_subtitle = Lettering.label("The Crossing", Lettering.serif(580, 4), 38, Color(0.150, 0.100, 0.070))
	for l: Label in [_title, _subtitle]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(l)

	_hint = _note("Space / Enter / Click: begin", 22, Control.PRESET_BOTTOM_RIGHT)
	_note("After a photograph by Margaret Bourke-White, Delhi, 1947", 14, Control.PRESET_BOTTOM_LEFT)

	_black = ColorRect.new()
	_black.color = Color.BLACK
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_black)
	resized.connect(_frame)
	_frame()


## A line of text in a dark box, in one of the bottom corners.
func _note(text: String, font_size: int, corner: Control.LayoutPreset) -> PanelContainer:
	var note := PanelContainer.new()
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.add_theme_stylebox_override("panel", Lettering.box(font_size))
	note.add_child(Lettering.label(text, Lettering.sans(500), font_size, Lettering.CREAM))
	add_child(note)
	note.set_anchors_and_offsets_preset(corner, Control.PRESET_MODE_MINSIZE, 18)
	return note


func _process(delta: float) -> void:
	# A long first frame, while the world is being built, must not swallow the fade.
	_seconds += minf(delta, 0.05)
	_frame()
	var shown := smoothstep(0.0, FADE_IN, _seconds)
	if leaving:
		_left += delta
		shown = minf(shown, 1.0 - smoothstep(0.0, FADE_OUT, _left))
	_black.color.a = 1.0 - shown
	_hint.modulate.a = smoothstep(FADE_IN, FADE_IN + 1.0, _seconds) * (0.72 + 0.28 * cos(_seconds * 2.2))
	if leaving and _left >= FADE_OUT:
		set_process(false)
		begun.emit()


func _input(event: InputEvent) -> void:
	if leaving or not event.is_pressed() or event.is_echo():
		return
	var chosen := event is InputEventScreenTouch
	if event is InputEventKey:
		chosen = event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]
	elif event is InputEventMouseButton:
		chosen = event.button_index == MOUSE_BUTTON_LEFT
	if chosen:
		get_viewport().set_input_as_handled()
		leaving = true


## Fills the window from the top of the picture down, so that no window shape cuts off the boy's head.
func _frame() -> void:
	var full := Picture.get_size()
	var fill := maxf(size.x / full.x, size.y / full.y)
	var closer := 1.0 + 0.045 * (0.5 - 0.5 * cos(_seconds * 0.10))
	_picture.size = full * fill * closer
	var spare := size - full * fill
	_picture.position = Vector2(spare.x * 0.25, 0.0) - full * fill * (closer - 1.0) * Vector2(HEART.x, 0.0)
	# The title stands in the sky to the right of the boy.
	var left := full.x * fill * 0.335 + spare.x * 0.25
	for l: Label in [_title, _subtitle]:
		l.position.x = left
		l.size.x = size.x - left - 12.0
	_title.position.y = size.y * 0.018 - 10.0
	_subtitle.position.y = size.y * 0.018 + 86.0
