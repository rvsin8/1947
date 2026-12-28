extends Node3D
## The cast on its own: the family's courtyard in the game's light, without story, captions or saves.
## Left and Right: another person. Tab: old figure and new. Up and Down: another movement. L: another hour.
## Hold the right mouse button and move to look around; the wheel comes nearer. C: the child's height, low or standing.

const Cast := preload("res://scripts/cast/cast.gd")
const Person := preload("res://scripts/world/person.gd")
const Stage := preload("res://scripts/world/lahore_stage.gd")

const PEOPLE := [["Mother", "mother"], ["Father", "father"], ["Grandfather", "elder_up"], ["Grandfather", "elder"], ["Little sister", "girl_up"],
		["Little sister", "girl"], ["Neighbour", "aunt"], ["Man with the newspaper", "reader"]]
const LIGHTS := ["july", "sunday", "first_sun", "departure", "august", "night_home", "october"]
const MARK := Vector3(0.35, 0.0, -0.75)

var stage: Node3D
var person: Node3D
var camera := Camera3D.new()
var words := Label.new()
var at := 0
var light := 0
var movement := 0
var fresh := true
var low := false
var around := Vector2(-0.12, 0.0)
var far := 1.9


func _ready() -> void:
	stage = Stage.new()
	add_child(stage)
	for task: Callable in stage.tasks():
		task.call()
	add_child(camera)
	camera.fov = 45.0
	camera.make_current()
	var layer := CanvasLayer.new()
	add_child(layer)
	words.position = Vector2(18, 14)
	words.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	words.add_theme_constant_override("outline_size", 6)
	layer.add_child(words)
	_show()


func _show() -> void:
	if person != null:
		person.free()
	person = Person.new(PEOPLE[at][0], PEOPLE[at][1])
	add_child(person)
	person.stand(MARK, 0.0)
	person.be(true)
	person.gaze = camera
	if fresh:
		var figure := Cast.attach(person)
		var moves := _moves(figure)
		if movement > 0 and movement <= moves.size():
			figure.perform(moves[movement - 1], MARK + Vector3(-6.0, 1.6, 4.0))
	_say()


func _moves(figure: Node3D) -> Array:
	return Array(figure.player.get_animation_list()).filter(func(n: String) -> bool: return n not in ["idle", "hold", "RESET"]) if figure.wearing() else []


func _say() -> void:
	words.text = "%s   ·   %s   ·   %s" % [PEOPLE[at][0], "new figure" if fresh else "figure in the game now", LIGHTS[light]]


func _process(_delta: float) -> void:
	var eye: float = person.eye
	var from := Vector3(sin(around.x) * far, 0.0, cos(around.x) * far)
	camera.position = MARK + from + Vector3(0, (0.9 if low else 1.4), 0)
	camera.look_at(MARK + Vector3(0, minf(eye - 0.12, 1.32) + around.y, 0))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		around += Vector2(-event.relative.x * 0.006, event.relative.y * 0.003)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			far = maxf(far - 0.12, 0.6)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			far = minf(far + 0.12, 4.0)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_LEFT, KEY_RIGHT:
				at = wrapi(at + (1 if event.keycode == KEY_RIGHT else -1), 0, PEOPLE.size())
				movement = 0
				_show()
			KEY_TAB:
				fresh = not fresh
				_show()
			KEY_UP, KEY_DOWN:
				movement = wrapi(movement + (1 if event.keycode == KEY_UP else -1), 0, 3)
				_show()
			KEY_L:
				light = (light + 1) % LIGHTS.size()
				stage.season.change(LIGHTS[light], 0.6)
				_say()
			KEY_C:
				low = not low
