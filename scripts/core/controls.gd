extends RefCounted
## Names the game's controls and gives each its keys and gamepad buttons. What the player reads names
## the keys; with a gamepad in hand, `words` puts its buttons in their place.

const KEYS := {
	"move_forward": [KEY_W, KEY_UP],
	"move_back": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"hurry": [KEY_SHIFT],
	"crouch": [KEY_CTRL],
	"crouch_toggle": [KEY_C],
	"use": [KEY_E],
	"handkerchief": [KEY_TAB],
	"knot": [KEY_R],
	"pause": [KEY_ESCAPE],
	"ink": [KEY_F8],
	"month": [KEY_F9],
	"debug": [KEY_F10],
}
const BUTTONS := {
	"hurry": JOY_BUTTON_LEFT_STICK,
	"crouch": JOY_BUTTON_LEFT_SHOULDER,
	"crouch_toggle": JOY_BUTTON_B,
	"use": JOY_BUTTON_X,
	"handkerchief": JOY_BUTTON_Y,
	"knot": JOY_BUTTON_RIGHT_SHOULDER,
	"pause": JOY_BUTTON_START,
}
const STICK := {
	"move_forward": [JOY_AXIS_LEFT_Y, -1.0],
	"move_back": [JOY_AXIS_LEFT_Y, 1.0],
	"move_left": [JOY_AXIS_LEFT_X, -1.0],
	"move_right": [JOY_AXIS_LEFT_X, 1.0],
}
## What is written about a key, and the button or stick instead.
const PAD_WORDS := {
	"W A S D": "Left stick",
	"Mouse": "Right stick",
	"Shift": "Press left stick",
	"Ctrl": "LB",
	"C": "B",
	"E": "X",
	"Tab": "Y",
	"R": "RB",
	"Arrows or mouse": "Stick",
	"Space / Enter / Esc": "A / Start",
	"E / Space / Click": "X / A",
	"Esc": "Start",
}
## The same buttons are named otherwise on the gamepads of some makers.
const PAD_NAMES := {
	"sony": {"A": "Cross", "B": "Circle", "X": "Square", "Y": "Triangle", "LB": "L1", "RB": "R1", "Start": "Options"},
	"nintendo": {"A": "B", "B": "A", "X": "Y", "Y": "X", "LB": "L", "RB": "R", "Start": "+"},
}
const MAKERS := {
	"sony": ["ps3", "ps4", "ps5", "playstation", "dualshock", "dualsense", "sony"],
	"nintendo": ["nintendo", "switch", "joy-con", "joycon"],
}

## What the player holds: "" for the keyboard, otherwise "pad", "sony" or "nintendo".
static var pad := ""

static var _keys_in_words: RegEx


## Remembers what the player used last. Call it with every event.
static func notice(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		if pad == "":
			pad = _maker(Input.get_joy_name(event.device).to_lower())
	elif event is InputEventKey or event is InputEventMouseButton or (event is InputEventMouseMotion and event.relative.length() > 3.0):
		pad = ""


static func _maker(joy_name: String) -> String:
	for maker: String in MAKERS:
		for part: String in MAKERS[maker]:
			if joy_name.contains(part):
				return maker
	return "pad"


## A text that names keys, for the hands of this player.
static func words(text: String) -> String:
	if pad == "":
		return text
	if _keys_in_words == null:
		var keys := PAD_WORDS.keys()
		keys.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
		_keys_in_words = RegEx.create_from_string("\\b(?:%s)\\b" % "|".join(keys))
	var out := ""
	var from := 0
	for found in _keys_in_words.search_all(text):
		out += text.substr(from, found.get_start() - from)
		var names: PackedStringArray = str(PAD_WORDS[found.get_string()]).split(" / ")
		for i in names.size():
			names[i] = PAD_NAMES.get(pad, {}).get(names[i], names[i])
		out += " / ".join(names)
		from = found.get_end()
	return out + text.substr(from)


static func register() -> void:
	for action: String in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.2)
		for code: Key in KEYS[action]:
			var key := InputEventKey.new()
			key.physical_keycode = code
			_add(action, key)
		if BUTTONS.has(action):
			_add(action, _button(BUTTONS[action]))
		if STICK.has(action):
			var push := InputEventJoypadMotion.new()
			push.axis = STICK[action][0]
			push.axis_value = STICK[action][1]
			_add(action, push)
	# Godot's own menu actions know the cross and the stick of a gamepad, but no button for yes and no.
	_add("ui_accept", _button(JOY_BUTTON_A))
	_add("ui_cancel", _button(JOY_BUTTON_B))


static func _button(index: JoyButton) -> InputEventJoypadButton:
	var button := InputEventJoypadButton.new()
	button.button_index = index
	return button


## Counts from every keyboard and gamepad, not only from the first.
static func _add(action: String, event: InputEvent) -> void:
	event.device = -1
	if not InputMap.action_has_event(action, event):
		InputMap.action_add_event(action, event)


## The right stick, for looking about.
static func look_stick() -> Vector2:
	for pad in Input.get_connected_joypads():
		var v := Vector2(Input.get_joy_axis(pad, JOY_AXIS_RIGHT_X), Input.get_joy_axis(pad, JOY_AXIS_RIGHT_Y))
		if v.length() > 0.18:
			return v * v.length()
	return Vector2.ZERO
