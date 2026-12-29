extends Control
## Optional context for the reader. There is deliberately no Story, save
## or current chapter here. A reader on the cover gets the same pages.

signal closed

const Paper := preload("res://shaders/ledger_leaf.gdshader")
const Caption := preload("res://scripts/core/caption_display.gd")
const Lettering := preload("res://scripts/core/lettering.gd")
const Settings := preload("res://scripts/core/settings.gd")
const MenuKit := preload("res://scripts/ui/menu_kit.gd")
const Imprint := preload("res://scripts/ui/story_prints.gd")
const INK := Color("202f40")
const RUST := Color("832b20")
const SHEET := Vector2(1160.,638.)
const LEAVES := [
	["BEFORE YOU PLAY", "A child in Lahore",
		"Kiran Kaur is eleven. Her little sister calls her Billo. Their family is fictional. Begin opens at home. The morning train starts later in the story.",
		"This story includes religious persecution, family separation and the threat of violence. You hear crowds and see fires. There are no graphic injuries.",
		"People move on while you explore. Pause stops the clock.", "Billo’s cup"],
	["PUNJAB    /    1946–47", "Who spoke for Punjab?",
		"The Muslim League won the most seats in Punjab’s 1946 election. It fell short of a majority. Unionist leader Khizr Hayat Tiwana formed a government with Congress and Sikh ministers.",
		"That coalition fell on 2 March 1947. Within days, violence broke out in Lahore and Amritsar.",
		"The Partition Museum  ·  The Partition of India, Punjab", "Different papers"],
	["3–23 JUNE 1947", "Two votes",
		"Under Britain’s 3 June plan, Punjab Assembly members from Muslim-majority districts would vote separately from the rest. European members were excluded.",
		"On 23 June the western section voted against division, the eastern for it. One majority was enough to divide Punjab. A commission would draw the line.",
		"Hansard, 3 June  ·  The Punjab Parliamentarians  ·  M. Waseem", "The family radio"],
	["12–17 AUGUST 1947", "The days in between",
		"Cyril Radcliffe’s report on the Punjab boundary bears the date 12 August. India and Pakistan were already independent when the award was made public on 17 August.",
		"Lahore was in Pakistan. Amritsar was in India. A journey to an aunt’s house could now mean crossing a national border.",
		"Punjab Boundary Commission report  ·  The Partition Museum", "The station clock"],
	["13 AUGUST 1947", "The other train",
		"Railway engineer Ali Ahmed Ismail Vohra recalled Muslim families crowding onto his train near Amritsar. He remembered the heat behind the closed shutters as they went west to Lahore.",
		"People were killed at Lahore station that week. Kiran’s journey east, the 8.40 train and the way to its platform are invented.",
		"A. A. I. Vohra, Remembering Partition  ·  I. Chattha, Countdown to Chaos", "A shuttered window"],
	["PARTITION", "Two directions",
		"Millions were displaced. Muslim families fled east Punjab for the west. Sikh and Hindu families fled west Punjab for the east. Travellers were attacked on both sides of the border.",
		"Ijaz Khan tells of his father and other relatives going back to their home in Jalandhar years later. He remembers the warmth of the welcome from their Hindu friends and neighbours.",
		"Partition Museum, Oral Histories  ·  National Army Museum", "The packed cloth"],
	["LEAVING HOME", "Who kept the key?",
		"V. N. Luthra remembered his father leaving keys with a Muslim family. He expected to come back. His family never got the keys back.",
		"Historian Aanchal Malhotra tells of a different household. Gurcharan Das remembered his grandmother’s ring of fifty-one keys. She had locked even the drawers.",
		"V. N. Luthra, SOAS Library  ·  A. Malhotra, Travels Through Time", "A key kept"],
	["HOW THE STORY WAS MADE", "The height of a child",
		"Old descriptions of Punjab tell us where people kept water pots, how they reached the roof and which stations lay along the line. They can’t tell us whose height was marked on a door.",
		"Kiran, her neighbours and their words are fictional. Distances and time are compressed. The train schedule is invented. The Punjabi captions are drafts awaiting review.",
		"Amritsar District gazetteer  ·  pp. 70–71, 175  ·  July 1947 preface", "The doorpost"],
]

var page := 0
var _paper: ColorRect
var _drawing: Control
var _eyebrow: Label
var _count: Label
var _title: Label
var _caption: Label
var _paragraphs: Array[Label] = []
var _credit: Label
var _back: Button
var _previous: Button
var _next: Button
var _first_finger := -1
var _down := Vector2.ZERO
var _body_px := 0
var _foot_y := 0.0
var _text_bottom := 0.0


func _init() -> void:
	name = "StoryNotes"
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(MenuKit.shade(.66))
	_paper = ColorRect.new()
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_paper)
	var stock := ShaderMaterial.new()
	stock.shader = Paper
	stock.set_shader_parameter("loose_leaf",true)
	_paper.material = stock
	_drawing = Control.new()
	_drawing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.add_child(_drawing)
	_drawing.draw.connect(_illustrate)
	_eyebrow = _label(Lettering.sans(620,2),RUST)
	_count = _label(Lettering.sans(590,1),RUST,HORIZONTAL_ALIGNMENT_RIGHT)
	_title = _label(Lettering.serif(600,0),INK)
	_caption = _label(Lettering.serif(560,0),INK,HORIZONTAL_ALIGNMENT_CENTER)
	for i in 2:
		_paragraphs.append(_label(Lettering.sans(490),INK))
	_credit = _label(Lettering.sans(550),RUST)
	_back = _button("Back",_close)
	_previous = _button("Previous",_turn.bind(-1))
	_next = _button("Next",_turn.bind(1))
	resized.connect(clear_corner)
	add_to_group(Lettering.IN_CORNER)
	_show_page()
	_next.grab_focus()


func _label(font: Font, colour: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.horizontal_alignment = align
	label.add_theme_font_override("font",font)
	label.add_theme_color_override("font_color",colour)
	label.add_theme_color_override("font_shadow_color",Color.TRANSPARENT)
	label.add_theme_constant_override("line_spacing",3)
	_paper.add_child(label)
	return label


func _button(words: String, act: Callable) -> Button:
	var b := MenuKit.button(words,act,23)
	_paper.add_child(b)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	for key: String in ["normal","hover","focus","pressed","disabled"]:
		var face := StyleBoxFlat.new()
		var picked := key in ["focus","pressed","hover"]
		face.bg_color = RUST if picked else Color(INK,.0)
		face.set_content_margin_all(4.)
		b.add_theme_stylebox_override(key,face)
		var name_key := "font_color" if key=="normal" else "font_"+key+"_color"
		b.add_theme_color_override(name_key,Lettering.CREAM if picked else Color(INK,.43 if key=="disabled" else 1.))
	b.add_theme_color_override("font_hover_pressed_color",Lettering.CREAM)
	return b


func _show_page() -> void:
	var words: Array = LEAVES[page]
	_eyebrow.text = words[0]
	_count.text = "%02d   /   %02d" % [page+1,LEAVES.size()]
	_title.text = words[1]
	for i in 2:
		_paragraphs[i].text = words[2+i]
	_credit.text = words[4]
	_caption.text = words[5]
	_previous.disabled = page == 0
	_next.text = "Close" if page == LEAVES.size()-1 else "Next"
	clear_corner()


func _turn(by: int) -> void:
	if by > 0 and page == LEAVES.size()-1:
		_close()
		return
	var was_previous := _previous.has_focus()
	page = clampi(page+by,0,LEAVES.size()-1)
	_show_page()
	if was_previous and _previous.disabled:
		_next.grab_focus()


func _close() -> void:
	if is_queued_for_deletion():
		return
	hide()
	queue_free()
	closed.emit()


func _place(label: Label, x: float, y: float, width: float, pixels: int) -> float:
	label.add_theme_font_size_override("font_size",pixels)
	# Wrap before positioning. A new autowrapped Label measures at zero
	# width until its first layout pass, pushing the next paragraph off the sheet.
	var words := label.text.replace("\n"," ")
	label.text = Caption.broken_lines(words,label.get_theme_font("font"),pixels,floorf(width)-4.)
	var height := label.get_minimum_size().y
	label.size = Vector2(floorf(width),height)
	label.position = Vector2(x,y).round()
	return height


func clear_corner() -> void:
	if _next == null or size.x < 1.0:
		return
	var w := minf(size.x-44.,SHEET.x*Lettering.grow)
	var h := minf(size.y-40.,SHEET.y*Lettering.grow)
	_paper.size = Vector2(w,h).floor()
	_paper.position = ((size-_paper.size)*.5).floor()
	_drawing.size = _paper.size
	_drawing.queue_redraw()
	var side := w*.307
	var x := floorf(side+36.)
	var right := w-42.
	var inner := right-x
	var grow := Lettering.grow
	var attr := roundi(19.*minf(grow,1.32))
	var head := _place(_eyebrow,x,34.,inner-138.,attr)
	_place(_count,right-129.,34.,129.,attr)
	_place(_caption,20.,h*.711,side-34.,roundi(26*grow))
	var name_px := roundi(48.*minf(grow,1.2))
	var heading := _place(_title,x,43.+head,inner,name_px)
	while _title.get_line_count()>1 and name_px>34:
		name_px -= 2
		heading = _place(_title,x,43.+head,inner,name_px)
	var top := 62.+head+heading
	_foot_y = floorf(h-maxf(86.,62.*grow))
	var strip := minf(right,size.x-Lettering.corner.x-_paper.position.x-12.)
	var before_sign := size.y-Lettering.corner.y-_paper.position.y-8.
	# Keep the reference alongside the corner sign where it will fit.
	var end_credit := _foot_y-14.
	var credit_width := inner
	if end_credit > before_sign:
		if strip-x >= 420.:
			credit_width = strip-x
		else:
			end_credit = before_sign
	var credit_height := _place(_credit,x,0,credit_width,attr)
	_credit.position.y = end_credit-credit_height
	var limit := minf(_credit.position.y-14.,before_sign)
	_body_px = roundi(27.*grow*clampf(Settings.text_size,1.,1.42))
	while true:
		var y := top
		for line in _paragraphs:
			y += _place(line,x,y,inner,_body_px)+17.
		_text_bottom = y-17.
		if _text_bottom <= limit or _body_px<=20:
			break
		_body_px -= 1
	var step := minf(188.,floorf((strip-x)*.49))
	var button_y := _foot_y+9.
	var button_h := h-button_y-11.
	for b in [_back,_previous,_next]:
		b.size = Vector2(step,button_h)
		b.position.y = button_y
	_back.position.x = floorf((side-step)*.5)
	_previous.position.x = floorf(strip-2.*step-5.)
	_next.position.x = floorf(strip-step)


func _illustrate() -> void:
	Imprint.new(_drawing,1295+page).print_on(page,_drawing.size,_foot_y)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_pressed():
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed and _first_finger < 0:
			_first_finger = event.index
			_down = event.position
		elif not event.pressed and event.index == _first_finger:
			_first_finger = -1
			var move: Vector2 = event.position - _down
			if _down.y < _paper.position.y+_foot_y and absf(move.x)>88. and absf(move.x)>1.5*absf(move.y):
				get_viewport().set_input_as_handled()
				_navigate(-signi(int(move.x)))
	elif event is InputEventKey or event is InputEventJoypadButton:
		if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
			get_viewport().set_input_as_handled()
			_navigate(1 if event.is_action_pressed("ui_right") else -1)


func _navigate(by: int) -> void:
	if page+by>=0 and page+by<LEAVES.size():
		_turn(by)
		if not _previous.has_focus():
			_next.grab_focus()
