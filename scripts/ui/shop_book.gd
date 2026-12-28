extends "res://scripts/ui/reply_view.gd"
## The school copybook opens over the table. The left page is a memory of
## a real turn at the tea stall, even when that customer did not arrive.
## The right page is private. It can never change the public list.
const Post := preload("res://scripts/world/detail/salma_door.gd")
const Tucked := preload("res://shaders/tucked_in.gdshader")
const Pencil := preload("res://scripts/ui/sketch.gd")
const Paper := preload("res://shaders/ledger_leaf.gdshader")
const Language := preload("res://scripts/language/punjabi.gd")
const Preferences := preload("res://scripts/core/settings.gd")
const Slant := preload("res://assets/fonts/SourceSans3-Italic.ttf")
const INK := Color("242e44")
const RED := Color("922d21")
const OXIDE_INK := Color("98392a")
const BOUND := Vector2(1064, 606)
const MEMORIES := {
	"father": ["Father", "One lesson on the bicycle.", "Hold the seat till I say."],
	"mother": ["Mother", "One story about a plait.", "Right to the end."],
	"grandfather": ["Grandfather", "One ride on his shoulders.", "There and back."],
	"": ["Billo", "One cup for my sister.", "She gets the biggest one."],
}
const ENTRIES := Language.IN_BOOK
const WRITE_TIME := 1.26
const HOLD_TIME := 3.55

signal inscribed(value: String)

var rubbing := -1.
var customer := ""
var rhythm := 0
var hem := ""
var silk := OXIDE_INK
var entry := ""
var writing := 0.0
var _stock: Control
var _clip: Control
var _script: Control
var _answer := 0
var _script_id := -1
var _print_faces: Array[FontVariation] = []
var _answers_face := Lettering.sans(570)
var _choices: Array[Label] = []
var _head := Lettering.serif(610, 0)
var _normal := Lettering.sans(570)
var _small := Lettering.sans(615)
var _text_size := 1.0
var _pencil_face := FontVariation.new()


func _ready() -> void:
	name = "ShopBook"
	_answers_face.spacing_top = -2
	_answers_face.spacing_bottom = -2
	for script in 3:
		var face := Language.typeface(script)
		if script == 1:
			# Naskh's single-line leading allows for stacked vowel signs.
			# The ledger words have no stacked marks. Keep the dots at full size.
			face.spacing_top = -4
			face.spacing_bottom = -6
		_print_faces.append(face)
	_script_id = Preferences.punjabi
	_pencil_face.base_font = Slant
	_pencil_face.variation_opentype = {"weight": 490}
	add_to_group(Lettering.IN_CORNER)
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	_root.add_child(MenuKit.shade(0.68))
	_stock = Control.new()
	_stock.size = BOUND
	_stock.pivot_offset = BOUND*0.5
	_stock.draw.connect(_cover)
	_root.add_child(_stock)
	var sheet := ColorRect.new()
	sheet.position = Vector2(16,17)
	sheet.size = Vector2(1032,570)
	var material := ShaderMaterial.new()
	material.shader = Paper
	sheet.material = material
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stock.add_child(sheet)
	var under := Control.new()
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	under.draw.connect(_ruled.bind(under))
	_stock.add_child(under)
	if rubbing>=.0:
		_tuck_in()
	_box = PanelContainer.new()
	_box.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	_box.position = Vector2(588,192)
	_box.size = Vector2(426,315)
	_stock.add_child(_box)
	var list := MenuKit.column(3)
	_box.add_child(list)
	for line: Array in lines:
		var id: String = line[0]
		var b := MenuKit.button(line[1],func() -> void: _say(id))
		b.name = "Say_" + id
		b.custom_minimum_size = Vector2(426,60)
		b.add_theme_font_override("font",_answers_face)
		for mode: String in ["normal","hover","focus","pressed","hover_pressed"]:
			var style := StyleBoxFlat.new()
			var active := mode!="normal"
			style.bg_color = Color(RED,0.13 if active else 0.0)
			style.border_color = RED
			style.border_width_left = 4 if active else 0
			style.content_margin_left = 14
			style.content_margin_right = 6
			b.add_theme_stylebox_override(mode,style)
			var key := "font_color" if not active else "font_"+mode+"_color"
			b.add_theme_color_override(key,RED if active else INK)
		b.focus_entered.connect(func() -> void: _answer = _buttons.find(b))
		list.add_child(b)
		_buttons.append(b)
		var gloss := Label.new()
		gloss.name = "Reading"
		gloss.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gloss.add_theme_color_override("font_color", INK)
		gloss.position = Vector2(14,0)
		b.add_child(gloss)
		_choices.append(gloss)
	_clip = Control.new()
	_clip.position = Vector2(583,197)
	_clip.size = Vector2(0,344)
	_clip.clip_contents = true
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stock.add_child(_clip)
	_script = Control.new()
	_script.size = Vector2(431,344)
	_script.draw.connect(_line)
	_script.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.add_child(_script)
	_root.resized.connect(_lay_out)
	_lay_out()
	_root.modulate.a = 0.0
	_buttons[0].grab_focus()


## A torn scrap overlaps the tea ring. Same size relative to the
## ledger as the physical slip beside the cup. Keep the margin clear.
func _tuck_in() -> void:
	var card := ColorRect.new()
	card.name = "InTheFold"
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.position = Vector2(386,352)
	card.size = Vector2(109,155)
	card.rotation = -.089
	var mat := ShaderMaterial.new()
	mat.shader = Tucked
	mat.set_shader_parameter("marks",PackedVector3Array(Post.HEIGHTS))
	mat.set_shader_parameter("size",Vector2(Post.WIDTH,Post.TALL))
	mat.set_shader_parameter("at_height",rubbing)
	mat.set_shader_parameter("rubbed",1.1)
	mat.set_shader_parameter("flecks",Post.Flecks)
	card.material = mat
	var shade := ColorRect.new()
	shade.position = card.position+Vector2(-1.,4.)
	shade.rotation = card.rotation
	shade.size = card.size
	shade.color = Color(.174,.089,.047,.184)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stock.add_child(shade)
	_stock.add_child(card)


func _lay_out() -> void:
	var room := _root.size-Vector2(34,34)
	var middle := _root.size*0.5
	var zoom := minf(room.x/BOUND.x,room.y/BOUND.y)
	if Lettering.corner!=Vector2.ZERO:
		var side := (room.x-Lettering.corner.x)/BOUND.x
		var up := (room.y-Lettering.corner.y)/BOUND.y
		if side >= up:
			zoom = minf(zoom,side)
			middle.x -= Lettering.corner.x*0.5
		else:
			zoom = minf(zoom,up)
			middle.y -= Lettering.corner.y*0.5
	_stock.position = (middle-BOUND*0.5).round()
	_stock.scale = Vector2.ONE*maxf(zoom,0.1)
	_text_size = Preferences.text_size
	for i in _buttons.size():
		_fit_entry(i)
	_box.reset_size()


## Five answers fit on the right leaf above the stitches. Write the two
## readings on adjacent rules, keeping the whole row one tap target.
func _fit_entry(i: int) -> void:
	var b := _buttons[i]
	var gloss := _choices[i]
	gloss.visible = _script_id < 3 and Language.LINES.has(b.text)
	var lower := 0.
	if gloss.visible:
		var face := _print_faces[_script_id]
		gloss.add_theme_font_override("font", face)
		gloss.language = ["pa_Guru","pa_Arab","pa_Latn"][_script_id]
		gloss.text_direction = Control.TEXT_DIRECTION_RTL if _script_id == 1 else Control.TEXT_DIRECTION_LTR
		gloss.text = Language.LINES[b.text][_script_id]
		var point := 27
		while point > 16 and (face.get_string_size(gloss.text,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x > 402 or face.get_height(point) > 35):
			point -= 1
		gloss.add_theme_font_size_override("font_size", point)
		gloss.size = Vector2(402,gloss.get_minimum_size().y)
		lower = gloss.size.y
		gloss.position.y = 67 - lower
	var pt := clampi(roundi(26.0*maxf(_text_size,Lettering.grow)),25,35)
	if gloss.visible:
		pt = mini(pt,24)
	while pt>18 and _normal.get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x > 402:
		pt -= 1
	b.add_theme_font_size_override("font_size",pt)
	b.custom_minimum_size.y = 67 if gloss.visible else 60
	for mode: String in ["normal", "hover", "focus", "pressed", "hover_pressed"]:
		b.get_theme_stylebox(mode).content_margin_bottom = lower


func _cover() -> void:
	for i in range(8,0,-1):
		var pad := float(i*3)
		_stock.draw_rect(Rect2(-pad,8.0-pad,BOUND.x+2*pad,BOUND.y+pad*2),Color("180a09",0.05))
	_stock.draw_rect(Rect2(Vector2.ZERO,BOUND),Color("702923"))
	_stock.draw_rect(Rect2(3,3,1058,600),Color("98372a"))
	_stock.draw_rect(Rect2(6,6,1052,594),Color("d3864a"),false,1.5)
	for i in range(7,0,-1):
		_stock.draw_rect(Rect2(16-i*0.80,17+i*0.5,1032+i*1.60,570+i*0.70),
				Color("896949") if i%2==0 else Color("c2a072"))
	var stitch := Pencil.new(_stock,509)
	for i in 47:
		for x: float in [9.0,1054.0]:
			stitch.line(x,13+i*12.4,x,19+i*12.4,1.25,Color("f6cb77",0.54))


func _ruled(page: Control) -> void:
	var sketch := Pencil.new(page,1947)
	var fine := Color("7b7770",0.37)
	for x: float in [16.0,532.0]:
		for i in 17:
			var y := 90+i*29.5
			page.draw_line(Vector2(x,y),Vector2(x+516,y+0.6),fine,1.0,true)
		page.draw_line(Vector2(x+41,18),Vector2(x+40,586),Color(RED,0.33),1.4,true)
		page.draw_line(Vector2(x+44,18),Vector2(x+43,586),Color(RED,0.18),1.1,true)
		for y: int in [84,88]:
			page.draw_line(Vector2(x,y),Vector2(x+515,y+1),Color(RED,0.62),1.4,true)
	for i in 6:
		var y := i*87.0+52
		page.draw_circle(Vector2(532,y),3.5,Color("473328"),true,-1,true)
		if i%2==0:
			sketch.line(532,y,532,y+87,3.6,Color("e5c582"))
	sketch.ring(Vector2(437,478),62.6)
	sketch.ring(Vector2(959,112),49.0,0.26)
	# The corner of a second sheet, folded under a little.
	page.draw_colored_polygon([Vector2(994,586),Vector2(1048,586),Vector2(1048,531)],Color("987458"))
	page.draw_colored_polygon([Vector2(992,586),Vector2(1048,531),Vector2(1004,538)],Color("e1caa4"))
	_print(page,Vector2(76,66),"Lahore",_head,36,RED)
	_print(page,Vector2(372,65),"July 1947",_small,22,RED)
	_print(page,Vector2(594,66),"Amritsar",_head,36,RED)
	_print(page,Vector2(870,65),"October 1947",_small,22,RED)
	var memory: Array = MEMORIES.get(customer,MEMORIES[""])
	_print(page,Vector2(80,141),memory[0],_head,41,INK)
	_print(page,Vector2(80,185),memory[1],_pencil_face,28,INK)
	_print(page,Vector2(80,221),memory[2],_pencil_face,27,INK)
	page.draw_set_transform(Vector2(143,255),-0.036,Vector2.ONE)
	match customer:
		"mother": sketch.plait()
		"father": sketch.bicycle()
		"grandfather": sketch.shoulders()
		_: sketch.cups(rhythm)
	page.draw_set_transform(Vector2.ZERO)
	if rhythm>0:
		_print(page,Vector2(79,518),"Our knock",_pencil_face,24,INK)
		for i in rhythm:
			sketch.arc(219+i*32,511,8.6,8.0,2.7,OXIDE_INK)
	for i in hem.length():
		var x := 671.0+i*24.0
		var dx := -7.5 if hem[i]=="l" else 7.5
		sketch.line(x+dx,560,x-dx,575,2.8,silk)
	_print(page,Vector2(598,140),"Kiran Kaur",_head,41,INK)
	_print(page,Vector2(599,174),"What goes after my name?",_pencil_face,25,INK)




func _print(page: Control, at: Vector2, text: String, face: Font, px: int, colour: Color) -> void:
	page.draw_string(face,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,colour)


func _line() -> void:
	if entry.is_empty():
		return
	var readings: Array = ENTRIES[entry]
	var sketch := Pencil.new(_script,1948)
	_script.draw_set_transform(Vector2(19,14),-0.033,Vector2.ONE)
	if entry=="empty":
		sketch.line(0,85,348,89,1.5,Color(INK,0.54))
		sketch.ring(Vector2(218,151),69,0.75)
	else:
		_print(_script,Vector2(0,88),readings[0],_head,73,INK)
		sketch.line(2,101,_head.get_string_size(readings[0],HORIZONTAL_ALIGNMENT_LEFT,-1,73).x,103,2.2,Color(RED,0.72))
		if _script_id<3 and readings[_script_id+1]!=readings[0]:
			_print(_script,Vector2(4,165),readings[_script_id+1],_print_faces[_script_id],44,INK)
	_script.draw_set_transform(Vector2(185,158),0.036,Vector2(0.86,0.86))
	sketch.cups(rhythm)
	_script.draw_set_transform(Vector2.ZERO)


func _say(id: String) -> void:
	if _done or _age < BREATH:
		return
	_done = true
	entry = id
	_box.hide()
	_script.queue_redraw()
	inscribed.emit(entry)


func _process(delta: float) -> void:
	_age += delta
	if _script_id!=Preferences.punjabi or _text_size!=Preferences.text_size:
		_script_id = Preferences.punjabi
		_script.queue_redraw()
		_lay_out()
	_root.modulate.a = smoothstep(0.0,0.32,_age)
	if _done:
		writing += delta
		var amount := 1.0 if Preferences.steady_view else smoothstep(0.0,WRITE_TIME,writing)
		_clip.size.x = amount*435.0
		# Move the mask with the writing direction. Keep the full face shaped.
		if _script_id==1:
			_clip.position.x = 583+435*(1.0-amount)
			_script.position.x = -435*(1.0-amount)
		else:
			_clip.position.x = 583
			_script.position.x = 0
		_root.modulate.a = 1.0-smoothstep(HOLD_TIME-0.38,HOLD_TIME,writing)
		if writing>=HOLD_TIME:
			set_process(false)
			said.emit(entry)
	elif get_viewport().gui_get_focus_owner()==null:
		_buttons[_answer].grab_focus()


func _input(event: InputEvent) -> void:
	if not _done:
		super._input(event)
		return
	var skip := event.is_action_pressed("use") or event.is_action_pressed("ui_accept")
	skip = skip or (event is InputEventScreenTouch and event.pressed)
	skip = skip or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed)
	if skip:
		get_viewport().set_input_as_handled()
		if writing>WRITE_TIME:
			writing = maxf(writing,HOLD_TIME-0.38)
