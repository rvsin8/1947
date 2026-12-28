extends RefCounted
## Buttons, sliders and panels for the game's menus, in the lettering of the cover.

const Lettering := preload("res://scripts/core/lettering.gd")


static func button(text: String, chosen: Callable, size := 24) -> Button:
	var b := Button.new()
	b.text = text
	if text != "":
		b.name = text.validate_node_name().replace(" ", "")
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_override("font", Lettering.sans(520))
	b.add_theme_font_size_override("font_size", Lettering.grown(size))
	b.add_theme_color_override("font_color", Lettering.CREAM)
	b.add_theme_color_override("font_focus_color", Color(1.0, 0.90, 0.66))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.90, 0.66))
	b.add_theme_color_override("font_hover_pressed_color", Color(1.0, 0.90, 0.66))
	b.add_theme_color_override("font_pressed_color", Lettering.GOLD)
	b.add_theme_color_override("font_disabled_color", Color(Lettering.CREAM, 0.35))
	b.add_theme_stylebox_override("normal", _face(0.0, false))
	b.add_theme_stylebox_override("disabled", _face(0.0, false))
	b.add_theme_stylebox_override("hover", _face(0.35, true))
	b.add_theme_stylebox_override("pressed", _face(0.55, true))
	b.add_theme_stylebox_override("focus", _face(0.35, true))
	b.pressed.connect(chosen)
	# The mouse and the keys share one mark.
	b.mouse_entered.connect(func() -> void:
		if not b.disabled and b.focus_mode != Control.FOCUS_NONE:
			b.grab_focus())
	return b


static func _face(strength: float, marked: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.36, 0.26, 0.17, strength)
	style.border_color = Lettering.GOLD
	style.border_width_left = 3 if marked else 0
	style.content_margin_left = 14
	style.content_margin_right = 18
	# On a telephone there is room for a finger.
	var more := (Lettering.grow - 1.0) * 24.0
	style.content_margin_top = 4 + more
	style.content_margin_bottom = 6 + more
	return style


## A line that goes through several values, one after the other. `changed` gets the number of the value.
static func choice(words: String, values: Array[String], now: int, changed: Callable) -> Button:
	var state := [clampi(now, 0, values.size() - 1)]
	var b := button("", func() -> void: pass, 20)
	b.name = words.replace(" ", "")
	var write := func() -> void: b.text = "%s:  %s" % [words, values[state[0]]]
	write.call()
	b.pressed.connect(func() -> void:
		state[0] = (state[0] + 1) % values.size()
		write.call()
		changed.call(state[0]))
	return b


## A dark plate behind a button that lies on something bright.
static func plate_behind(b: Button) -> void:
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := b.get_theme_stylebox(state).duplicate() as StyleBoxFlat
		var marked := state in ["hover", "pressed", "focus"]
		style.bg_color = Color(0.27, 0.19, 0.12, 0.94) if marked else Color(0.105, 0.085, 0.070, 0.84)
		style.set_corner_radius_all(5)
		style.content_margin_right = 14
		b.add_theme_stylebox_override(state, style)


static func panel(padding := 18) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", frame(padding))
	return p


static func frame(padding: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.105, 0.085, 0.070, 0.90)
	style.border_color = Color(Lettering.PLATE_EDGE, 0.7)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(padding)
	return style


static func column(gap := 4) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	return v


static func title(text: String, size := 34) -> Label:
	return Lettering.label(text, Lettering.serif(560, 3), size, Lettering.GOLD)


static func text(words: String, size := 19, wide := 0.0, color := Lettering.CREAM) -> Label:
	var l := Lettering.label(words, Lettering.sans(460), size, color)
	if wide > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = Lettering.wide(wide)
	return l


## A named slider. `changed` gets the new value.
static func slider(words: String, from: float, to: float, step: float, now: float, changed: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = words.replace(" ", "")
	row.add_theme_constant_override("separation", 14)
	var l := text(words, 20)
	l.custom_minimum_size.x = 190 * Lettering.grow
	row.add_child(l)
	var s := HSlider.new()
	s.name = "Slider"
	s.min_value = from
	s.max_value = to
	s.step = step
	s.value = now
	s.custom_minimum_size = Vector2(230, 30) * Lettering.grow
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var groove := StyleBoxFlat.new()
	groove.bg_color = Color(0.40, 0.31, 0.22, 0.9)
	groove.content_margin_top = 3
	groove.content_margin_bottom = 3
	groove.set_corner_radius_all(3)
	var filled := groove.duplicate() as StyleBoxFlat
	filled.bg_color = Lettering.GOLD
	s.add_theme_stylebox_override("slider", groove)
	s.add_theme_stylebox_override("grabber_area", filled)
	s.add_theme_stylebox_override("grabber_area_highlight", filled)
	s.value_changed.connect(func(v: float) -> void: changed.call(v))
	s.focus_entered.connect(func() -> void: l.add_theme_color_override("font_color", Color(1.0, 0.90, 0.66)))
	s.focus_exited.connect(func() -> void: l.add_theme_color_override("font_color", Lettering.CREAM))
	row.add_child(s)
	return row


## A line that is either on or off.
static func toggle(words: String, now: bool, changed: Callable) -> Button:
	var state := [now]
	var b := button("", func() -> void: pass, 20)
	b.name = words.replace(" ", "")
	var write := func() -> void: b.text = "%s   %s" % ["●" if state[0] else "○", words]
	write.call()
	b.pressed.connect(func() -> void:
		state[0] = not state[0]
		write.call()
		changed.call(state[0]))
	return b


## A panel in the middle of `home` moves to the left, just so far that it does not reach what else lies
## in the lower right corner.
static func keep_clear(home: Control, panel: Control) -> void:
	var window := home.get_viewport_rect().size
	var size := panel.get_combined_minimum_size()
	var free := window - Lettering.corner - Vector2(6, 6)
	var end := (window + size) * 0.5
	home.offset_right = 0.0
	if Lettering.corner != Vector2.ZERO and end.x > free.x and end.y > free.y:
		home.offset_right = -2.0 * minf(end.x - free.x, maxf(window.x - end.x - 6.0, 0.0))


static func shade(alpha: float) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(0.05, 0.035, 0.03, alpha)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	return r
