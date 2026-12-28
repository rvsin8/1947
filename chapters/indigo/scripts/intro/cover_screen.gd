extends Control
## The game's cover: the project's cover picture with the title in its sky and a small menu. It waits
## for the player, then fades to black and hands over. The picture is only framed and slowly closed in
## on, never altered.

signal begun
signal morning
signal continued
signal quitted
signal knocked(sound: String)

const Doings := preload("res://scripts/story/doings.gd")
const KnockLine := preload("res://scripts/intro/knock_line.gd")
const Notebook := preload("res://scripts/intro/ghar.gd")
const Call := preload("res://scripts/intro/phone_call.gd")
const Controls := preload("res://scripts/core/controls.gd")
const Lettering := preload("res://scripts/core/lettering.gd")
const MenuKit := preload("res://scripts/ui/menu_kit.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Punjabi := preload("res://scripts/story/radio_punjabi.gd")
const SCRIPTS := ["English", "Gurmukhi", "Shahmukhi", "Roman Punjabi"]
const SettingsPanel := preload("res://scripts/ui/settings_panel.gd")
const Text := preload("res://scripts/story/script_text.gd")
const Picture: Texture2D = preload("res://assets/cover/cover.webp")

const PRINTS := {
	"courtyard": preload("res://assets/cover/courtyard.webp"),
	"veranda": preload("res://assets/cover/veranda.webp"),
}

var _album: ColorRect


## Where the view closes in, in parts of the picture: the older child's head.
const HEART := Vector2(0.24, 0.35)
const FADE_IN := 1.8
const FADE_OUT := 0.9

## Set before the cover is added: there is a story to go on with, and where it stands.
var can_continue := false
var crossing := {}
var invitation := ""
const MESSAGE := {
	"ring": "“I’m trying to draw the train. Will you tell me who was with you?”",
	"envelope": "“I’ve got your postcard in front of me. Can we read it together?”",
	"spoons": "“I’ve put four spoons on the table. Can you show me where everyone was when the train left?”",
	"pair": "“I’m trying to find the house on a map. Can you tell me how you got there?”",
}
var kept_words := ""
var leaving := false

var _pattern := []
var _call_record := {}
var _card_script := 0
var _picture: TextureRect
var _title: Label
var _subtitle: Label
var _corner: Control
var _side: MarginContainer
var _menu: PanelContainer
var _first: Button
var _begin: Button
var _morning: Button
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

	_title = Lettering.label("PUNJAB, 1947", Lettering.serif(600, 9), 88, Color(0.150, 0.100, 0.070))
	_subtitle = Lettering.label("The Crossing", Lettering.serif(580, 4), 38, Color(0.150, 0.100, 0.070))
	for l: Label in [_title, _subtitle]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(l)

	if not MESSAGE.has(invitation) or not Call.options(crossing).any(func(route: Array) -> bool: return route[1] == invitation):
		invitation = ""
	_build_menu()
	if invitation != "":
		_show_menu(false)
		_title.hide()
		_subtitle.hide()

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
	_menu.name = "Menu"
	_corner.add_child(_menu)
	var list := MenuKit.column(1)
	_menu.add_child(list)
	if can_continue:
		_first = MenuKit.button("Continue", func() -> void: _leave(continued))
		list.add_child(_first)
		if kept_words != "":
			var where := MenuKit.text(kept_words, 15, 0.0, Lettering.GOLD)
			var inset := MarginContainer.new()
			inset.add_theme_constant_override("margin_left", 15)
			inset.add_theme_constant_override("margin_bottom", 6)
			inset.add_child(where)
			list.add_child(inset)
	_begin = MenuKit.button("Begin", func() -> void: _on_begin(_begin, begun))
	list.add_child(_begin)
	if _first == null:
		_first = _begin
	_morning = MenuKit.button(Text.PARTS["train"], func() -> void: _on_begin(_morning, morning))
	list.add_child(_morning)
	if Call.available(crossing):
		list.add_child(MenuKit.button("A call from Canada", _call_page.bind(Call.opening(crossing))))
	list.add_child(MenuKit.button("Settings", _open_settings))
	list.add_child(MenuKit.button("Credits", _open_credits))
	list.add_child(MenuKit.button("History", _open_history))
	if not Controls.in_browser:
		list.add_child(MenuKit.button("Quit", func() -> void: _leave(quitted)))
	# Keep Continue on screen when the unlocked call adds an eighth row.
	if Lettering.grow > 1.25 and Call.available(crossing):
		for item in list.get_children():
			if item is Button:
				item.add_theme_font_size_override("font_size", Lettering.grown(19))
	_menu.resized.connect(_place_menu)
	_corner.resized.connect(_place_menu)
	_place_menu()
	if invitation == "":
		_first.grab_focus.call_deferred()


func _place_menu() -> void:
	var inset := Vector2(18, maxf(18.0, Lettering.corner.y + 6.0))
	if _menu.size.y + inset.y > _corner.size.y:
		inset = Vector2(maxf(18.0, Lettering.corner.x + 6.0), 18)
	_menu.position = _corner.size - _menu.size - inset


func clear_corner() -> void:
	_place_menu()
	if is_instance_valid(_side):
		_place_side()


func _leave(way: Signal) -> void:
	if leaving:
		return
	leaving = true
	_chosen = way


## A kept story is only written over when this is chosen twice.
func _on_begin(line: Button, way: Signal) -> void:
	const SURE := "Begin anew? The kept story goes."
	if can_continue and line.text != SURE:
		_begin.text = "Begin"
		_morning.text = Text.PARTS["train"]
		line.text = SURE
		return
	_leave(way)


func _open_settings() -> void:
	var panel := SettingsPanel.new()
	_title.hide()
	_subtitle.hide()
	panel.closed.connect(func() -> void:
		_side.queue_free()
		_title.show()
		_subtitle.show()
		_show_menu(true))
	_open(panel)


# Each object belongs to a different family. Keep the catalogue titles for readers
# who want to find the original accounts in the Partition Museum collection.
const LANGUAGE_PAGE := "Indian Punjab  ·  1966"
const JUNE_PAGE := "Amritsar  ·  June 1984"
const DISAPPEARANCES_PAGE := "Indian Punjab  ·  1984–1995"
const DISTRICT_PAGE := "Where was Gurdaspur?"
const PARTITION_PAGE := "Punjab  ·  1947"
const CANADA_PAGE := "Canada  ·  2021"
const CALL_READING := {
	"map_take": ["Check the Gurdaspur dates", DISTRICT_PAGE],
	"ticket_words": ["Check the Gurdaspur dates", DISTRICT_PAGE],
	"object": ["Read about three families’ belongings", PARTITION_PAGE],
	"born": ["Read about Punjabi at home in Canada", CANADA_PAGE],
	"photo": ["History of Punjab since 1966", LANGUAGE_PAGE],
	"karnal": ["History of Punjab since 1966", LANGUAGE_PAGE],
	"source": ["Read about June and November 1984", JUNE_PAGE],
	"public_note": ["Read about enforced disappearances", DISAPPEARANCES_PAGE],
}
const HISTORY := [
	[DISTRICT_PAGE, "On 18 July 1947, Britain’s Parliament set 15 August as the date for independence. The law listed Lahore and Gurdaspur districts in West Punjab until the boundary commission decided.\n\nOn 17 August the public learned that the line ran through Gurdaspur district. Three of its four subdivisions went to India. Shakargarh went to Pakistan.", "Indian Independence Act, §§ 1, 4 and Schedule 2  ·  The Partition Museum"],
	[PARTITION_PAGE, "The child in this game is fictional. The next three pages tell the stories of real families.\n\nIn March, violence spread from Lahore to Amritsar. On 17 August the public learned where the boundary divided Punjab. Lahore was in Pakistan, Amritsar in India. People fled in both directions.", "The Partition Museum  ·  The Partition of India, Punjab"],
	["Tin Box", "Sudershana Kumari was eight. Her dolls were back in Sheikhupura. While she waited at a camp for a truck, she found a tin box in the ruins of a house.\n\nShe took the box along. One day she would have dolls to put in it.", "The Partition Museum  ·  Refugee Artefacts"],
	["Muraqqa-e-Chughtai", "On 14 August, Leelavati and Basant Kishan Khanna left Lahore with their children. They expected to come back.\n\nLeelavati took a book she loved, a collection of paintings by Abdul Rahman Chughtai published in Lahore in 1928.", "The Partition Museum  ·  Refugee Artefacts"],
	["Thali, Katori and Lassi Glass", "Kamal Bammi’s family had left dishes in their Lahore home. In 1949 a Muslim friend visiting from Pakistan brought them to the family in Delhi.\n\nTwo years after Partition, they could eat from their own plate and bowl again and drink from their brass lassi glass.", "The Partition Museum  ·  Refugee Artefacts"],
	[LANGUAGE_PAGE, "Sikh leaders including Tara Singh and Sant Fateh Singh campaigned for a Punjabi-speaking state within India.\n\nOn 1 November 1966, India redrew Punjab’s boundaries along language lines. Haryana became a state. Northern districts joined Himachal Pradesh. Punjab and Haryana shared a capital, Chandigarh.", "Encyclopaedia Britannica  ·  Punjab, History"],
	["Who governed Punjab?", "The new map left disputes over Chandigarh and river water unresolved. Sikhs held different views about Punjab’s future. Some sought greater powers for the state within India. Others wanted an independent country called Khalistan.", "Minority Rights Group  ·  Sikhs in India      /      Ensaaf and HRW, p. 10"],
	[JUNE_PAGE, "The Indian Army entered the Harmandir Sahib complex, also known as the Golden Temple, where Sikh militants had taken up positions.\n\nSikh pilgrims died alongside militants and soldiers. The damage to the shrine angered many Sikhs, including people who opposed the campaign for Khalistan.", "Ensaaf and Human Rights Watch  ·  Protecting the Killers, pp. 10–11"],
	["Delhi  ·  1984", "On 31 October, two Sikh bodyguards assassinated Prime Minister Indira Gandhi. In the days that followed, mobs attacked Sikhs in Delhi and other cities.\n\nEnsaaf and Human Rights Watch report that senior politicians and police officers helped organise the attacks. At least 2,733 Sikhs were killed in Delhi alone.", "Ensaaf and Human Rights Watch  ·  Protecting the Killers, p. 11"],
	[DISAPPEARANCES_PAGE, "Sikh militants killed Hindu and Sikh civilians. During the counterinsurgency, police took young Sikh men away and denied holding them.\n\nWhen families asked where the missing had gone, government officials often said they had moved abroad.", "Ensaaf and Human Rights Watch  ·  Protecting the Killers, pp. 1–2, 10"],
	["The cremation registers", "In 1994 and 1995, Jaswant Singh Khalra and Jaspal Singh Dhillon used government records to expose secret police cremations.\n\nPunjab police officers killed Khalra in 1995. A decade later, a court convicted his killers. The Indian government acknowledged 2,097 illegal cremations in Amritsar.", "Ensaaf and Human Rights Watch  ·  Protecting the Killers, p. 2"],
	[CANADA_PAGE, "Canada’s census recorded about 520,000 people who spoke Punjabi more than any other language at home.\n\nThat count cannot tell us why a family moved. Or which words a child learned from a grandparent.\n\nWhat was the first thing someone taught you to say at home?", "Statistics Canada  ·  2021 Census, language release of 17 August 2022"],
]


func _card_copy(width: float, album := false) -> PanelContainer:
	var copy: Variant = Call.album_lines(_call_record.captions) if album else Call.Postcard.lines(_call_record.postcard)
	return _ruled_paper(width, "AlbumCaptions" if album else "Postcard", copy)


## Only the card changes script. Leave the saved text and global settings alone.
func _read_card(paper: PanelContainer, address: bool) -> void:
	var original: Array = Text.ADDRESS if address else Call.Postcard.lines(_call_record.postcard)
	var rows := paper.find_children("*", "Label", true, false)
	var font: Font = Lettering.GURMUKHI if _card_script == 1 else (Lettering.SHAHMUKHI if _card_script == 2 else Lettering.serif(550, 0))
	for i in original.size():
		var row := rows[i] as Label
		var words: String = original[i]
		if words != "" and _card_script != 0:
			var variants: Array = Punjabi.ADDRESS[i] if address else Punjabi.LANE.child[words]
			words = variants[_card_script - 1]
		row.add_theme_font_override("font", font)
		row.text_direction = Control.TEXT_DIRECTION_RTL if _card_script == 2 else Control.TEXT_DIRECTION_LTR
		row.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if _card_script == 2 else HORIZONTAL_ALIGNMENT_LEFT
		row.text = words


func _switch_card(paper: PanelContainer, address: bool, button: Button) -> void:
	_card_script = (_card_script + 1) % SCRIPTS.size()
	_read_card(paper, address)
	button.text = "Read in " + SCRIPTS[(_card_script + 1) % SCRIPTS.size()]
	_place_side()


func _ruled_paper(width: float, title: String, copy: Variant) -> PanelContainer:
	const Card := preload("res://scripts/ui/card_view.gd")
	var paper := MenuKit.panel(14)
	paper.name = title
	var face := MenuKit.frame(14)
	face.bg_color = Card.PAPER
	paper.add_theme_stylebox_override("panel", face)
	var lines := MenuKit.column(4)
	paper.add_child(lines)
	for line: String in copy:
		var ink := MenuKit.text(line, 19, width - 32.0, Card.INK)
		ink.add_theme_font_override("font", Lettering.serif(550, 0))
		ink.custom_minimum_size.y = Lettering.grown(28)
		lines.add_child(ink)
		var rule := ColorRect.new()
		rule.color = Card.RULE
		rule.custom_minimum_size.y = 1
		lines.add_child(rule)
	return paper


## The knocks belong to the page. Hanging up or starting over stops the tween.
func _answer_knock(list: VBoxContainer) -> void:
	var play := list.create_tween()
	for side in 2:
		var row := HBoxContainer.new()
		list.add_child(row)
		var colour := Lettering.GOLD if side == 0 else Lettering.CREAM
		var words := MenuKit.text("Your cup" if side == 0 else "Her door", 20, 110, colour)
		row.add_child(words)
		var trail := KnockLine.new()
		trail.prepare(_pattern, colour)
		row.add_child(trail)
		play.tween_interval(0.45 if side == 0 else 0.95)
		for gap: float in _pattern:
			if gap > 0:
				play.tween_interval(gap)
			play.tween_callback(_strike.bind(trail, "cup_tap" if side == 0 else "knock_low"))


func _strike(trail: KnockLine, sound: String) -> void:
	if trail.is_visible_in_tree():
		trail.strike()
		knocked.emit(sound)


## Two mugs stand in for the wheels. The knock comes after the wheels stop.
func _train_sound(list: VBoxContainer) -> void:
	var mugs := preload("res://scripts/intro/mug_train.gd").new()
	list.add_child(mugs)
	mugs.begin(func(sound: String) -> void: _foley(list, sound))


func _foley(page: Control, sound: String) -> void:
	if page.is_visible_in_tree():
		knocked.emit(sound)


func _show_prints(step: String, panel: Control) -> void:
	_album = ColorRect.new()
	_album.name = "FamilyAlbum"
	_album.color = Color("221c19", 0.91)
	_album.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_album)
	move_child(_album, _side.get_index())
	_album.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for key: String in PRINTS:
		if step != key and step != "proof" and (step != "prints" or _call_record.captions.has(key)):
			continue
		var print_view := TextureRect.new()
		print_view.name = key
		print_view.texture = PRINTS[key]
		print_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		print_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		print_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_album.add_child(print_view)
		print_view.draw.connect(func() -> void:
			var edge := clampf(print_view.size.x * 0.024, 3.0, 10.0)
			var paper := Rect2(Vector2.ZERO, print_view.size).grow(edge)
			print_view.draw_rect(Rect2(paper.position + Vector2(3, 5), paper.size), Color(0, 0, 0, 0.45), false, edge * 1.7)
			print_view.draw_rect(paper, Color("f5e5c7"), false, edge * 1.7)
		)
	panel.item_rect_changed.connect(_place_prints.bind(panel))
	_place_prints(panel)


func _place_prints(panel: Control) -> void:
	if not is_instance_valid(_album) or not panel.is_visible_in_tree():
		return
	var count := _album.get_child_count()
	# A reserved lower corner can push the conversation against the left edge.
	# In that case the prints fit above the sign on the right.
	var right := size.x - panel.position.x - panel.size.x
	var beside_sign := right > panel.position.x
	var centre := size.x - right * 0.5 if beside_sign else panel.position.x * 0.5
	var width := maxf(1, maxf(right, panel.position.x) - 54)
	var room := size.y - Lettering.corner.y if beside_sign else size.y
	var height := maxf(1, (room - 36.0) / count - 28.0)
	var w := minf(width, height / 1.5)
	for i in count:
		var photo: TextureRect = _album.get_child(i)
		photo.size = Vector2(w, w * 1.5)
		photo.position = Vector2(centre, 18.0 + (height + 28.0) * (i + 0.5)) - photo.size * 0.5


## A message from the granddaughter, only after the last page has faded.
func _invite() -> void:
	var route := invitation
	invitation = ""
	var panel := MenuKit.panel(18)
	panel.name = "IncomingCall"
	var list := MenuKit.column(10)
	panel.add_child(list)
	var width := minf(560.0, size.x * 0.70 / Lettering.grow - 50.0)
	list.add_child(MenuKit.text("Brampton, Canada   ·   2021", 21, width, Lettering.GOLD))
	list.add_child(MenuKit.text("My granddaughter has left a message.", 23, width))
	list.add_child(MenuKit.text(MESSAGE[route], 22, width))
	var answer := MenuKit.button("Call her back", _call_page.bind(route), 22)
	list.add_child(answer)
	list.add_child(MenuKit.button("Later, from the cover", _call_page.bind("end"), 20))
	_open(panel)
	answer.grab_focus()


func _call_page(step: String) -> void:
	if is_instance_valid(_album):
		_album.hide()
		_album.queue_free()
		_album = null
	_title.visible = step == "end"
	_subtitle.visible = step == "end"
	if is_instance_valid(_side):
		_side.hide()
		_side.queue_free()
	if step == "end":
		_call_record = {}
		_pattern = []
		_show_menu(true)
		return
	if step in ["pair", "spoons"]:
		_call_record = {"pair": crossing.pair} if step == "pair" else {"reunion": crossing.reunion}
		_pattern = []
	if step in ["ring", "envelope"]:
		_card_script = clampi(Settings.radio_script, 0, 3)
		# Each route owns its notebook conversation and rhythm, even if both
		# are unlocked in the same save. Never edit the underlying record.
		_call_record = crossing.duplicate(true) if step == "ring" else {"postcard": crossing.postcard.duplicate(true)}
		if step == "ring":
			_call_record.erase("postcard")
			_call_record.erase("reunion")
			_call_record.erase("pair")
		var record: Dictionary = _call_record if step == "ring" else _call_record.postcard
		_pattern = record.rhythm.duplicate() if Doings.valid_taps(record.get("rhythm")) else []
	step = Call.album_step(_call_record, step)
	var page := Call.page(crossing if step == "choose" else _call_record, step)
	var panel := MenuKit.panel(18)
	var list := MenuKit.column(8)
	panel.add_child(list)
	var width := minf(600.0, size.x * 0.72 / Lettering.grow - 50.0)
	var header := HBoxContainer.new()
	list.add_child(header)
	var heading := MenuKit.text(page[0], 23, width, Lettering.GOLD)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(heading)
	if step.begins_with("sound_") and Call.KITCHEN.has(step.get_slice("_", 1)):
		var sound: String = Call.KITCHEN[step.get_slice("_", 1)][2]
		var playback := list.create_tween()
		playback.tween_interval(0.3)
		playback.tween_callback(_foley.bind(list, sound))
	if step in ["other_way", "cart_question", "cart_words"]:
		var strip := preload("res://scripts/intro/door_strip.gd").new()
		list.add_child(strip)
		strip.begin(_call_record.stitch, step == "cart_question")
	if step in ["patch", "ends", "row"]:
		var drawing := preload("res://scripts/intro/stitch_drawing.gd").new()
		list.add_child(drawing)
		var memory: Dictionary = _call_record.get("postcard", _call_record)
		drawing.begin(step, memory.middle)
	if step in ["spoons", "count_train", "walk_back", "count_again", "keep_places", "pair", "two_aboard", "tree", "months", "pause_pair", "across"]:
		var spoons := preload("res://scripts/intro/kitchen_spoons.gd").new()
		list.add_child(spoons)
		spoons.begin(step)
		if step in ["count_train", "walk_back", "count_again", "two_aboard", "across"]:
			spoons.create_tween().tween_callback(_foley.bind(list, "spoon"))
		if step == "across":
			var knocks := spoons.create_tween()
			for delay in [1.5, 0.28]:
				knocks.tween_interval(delay)
				knocks.tween_callback(_foley.bind(list, "knock"))
	if step in ["curtain", "count_hall"]:
		var curtain := preload("res://scripts/intro/hall_curtain.gd").new()
		list.add_child(curtain)
		curtain.begin(step)
	if step in ["clock", "departure", "four_minutes"]:
		var dial := preload("res://scripts/intro/kitchen_clock.gd").new()
		dial.custom_minimum_size.y = 96
		list.add_child(dial)
		if step != "clock":
			dial.set_back(step == "four_minutes")
	if Call.LETTERS.has(step):
		list.add_child(_ruled_paper(width, "Envelope", Call.LETTERS[step]))
	if step in ["compare_older", "compare_newer", "dates_kept", "latest"]:
		var order := ["newer", "older"] if step == "compare_older" else ["older", "newer"]
		var entries := []
		for key: String in order:
			if key == "older" and step == "latest":
				continue
			var letter: Array = Call.LETTERS[key]
			entries.append("%s   ·   %s, %s" % letter)
		list.add_child(_ruled_paper(width, "Addresses", entries))
	if Call.SCHOOL_DATES.has(step):
		var notes: Array = Call.SCHOOL_DATES[step]
		var diagram := step in ["july_list", "ravi"] and width >= 420.0 and size.y >= 490.0
		var paper := _ruled_paper(width, "SchoolDates", notes.slice(0, 1) if diagram else notes)
		list.add_child(paper)
		if diagram:
			var banks := preload("res://scripts/intro/ravi_notes.gd").new()
			paper.get_child(0).add_child(banks)
			banks.begin(step == "ravi")
	if step in ["blank_page", "empty_line", "pencil_line"]:
		var notes := Call.register_notes(_call_record)
		notes.append(Call.register_question(_call_record) if step == "pencil_line" else "")
		list.add_child(_ruled_paper(width, "RegisterNotes", notes))
	if step == "proof":
		list.add_child(_card_copy(width, true))
	var card: PanelContainer
	if step == "address_copy" and _call_record.get("postcard", {}).get("address") in ["known", "told"]:
		card = _ruled_paper(width, "RememberedAddress", Text.ADDRESS)
	if step in ["envelope", "reading", "witness", "draft"]:
		card = _card_copy(width)
	if card != null:
		list.add_child(card)
		_read_card(card, step == "address_copy")
	if step in ["write", "left", "right", "both", "find_home", "find_we"]:
		var book := Notebook.new()
		list.add_child(book)
		var shown := ["write", "left", "right"].find(step)
		book.compose(Lettering.wide(width), 3 if shown == -1 else shown, ["left", "right"].find(step), ["find_we", "find_home"].find(step))
	var words: String = page[1]
	# Leave room for the mugs and the last button on short landscape phones.
	if step == "halt" and size.y < 560.0 * Lettering.grow:
		words = words.replace("\n\n", "\n")
	var language := Settings.radio_script
	var translated := Call.card_talk(step, _call_record.get("postcard", {}), language)
	var telling := MenuKit.text(words if translated.is_empty() else translated, 21, width)
	if not translated.is_empty():
		telling.name = "PostcardDialogue"
		if language in [1, 2]:
			telling.add_theme_font_override("font", Lettering.GURMUKHI if language == 1 else Lettering.SHAHMUKHI)
		if language == 2:
			telling.text_direction = Control.TEXT_DIRECTION_RTL
			telling.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	list.add_child(telling)
	if step == "cup_private":
		var stir := list.create_tween()
		stir.tween_interval(0.65)
		stir.tween_callback(_foley.bind(list, "spoon"))
	if step == "her_try" and _call_record.get("wake_sound") == "bell":
		var bell := list.create_tween()
		for gap in [0.35, 1.3]:
			bell.tween_interval(gap)
			bell.tween_callback(_foley.bind(list, "cup_tap"))
	if step == "halt":
		_train_sound(list)
	if step == "echo":
		var play := list.create_tween()
		for cue: Array in Call.NIGHT_SOUNDS[_call_record.postcard.night][3]:
			play.tween_interval(cue[0])
			play.tween_callback(_foley.bind(list, cue[1]))
	if step in ["knock", "pass_knock"]:
		_answer_knock(list)
	if step == "little_hands" and not _pattern.is_empty():
		# The extra wait belongs to the brother. Never overwrite the player's rhythm.
		var gaps := _pattern.duplicate()
		gaps[3] += 1.1
		var trail := KnockLine.new()
		trail.prepare(gaps, Lettering.GOLD)
		list.add_child(trail)
		telling.name = "HisTurn"
		telling.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
		telling.visible_characters = 0
		var play := list.create_tween()
		for i in gaps.size():
			play.tween_interval(0.45 if i == 0 else float(gaps[i]))
			play.tween_callback(_strike.bind(trail, "knock_low"))
			if i == 2:
				play.tween_callback(telling.set_visible_characters.bind(telling.text.find("\n")))
		play.tween_callback(telling.set_visible_characters.bind(-1))
	if step == "shoes" and not _pattern.is_empty():
		page[2].push_front(["Teach her our knock", "knock"])
	var first: Button
	for answer: Array in page[2]:
		var reply := MenuKit.button(answer[0], _call_page.bind(answer[1]), 20)
		list.add_child(reply)
		if first == null:
			first = reply
	if card != null and step != "envelope":
		var change := MenuKit.button("Read in " + SCRIPTS[(_card_script + 1) % SCRIPTS.size()], func() -> void: pass, 18)
		change.pressed.connect(_switch_card.bind(card, step == "address_copy", change))
		heading.custom_minimum_size.x = 0
		header.custom_minimum_size.x = Lettering.wide(width)
		header.add_child(change)
	if CALL_READING.has(step):
		var reading: Array = CALL_READING[step]
		var link := MenuKit.button(reading[0], _call_history.bind(step, reading[1]), 18)
		link.name = "CallReading"
		list.add_child(link)
		if step == "born":
			list.move_child(link, first.get_index())
			first = link
	if not page[2].has(["Hang up", "end"]):
		list.add_child(MenuKit.button("Hang up", _call_page.bind("end"), 18))
	_open(panel)
	if step in ["prints", "proof"] or PRINTS.has(step):
		_show_prints(step, panel)
	first.grab_focus()


## Keep the caller's recording choices and tap pattern while reading the sources.
func _call_history(step: String, heading: String) -> void:
	_side.hide()
	_side.queue_free()
	var first := HISTORY.find_custom(func(entry: Array) -> bool: return entry[0] == heading)
	_open_history(first, step)


func _open_history(page := 0, from_call := "") -> void:
	var panel := MenuKit.panel(18)
	var list := MenuKit.column(8)
	panel.add_child(list)
	var width := minf(620.0, size.x * 0.66 / Lettering.grow - 50.0)
	list.add_child(MenuKit.text("%d / %d     %s" % [page + 1, HISTORY.size(), HISTORY[page][0]], 24, width, Lettering.GOLD))
	list.add_child(MenuKit.text(HISTORY[page][1], 21, width))
	list.add_child(MenuKit.text(HISTORY[page][2], 16, width, Lettering.GOLD))
	var row := HBoxContainer.new()
	list.add_child(row)
	var turn := func(index: int) -> void:
		_side.hide()
		_side.queue_free()
		_open_history(index, from_call)
	var back := MenuKit.button("Return to call" if from_call else "Back", func() -> void:
		if from_call:
			_call_page(from_call)
			_side.find_child("CallReading", true, false).grab_focus()
		else:
			panel.get_parent().queue_free()
			_show_menu(true))
	back.name = "HistoryBack"
	if page > 0:
		row.add_child(MenuKit.button("Previous", turn.bind(page - 1)))
	var focus := back
	if page + 1 < HISTORY.size():
		focus = MenuKit.button("Next", turn.bind(page + 1))
		row.add_child(focus)
	row.add_child(back)
	_open(panel)
	focus.grab_focus()


func _open_credits() -> void:
	var panel := MenuKit.panel(24)
	var list := MenuKit.column(3)
	panel.add_child(list)
	list.add_child(MenuKit.title("Credits"))
	for line: String in Text.CREDITS:
		list.add_child(MenuKit.text(line, 17, minf(800.0, size.x * 0.66 / Lettering.grow - 50.0)))
	var back := MenuKit.button("Back", func() -> void:
		panel.get_parent().queue_free()
		_show_menu(true))
	list.add_child(back)
	_open(panel)
	back.grab_focus()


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


## Beside the siblings and under the title, never over them. If something else lies in this corner, a low
## panel stands above it and a high one to its left.
func _place_side() -> void:
	var panel := _side.get_child(0) as Control
	var above := Lettering.corner.y + 6.0
	var low := panel.get_combined_minimum_size().y + above < size.y * 0.80
	_side.add_theme_constant_override("margin_bottom", ceili(maxf(20.0, above)) if low else 20)
	_side.add_theme_constant_override("margin_right", 20 if low else ceili(maxf(20.0, Lettering.corner.x + 6.0)))


func _show_menu(on: bool) -> void:
	_corner.visible = on
	if on:
		_first.grab_focus()


func _process(delta: float) -> void:
	# A long first frame, while the world is being built, must not swallow the fade.
	_seconds += minf(delta, 0.05)
	_frame()
	if invitation != "" and _seconds >= FADE_IN:
		_invite()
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
	if not leaving and event.is_action_pressed("pause") and is_instance_valid(_side) and _side.is_visible_in_tree():
		var back := _side.find_child("HistoryBack", true, false) as Button
		if back != null:
			get_viewport().set_input_as_handled()
			back.pressed.emit()
			return
	if not leaving and _corner.visible and event.is_pressed() and get_viewport().gui_get_focus_owner() == null:
		if event.is_action("ui_accept") or event.is_action("ui_up") or event.is_action("ui_down"):
			_first.grab_focus()


## Fills the window from the top of the picture down, so that no window shape cuts off the children’s heads.
func _frame() -> void:
	var full := Picture.get_size()
	var fill := maxf(size.x / full.x, size.y / full.y)
	var closer := 1.0 + 0.012 * (0.5 - 0.5 * cos(_seconds * 0.10))
	_picture.size = full * fill * closer
	var spare := size - full * fill
	_picture.position = Vector2(spare.x * 0.10, 0.0) - full * fill * (closer - 1.0) * Vector2(HEART.x, 0.0)
	# The title stands in the sky to the right of the children.
	var left := full.x * fill * 0.335 + spare.x * 0.10
	for l: Label in [_title, _subtitle]:
		l.position.x = left
		l.size.x = size.x - left - 12.0
	_title.position.y = size.y * 0.018 - 10.0
	_subtitle.position.y = size.y * 0.018 + 86.0
