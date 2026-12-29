extends Control
## The child, the knot and the distant morning train.

signal begun
signal morning
signal places
signal continued
signal quitted

const Controls := preload("res://scripts/core/controls.gd")
const Lettering := preload("res://scripts/core/lettering.gd")
const MenuKit := preload("res://scripts/ui/menu_kit.gd")
const SettingsPanel := preload("res://scripts/ui/settings_panel.gd")
const Settings := preload("res://scripts/core/settings.gd")
const StoryNotes := preload("res://scripts/ui/story_notes.gd")
const Text := preload("res://scripts/story/script_text.gd")
const Picture: Texture2D = preload("res://assets/cover/knot.png")

## Where the view closes in, in parts of the picture: the knot.
const HEART := Vector2(0.237, 0.56)
const FADE_IN := 1.8
const FADE_OUT := 0.9

## Set before the cover is added: there is a story to go on with, and where it stands.
var can_continue := false
var unreadable := false
var kept_words := ""
var leaving := false

var _thread: Control
var _loading := -1.0
var _picture: TextureRect
var _title: Label
var _subtitle: Label
var _corner: Control
var _side: MarginContainer
var _menu: PanelContainer
var _first: Button
var _begin: Button
var _morning: Button
var _notes: Button
var _places: Button
var _armed: Button
var _credits_open := false
const REPLACE := "Replace save?"
var _directions := {}
var _labels := {}
var _black: ColorRect
var _chosen: Signal
var _seconds := 0.0
var _left := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	add_to_group(Lettering.IN_CORNER)
	_picture = TextureRect.new()
	_picture.texture = Picture
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)

	_title = Lettering.label("PUNJAB, 1947", Lettering.serif(530, 4), 80, Color("17263f"))
	_subtitle = Lettering.label("The Crossing", Lettering.serif(480, 1), 38, Color("8a3524"))
	for l: Label in [_title, _subtitle]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(l)

	_build_menu()

	_black = ColorRect.new()
	_black.color = Color.BLACK
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_black)
	resized.connect(_frame)
	_frame()


func _build_menu() -> void:
	_corner = Control.new()
	_corner.set_anchors_preset(Control.PRESET_FULL_RECT)
	_corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_corner)
	_menu = MenuKit.panel(10)
	_menu.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_menu.name = "Menu"
	_corner.add_child(_menu)
	var list := MenuKit.column(1)
	_menu.add_child(list)
	if can_continue:
		_first = MenuKit.button("Continue", func() -> void: _leave(continued))
		list.add_child(_first)
		if kept_words != "":
			var where := MenuKit.text(kept_words, 15, 0.0, Color("7d3528"))
			var inset := MarginContainer.new()
			where.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			inset.add_theme_constant_override("margin_bottom", 6)
			inset.add_child(where)
			list.add_child(inset)
	if unreadable:
		list.add_child(MenuKit.text("Couldn’t read the saved story.", 16, 0.0, Color("7d3528")))
	_begin = MenuKit.button("Begin", func() -> void: _on_begin(_begin, begun))
	list.add_child(_begin)
	if _first == null:
		_first = _begin
	_morning = MenuKit.button(Text.PARTS["train"], func() -> void: _on_begin(_morning, morning))
	list.add_child(_morning)
	_places = MenuKit.button("Places of refuge", func() -> void: _leave(places))
	list.add_child(_places)
	_directions = {_begin: "Full story · July", _morning: "Skip to 13 August", _places: "Separate visit"}
	list.add_child(MenuKit.button("Settings", _open_settings))
	_notes = MenuKit.button("Story notes",_open_notes)
	list.add_child(_notes)
	list.add_child(MenuKit.button("Credits", _open_credits))
	if not Controls.in_browser:
		list.add_child(MenuKit.button("Quit", func() -> void: _leave(quitted)))
	for item in list.get_children():
		if item is Button:
			_ink(item)
	_menu.resized.connect(_place_menu)
	_corner.resized.connect(_place_menu)
	_place_menu()
	call_deferred("_focus_when_ready")


func _focus_when_ready() -> void:
	if _loading < 0.0 and _corner.visible:
		_first.grab_focus()


## A seam like the hem Kiran will tie. Each pair of stitches corresponds
## to work already done by the stage, never to elapsed time.
func stitch(fraction: float) -> void:
	if fraction>=1.0:
		_loading = -1.0
		if is_instance_valid(_thread):
			_thread.queue_free()
		_corner.show()
		_place_menu()
		_seconds = FADE_IN*0.73
		_focus_when_ready()
		return
	_loading = fraction
	if _thread==null:
		_corner.hide()
		_thread = Control.new()
		_thread.mouse_filter = MOUSE_FILTER_IGNORE
		_thread.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(_thread)
		_thread.draw.connect(_embroider)
		_thread.resized.connect(_thread.queue_redraw)
	_black.color.a = 0.0
	_thread.queue_redraw()


func _embroider() -> void:
	if _loading<0.0:
		return
	var centre := size*Vector2(0.66,0.536)
	var ink := Color("8a3524")
	var step := minf(13.0,size.x*0.31/30.0)
	for j in 30:
		var p := centre + Vector2((j-14.5)*step,0)
		var direction := Vector2(step*0.395,step*(0.44 if j%2 else -0.44))
		_thread.draw_line(p-direction,p+direction,ink if j<roundi(30.0*_loading) else Color(ink,0.18),2.8,true)
	var f := Lettering.serif(560,1)
	var words := "Lahore,  July 1947"
	var size_px := Lettering.grown(25)
	_thread.draw_string(f,centre+Vector2(-242,52),words,HORIZONTAL_ALIGNMENT_CENTER,484,size_px,Color("17263f"))


func _ink(item: Button) -> void:
	var route := item in _directions
	item.alignment = HORIZONTAL_ALIGNMENT_LEFT if route else HORIZONTAL_ALIGNMENT_CENTER
	item.custom_minimum_size.x = roundf(420.0 * Lettering.grow)
	item.focus_entered.connect(func() -> void:
		if _armed != item:
			_disarm())
	if route:
		# Keep the route on the same line, with a fixed hit area even when confirming.
		var label := Lettering.label(_directions[item], Lettering.sans(545), 19, Color("7d3528"))
		label.set_anchors_preset(Control.PRESET_FULL_RECT)
		label.offset_right = -24.0
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		item.add_child(label)
		item.accessibility_description = label.text
		_labels[item] = label
	# Four small lozenges meet in the centre, like the corners of a sewn flower.
	item.draw.connect(_mark.bind(item))
	var primary := item == _first
	var deep := can_continue or unreadable
	item.add_theme_font_override("font", Lettering.serif(625 if primary else 540, 0) if primary or route else Lettering.sans(540))
	# Leave space for the title and the chapter under Continue at large type.
	var height := mini(Lettering.grown(43), 50 if deep else 57)
	item.custom_minimum_size.y = height
	var px := mini(Lettering.grown(26 if primary else 23), 34 if deep else 39)
	item.add_theme_font_size_override("font_size",px)
	for state: String in ["normal", "focus", "hover", "hover_pressed", "pressed"]:
		var colour := "font_color" if state == "normal" else "font_" + state + "_color"
		item.add_theme_color_override(colour, Color("17263f"))
		var style := StyleBoxFlat.new()
		style.bg_color = Color.TRANSPARENT if state == "normal" else Color("ffedcaba")
		style.border_color = Color("853e31")
		if state != "normal":
			style.border_width_bottom = 1
			style.border_width_top = 1
		# The last native control can fall across the engine on a short screen.
		if state == "normal" and item.text == "Quit" and deep and Lettering.grow > 1.25:
			style.bg_color = Color("ffebc2c4")
			style.set_corner_radius_all(5)
		style.set_content_margin_all(4 if deep and Lettering.grow>1.25 else 5)
		style.content_margin_left = 44 if route else 34
		style.content_margin_right = 22 if route else 34
		item.add_theme_stylebox_override(state, style)


func _mark(item: Button) -> void:
	if not item.has_focus():
		return
	var origin := Vector2(20.0, roundf(item.size.y * .5))
	var madder := Color("853e31")
	var gold := Color("b67425")
	for i in 4:
		var axis := Vector2.RIGHT.rotated(PI * .5 * i)
		var side := axis.orthogonal() * 3.25
		var stem := origin + 5.5 * axis
		item.draw_colored_polygon(PackedVector2Array([origin, stem + side, origin + axis * 11.0, stem - side]), madder if i % 2 else gold)
	item.draw_circle(origin, 2.15, madder)


func _place_menu() -> void:
	var centre := Vector2(_corner.size.x * 0.66, _corner.size.y * 0.54)
	_menu.position = (centre - _menu.size * 0.5).floor()
	# A tall menu with Continue needs the space beside a page marker.
	# Keep the title and the last line clear even on a small phone.
	var last := _corner.size.y - _menu.size.y
	var title := 110.0 + _subtitle.get_combined_minimum_size().y
	_menu.position.y = clampf(_menu.position.y, minf(title,last-8.0), maxf(title,last-_corner.size.y*0.11))
	if Lettering.corner != Vector2.ZERO:
		var top := last - Lettering.corner.y - 8.0
		if top >= title:
			_menu.position.y = minf(_menu.position.y, floorf(top))
		else:
			var remaining := _corner.size.x - Lettering.corner.x - 8.0
			_menu.position.x = minf(_menu.position.x, floorf(remaining - _menu.size.x))


func clear_corner() -> void:
	_place_menu()
	if is_instance_valid(_side):
		_place_side()


func _leave(way: Signal) -> void:
	if leaving:
		return
	leaving = true
	_chosen = way


## A second press must be on the same route. Moving away or cancelling disarms it.
func _disarm() -> void:
	if _armed:
		_labels[_armed].text = _directions[_armed]
		_armed.accessibility_description = _directions[_armed]
		_armed = null


func _on_begin(line: Button, way: Signal) -> void:
	if (can_continue or unreadable) and _armed != line:
		_disarm()
		_armed = line
		_labels[line].text = REPLACE
		line.accessibility_description = REPLACE
		return
	_leave(way)


func _open_settings() -> void:
	var panel := SettingsPanel.new()
	panel.closed.connect(_close_side)
	_open(panel)


func _open_notes() -> void:
	_show_menu(false)
	var notes := StoryNotes.new()
	notes.closed.connect(func() -> void:
		_show_menu(true)
		_notes.grab_focus())
	add_child(notes)
	move_child(notes,_black.get_index())


func _open_credits() -> void:
	_credits_open = true
	var panel := MenuKit.panel(24)
	var list := MenuKit.column(3)
	panel.add_child(list)
	list.add_child(MenuKit.title("Credits"))
	for line: String in Text.CREDITS:
		list.add_child(MenuKit.text(line, 17, minf(800.0, size.x * 0.66 / Lettering.grow - 50.0)))
	var back := MenuKit.button("Back", _close_side)
	list.add_child(back)
	_open(panel)
	back.grab_focus()


## Leaving the full-screen margin in place would block taps on the cover.
func _close_side() -> void:
	_credits_open = false
	_side.queue_free()
	_side = null
	_show_menu(true)


func _open(panel: Control) -> void:
	_show_menu(false)
	_side = MarginContainer.new()
	_side.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	panel.size_flags_vertical = Control.SIZE_SHRINK_END
	add_child(_side)
	move_child(_side, _black.get_index())
	_side.add_child(panel)
	_place_side()


## Beside Kiran and under the title, never over them. If something else lies in this corner, a low
## panel stands above it and a high one to its left.
func _place_side() -> void:
	var panel := _side.get_child(0) as Control
	var above := Lettering.corner.y + 6.0
	var low := panel.get_combined_minimum_size().y + above < size.y * 0.80
	_side.add_theme_constant_override("margin_bottom", ceili(maxf(20.0, above)) if low else 20)
	_side.add_theme_constant_override("margin_right", 20 if low else ceili(maxf(20.0, Lettering.corner.x + 6.0)))


func _show_menu(on: bool) -> void:
	_disarm()
	_corner.visible = on
	if on:
		_first.grab_focus()


func _process(delta: float) -> void:
	if _loading>=0.0:
		_frame()
		return
	# A long first frame, while the world is being built, must not swallow the fade.
	_seconds += minf(delta, 0.05)
	_frame()
	var shown := smoothstep(0.0, FADE_IN, _seconds)
	if leaving:
		_left += delta
		shown = minf(shown, 1.0 - smoothstep(0.0, FADE_OUT, _left))
	_black.color.a = 1.0 - shown
	_corner.modulate.a = smoothstep(FADE_IN * 0.6, FADE_IN + 0.6, _seconds)
	if leaving and _left >= FADE_OUT:
		set_process(false)
		_chosen.emit()


## Without the mouse, the keys start with the first line again if the mark was lost.
func _unhandled_input(event: InputEvent) -> void:
	if not leaving and event.is_action_pressed("ui_cancel") and (_credits_open or _armed):
		get_viewport().set_input_as_handled()
		if _credits_open:
			_close_side()
		else:
			_disarm()
		return
	if not leaving and _corner.visible and event.is_pressed() and get_viewport().gui_get_focus_owner() == null:
		if event.is_action("ui_accept") or event.is_action("ui_up") or event.is_action("ui_down"):
			_first.grab_focus()


## Keep the knot clear of the menu and the train below the lettering.
func _frame() -> void:
	var full := Picture.get_size()
	var fill := maxf(size.x / full.x, size.y / full.y)
	var closer := 1.0 if Settings.steady_view else 1.0 + 0.014 * (1.0 - cos(_seconds * 0.10))
	_picture.size = full * fill * closer
	_picture.position = (size - _picture.size) * Vector2(HEART.x, 0.54)
	var w := size.x * 0.64
	# With a page marker, the column can move left of the usual centre.
	var mid := clampf(_menu.get_rect().get_center().x,size.x*.57,size.x*.66)
	for l: Label in [_title, _subtitle]:
		l.position.x = roundf(mid - w * .5)
		l.size.x = w
	var high := minf(size.y * 0.13, _menu.position.y - 108.0 - _subtitle.get_combined_minimum_size().y)
	_title.position.y = maxf(2.0, high)
	_subtitle.position.y = _title.position.y + 87.0
