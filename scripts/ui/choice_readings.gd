extends RefCounted
## One focus stop per choice, with both readings visible before a touch.
## The button keeps its own English text, action and accessible name.
const Lettering := preload("res://scripts/core/lettering.gd")
const Caption := preload("res://scripts/core/caption_display.gd")
const Pa := preload("res://scripts/language/punjabi.gd")
const Pref := preload("res://scripts/core/settings.gd")
const STATES := ["normal","hover","pressed","focus","disabled","hover_pressed"]

var _buttons: Array[Button]
var _english: Array[String] = []
var _other: Array[Label] = []
var _sources: Array[String] = []
var _faces: Array[FontVariation] = []
var _last := []


func _init(buttons: Array[Button], lines: Array) -> void:
	_buttons = buttons
	for script in 3:
		_faces.append(Pa.typeface(script))
	for i in _buttons.size():
		var b := _buttons[i]
		_english.append(b.text)
		_sources.append(lines[i][1])
		# A touched button must retain the same text inset as a hovered one.
		b.add_theme_stylebox_override("hover_pressed", b.get_theme_stylebox("pressed").duplicate())
		var second := Label.new()
		second.name = "Reading"
		second.mouse_filter = Control.MOUSE_FILTER_IGNORE
		second.add_theme_color_override("font_color", Lettering.GOLD)
		second.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_child(second)
		second.anchor_right = 1.0
		second.offset_left = 16
		second.offset_right = -16
		_other.append(second)


func fit(window: Vector2, above: float) -> bool:
	if window.x < 1.0:
		return false
	var now := [window, Lettering.grow, Lettering.corner, Pref.text_size, Pref.punjabi, above]
	if _last == now:
		return false
	_last = now
	var which := Pref.punjabi
	var area := minf(window.x * .91, window.x - Lettering.corner.x - 56)
	var any := false
	for i in _buttons.size():
		var second := _other[i]
		second.visible = which < 3 and Pa.LINES.has(_sources[i])
		if second.visible:
			any = true
			second.language = ["pa_Guru", "pa_Arab", "pa_Latn"][which]
			second.text_direction = Control.TEXT_DIRECTION_RTL if which == 1 else Control.TEXT_DIRECTION_LTR
			second.add_theme_font_override("font", _faces[which])
	var points := roundi(22 * Lettering.grow * clampf(Pref.text_size, 1.0, 1.34))
	var high := window.y - (above + 38.0 if above > 0 else 88.0)
	while _compose(points, area, any, which) > high and points > 19:
		points -= 2
	return true


func _compose(pt: int, room: float, paired: bool, which: int) -> float:
	var english := _buttons[0].get_theme_font("font")
	var w := 0.0
	for i in _buttons.size():
		w = maxf(w, english.get_string_size(_english[i], HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x)
		if _other[i].visible:
			w = maxf(w, _faces[which].get_string_size(Pa.LINES[_sources[i]][which], HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x)
	w = minf(ceilf(w) + 54.0, room)
	var height := 32.0 + 4.0 * (_buttons.size() - 1)
	for i in _buttons.size():
		var second := _other[i]
		var b := _buttons[i]
		var top := roundf(4.0 + (Lettering.grow - 1.) * (6. if paired else 24.))
		if second.visible:
			second.add_theme_font_size_override("font_size", pt)
			second.text = Caption.broken_lines(Pa.LINES[_sources[i]][which], _faces[which], pt, w - 40.)
			second.offset_top = top
			second.offset_bottom = top + second.get_minimum_size().y
			top = second.offset_bottom + 1.
		b.text = Caption.broken_lines(_english[i], english, pt, w - 42.)
		b.custom_minimum_size = Vector2(w, roundf(41. * Lettering.grow))
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER if paired else HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", pt)
		for state: String in STATES:
			var style := b.get_theme_stylebox(state)
			style.content_margin_top = top
			style.content_margin_bottom = roundf(6.0 + (Lettering.grow - 1.) * (6. if paired else 24.))
		height += maxf(b.get_minimum_size().y, b.custom_minimum_size.y)
	return height
