extends CanvasLayer
## Esc: the world stands still, with the way on, the settings, the controls and the way out.

const Controls := preload("res://scripts/core/controls.gd")
const MenuKit := preload("res://scripts/ui/menu_kit.gd")
const StoryNotes := preload("res://scripts/ui/story_notes.gd")
const RecentLines := preload("res://scripts/ui/recent_lines.gd")
const Settings := preload("res://scripts/core/settings.gd")
const SettingsPanel := preload("res://scripts/ui/settings_panel.gd")

signal resumed
signal left
signal settings_changed

const HANDS := [
	["W A S D", "walk"], ["Shift", "hurry"], ["Mouse or I J K L", "look"], ["Ctrl, or C", "go down low"], ["E", "talk, do"],
	["hold E", "listen"], ["Tab", "handkerchief"], ["R", "tie or untie a knot"], ["F8", "ink outline"],
]
## Without keys: the last two are done otherwise.
const FINGERS := 7

var save_ok := true
var heading: Label
var recent: Array[Array] = []
var _listen_key: Label
var _read: Button
var _notes: Button
var _home: Control
var _menu: PanelContainer
var _first: Button


func _init() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	add_child(MenuKit.shade(0.62))
	_home = CenterContainer.new()
	_home.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_home)
	_menu = MenuKit.panel(24)
	_home.add_child(_menu)
	var both := HBoxContainer.new()
	both.add_theme_constant_override("separation", 46)
	_menu.add_child(both)
	var list := MenuKit.column(4)
	both.add_child(list)
	heading = MenuKit.title("Paused")
	list.add_child(heading)
	_first = MenuKit.button("Go on", func() -> void: resumed.emit())
	list.add_child(_first)
	list.add_child(MenuKit.button("Settings", _open_settings))
	list.add_child(MenuKit.button("Leave to the cover", func() -> void: left.emit()))
	var note := "Continue from the last\nautomatic save." if save_ok else "Save failed. Check free space\nand folder permissions."
	list.add_child(MenuKit.text(note, 16))
	_notes = MenuKit.button("Story notes",_open_notes,22)
	list.add_child(_notes)
	var keys := GridContainer.new()
	keys.columns = 2
	keys.add_theme_constant_override("h_separation", 18)
	keys.add_theme_constant_override("v_separation", 3)
	var other := MenuKit.column(9)
	both.add_child(other)
	other.add_child(keys)
	for c: Array in HANDS.slice(0, FINGERS) if Controls.touching() else HANDS:
		var key := MenuKit.text(Controls.words(c[0]), 19, 0.0, MenuKit.Lettering.GOLD)
		keys.add_child(key)
		if c[0] == "hold E":
			_listen_key = key
			_listening_key()
		keys.add_child(MenuKit.text(c[1], 19))
	_read = MenuKit.button("Recent lines", _open_recent, 22)
	_read.disabled = recent.is_empty()
	other.add_child(_read)
	_first.grab_focus()
	add_to_group(MenuKit.Lettering.IN_CORNER)
	clear_corner()


## The menu or the settings, whichever is open, keep clear of what else lies in the corner.
func clear_corner() -> void:
	for panel: Control in _home.get_children():
		if panel.visible and not panel.is_queued_for_deletion():
			MenuKit.keep_clear(_home, panel)


func _open_notes() -> void:
	_menu.hide()
	var notes := StoryNotes.new()
	notes.closed.connect(func() -> void:
		_menu.show()
		_notes.grab_focus()
		MenuKit.keep_clear(_home,_menu))
	add_child(notes)


func _open_recent() -> void:
	if recent.is_empty():
		return
	_menu.visible = false
	var panel := RecentLines.new()
	panel.lines = recent
	panel.closed.connect(func() -> void:
		_menu.visible = true
		_read.grab_focus()
		MenuKit.keep_clear(_home, _menu))
	_home.add_child(panel)
	clear_corner()


func _listening_key() -> void:
	_listen_key.text = Controls.words("tap E" if Settings.tap_listen else "hold E")


func _open_settings() -> void:
	_menu.visible = false
	var panel := SettingsPanel.new()
	panel.changed.connect(func() -> void: settings_changed.emit())
	panel.closed.connect(func() -> void:
		_menu.visible = true
		_listening_key()
		_first.grab_focus()
		MenuKit.keep_clear(_home, _menu))
	_home.add_child(panel)
	clear_corner()


func _unhandled_input(event: InputEvent) -> void:
	if not _menu.visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		resumed.emit()
