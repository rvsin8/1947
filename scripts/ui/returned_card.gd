extends "res://scripts/ui/reply_view.gd"
## The same hand-delivered card, underneath the tea tin. Turn it to
## discover what Masi had been asking. When Kiran takes up a pencil,
## only the other side of the paper is still hers to write on.
const D := preload("res://scripts/story/doings.gd")
const Back := preload("res://scripts/story/card_back.gd")
const Text := preload("res://scripts/story/script_text.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Punjabi := preload("res://scripts/language/punjabi.gd")
const Sketch := preload("res://scripts/ui/sketch.gd")
const Slant := preload("res://assets/fonts/SourceSans3-Italic.ttf")
const Stock := preload("res://shaders/handled_card.gdshader")
const SIZE := Vector2(1012,484)
const BOUND := Vector2(1012,656)
const TURN := 0.53
const OXIDE := Color("843e2c")
const INK := Color("1c304a")
const PENCIL := Color("53423b")
const GOLD := Color("f3d396")

signal changed(sound: String)
var d: D
var back := false
var _board: Control
var _card: Control
var _paper: ColorRect
var _ink: Control
var _layer: GridContainer
var _elapsed := 0.0
var _turn := 1.0
var _scale := 1.0
var _lang := 0
var _script := FontVariation.new()
var _hand := Lettering.serif(540,0)
var _caps := Lettering.sans(580,2)
var _normal := Lettering.sans(560)
var _over := false
var _write := 0.0


func _ready() -> void:
	name = "Postcard"
	_script.base_font = Slant
	_script.variation_opentype = {"weight":480}
	add_to_group(Lettering.IN_CORNER)
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	_root.add_child(MenuKit.shade(0.81))
	_board = Control.new()
	_board.size = BOUND
	_board.pivot_offset = BOUND*0.5
	_root.add_child(_board)
	_card = Control.new()
	_card.size = SIZE
	_card.pivot_offset = SIZE*0.5
	_card.draw.connect(_shadow)
	_board.add_child(_card)
	_paper = ColorRect.new()
	_paper.size = SIZE
	var mat := ShaderMaterial.new()
	mat.shader = Stock
	mat.set_shader_parameter("fibre",preload("res://assets/textures/materials/noise.png"))
	_paper.material = mat
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(_paper)
	_ink = Control.new()
	_ink.size = SIZE
	_ink.draw.connect(_draw_ink)
	_ink.gui_input.connect(_touch)
	_card.add_child(_ink)
	_box = PanelContainer.new()
	_box.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	_board.add_child(_box)
	_layer = GridContainer.new()
	_layer.add_theme_constant_override("h_separation",12)
	_layer.add_theme_constant_override("v_separation",8)
	_box.add_child(_layer)
	_root.resized.connect(_lay_out)
	if d.reading=="":
		d.reading = "front"
	back = d.reading!="front"
	_build()
	_root.modulate.a = 0.0


func _build() -> void:
	for b in _buttons:
		_layer.remove_child(b)
		b.queue_free()
	_buttons.clear()
	if d.reading=="pencil":
		lines = Back.additions(d.claimed)
	else:
		lines = Back.CHOICES.noted if back and d.pencil=="" else Back.CHOICES.read
		if d.reading=="show":
			lines = [["speak","Show Masi"]]
	_layer.columns = 2 if d.reading=="pencil" else lines.size()
	for line: Array in lines:
		var id: String = line[0]
		var b := MenuKit.button(line[1],_say.bind(id))
		b.name = "Say_"+id
		b.add_theme_font_override("font",_normal)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.custom_minimum_size = Vector2((SIZE.x+12)/_layer.columns-12,70)
		_layer.add_child(b)
		_buttons.append(b)
	var tall := 148.0 if d.reading=="pencil" else 70.0
	_box.position = Vector2(0,505 if tall>100 else 535)
	_box.size = Vector2(SIZE.x,tall)
	(_paper.material as ShaderMaterial).set_shader_parameter("reverse",back)
	_buttons[0].grab_focus()
	_age = 0.0
	_lay_out()


func _lay_out() -> void:
	var room := _root.size-Vector2(32,30)
	var middle := _root.size*0.5
	var zoom := minf(room.x/BOUND.x,room.y/BOUND.y)
	if Lettering.corner!=Vector2.ZERO:
		var side := (room.x-Lettering.corner.x)/BOUND.x
		var up := (room.y-Lettering.corner.y)/BOUND.y
		if side>=up:
			zoom = minf(zoom,side)
			middle.x -= Lettering.corner.x*0.5
		else:
			zoom = minf(zoom,up)
			middle.y -= Lettering.corner.y*0.5
	_board.position = (middle-BOUND*0.5).round()
	_board.scale = Vector2.ONE*maxf(0.10,zoom)
	_scale = Settings.text_size
	_lang = Settings.punjabi
	for b in _buttons:
		var pt := clampi(roundi(30.0*_scale),26,37)
		while pt>21 and _normal.get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>b.custom_minimum_size.x-42:
			pt-=1
		b.add_theme_font_size_override("font_size",pt)
	_ink.queue_redraw()


func _touch(event: InputEvent) -> void:
	if d.reading not in ["front","back"]:
		return
	if (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT):
		_say("turn")
		_ink.accept_event()


func _say(id: String) -> void:
	if _age<BREATH or _turn<1.0 or _done or _write>0:
		return
	match id:
		"turn":
			_turn = 0.0
			_over = false
			d.reading = "front" if back else "back"
			changed.emit("paper")
		"write","leave":
			d.reading = "pencil" if id=="write" else "back"
			changed.emit("paper")
			_build()
		"heard","here","there":
			if not d.pencil.is_empty() or d.reading!="pencil" or (id=="heard" and not d.claimed):
				return
			d.pencil = id
			d.reading = "show"
			_write = 0.001
			_box.hide()
			changed.emit("pencil")
		"away","speak":
			d.reading = "" if id=="away" else "speak"
			_done = true
			changed.emit("paper")
			said.emit(id)


func _process(delta: float) -> void:
	_elapsed += delta
	_age += delta
	_root.modulate.a = smoothstep(0.0,0.28,_elapsed)
	if _scale!=Settings.text_size or _lang!=Settings.punjabi:
		_lay_out()
	if _turn<1.0:
		_turn = 1.0 if Settings.steady_view else minf(1.0,_turn+delta/TURN)
		var a := PI*smoothstep(0.0,1.0,_turn)
		_card.scale = Vector2(maxf(0.004,absf(cos(a))),1.0+sin(a)*0.064)
		_card.rotation = -0.047*sin(a)
		_box.modulate.a = smoothstep(0.23,0.95,absf(cos(a)))
		if not _over and _turn>=0.5:
			_over = true
			back = d.reading=="back"
			_build()
	if _write>0:
		_write += delta
		_ink.queue_redraw()
		if _write>1.22 or Settings.steady_view:
			_write = 0.0
			_box.show()
			_build()
	if not _done and _write<=0 and get_viewport().gui_get_focus_owner()==null:
		_buttons[0].grab_focus()


func _shadow() -> void:
	for i in range(8,0,-1):
		var pad := float(i*3)
		_card.draw_rect(Rect2(-pad,11-pad,SIZE.x+2*pad,SIZE.y+pad*2),Color("140a0b",0.045))


func _line(words: String, at: Vector2, wide: float, face: Font, size: int, colour: Color, ratio := 1.0) -> void:
	var font_size := mini(50,roundi(size*clampf(_scale,0.93,1.39)))
	while face.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>wide and font_size>18:
		font_size -= 1
	_ink.draw_string(face,at,words.left(ceili(words.length()*ratio)),HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,colour)


func _draw_ink() -> void:
	if not back:
		var rule := Sketch.new(_ink,195)
		_line("Masi,",Vector2(58,78),252,_script,48,INK)
		for i in 3:
			var y := 167+i*102
			rule.line(57,y+10,951,y+8,1.4,Color(INK,0.30))
			var key: String = ["what","how","when"][i]
			var text: String = Text.CARD[key].get(d.card[key],"")
			_line(text,Vector2(61,y),890,_script,36,INK)
		_line("Billo",Vector2(810,445),137,_script,41,INK)
		if d.card.what=="well" and d.card_worth()=="whole":
			var word_at := _script.get_string_size("We are well. All ",HORIZONTAL_ALIGNMENT_LEFT,-1,mini(50,roundi(36*clampf(_scale,0.93,1.39)))).x+62.0
			rule.arc(word_at+32*_scale,154,34*clampf(_scale,1,1.4),25,1.1,Color(PENCIL,0.32),0.05,6.1)
		return
	_house()
	_line("IN MASI’S PENCIL",Vector2(59,76),546,_caps,20,OXIDE)
	_line(Back.MARKS[d.card.what][d.card_worth()],Vector2(58,136),898,_hand,36,PENCIL)
	var line := Sketch.new(_ink,445)
	line.line(58,167,951,164,1.34,Color(OXIDE,0.43))
	_line("Third door",Vector2(62,242),490,_script,39,INK)
	_line("Quilt-makers’ lane",Vector2(62,297),498,_script,39,INK)
	_line("Amritsar",Vector2(62,352),202,_script,39,INK)
	if _lang in [0,1]:
		_line(Punjabi.SIGNS.city[_lang],Vector2(283,352),255,Punjabi.FACES[_lang],34,INK)
	if d.pencil!="":
		var ratio := 1.0 if _write==0 else smoothstep(0.03,1.15,_write)
		_line(Back.ADDED[d.pencil],Vector2(60,439),620,_script,40,OXIDE,ratio)
	elif d.reading=="pencil":
		line.line(61,446,577,446,1.3,Color(OXIDE,0.63))


## Her mother taught Kiran to recognise the house by a tree rooted
## in the wall. A few uncertain strokes, with one leaf rubbed out.
func _house() -> void:
	var s := Sketch.new(_ink,796)
	_ink.draw_set_transform(Vector2(698,199),-0.038)
	var lead := Color(PENCIL,0.7)
	var gold := Color(OXIDE,0.66)
	s.line(-37,216,257,216,2.38,lead)
	s.line(-1,222,114,225,1.37,lead)
	s.line(10,213,12,73,3.2,lead)
	s.line(209,222,205,80,2.7,lead)
	s.stroke([Vector2(-4,78),Vector2(-6,68),Vector2(229,65),Vector2(226,78),Vector2(19,79)],2.6,lead)
	for i in 18:
		s.line(8+11*i,73,11+11*i,67,1.12,lead)
	s.line(51,216,54,129,2.7,gold)
	s.line(173,219,173,132,2.4,gold)
	s.arc(113,130,60,42,3.5,gold,PI,TAU)
	s.arc(113,131,51,35,1.43,lead,PI,TAU)
	s.line(63,133,61,216,1.4,lead)
	s.line(164,132,165,216,1.6,lead)
	s.line(113,94,112,214,2.9,lead)
	for x in [72,123]:
		s.line(x,138,x+33,138,2.22,lead)
		s.line(x,194,x+36,193,2.22,lead)
		s.arc(x+18,163,7,8,2.45,gold)
	for i in 11:
		s.line(17,131+i*7,32,124+i*7,0.91,lead)
	s.stroke([Vector2(163,65),Vector2(182,45),Vector2(201,40),Vector2(226,10)],2.8,lead)
	s.stroke([Vector2(183,43),Vector2(182,19),Vector2(173,2)],1.89,lead)
	for v: Array in [[164,7],[197,10],[205,23],[230,32],[232,4],[156,29],[211,41]]:
		var x: int = v[0]
		var y: int = v[1]
		s.stroke([Vector2(x-8,y-6),Vector2(x+3,y-6),Vector2(x+9,y+2),Vector2(x-4,y+2),Vector2(x-8,y-6)],2,gold)
	_ink.draw_set_transform(Vector2.ZERO)
