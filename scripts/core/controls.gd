extends RefCounted
## Names the game's controls and gives each its keys and gamepad buttons.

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


static func register() -> void:
	for action: String in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.2)
		for code: Key in KEYS[action]:
			var key := InputEventKey.new()
			key.physical_keycode = code
			InputMap.action_add_event(action, key)
		if BUTTONS.has(action):
			var button := InputEventJoypadButton.new()
			button.button_index = BUTTONS[action]
			InputMap.action_add_event(action, button)
		if STICK.has(action):
			var push := InputEventJoypadMotion.new()
			push.axis = STICK[action][0]
			push.axis_value = STICK[action][1]
			InputMap.action_add_event(action, push)


## The right stick, for looking about.
static func look_stick() -> Vector2:
	for pad in Input.get_connected_joypads():
		var v := Vector2(Input.get_joy_axis(pad, JOY_AXIS_RIGHT_X), Input.get_joy_axis(pad, JOY_AXIS_RIGHT_Y))
		if v.length() > 0.18:
			return v * v.length()
	return Vector2.ZERO
