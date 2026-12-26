extends CanvasLayer
## The open handkerchief: four corners, what is tied into them, and what is only kept in mind.
## Arrow keys, mouse, stick or finger choose; R ties and unties; E shows a knot to somebody who has
## asked. What can be done stands in a row at the bottom, where it can also be clicked or tapped.

const Controls := preload("res://scripts/core/controls.gd")
const Facts := preload("res://scripts/story/facts.gd")
const Handkerchief := preload("res://scripts/story/handkerchief.gd")
const Lettering := preload("res://scripts/core/lettering.gd")
const MenuKit := preload("res://scripts/ui/menu_kit.gd")
const ClothShader: Shader = preload("res://shaders/handkerchief.gdshader")
const FLAT: Texture2D = preload("res://assets/handkerchief/flat.webp")
const TIED: Texture2D = preload("res://assets/handkerchief/tied.webp")

signal retied
signal closed
signal knotted(id: String)
signal unknotted(id: String)
## In show mode: the knot that was held out, or "" for saying nothing.
signal shown(id: String)

## The cloth, the room beside it, and the page with what was heard, as wide as they are at the most.
const CLOTH := 590.0
const BESIDE := 54.0
const PAGE := 484.0
const TOP := 74.0
## Where the knots lie, in parts of the cloth: top left, top right, bottom left, bottom right.
const KNOTS: Array[Vector2] = [Vector2(0.19, 0.19), Vector2(0.81, 0.19), Vector2(0.19, 0.81), Vector2(0.81, 0.81)]
const NOTHING := "nothing"

var knots: Handkerchief
var clock: RefCounted
var _old_report := false
## Somebody has asked: E shows the chosen knot.
var asking := false
## At the station Father asks for an existing knot. Closing tells him aloud.
var requested := ""
var lesson := false
var _practised := false
## Whom the knot is shown to.
var asker := "Father"
var may_say_nothing := false
## Some things cannot be shown again: they have been answered.
var answered: Array[String] = []

var _root: Control
var _cloth: ColorRect
var _side: PanelContainer
var _wide := PAGE
var _paint: ShaderMaterial
var _marks: Array[Button] = []
var _page: VBoxContainer
var _loose: VBoxContainer
## Holds the list above, and lets it slide where there is no room for all of it.
var _basket: ScrollContainer
var _deeds: HBoxContainer
var _note: Label
var _chosen: Variant = 0  # A corner 0..3, the id of a loose fact, or NOTHING.
var _pad := ""


func _init() -> void:
	layer = 8


func _ready() -> void:
	add_to_group(Lettering.IN_CORNER)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	_root.add_child(MenuKit.shade(0.60))
	_cloth = ColorRect.new()
	_cloth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paint = ShaderMaterial.new()
	_paint.shader = ClothShader
	_paint.set_shader_parameter("flat_tex", FLAT)
	_paint.set_shader_parameter("tied_tex", TIED)
	_cloth.material = _paint
	_root.add_child(_cloth)
	for i in Handkerchief.CORNERS:
		var b := MenuKit.button("", func() -> void: _choose(i), 19)
		b.name = "Corner%d" % i
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.focus_entered.connect(func() -> void: _choose(i))
		b.custom_minimum_size = Vector2(150, 34) * Lettering.grow
		MenuKit.plate_behind(b)
		_root.add_child(b)
		_marks.append(b)
	_side = MenuKit.panel(20)
	_root.add_child(_side)
	var both := MenuKit.column(12)
	_side.add_child(both)
	_page = MenuKit.column(3)
	both.add_child(_page)
	_basket = ScrollContainer.new()
	_basket.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_basket.follow_focus = true
	both.add_child(_basket)
	_loose = MenuKit.column(1)
	_loose.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_basket.add_child(_loose)
	_note = MenuKit.text("", 18, 100, Lettering.GOLD)
	both.add_child(_note)
	_deeds = HBoxContainer.new()
	_deeds.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_deeds.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_deeds.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_deeds.offset_bottom = -8.0
	_root.add_child(_deeds)
	for part: Control in [_page, _loose, _note]:
		part.minimum_size_changed.connect(_fit_basket)
	knots.changed.connect(_draw_all)
	_root.resized.connect(_lay_out)
	_lay_out()
	_first_choice()
	if lesson and not knots.loose().is_empty():
		note("Choose a free corner to practise with the coins.")


## The cloth on the left and the page on the right, together in the middle of the window.
func _lay_out() -> void:
	var room := _root.size
	# On a small screen the lettering is larger: the cloth makes room for it.
	var cloth := CLOTH if Lettering.grow <= 1.0 else minf(CLOTH, room.y - TOP - 110.0 * Lettering.grow)
	var gap := BESIDE if Lettering.grow <= 1.0 else 26.0
	_wide = minf(PAGE * Lettering.grow, room.x - cloth - gap - 40.0 - 48.0)
	var left := maxf((room.x - cloth - gap - _wide - 40.0) * 0.5, 24.0)
	_cloth.position = Vector2(left, TOP if Lettering.grow <= 1.0 else 34.0)
	_cloth.size = Vector2(cloth, cloth)
	_side.position = Vector2(left + cloth + gap, _cloth.position.y)
	_side.custom_minimum_size.x = _wide + 40.0
	_page.custom_minimum_size = Vector2(_wide, 246.0 if Lettering.grow <= 1.0 else 110.0)
	_note.custom_minimum_size.x = _wide
	_deeds.offset_right = -16.0 - Lettering.corner.x
	_draw_all()
	_fit_basket()


func clear_corner() -> void:
	_lay_out()


func _fit_basket() -> void:
	var whole := _loose.get_combined_minimum_size().y
	var taken := _page.get_combined_minimum_size().y + _note.get_combined_minimum_size().y + 40.0 + 2.0 * 12.0
	var room := _root.size.y - _side.position.y - taken - maxf(46.0 * Lettering.grow, Lettering.corner.y + 6.0)
	_basket.visible = whole > 0.0
	_basket.custom_minimum_size.y = minf(whole, maxf(room, 40.0 * Lettering.grow))
	_side.reset_size()


func _first_choice() -> void:
	var loose := knots.loose()
	if not asking and not loose.is_empty() and knots.free_corner() >= 0:
		_chosen = loose[-1]
	else:
		_chosen = 0
		for i in Handkerchief.CORNERS:
			if Facts.has(knots.corners[i]) and not (asking and knots.corners[i] in answered):
				_chosen = i
				break
	_draw_all()
	_focus_chosen()


func _focus_chosen() -> void:
	if _chosen is int:
		_marks[_chosen].grab_focus()
		return
	for b in _loose.get_children():
		if b is Button and b.get_meta("id", "") == _chosen:
			(b as Button).grab_focus()


func _choose(what: Variant) -> void:
	if typeof(what) == typeof(_chosen) and what == _chosen:
		return
	_chosen = what
	if lesson:
		note("")
	_draw_page()
	_draw_keys()


## The fact that is chosen, or "".
func chosen_fact() -> String:
	if _chosen is int:
		var c: String = knots.corners[_chosen]
		return c if Facts.has(c) else ""
	return _chosen if Facts.has(_chosen) else ""


# ---------------------------------------------------------------- drawing

func _draw_all() -> void:
	if not is_node_ready():
		return
	for i in Handkerchief.CORNERS:
		var c := knots.corners[i]
		_paint.set_shader_parameter("tied_%d" % i, 0.0 if c == Handkerchief.EMPTY else 1.0)
		_marks[i].text = "a free corner"
		if c == Handkerchief.COINS:
			_marks[i].text = "the coins"
		elif c != Handkerchief.EMPTY:
			_marks[i].text = Facts.name_of(c)
		_marks[i].modulate.a = 0.80 if c == Handkerchief.EMPTY else 1.0
		_marks[i].reset_size()
		var at := _cloth.position + _cloth.size * KNOTS[i]
		var part := _cloth.size.y / CLOTH
		_marks[i].position = Vector2(at.x - _marks[i].size.x * 0.5, at.y + (58.0 * part if i < 2 else -58.0 * part - _marks[i].size.y)).round()
		_marks[i].position.x = maxf(_marks[i].position.x, 20.0)
	for old in _loose.get_children():
		_loose.remove_child(old)
		old.queue_free()
	var loose := knots.loose()
	if requested == "" and not loose.is_empty():
		_loose.add_child(MenuKit.text("In mind, not tied:", 17, 0.0, Color(Lettering.CREAM, 0.75)))
		for id in loose:
			_loose.add_child(_line(Facts.name_of(id) + _dots(knots.parts(id)), id))
	if asking and may_say_nothing and not Controls.touching():
		_loose.add_child(_line("Say nothing", NOTHING))
	if _chosen is String and _chosen != NOTHING and not (_chosen in loose):
		_chosen = maxi(knots.corner_of(_chosen), 0)
	_draw_page()
	_draw_keys()
	_focus_chosen.call_deferred()


func _line(words: String, id: String) -> Button:
	var b := MenuKit.button(words, func() -> void: _pick(id), 20)
	b.name = id
	b.set_meta("id", id)
	b.focus_entered.connect(func() -> void: _choose(id))
	return b


func _dots(parts: int) -> String:
	var out := "   "
	for part: int in Facts.PARTS:
		out += "●" if parts & part else "○"
	return out


func _draw_page() -> void:
	for old in _page.get_children():
		_page.remove_child(old)
		old.queue_free()
	var id := chosen_fact()
	if id == "":
		var words := "Nothing is tied into this corner."
		if _chosen is String:
			words = "Not everything has to be said."
		elif knots.corners[_chosen] == Handkerchief.COINS:
			words = "Mother’s coins, for salt and matches."
			if lesson and _practised:
				words += "\n\nI tugged the ends. My knot held."
			elif lesson:
				words += "\n\nChoose a free corner to practise tying the coins there."
		elif _can_retie():
			words = "Fold this corner over the coins and pull the ends tight. The old corner will come free."
		_page.add_child(_said(words, 22))
		return
	_page.add_child(MenuKit.title(Facts.name_of(id), 31))
	var source: String = Facts.FACTS[id]["who"]
	var minute := int(knots.heard.get(id, {}).get("minute", -1))
	if minute >= 0:
		source += "   ·   13 August, %d.%02d" % [minute / 60, minute % 60]
	_page.add_child(_said(source, 18, Color(Lettering.CREAM, 0.75)))
	for part: int in Facts.PARTS:
		var known := knots.knows(id, part)
		_page.add_child(MenuKit.text(Facts.PART_NAMES[part], 16, 0.0, Lettering.GOLD))
		var words := Facts.words(id, part, knots.month(id)) if known else "I did not hear that."
		if id in Facts.SIGHTINGS and part == Facts.Part.TIME and known and clock != null and knots.heard[id].has("seen"):
			var seen := int(knots.heard[id]["seen"])
			_old_report = knots.sighting_old(clock.minute, id)
			if id == "blue_parcel":
				words = "He saw Father at %d.%02d. " % [seen / 60, seen % 60]
				words += "He could be well past the steps now." if _old_report else "He may still be near the steps."
			else:
				words = "He saw them at %d.%02d. " % [seen / 60, seen % 60]
				words += "They could be on the platform by now." if _old_report else "They may still be near the steps."
		_page.add_child(_said(words, 21, Lettering.CREAM if known else Color(Lettering.CREAM, 0.45)))


## A line on the page, as wide as the page is on this screen.
func _said(words: String, size: int, color := Lettering.CREAM) -> Label:
	var l := MenuKit.text(words, size, PAGE, color)
	l.custom_minimum_size.x = _wide
	return l


## What can be done now, each with its key: [what is written, what happens].
func _draw_keys() -> void:
	var id := chosen_fact()
	var now: Array = []
	if _can_retie():
		now.append(["R", "tie coins here", tie_or_untie])
	elif id != "" and requested == "":
		now.append(["R", "untie" if knots.is_tied(id) else "tie", tie_or_untie])
	if asking:
		if _chosen is String and _chosen == NOTHING:
			now.append(["E", "say nothing", hold_out])
		elif id != "" and knots.is_tied(id):
			now.append(["E", "show it to %s" % asker, hold_out])
	if asking and may_say_nothing and Controls.touching():
		now.append(["", "say nothing", _pick.bind(NOTHING)])
	now.append(["Tab", "close", func() -> void: closed.emit()])
	var words: Array[String] = []
	for deed: Array in now:
		var what: String = deed[1]
		words.append(what.left(1).to_upper() + what.substr(1) if Controls.touching() else Controls.words(deed[0]) + ": " + what)
	if not Controls.touching():
		words.push_front(Controls.words("Arrows or mouse: choose"))
		now.push_front([])
	if keys_text() == "      ".join(words):
		return
	for old in _deeds.get_children():
		_deeds.remove_child(old)
		old.queue_free()
	_deeds.add_theme_constant_override("separation", 12 if Controls.touching() else 0)
	for i in now.size():
		if now[i].is_empty():
			var first := MenuKit.text(words[i], 17, 0.0, Color(Lettering.CREAM, 0.80))
			first.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			_deeds.add_child(first)
			continue
		var b := MenuKit.button(words[i], now[i][2], 22 if Controls.touching() else 17)
		# The arrow keys belong to the corners and to the list.
		b.focus_mode = Control.FOCUS_NONE
		if Controls.touching():
			MenuKit.plate_behind(b)
		_deeds.add_child(b)


## What stands in the row at the bottom.
func keys_text() -> String:
	var out: Array[String] = []
	for deed in _deeds.get_children():
		out.append(deed.get("text"))
	return "      ".join(out)


func note(words: String) -> void:
	_note.text = Controls.words(words)


func _process(_delta: float) -> void:
	var id := chosen_fact()
	if clock != null and id in Facts.SIGHTINGS and knots.heard.get(id, {}).has("seen") and _old_report != knots.sighting_old(clock.minute, id):
		_draw_page()
	if _pad != Controls.pad:
		_pad = Controls.pad
		_draw_all()


# ---------------------------------------------------------------- doing

func _pick(id: String) -> void:
	_choose(id)
	if id == NOTHING:
		hold_out()


func _can_retie() -> bool:
	return lesson and not asking and _chosen is int and knots.corners[_chosen] == Handkerchief.EMPTY and knots.is_tied(Handkerchief.COINS)


func tie_or_untie() -> void:
	if requested != "":
		return
	if _can_retie() and knots.retie_coins(_chosen):
		_practised = true
		_draw_page()
		note("The coins are safe.")
		retied.emit()
		return
	var id := chosen_fact()
	if id == "":
		return
	if knots.is_tied(id):
		knots.untie(knots.corner_of(id))
		note("")
		unknotted.emit(id)
	elif knots.tie(id):
		note("")
		_chosen = knots.corner_of(id)
		_draw_all()
		knotted.emit(id)
	else:
		note("All four corners are full. Untie one first.")


func hold_out() -> void:
	if not asking:
		return
	if _chosen is String and _chosen == NOTHING and may_say_nothing:
		shown.emit("")
		return
	var id := chosen_fact()
	if requested != "" and requested != id:
		note("Find Mother’s directions, or close to tell him aloud.")
		return
	if id == "":
		return
	if not knots.is_tied(id):
		note("Tie it first (R).")
	elif id in answered:
		note("We have talked about that one.")
	else:
		shown.emit(id)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("knot"):
		tie_or_untie()
	elif event.is_action_pressed("use"):
		hold_out()
	elif event.is_action_pressed("handkerchief") or event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		closed.emit()
	else:
		return
	get_viewport().set_input_as_handled()
