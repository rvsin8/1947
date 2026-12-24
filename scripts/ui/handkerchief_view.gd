extends CanvasLayer
## The open handkerchief: four corners, what is tied into them, and what is only kept in mind.
## Arrow keys, mouse or stick choose; R ties and unties; E shows a knot to somebody who has asked.

const Controls := preload("res://scripts/core/controls.gd")
const Facts := preload("res://scripts/story/facts.gd")
const Handkerchief := preload("res://scripts/story/handkerchief.gd")
const Lettering := preload("res://scripts/core/lettering.gd")
const MenuKit := preload("res://scripts/ui/menu_kit.gd")
const ClothShader: Shader = preload("res://shaders/handkerchief.gdshader")
const FLAT: Texture2D = preload("res://assets/handkerchief/flat.webp")
const TIED: Texture2D = preload("res://assets/handkerchief/tied.webp")

signal closed
signal knotted(id: String)
signal unknotted(id: String)
## In show mode: the knot that was held out, or "" for saying nothing.
signal shown(id: String)

const CLOTH := Rect2(56, 74, 590, 590)
## Where the knots lie, in parts of the cloth: top left, top right, bottom left, bottom right.
const KNOTS: Array[Vector2] = [Vector2(0.19, 0.19), Vector2(0.81, 0.19), Vector2(0.19, 0.81), Vector2(0.81, 0.81)]
const NOTHING := "nothing"

var knots: Handkerchief
## Somebody has asked: E shows the chosen knot.
var asking := false
## Whom the knot is shown to.
var asker := "Father"
var may_say_nothing := false
## Some things cannot be shown again: they have been answered.
var answered: Array[String] = []

var _root: Control
var _cloth: ColorRect
var _paint: ShaderMaterial
var _marks: Array[Button] = []
var _page: VBoxContainer
var _loose: VBoxContainer
var _keys: Label
var _note: Label
var _chosen: Variant = 0  # A corner 0..3, the id of a loose fact, or NOTHING.
var _pad := ""


func _init() -> void:
	layer = 8


func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	_root.add_child(MenuKit.shade(0.60))
	_cloth = ColorRect.new()
	_cloth.position = CLOTH.position
	_cloth.size = CLOTH.size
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
		b.custom_minimum_size = Vector2(150, 34)
		MenuKit.plate_behind(b)
		_root.add_child(b)
		_marks.append(b)
	var side := MenuKit.panel(20)
	side.position = Vector2(700, 74)
	side.custom_minimum_size = Vector2(524, 0)
	_root.add_child(side)
	var both := MenuKit.column(12)
	side.add_child(both)
	_page = MenuKit.column(3)
	_page.custom_minimum_size = Vector2(484, 246)
	both.add_child(_page)
	_loose = MenuKit.column(1)
	both.add_child(_loose)
	_note = MenuKit.text("", 18, 484, Lettering.GOLD)
	both.add_child(_note)
	_keys = Lettering.hint("")
	_keys.offset_left = -900
	_root.add_child(_keys)
	knots.changed.connect(_draw_all)
	_draw_all()
	_first_choice()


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
		var at := CLOTH.position + CLOTH.size * KNOTS[i]
		_marks[i].position = Vector2(at.x - _marks[i].size.x * 0.5, at.y + (58.0 if i < 2 else -92.0)).round()
		_marks[i].position.x = maxf(_marks[i].position.x, 20.0)
	for old in _loose.get_children():
		_loose.remove_child(old)
		old.queue_free()
	var loose := knots.loose()
	if not loose.is_empty():
		_loose.add_child(MenuKit.text("In mind, not tied:", 17, 0.0, Color(Lettering.CREAM, 0.75)))
		for id in loose:
			_loose.add_child(_line(Facts.name_of(id) + _dots(knots.parts(id)), id))
	if asking and may_say_nothing:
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
			words = "Mother's coins, for salt and matches."
		_page.add_child(MenuKit.text(words, 22, 484))
		return
	_page.add_child(MenuKit.title(Facts.name_of(id), 31))
	_page.add_child(MenuKit.text(Facts.FACTS[id]["who"], 18, 484, Color(Lettering.CREAM, 0.75)))
	for part: int in Facts.PARTS:
		var known := knots.knows(id, part)
		_page.add_child(MenuKit.text(Facts.PART_NAMES[part], 16, 0.0, Lettering.GOLD))
		_page.add_child(MenuKit.text(Facts.words(id, part, knots.month(id)) if known else "I did not hear that.", 21, 484, Lettering.CREAM if known else Color(Lettering.CREAM, 0.45)))


func _draw_keys() -> void:
	var words := "Arrows or mouse: choose"
	var id := chosen_fact()
	if id != "":
		words += "      R: untie" if knots.is_tied(id) else "      R: tie"
	if asking:
		if _chosen is String and _chosen == NOTHING:
			words += "      E: say nothing"
		elif id != "" and knots.is_tied(id):
			words += "      E: show it to %s" % asker
	_keys.text = Controls.words(words + "      Tab: close")


func note(words: String) -> void:
	_note.text = Controls.words(words)


func _process(_delta: float) -> void:
	if _pad != Controls.pad:
		_pad = Controls.pad
		_draw_keys()


# ---------------------------------------------------------------- doing

func _pick(id: String) -> void:
	_choose(id)
	if id == NOTHING:
		hold_out()


func tie_or_untie() -> void:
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
