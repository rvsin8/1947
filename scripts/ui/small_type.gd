extends "res://scripts/ui/reply_view.gd"
## A made-up clipping about the Act. The short report and the pencil
## note are six days apart. Two different hands have used this paper.
const Punjabi := preload("res://scripts/language/punjabi.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Sketch := preload("res://scripts/ui/sketch.gd")
const Stock := preload("res://shaders/newspaper.gdshader")
const Italic := preload("res://assets/fonts/SourceSans3-Italic.ttf")
const BOUND := Vector2(1120,654)
const WIDTH := 744
const INK := Color("262019")
const BLUE := Color("273954")
const RED := Color("963d25")
const LEAD := Color("574736")
const TIME := .62

signal handled(sound: String)
## What Kiran already saw. Read without marking it, or a word circled for
## the next house. The man can take it to her while the child is reading.
var fold := ""
var at_door := false
var gone := false
var _board: Control
var _news: Control
var _top: Control
var _lower: Control
var _note: Control
var _crease: Node2D
var _paper: ShaderMaterial
var _layer: HBoxContainer
var _time := 0.0
var _write := 1.0
var _pt := 1.0
var _turn := 0.0
var _opening := false
var _previous := false
var _roman := Lettering.serif(560,0)
var _title := Lettering.serif(720,0)
var _caps := Lettering.sans(620,1)
var _button := Lettering.sans(530)
var _hand := FontVariation.new()
var _memory: Label
var _ring := {"until":Rect2(), "lahore":Rect2()}


func _ready() -> void:
	name = "LastWeeksPaper"
	_hand.base_font = Italic
	_hand.variation_opentype = {"weight":515}
	add_to_group(Lettering.IN_CORNER)
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	_root.add_child(MenuKit.shade(.78))
	_board = Control.new()
	_board.size = BOUND
	_board.pivot_offset = BOUND*.5
	_root.add_child(_board)
	_news = Control.new()
	_news.position = Vector2(12,26)
	_news.rotation = -.019
	_board.add_child(_news)
	_top = _sheet(_news, Vector2(WIDTH,537),_print_news)
	_crease = Node2D.new()
	_crease.position.y = 318
	_news.add_child(_crease)
	_lower = _sheet(_crease, Vector2(WIDTH,219),_reverse)
	_paper = (_lower.get_parent() as ColorRect).material
	_paper.set_shader_parameter("flap",true)
	var margin := Control.new()
	margin.position = Vector2(748,12)
	margin.rotation = .042
	_board.add_child(margin)
	_note = _sheet(margin,Vector2(364,491),_handwriting,true)
	_memory = Lettering.label("",_button,25,Lettering.CREAM,4)
	_memory.size = Vector2(382,60)
	_memory.position = Vector2(734,522)
	_memory.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_memory.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_board.add_child(_memory)
	_box = MenuKit.panel(0)
	_box.position = Vector2(14,578)
	_box.size = Vector2(1089,72)
	_board.add_child(_box)
	_layer = HBoxContainer.new()
	_layer.add_theme_constant_override("separation",9)
	_box.add_child(_layer)
	_root.resized.connect(_lay_out)
	_turn = 0.0 if fold in ["","seen"] else 1.0
	_build()


func _sheet(on: CanvasItem, extent: Vector2, ink: Callable, separate := false) -> Control:
	var stock := ColorRect.new()
	stock.size = extent
	stock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = Stock
	mat.set_shader_parameter("grain",preload("res://assets/textures/materials/noise.png"))
	mat.set_shader_parameter("extent",extent)
	mat.set_shader_parameter("note",separate)
	stock.material = mat
	on.add_child(stock)
	var letters := Control.new()
	letters.size = extent
	letters.draw.connect(ink)
	letters.gui_input.connect(_touch.bind(letters))
	stock.add_child(letters)
	return letters


func _build() -> void:
	for b in _buttons:
		_layer.remove_child(b)
		b.queue_free()
	_buttons.clear()
	var back := "Put it back" if at_door else "Give it back"
	if gone:
		back = "Look up"
		_memory.text = "He took it to the fifth house."
	else:
		_memory.text = "At her door" if at_door else "In his hand"
	var put := ["away",back]
	if _turn < 1.0:
		lines = [["open","Read past the fold"], put]
	elif fold in ["lahore","until"] or gone:
		lines = [put]
	else:
		lines = [["until","Circle “Until”"],["lahore","Circle “Lahore”"],put]
	var wide := (1088.0+9.0)/lines.size()-9
	for line: Array in lines:
		var b := MenuKit.button(line[1],_say.bind(line[0]))
		b.name = "Say_"+str(line[0])
		b.add_theme_font_override("font",_button)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.custom_minimum_size = Vector2(wide,72)
		_layer.add_child(b)
		_buttons.append(b)
	_age = 0.0
	_previous = gone
	_buttons[0].grab_focus()
	_lay_out()


func _lay_out() -> void:
	var room := _root.size-Vector2(40,46)
	var middle := _root.size*.5
	if Lettering.corner!=Vector2.ZERO:
		if (room.x-Lettering.corner.x)/BOUND.x >= (room.y-Lettering.corner.y)/BOUND.y:
			room.x -= Lettering.corner.x
			middle.x -= Lettering.corner.x*.5
		else:
			room.y -= Lettering.corner.y
			middle.y -= Lettering.corner.y*.5
	_board.position = (middle-BOUND*.5).round()
	_board.scale = Vector2.ONE*maxf(.1,minf(room.x/BOUND.x,room.y/BOUND.y))
	_pt = Settings.text_size
	for b in _buttons:
		b.add_theme_font_size_override("font_size",clampi(roundi(30*_pt),26,39))
	for item in [_top,_lower,_note]:
		item.queue_redraw()


func _touch(event: InputEvent, where: Control) -> void:
	if not ((event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT)):
		return
	where.accept_event()
	if _turn<1:
		_say("open")
	elif not gone and fold=="read":
		var at: Vector2 = event.position
		if where==_lower:
			at.y+=318
		for id: String in _ring:
			if (_ring[id] as Rect2).grow(9).has_point(at):
				_say(id)
				break


func _say(id: String) -> void:
	if _age<BREATH or _done or _opening or _write<1.0:
		return
	if id=="open" and _turn<1.0:
		_opening = true
		handled.emit("paper")
	elif id in ["until","lahore"] and not gone and fold=="read":
		fold = id
		_write = 0.0
		handled.emit("pencil")
		_build()
	elif id=="away":
		_done = true
		said.emit(fold)


func _process(delta: float) -> void:
	_time += delta
	_age += delta
	_board.modulate.a = smoothstep(.0,.22,_time)
	if _pt!=Settings.text_size:
		_lay_out()
	if gone!=_previous:
		_build()
	if get_viewport().gui_get_focus_owner()==null and not _buttons.is_empty():
		_buttons[0].grab_focus()
	if _opening:
		_turn = minf(1.,_turn+delta/TIME) if not Settings.steady_view else 1.
		if _turn==1.:
			_opening = false
			fold = "read"
			handled.emit("")
			_build()
	var swing := PI*smoothstep(.0,1.,_turn)
	_crease.scale.y = maxf(.008,absf(cos(swing)))
	_crease.skew = -.097*sin(swing)
	_paper.set_shader_parameter("turn",_crease.scale.y)
	if _turn>=.5 and not _lower.has_meta("revealed"):
		_lower.set_meta("revealed",true)
		_lower.queue_redraw()
	if _write < 1.:
		_write = minf(1.,_write+delta/.67)
		_top.queue_redraw()
		_lower.queue_redraw()


## Type is set on baselines. Reserve ascenders for the matras and
## descenders for the dots below the line in the two Lahore datelines.
func _line(on: Control, words: String, x: float, y: float, wide: float, font: Font, pts: int, ink := INK, centre := false, limit := 1.23) -> Rect2:
	var px := roundi(pts*clampf(_pt,.97,limit))
	var w := font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	while w>wide and px>14:
		px -= 1
		w = font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var start := x+(wide-w)*.5 if centre else x
	on.draw_string(font,Vector2(start,y),words,HORIZONTAL_ALIGNMENT_LEFT,-1,px,ink)
	return Rect2(start,y-px*.79,w,px*.96)


func _print_news() -> void:
	var s := Sketch.new(_top,7147)
	var black := Color(INK,.89)
	s.line(34,24,708,24,2,black)
	_line(_top, Punjabi.IN_BOOK.place[1],38,78,134,Punjabi.FACES[0],41,INK,true,1.11)
	_line(_top, "LAHORE",166,81,410,_title,73,INK,true,1.06)
	_line(_top, Punjabi.IN_BOOK.place[2],555,76,139,Punjabi.FACES[1],57,INK,true,1.1)
	s.line(37,95,705,95,3.8,black)
	s.line(37,101,705,101,1.2,black)
	_line(_top,"SATURDAY    ·    19 JULY 1947",47,132,647,_caps,23,LEAD,true,1.17)
	s.line(37,143,705,143,1.4,black)
	_line(_top,"WEST PUNJAB LIST",34,201,674,_title,60,INK,true,1.07)
	_line(_top,"Five districts of Lahore Division named in the Act",36,241,674,_roman,32,INK,true,1.09)
	_line(_top,"Gujranwala   ·   Gurdaspur  ·",33,290,265,_roman,27,INK,false,1.06)
	_ring.lahore = _line(_top,"Lahore",304,290,115,_title,31,INK,true,1.1)
	_line(_top,"·  Sheikhupura   ·   Sialkot",426,290,272,_roman,27,INK,true,1.06)
	s.line(34,312,708,312,1.25,black)
	if fold=="lahore":
		_circle(_top,_ring.lahore)


func _reverse() -> void:
	var s := Sketch.new(_lower,1925)
	if not _lower.has_meta("revealed"):
		# A little classified advertisement, read upside down on the back.
		_lower.draw_set_transform(Vector2(WIDTH,219),PI)
		_lower.draw_rect(Rect2(48,37,648,142),Color(INK,.8),false,2,true)
		_lower.draw_rect(Rect2(53,42,638,132),Color(INK,.7),false,1,true)
		for x: float in [116.,236.]:
			s.arc(x,125,36,36,4,INK)
			s.arc(x,125,30,30,1.5,LEAD)
			for i in 10:
				var v := Vector2.from_angle(TAU*i/10.)*30
				s.line(x,125,x+v.x,125+v.y,.85,LEAD)
		s.stroke([Vector2(116,125),Vector2(153,77),Vector2(174,126),Vector2(116,125)],4,INK)
		s.stroke([Vector2(148,66),Vector2(152,78),Vector2(214,79),Vector2(174,126)],4,INK)
		s.stroke([Vector2(236,125),Vector2(210,64),Vector2(196,66)],4,INK)
		s.line(133,66,164,66,6,INK)
		s.line(298,50,298,168,1.3,INK)
		_line(_lower,"CYCLE REPAIRS",302,100,385,_title,39,INK,true,1.03)
		_line(_lower,"Punctures mended while you wait",318,144,353,_roman,25,INK,true)
		_lower.draw_set_transform(Vector2.ZERO,0.)
		return
	var lead := _line(_lower,"Until",51,63,102,_title,37,INK,true,1.13)
	_ring.until = Rect2(lead.position+Vector2(0,318),lead.size)
	_line(_lower,"the Boundary Commission makes its award,",173,63,523,_roman,32)
	_line(_lower,"these districts are to be treated as part",57,111,646,_roman,33,INK,false,1.15)
	_line(_lower,"of West Punjab. The list is provisional.",57,159,646,_roman,33,INK,false,1.15)
	s.line(47,184,680,184,1.3,INK)
	s.line(47,190,680,190,3.7,INK)
	if fold=="until":
		_circle(_lower,lead)


func _circle(on: Control, bounds: Rect2) -> void:
	var s := Sketch.new(on,3103)
	var c := bounds.get_center()
	on.draw_set_transform(c,-.112)
	if _write>.01:
		s.arc(0,0,bounds.size.x*.5+10,bounds.size.y*.5+9,3.21,RED,-1.34,-1.34+6.99*_write)
	if _write>.874:
		s.line(18,-25,18+(.126-(1.-_write))*160,-30,2,Color(RED,.76))
	on.draw_set_transform(Vector2.ZERO,0.)


func _handwriting() -> void:
	var s := Sketch.new(_note,345)
	_line(_note,"25 July",56,78,175,_hand,36,BLUE)
	s.line(49,88,186,85,1.39,BLUE)
	var entries := [
		"They are still hearing", "arguments here.",
		"Lawyers for Congress,", "the Muslim League,",
		"the Sikh members", "of our Assembly …",
		"Who speaks for", "our lane?",
	]
	for i in entries.size():
		var y := 119 + i*39+(39 if i>5 else 0)
		_line(_note,entries[i],48+float(i%3)*3,y,290,_hand,30,BLUE,false,1.12)
	s.stroke([Vector2(49,451),Vector2(103,448),Vector2(168,450)],2,BLUE)
