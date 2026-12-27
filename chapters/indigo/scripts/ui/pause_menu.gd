extends CanvasLayer
## Esc: the world stands still, with the way on, the settings, the controls and the way out.

const Cities := preload("res://scripts/ui/two_cities.gd")
const Controls := preload("res://scripts/core/controls.gd")
const MenuKit := preload("res://scripts/ui/menu_kit.gd")
const Settings := preload("res://scripts/core/settings.gd")
const SettingsPanel := preload("res://scripts/ui/settings_panel.gd")

signal resumed
signal left
signal settings_changed

const HANDS := [
	["W A S D", "walk"], ["Shift", "hurry"], ["Mouse", "look"], ["Ctrl, or C", "go down low"], ["E", "talk, do"],
	["hold E", "listen"], ["Tab", "handkerchief"], ["R", "tie or untie a knot"], ["F8", "ink outline"],
]
## Without keys: the last two are done otherwise.
const FINGERS := 7

const Quarter := preload("res://scripts/ui/quarter_map.gd")
var sighting_age := -1
var parcel_age := -1
var left_message := false
var map_start := "platform"
var map_position := Vector3.INF
var map_facing := Vector3.FORWARD
var _map_button: Button
var _history_button: Button
var chapter := ""

# Reader knowledge stays outside the child's handkerchief and conversations.
const DATES := {
	"june": ["3 June 1947", "A family listening in Lahore could hear that Punjab might be divided. Under the British plan, members of Punjab’s legislature would vote in two sections. Either section could vote for division.\n\nWhere would the border run? The announcement gave no final line.", "House of Commons  ·  India (Transfer of Power), 3 June"],
	"july": ["18 July 1947", "The Indian Independence Act listed Lahore and Gurdaspur districts together in West Punjab. One word in the heading mattered.\n\n“Provisionally” meant the list would serve until the boundary commission decided. Could two families reading the same list safely make the same plans?", "Indian Independence Act  ·  Sections 1 and 4, Second Schedule"],
	"august": ["Before the boundary was public", "On 13 August a traveller could buy a ticket from Lahore to Amritsar. The public still had no final boundary to consult.\n\nThe train time in this story is invented. The uncertainty about the border was real.", "Indian Independence Act  ·  Section 4     /     The Partition Museum"],
	"night": ["14 August 1947", "Tonight the child has to decide whether to leave the lane. The Act gave a date for dividing Punjab, but a family could not consult the final boundary yet.\n\nThe neighbour’s door and the dyers’ gate belong to this fictional lane.", "Indian Independence Act  ·  Sections 1 and 4     /     The Partition Museum"],
	"independence": ["15 August 1947", "The date set by the Act had arrived. The old province of Punjab ceased to exist. West Punjab and East Punjab took its place.\n\nThe family still had two days to wait for the boundary to be made public.", "Indian Independence Act  ·  Sections 1 and 4     /     The Partition Museum"],
	"line": ["17 August 1947", "The public learned the boundary. Lahore was in Pakistan and Amritsar in India. Gurdaspur district itself was divided. Shakargarh went to Pakistan and the other three subdivisions went to India.\n\nLook back at the July list. What could it have told someone packing a bundle?", "The Partition Museum  ·  The Partition of India, Punjab"],
}

## Read the same date from a different place. Neither account teaches the child a clue.
const DISTRICT := {
	"june": ["One district, two banks", "The Ravi ran through Gurdaspur district. Shakargarh lay on the west bank. The other three tehsils, or subdivisions, lay to the east.\n\nThe June plan left the exact boundary to be settled.", "House of Commons  ·  3 June     /     The Partition Museum"],
	"july": ["A name on a list", "Open the Second Schedule of the Act. Gurdaspur appears as one district in the provisional list for West Punjab.\n\nSection 4 allowed the boundary commission to decide even after the new provinces came into being.", "Indian Independence Act  ·  Section 4 and Second Schedule"],
	"august": ["A ticket for the family", "Imagine a traveller taking the July list to the station. It puts Lahore and Gurdaspur in West Punjab.\n\nCould they use that list to tell a relative on the east bank of the Ravi which country they would live in?", "Indian Independence Act  ·  Section 4 and Second Schedule"],
	"night": ["The night before", "On 14 August, a reader could still find the whole district under one name in the July list. The final boundary was still unpublished.\n\nWhat would you look for in town the next morning?", "Indian Independence Act  ·  Second Schedule     /     The Partition Museum"],
	"independence": ["A flag over Gurdaspur", "The Partition Museum recounts that Pakistan sent Mushtaq Ahmed Cheema to serve as deputy commissioner. Pakistan’s flag flew over Gurdaspur.\n\nIf you had seen it, what would you have written home?", "The Partition Museum  ·  The Partition of India, Punjab"],
	"line": ["Two banks of the Ravi", "On 17 August the Radcliffe Award became public. Shakargarh went to Pakistan. The three tehsils east of the Ravi went to India.\n\nOne district on the July list had become homes in two countries.", "The Partition Museum  ·  The Partition of India, Punjab"],
}
const CHAPTER_DATE := {"radio": "june", "train": "august", "august": "night", "line": "line"}
const DATE_LABELS := {"june": "3 June", "july": "18 July", "august": "13 Aug", "night": "14 Aug", "independence": "15 Aug", "line": "17 Aug"}

var temporary := false
var _home: Control
var _menu: PanelContainer
var _first: Button
var _readings: Array = []
var recent: Array[Dictionary] = []
var _listen_key: Label
var _read: Button
var _page: PanelContainer
var _count := 3
var notes: Array = []
var times: Array = []
var report := ""
var _notes_button: Button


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
	list.add_child(MenuKit.title("Paused"))
	_first = MenuKit.button("Go on", func() -> void: resumed.emit())
	list.add_child(_first)
	list.add_child(MenuKit.button("Settings", _open_settings))
	_read = MenuKit.button("Recent words", _open_words)
	list.add_child(_read)
	_history_button = MenuKit.button("Punjab in 1947", _history.bind(CHAPTER_DATE.get(chapter, "july")))
	list.add_child(_history_button)
	var references: Container = list
	if not times.is_empty() and map_position.is_finite():
		references = HBoxContainer.new()
		list.add_child(references)
	if not notes.is_empty() or not times.is_empty():
		_notes_button = MenuKit.button("What I know" if times.is_empty() else "Train times", _open_notes)
		references.add_child(_notes_button)
	if map_position.is_finite():
		_map_button = MenuKit.button("Lane sketch", _open_map)
		references.add_child(_map_button)
	list.add_child(MenuKit.button("Leave to the cover", func() -> void: left.emit()))
	if temporary:
		list.add_child(MenuKit.text("Unsaved · This session only\nFree space, then pause again.", 16, 0.0, MenuKit.Lettering.GOLD))
	else:
		list.add_child(MenuKit.text("Continue returns to the\nlast checkpoint.", 16))
	var keys := GridContainer.new()
	keys.columns = 2
	keys.add_theme_constant_override("h_separation", 18)
	keys.add_theme_constant_override("v_separation", 3)
	both.add_child(keys)
	for c: Array in HANDS.slice(0, FINGERS) if Controls.touching() else HANDS:
		var key := MenuKit.text(Controls.words(c[0]), 19, 0.0, MenuKit.Lettering.GOLD)
		keys.add_child(key)
		if c[1] == "listen":
			_listen_key = key
			_listening_key()
		keys.add_child(MenuKit.text(c[1], 19))
	_first.grab_focus()
	add_to_group(MenuKit.Lettering.IN_CORNER)
	clear_corner()


## The menu or the settings, whichever is open, keep clear of what else lies in the corner.
func clear_corner() -> void:
	for panel: Control in _home.get_children():
		if panel.visible and not panel.is_queued_for_deletion():
			MenuKit.keep_clear(_home, panel)


func _listening_key() -> void:
	_listen_key.text = Controls.words("hold E")
	if Settings.listen_low:
		_listen_key.text = "Low" if Controls.touching() else Controls.words("C")


func _open_settings() -> void:
	_menu.visible = false
	var panel := SettingsPanel.new()
	panel.changed.connect(func() -> void: settings_changed.emit())
	panel.closed.connect(func() -> void:
		_listening_key()
		_menu.visible = true
		_first.grab_focus()
		MenuKit.keep_clear(_home, _menu))
	_home.add_child(panel)
	clear_corner()


func _history(key: String, district := false) -> void:
	_menu.hide()
	if is_instance_valid(_page):
		_page.hide()
		_page.queue_free()
	_page = MenuKit.panel(18)
	_page.name = "PunjabHistory"
	_page.set_meta("history", true)
	_home.add_child(_page)
	var list := MenuKit.column(10)
	_page.add_child(list)
	var width := minf(650, (get_viewport().get_visible_rect().size.x - MenuKit.Lettering.corner.x - 72) / MenuKit.Lettering.grow)
	var entry: Array = DISTRICT[key] if district else DATES[key]
	list.add_child(MenuKit.text(entry[0], 24, width, MenuKit.Lettering.GOLD))
	list.add_child(MenuKit.text(entry[1], 21, width))
	list.add_child(MenuKit.text(entry[2], 16, width, MenuKit.Lettering.GOLD))
	var row := HBoxContainer.new()
	list.add_child(row)
	for date: String in DATE_LABELS:
		var turn := MenuKit.button(DATE_LABELS[date], _history.bind(date, district), 18)
		row.add_child(turn)
		turn.disabled = date == key
		if turn.disabled:
			turn.add_theme_color_override("font_disabled_color", MenuKit.Lettering.GOLD)
			turn.text = "• " + turn.text
	var actions := HBoxContainer.new()
	list.add_child(actions)
	var swap := MenuKit.button("Return to the family" if district else "Follow Gurdaspur", _history.bind(key, not district), 19)
	actions.add_child(swap)
	actions.add_child(MenuKit.button("Two cities", _cities.bind(key, district, 0), 19))
	var back := MenuKit.button("Back", _close_words, 19)
	actions.add_child(back)
	swap.grab_focus()
	clear_corner()


func _cities(key: String, district: bool, stop: int) -> void:
	_page.hide()
	_page.queue_free()
	_page = MenuKit.panel(16)
	_page.name = "TwoCities"
	_page.set_meta("history", true)
	_home.add_child(_page)
	var list := MenuKit.column(9)
	_page.add_child(list)
	var width := minf(650, (get_viewport().get_visible_rect().size.x - MenuKit.Lettering.corner.x - 72) / MenuKit.Lettering.grow)
	var sheet := Cities.new()
	sheet.stop = stop
	list.add_child(sheet)
	list.add_child(MenuKit.text(Cities.STOPS[stop][1], 20, width))
	var source := "Fiction   ·   Two families on the platform" if stop in [1, 2] else "The Partition Museum   ·   The Partition of India, Punjab"
	list.add_child(MenuKit.text(source, 16, width, MenuKit.Lettering.GOLD))
	var row := HBoxContainer.new()
	list.add_child(row)
	for i in Cities.STOPS.size():
		var turn := MenuKit.button(Cities.STOPS[i][0], _cities.bind(key, district, i), 18)
		row.add_child(turn)
		turn.disabled = i == stop
		if turn.disabled:
			turn.add_theme_color_override("font_disabled_color", MenuKit.Lettering.GOLD)
			turn.text = "• " + turn.text
	var back := MenuKit.button("Return to " + DATE_LABELS[key], _history.bind(key, district), 18)
	row.add_child(back)
	row.get_child(stop + 1).grab_focus()
	clear_corner()


func _open_notes() -> void:
	_menu.hide()
	_page = MenuKit.panel(20)
	_page.name = "PlatformNotes"
	_home.add_child(_page)
	var list := MenuKit.column(12)
	_page.add_child(list)
	var compare := not times.is_empty()
	var heading := "Lahore    ·    One train, two times" if compare else "Amritsar    ·    Before I speak to the clerk"
	list.add_child(MenuKit.text(heading, 23, 0, MenuKit.Lettering.GOLD))
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 20)
	list.add_child(body)
	var picture: Control
	if compare:
		picture = preload("res://scripts/intro/kitchen_clock.gd").new()
		picture.custom_minimum_size = Vector2(210, 156)
	else:
		picture = preload("res://scripts/ui/platform_memory.gd").new()
	body.add_child(picture)
	var text := MenuKit.column(6)
	body.add_child(text)
	var space := get_viewport().get_visible_rect().size.x - MenuKit.Lettering.corner.x - 320
	var width := minf(450, space / MenuKit.Lettering.grow)
	var title := MenuKit.text("", 20, width, MenuKit.Lettering.GOLD)
	var words := MenuKit.text("", 21, width)
	text.add_child(title)
	text.add_child(words)
	var tabs: Array[Button] = []
	var select := func(note: Array) -> void:
		for tab in tabs:
			tab.set_pressed_no_signal(tab.text == note[0])
		if compare:
			picture.minutes = note[1]
		else:
			picture.place = note[1]
		picture.queue_redraw()
		title.text = note[2]
		words.text = note[3]
		clear_corner.call_deferred()
	var row := HBoxContainer.new()
	list.add_child(row)
	var pages := times if compare else notes
	# Keep every tab beneath the same fingertip when a longer account wraps.
	for label: Label in [title, words]:
		label.size.x = label.custom_minimum_size.x
		var tallest := 0.0
		for note: Array in pages:
			label.text = note[2 if label == title else 3]
			tallest = maxf(tallest, label.get_minimum_size().y)
		label.custom_minimum_size.y = tallest
	for note: Array in pages:
		var button := MenuKit.button(note[0], select.bind(note), 20)
		button.toggle_mode = true
		tabs.append(button)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(button)
	select.call(pages[0])
	row.add_child(MenuKit.button("Back", _close_words, 20))
	if compare:
		list.add_child(MenuKit.text("Forty minutes apart. Who heard it when?", 19, width + 210 / MenuKit.Lettering.grow, MenuKit.Lettering.GOLD))
	else:
		list.add_child(MenuKit.text("What I could tell him", 19, 0, MenuKit.Lettering.GOLD))
		list.add_child(MenuKit.text("“%s”" % report, 20, width + 210 / MenuKit.Lettering.grow))
	row.get_child(0).grab_focus()
	clear_corner()


func _ago(minutes: int) -> String:
	return "just now" if minutes == 0 else "%d min ago" % minutes


func _open_map() -> void:
	_menu.hide()
	_page = MenuKit.panel(16)
	_page.name = "LaneSketch"
	_home.add_child(_page)
	var list := MenuKit.column(8)
	_page.add_child(list)
	var sheet := Quarter.new()
	sheet.target = map_start
	sheet.here = map_position
	sheet.facing = map_facing
	var room := get_viewport().get_visible_rect().size
	sheet.custom_minimum_size = Vector2(minf(920, room.x - MenuKit.Lettering.corner.x - 60), minf(490, room.y - 210))
	var heading := MenuKit.text("To the platform    ·    The red arrow is you", 21, 0, MenuKit.Lettering.GOLD)
	list.add_child(heading)
	list.add_child(sheet)
	var row := HBoxContainer.new()
	list.add_child(row)
	var back := MenuKit.button("Back", _close_words, 20)
	var titles := {
		"platform": "To the platform    ·    The red arrow is you",
		"court": "Home    ·    The red arrow is you",
		"shop": "To the shop    ·    The red arrow is you",
		"tea": "To the tea stall",
		"clock": "Under the clock",
	}
	if map_start == "clock":
		titles.clock = "Clock    ·    Mother said to stand still here"
	if left_message:
		titles.clock = "Clock    ·    I left word to wait here"
	if parcel_age >= 0 and sighting_age >= 0:
		titles.tea = "Tea  ·  Father %s  ·  Mother and sister %s" % [_ago(parcel_age), _ago(sighting_age)]
	elif parcel_age >= 0:
		titles.tea = "Tea    ·    Father passed with the blue parcel " + _ago(parcel_age)
	elif sighting_age >= 0:
		titles.tea = "Tea    ·    Mother and my sister passed " + _ago(sighting_age)
	var labels := {"platform": "Platform", "court": "Home", "shop": "Shop", "tea": "Tea", "clock": "Clock"}
	for key: String in labels:
		var button := MenuKit.button(labels[key], func() -> void:
			sheet.target = key
			sheet.queue_redraw()
			heading.text = titles[key], 20)
		row.add_child(button)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(back)
	heading.text = titles[map_start]
	row.get_child(labels.keys().find(map_start)).grab_focus()
	clear_corner()


func _open_words() -> void:
	_menu.hide()
	_count = 2 if MenuKit.Lettering.grow > 1.2 else 3
	_readings = preload("res://scripts/story/radio_punjabi.gd").heard(recent)
	_words(recent.size())


func _words(end: int, forward := false) -> void:
	if is_instance_valid(_page):
		_page.hide()
		_page.queue_free()
	var start := maxi(0, end - _count)
	_page = MenuKit.panel(22)
	_home.add_child(_page)
	var list := MenuKit.column(8)
	_page.add_child(list)
	var width := minf(730.0, (get_viewport().get_visible_rect().size.x - MenuKit.Lettering.corner.x - 72.0) / MenuKit.Lettering.grow)
	var title := "Recent words"
	if end > 0:
		title += "     %d–%d / %d" % [start + 1, end, recent.size()]
	list.add_child(MenuKit.text(title, 23, width, MenuKit.Lettering.GOLD))
	if recent.is_empty():
		list.add_child(MenuKit.text("Words you hear during this session will appear here.", 21, width))
	for i in range(start, end):
		var line: Dictionary = recent[i]
		var speaker: String = line.place if line.who == "" else line.who + "    ·    " + line.place
		list.add_child(MenuKit.text(speaker, 17, width, MenuKit.Lettering.GOLD))
		list.add_child(MenuKit.text(line.words, 22, width))
	var row := HBoxContainer.new()
	list.add_child(row)
	# Match the actual occurrence, even when somebody repeats the same words.
	var visible_lines := recent.slice(start, end)
	for i in range(_readings.size() - 1, -1, -1):
		var entry: Dictionary = _readings[i][0]
		if visible_lines.any(func(line: Dictionary) -> bool: return is_same(line, entry)):
			row.add_child(MenuKit.button("Punjabi", _punjabi.bind(i, end), 21))
			break
	var older := MenuKit.button("Earlier", _words.bind(start), 21)
	var later := MenuKit.button("Later", _words.bind(mini(end + _count, recent.size()), true), 21)
	var back := MenuKit.button("Back", _close_words, 21)
	older.disabled = start == 0
	later.disabled = end == recent.size()
	for button: Button in [older, later, back]:
		row.add_child(button)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not older.disabled and (not forward or later.disabled):
		older.grab_focus()
	elif not later.disabled:
		later.grab_focus()
	else:
		back.grab_focus()
	clear_corner()


func _punjabi(index: int, end: int, forward := false) -> void:
	_page.hide()
	_page.queue_free()
	_page = MenuKit.panel(20)
	_page.name = "PunjabiReader"
	_home.add_child(_page)
	var list := MenuKit.column(9)
	_page.add_child(list)
	var width := minf(690.0, (get_viewport().get_visible_rect().size.x - MenuKit.Lettering.corner.x - 72.0) / MenuKit.Lettering.grow)
	var entry: Dictionary = _readings[index][0]
	var lines: Array = _readings[index][1]
	list.add_child(MenuKit.text("%s    ·    Punjabi    %d / %d" % [entry.who if entry.who != "" else "Narrator", index + 1, _readings.size()], 20, width, MenuKit.Lettering.GOLD))
	list.add_child(MenuKit.text(entry.words, 22, width))
	for i in 2:
		var label := MenuKit.text(lines[i], 24 if i == 0 else 29, width)
		label.name = "Gurmukhi" if i == 0 else "Shahmukhi"
		label.add_theme_font_override("font", MenuKit.Lettering.GURMUKHI if i == 0 else MenuKit.Lettering.SHAHMUKHI)
		label.text_direction = Control.TEXT_DIRECTION_LTR if i == 0 else Control.TEXT_DIRECTION_RTL
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		list.add_child(label)
	list.add_child(MenuKit.text(lines[2], 20, width, MenuKit.Lettering.GOLD))
	var row := HBoxContainer.new()
	list.add_child(row)
	var earlier := MenuKit.button("Earlier", _punjabi.bind(index - 1, end), 21)
	var later := MenuKit.button("Later", _punjabi.bind(index + 1, end, true), 21)
	var back := MenuKit.button("Back", _words.bind(end), 21)
	earlier.disabled = index == 0
	later.disabled = index == _readings.size() - 1
	for button: Button in [earlier, later, back]:
		row.add_child(button)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not earlier.disabled and (not forward or later.disabled):
		earlier.grab_focus()
	elif not later.disabled:
		later.grab_focus()
	else:
		back.grab_focus()
	clear_corner()


func _close_words() -> void:
	var was_map := _page.name == "LaneSketch"
	var was_notes := _page.name == "PlatformNotes"
	var history := _page.has_meta("history")
	_page.hide()
	_page.queue_free()
	_page = null
	_menu.show()
	if history:
		_history_button.grab_focus()
	elif was_notes:
		_notes_button.grab_focus()
	elif was_map:
		_map_button.grab_focus()
	else:
		_read.grab_focus()
	clear_corner()


func _unhandled_input(event: InputEvent) -> void:
	if _page != null:
		if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_close_words()
		return
	if not _menu.visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		resumed.emit()
