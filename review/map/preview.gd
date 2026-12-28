extends Node3D
## The slice to walk about in, from the yard to the station's steps, without the story. It uses the game's own
## stage, child and controls, and its own hours. Nothing is saved.
##
##   godot --path . res://scenes/map_preview.tscn             with the old city
##   godot --path . res://scenes/map_preview.tscn -- before   as main has it, to compare
##
## T lets the clock of 13 August run from seven o'clock, as fast as in the game (8 seconds to a minute):
## the morning in the lanes takes 13 and a half minutes until the train leaves. 1 to 8 choose an hour.

const Controls := preload("res://scripts/core/controls.gd")
const Player := preload("res://scripts/world/player.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Solid := preload("res://scripts/world/solid.gd")
const TownClock := preload("res://scripts/world/town_clock.gd")

const HOURS: Array = [["first_sun", "13 August, seven in the morning"], ["departure", "13 August, ten to nine"], ["noon", "noon"], ["july", "July, a quarter to six"],
		["july_lane", "the same hour, once the eyes are used to the shade"], ["july_late", "July, the walk home"], ["evening", "evening"], ["august", "14 August, dusk"]]
const HELP := "WASD walk    Shift hurry    C low    1-8 hour    T let the morning run    Esc free the mouse"
const SEVEN := 7 * 60
const SUN_UP := 8 * 60 + 50.0

var stage: Node3D
var station: Node3D
var child: Player
var clock := TownClock.new()

var _words: Label
var _left := 14.0


func _ready() -> void:
	var before := "before" in OS.get_cmdline_user_args()
	Settings.load_all()
	Controls.register()
	stage = load("res://scripts/world/lahore_stage.gd" if before else "res://review/map/stage.gd").new()
	add_child(stage)
	stage.build()
	station = load("res://scripts/world/rail/station.gd" if before else "res://review/map/station.gd").new()
	await station.build(stage)
	for door: Node3D in [stage.lane.home_door, stage.lane.neighbour_door, stage.lane.dyers_gate, stage.lane.south_gate]:
		door.swing(true, 0.0)
	stage.lane.gate_bar.visible = false
	stage.lane.south_bar.visible = false
	stage.lane.cart_road_edge.collision_layer = 0
	# Only here: main has a gap west of the small square (issue 22), and visitors should not fall into it.
	Solid.box(self, Vector3(-11.4, 1, 12.4), Vector3(0.4, 4, 7.0), 0.0, Solid.Layer.EDGE)
	child = Player.new()
	add_child(child)
	child.place(Vector3(1.0, 0.0, 1.8), -54.5, 0.0)
	child.camera.make_current()
	child.can_move = true
	child.can_look = true
	Settings.apply(get_window())
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var layer := CanvasLayer.new()
	_words = Label.new()
	_words.position = Vector2(24, 20)
	_words.add_theme_constant_override("outline_size", 6)
	_words.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	layer.add_child(_words)
	add_child(layer)
	hour(3)


## One of HOURS, at once.
func hour(i: int) -> void:
	clock.going = false
	stage.set_month(i == 7)
	stage.light_home_lamp(i == 7)
	stage.season.change(HOURS[i][0])
	station.show_time(SEVEN if i == 0 else 8 * 60 + 40)
	_say("%d  %s\n%s" % [i + 1, HOURS[i][1], HELP])


func _say(words: String) -> void:
	_words.text = words
	_words.visible = true
	_left = 14.0


func _process(delta: float) -> void:
	if _words == null:
		return
	_left -= delta
	_words.visible = _left > 0.0
	stage.season.advance(delta)
	if clock.going:
		clock.advance(delta)
		station.show_time(clock.minute)
		stage.season.between("first_sun", "departure", clampf((clock.minute - SEVEN) / (SUN_UP - SEVEN), 0.0, 1.0))


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo() or _words == null:
		return
	var key: int = (event as InputEventKey).physical_keycode
	if key >= KEY_1 and key <= KEY_8:
		hour(key - KEY_1)
	elif key == KEY_T:
		hour(0)
		clock.set_to(SEVEN)
		clock.going = true
		_say("The clock runs. It is seven; the train leaves at twenty to nine.\n" + HELP)
	elif key == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
