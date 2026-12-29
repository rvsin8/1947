extends PanelContainer
## The settings: sound, view, text. Changes count at once and are kept when the panel is closed.

const Controls := preload("res://scripts/core/controls.gd")
const Lettering := preload("res://scripts/core/lettering.gd")
const MenuKit := preload("res://scripts/ui/menu_kit.gd")
const Settings := preload("res://scripts/core/settings.gd")

signal closed
signal changed


func _ready() -> void:
	# Leave both lower corners and the Back button clear at 145% phone
	# lettering without shrinking any of the controls.
	var small := Lettering.grow > 1.20
	add_theme_stylebox_override("panel", MenuKit.frame(12 if small else 22))
	var list := MenuKit.column(3 if small else 5)
	add_child(list)
	list.add_child(MenuKit.title("Settings"))
	list.add_child(MenuKit.slider("Sound", 0.0, 1.0, 0.05, Settings.volume, func(v: float) -> void: _change("volume", v)))
	list.add_child(MenuKit.slider("Speed of looking about", 0.2, 3.0, 0.1, Settings.mouse_speed, func(v: float) -> void: _change("mouse_speed", v)))
	list.add_child(MenuKit.slider("Brightness", 0.7, 1.6, 0.05, Settings.brightness, func(v: float) -> void: _change("brightness", v)))
	list.add_child(MenuKit.slider("Angle of view", 55.0, 85.0, 1.0, Settings.view_angle, func(v: float) -> void: _change("view_angle", v)))
	list.add_child(MenuKit.slider("Size of the captions", 0.8, 1.6, 0.1, Settings.text_size, func(v: float) -> void: _change("text_size", v)))
	list.add_child(MenuKit.choice("Punjabi lines", ["Gurmukhi + English", "Shahmukhi + English", "Latin + English", "English only"], Settings.punjabi, func(n: int) -> void: _change("punjabi", n)))
	list.add_child(MenuKit.choice("Picture", ["fine", "lighter, for slower computers", "lightest"], Settings.picture, func(n: int) -> void: _change("picture", n)))
	# On a small screen, where everything is larger, two of these stand side by side.
	var ticks := GridContainer.new()
	ticks.columns = 2
	ticks.add_theme_constant_override("h_separation", 30)
	ticks.add_theme_constant_override("v_separation", 5)
	list.add_child(ticks)
	ticks.add_child(MenuKit.toggle("Invert vertical look", Settings.invert_look, func(on: bool) -> void: _change("invert_look", on)))
	ticks.add_child(MenuKit.toggle("Reduce motion", Settings.steady_view, func(on: bool) -> void: _change("steady_view", on)))
	ticks.add_child(MenuKit.toggle("Ink outline" if Controls.touching() else "Ink outline (F8)", Settings.ink, func(on: bool) -> void: _change("ink", on)))
	ticks.add_child(MenuKit.toggle("Tap to listen", Settings.tap_listen, func(on: bool) -> void: _change("tap_listen", on)))
	var back := MenuKit.button("Back", close)
	if Controls.can_fill_screen():
		ticks.add_child(MenuKit.toggle("Full screen", Settings.full_screen, func(on: bool) -> void: _change("full_screen", on)))
		ticks.add_child(back)
	else:
		list.add_child(back)
	back.grab_focus()


func _change(what: String, value: Variant) -> void:
	match what:
		"volume":
			Settings.volume = value
		"mouse_speed":
			Settings.mouse_speed = value
		"view_angle":
			Settings.view_angle = value
		"brightness":
			Settings.brightness = value
		"punjabi":
			Settings.punjabi = value
		"text_size":
			Settings.text_size = value
		"invert_look":
			Settings.invert_look = value
		"tap_listen":
			Settings.tap_listen = value
		"steady_view":
			Settings.steady_view = value
		"ink":
			Settings.ink = value
		"full_screen":
			Settings.full_screen = value
		"picture":
			Settings.picture = value
			Settings.picture_chosen = true
			Settings.extra = 0
	Settings.apply(get_window())
	changed.emit()


func close() -> void:
	Settings.save_all()
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
