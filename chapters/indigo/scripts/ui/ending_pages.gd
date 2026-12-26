extends CanvasLayer
## The last pages: what became of the night, then, after 17 August, what became of things and people afterwards, what was
## believed and what was so, when the line was really shown, and the credits. The player turns them.

const Controls := preload("res://scripts/core/controls.gd")
const Facts := preload("res://scripts/story/facts.gd")
const Handkerchief := preload("res://scripts/story/handkerchief.gd")
const Lettering := preload("res://scripts/core/lettering.gd")
const MenuKit := preload("res://scripts/ui/menu_kit.gd")
const Text := preload("res://scripts/story/script_text.gd")

signal done

const PAGES := 5
const TURN := 0.55

## The first page: {"title", "text"}, from Text.ENDINGS or MorningText.ENDS.
var words: Dictionary = Text.ENDINGS["door"]
var knots: Handkerchief
## What became of things and people, line by line (aftermath.gd).
var after: Array[String] = []
## What is said about ways through the story that the player has not seen; "" if there are none.
var others := Text.OTHER_WAYS
var page := 0
var last := PAGES - 1

var _root: Control
var _leaf: Control
var _hint: Label
var _fade := 0.0
var _leaving := false
var _first := true
var _next_fact := 0


func _init() -> void:
	layer = 12


func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var ground := ColorRect.new()
	ground.color = Color(0.045, 0.030, 0.026)
	ground.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(ground)
	_hint = Lettering.hint(Controls.words("E / Space / Click: next page"))
	_root.add_child(_hint)
	add_to_group(Lettering.IN_CORNER)
	_show(page)


func _show(number: int, first_fact := 0) -> void:
	_next_fact = 0
	page = number
	if _leaf != null:
		_leaf.queue_free()
	_leaf = CenterContainer.new()
	_leaf.set_anchors_preset(Control.PRESET_FULL_RECT)
	_leaf.offset_bottom = -_foot()
	_root.add_child(_leaf)
	var list := MenuKit.column(14)
	_leaf.add_child(list)
	match page:
		0:
			list.add_child(_middle(MenuKit.title(words["title"], 50)))
			list.add_child(_middle(MenuKit.text(words["text"], 29, 800)))
		1:
			_afterwards(list)
		2:
			_beliefs(list, first_fact)
		3:
			list.add_child(_middle(MenuKit.text(Text.LAST_WORDS, 29, 800)))
			if others != "":
				list.add_child(_middle(MenuKit.text("\n" + others, 21, 860, Lettering.GOLD)))
		_:
			list.add_theme_constant_override("separation", 3)
			list.add_child(_middle(MenuKit.title("PUNJAB, 1947: The Crossing", 32)))
			for line: String in Text.CREDITS:
				list.add_child(_middle(MenuKit.text(line, 19, 1100)))
	_leaf.modulate.a = 0.0
	_fade = 0.0
	_leaving = false


## What the hint, or whatever else lies in the lower right corner, takes of the height.
func _foot() -> float:
	return maxf(38.0 * Lettering.grow, Lettering.corner.y)


func clear_corner() -> void:
	Lettering.set_aside(_hint)
	_leaf.offset_bottom = -_foot()


func _middle(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if l.custom_minimum_size.x > 0.0:
		l.custom_minimum_size.x = Lettering.even_width(l.text, l.get_theme_font("font"), l.get_theme_font_size("font_size"), l.custom_minimum_size.x)
	return l


## What became of what was carried, and of the people in the lane.
func _afterwards(list: VBoxContainer) -> void:
	list.add_child(_middle(MenuKit.title("Afterwards", 34)))
	var wide := minf(Lettering.across * 0.90, 860.0 * Lettering.grow)
	var room := _root.size.y - 150.0 * Lettering.grow - 14.0 * after.size()
	var face := Lettering.sans(460)
	var size := 25
	while size > 11:
		var high := 0.0
		for line in after:
			high += face.get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, wide, Lettering.grown(size)).y * 1.12
		if high <= room:
			break
		size -= 1
	for line in after:
		var l := MenuKit.text(line, size, 100.0)
		l.custom_minimum_size.x = wide
		list.add_child(_middle(l))


## Everything that was heard: what was said, how they knew, and what was so.
func _beliefs(list: VBoxContainer, first_fact: int) -> void:
	list.add_child(_middle(MenuKit.title("What was said, and what was so", 34)))
	var rows: Array[PackedStringArray] = [PackedStringArray(["What was said", "How they knew", "What was so"])]
	var unheard: Array[int] = []
	var skip := first_fact
	for id: String in Facts.FACTS:
		var parts: int = knots.ever.get(id, 0)
		if not parts & Facts.Part.WHAT:
			continue
		if skip > 0:
			skip -= 1
			continue
		var fact: Dictionary = Facts.FACTS[id]
		if not parts & Facts.Part.CAUSE:
			unheard.append(rows.size())
		rows.append(PackedStringArray(["%s: %s" % [fact["who"], fact["what"]],
				fact["cause"] if parts & Facts.Part.CAUSE else "I did not hear how.", fact["was"]]))
	var whole := minf(Lettering.across * 0.94, 1212.0 * Lettering.grow) - 52.0
	var wide: Array[float] = [whole * 0.36, whole * 0.28, whole * 0.36]
	var size := 20
	# Keep the header on each leaf. Let the player turn the page instead of
	# squeezing a whole morning of reports into the space above a phone overlay.
	var room := _root.size.y - _foot() - 96.0 * Lettering.grow
	while size > 16 and _height(rows, wide, size) > room:
		size -= 1
	while rows.size() > 2 and _height(rows, wide, size) > room:
		rows.pop_back()
		_next_fact = first_fact + rows.size() - 1
	var table := GridContainer.new()
	table.name = "Beliefs"
	table.columns = 3
	table.add_theme_constant_override("h_separation", 26)
	table.add_theme_constant_override("v_separation", 9)
	list.add_child(table)
	for row in rows.size():
		for column in 3:
			var color := Lettering.GOLD if row == 0 or column == 2 else Lettering.CREAM
			if column == 1 and row in unheard:
				color.a = 0.45
			var cell := MenuKit.text(rows[row][column], mini(size, 18) if row == 0 else size, 100.0, color)
			cell.custom_minimum_size.x = wide[column]
			cell.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			table.add_child(cell)


## How high the table comes out with letters of this size.
func _height(rows: Array[PackedStringArray], wide: Array[float], size: int) -> float:
	var face := Lettering.sans(460)
	var sum := 0.0
	for row in rows:
		var high := 0.0
		for column in 3:
			high = maxf(high, face.get_multiline_string_size(row[column], HORIZONTAL_ALIGNMENT_LEFT, wide[column], Lettering.grown(size)).y)
		sum += high * 1.12 + 9.0
	return sum


func _process(delta: float) -> void:
	_fade += delta
	var u := clampf(_fade / TURN, 0.0, 1.0)
	if not _leaving:
		_leaf.modulate.a = u
		return
	_leaf.modulate.a = 1.0 - u
	if u >= 1.0:
		if _next_fact > 0:
			_show(2, _next_fact)
		elif page >= last:
			set_process(false)
			done.emit()
		else:
			_show(page + 1)


func turn() -> void:
	if _leaving or _fade < TURN:
		return
	_leaving = true
	_fade = 0.0


func _input(event: InputEvent) -> void:
	var on := event.is_action_pressed("use") or event.is_action_pressed("ui_accept")
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		on = true
	if event is InputEventScreenTouch and event.pressed:
		on = true
	if on:
		get_viewport().set_input_as_handled()
		turn()
