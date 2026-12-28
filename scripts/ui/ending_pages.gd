extends CanvasLayer
## What the player remembers. The brief interludes are read in the dark.
## In October the family book is open. Long accounts continue on as many
## leaves as the reader's chosen lettering needs. They can be reread.
const Controls := preload("res://scripts/core/controls.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Facts := preload("res://scripts/story/facts.gd")
const Handkerchief := preload("res://scripts/story/handkerchief.gd")
const Lettering := preload("res://scripts/core/lettering.gd")
const Text := preload("res://scripts/story/script_text.gd")
const Cup := preload("res://scripts/ui/beside_mine.gd")
const Paper := preload("res://shaders/ledger_leaf.gdshader")
const Dyer := preload("res://scripts/story/dyer.gd")
const Pencil := preload("res://scripts/ui/sketch.gd")

signal done
signal rustle(sound: String)

const PAGES := 6
const TURN := 0.45
const AREA := Vector2(1102,606)
const INK := Color("192d43")
const RED := Color("802b21")
const ASIDE := Color("5d4938")
const LEFT := 84.0
const WIDTH := 944.0
const TOP := 111.0
const BOTTOM := 551.0

var words: Dictionary = Text.ENDINGS["door"]
var knots: Handkerchief
var after: Array[String] = []
var others := Text.OTHER_WAYS
var memory: Dictionary = {}
var page := 0
var last := PAGES-1
var section := 0
var spread_count := 1
var coda: Cup
var uncovered := false
var _root: Control
var _leaf: Control
var _hint: Label
var _previous: Label
var _fade := 0.0
var _leaving := false
var _direction := 1
var _serif := Lettering.serif(570,0)
var _face := Lettering.sans(480)
var _heading := Lettering.sans(650)
var _font_scale := 1.0
var _input_pad := ""


func _init() -> void:
	layer = 12


func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var ground := ColorRect.new()
	ground.color = Color("180e0a") if last>0 else Color("110b09")
	ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(ground)
	_hint = Lettering.hint("")
	_root.add_child(_hint)
	_previous = Lettering.hint("")
	_previous.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_previous.grow_horizontal = Control.GROW_DIRECTION_END
	_previous.offset_left = 16
	_previous.offset_right = 16
	_root.add_child(_previous)
	_root.resized.connect(_layout)
	add_to_group(Lettering.IN_CORNER)
	_show(page)


func _size(points: int) -> int:
	return roundi(points*_font_scale)


func _layout() -> void:
	if _leaf==null:
		return
	var usable := _root.size-Vector2(42,85)
	var centre := _root.size*0.5-Vector2(0,23)
	if Lettering.corner!=Vector2.ZERO:
		if (usable.x-Lettering.corner.x)/AREA.x>(usable.y-Lettering.corner.y)/AREA.y:
			usable.x -= Lettering.corner.x
			centre.x -= Lettering.corner.x*0.5
		else:
			usable.y -= Lettering.corner.y
			centre.y -= Lettering.corner.y*0.5
	_leaf.scale = Vector2.ONE*maxf(0.08,minf(usable.x/AREA.x,usable.y/AREA.y))
	_leaf.position = (centre-AREA*0.5).round()


func clear_corner() -> void:
	Lettering.set_aside(_hint)
	_layout()


func _guide() -> void:
	_input_pad = Controls.pad
	var action := "Next page"
	if coda!=null and not uncovered:
		action = "Lift the cup"
	elif page==last and section==spread_count-1:
		action = "Close the book" if last>0 else "Go on"
	_hint.text = Controls.words("E / Space / Click   ·   ")+action
	_previous.text = "Tap the left edge to reread" if Controls.touching() else "Left   ·   Previous page"
	_previous.visible = last>0 and (page>0 or section>0)


func _show(number: int,at := 0) -> void:
	page = number
	coda = null
	spread_count = 1
	section = 0
	if _leaf!=null:
		_leaf.queue_free()
	_leaf = Control.new()
	_leaf.name = "Leaf"
	_leaf.size = AREA
	_leaf.pivot_offset = AREA*0.5
	_leaf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_leaf)
	_font_scale = clampf(maxf(Settings.text_size,Lettering.grow),1.0,1.44)
	_layout()
	if last==0:
		_interlude(at)
	else:
		_paper()
		if page==0:
			coda = Cup.new()
			_leaf.add_child(coda)
			coda.prepare(memory)
			if uncovered:
				coda.take(true)
		else:
			_account(at)
	_guide()
	_leaf.modulate.a = 0.0
	_fade = 0.0
	_leaving = false


func _paper() -> void:
	var base := ColorRect.new()
	base.size = AREA
	var material := ShaderMaterial.new()
	material.shader = Paper
	material.set_shader_parameter("loose_leaf",true)
	base.material = material
	_leaf.add_child(base)
	var stitching := Control.new()
	stitching.draw.connect(_seam.bind(stitching))
	_leaf.add_child(stitching)


func _seam(c: Control) -> void:
	var pen := Pencil.new(c,307)
	for x in [0,3,8]:
		c.draw_rect(Rect2(-15+x,-14+x,1132-2*x,636-2*x),[Color("693022"),Color("a83c25"),Color("e1b56e")][0 if x==0 else 1 if x==3 else 2],false,3.0)
	c.draw_rect(Rect2(-5,0,27,606),Color("842921"))
	for i in 14:
		var y := 16.0+i*43.5
		c.draw_circle(Vector2(13,y),4.4,Color("35160e"),true,-1,true)
		if i%2==0:
			pen.line(13,y,12,y+43.5,3.4,Color("f1ca8d"))
	c.draw_colored_polygon([Vector2(1058,606),Vector2(1102,606),Vector2(1102,558)],Color("966745"))
	c.draw_colored_polygon([Vector2(1057,606),Vector2(1102,558),Vector2(1061,566)],Color("e2cb9f"))
	if page==0:
		return
	for y in [86,90,559]:
		c.draw_line(Vector2(24,y),Vector2(1092,y+0.5),Color(RED,0.48),1.2,true)
	for x in [62,65]:
		c.draw_line(Vector2(x,0),Vector2(x-0.7,606),Color(RED,0.37),1.22,true)
	for i in 11:
		var y := 128+i*39
		c.draw_line(Vector2(24,y+0.9),Vector2(1092,y),Color("836c55",0.113),1.0,true)
	var h: String = memory.get("hem","")
	var silk: Color = Dyer.INKS.get(memory.get("silk",""),RED)
	for i in h.length():
		var dx := -6 if h[i]=="l" else 6
		pen.line(96+i*23+dx,573,96+i*23-dx,588,2.6,silk)
	pen.ring(Vector2(996,535),51,0.32)


func _height(s: String,font: Font,points: int,w: float) -> float:
	return ceilf(font.get_multiline_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,w,points).y*1.05)+4.0


func _label(s: String,x: float,y: float,w: float,font: Font,points: int,ink: Color,centre := false) -> Label:
	var line := Label.new()
	line.text = s
	line.add_theme_font_override("font",font)
	line.add_theme_font_size_override("font_size",points)
	line.add_theme_color_override("font_color",ink)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centre else HORIZONTAL_ALIGNMENT_LEFT
	line.position = Vector2(x,y).round()
	line.size = Vector2(w,_height(s,font,points,w))
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_leaf.add_child(line)
	return line


## Early route reports from Lahore before the road actually begins.
func _interlude(at: int) -> void:
	var title: String = words.get("title","")
	var text: String = words["text"]
	var point := _size(30)
	var blocks := _parts(text.split("\n\n",false),_face,point,830,22,440)
	_choose(at,blocks.size())
	var piece: Array = blocks[section]
	var y := 0.5*(AREA.y-_sum_height(piece,_face,point,830,22)-96)
	_label(title,38,y,1026,_serif,45,Lettering.GOLD,true)
	y += 91
	for s: String in piece:
		_label(s,136,y,830,_face,point,Lettering.CREAM,true)
		y += _height(s,_face,point,830)+22


func _choose(at: int,count: int) -> void:
	spread_count = maxi(count,1)
	section = spread_count-1 if at<0 else clampi(at,0,spread_count-1)


func _sum_height(lines: Array,font: Font,points: int,w: float,gap: float) -> float:
	var sum := 0.0
	for line: String in lines:
		sum += _height(line,font,points,w)+gap
	return maxf(0.0,sum-gap)


func _parts(lines: PackedStringArray,font: Font,points: int,w: float,gap: float,room: float) -> Array:
	var out: Array = [[]]
	var y := 0.0
	for s: String in lines:
		if s.strip_edges().is_empty():
			continue
		var h := _height(s,font,points,w)
		if y>0.0 and y+h>room:
			out.append([])
			y = 0.0
		out.back().append(s)
		y += h+gap
	# Leave enough company for a short closing line. Keep a paragraph
	# intact and never reduce type to force it onto the previous page.
	if out.size()>1 and out.back().size()==1:
		var before: Array = out[out.size()-2]
		if before.size()>=3 and _sum_height([before.back(),out.back().front()],font,points,w,gap)<=room:
			out.back().push_front(before.pop_back())
	return out


func _account(at: int) -> void:
	var title := ""
	match page:
		1:
			title = "The shop book"
			_prose(words["text"].split("\n\n",false),_serif,_size(32),26,at)
		2:
			title = "Afterwards"
			if after.is_empty():
				_prose(["Of the house I remember the sound of the front door. Mother could tell who was coming in by the way they lifted the latch."],_serif,_size(31),22,at)
			else:
				_prose(PackedStringArray(after),_face,_size(26),17,at)
		3:
			title = "What I heard"
			_beliefs(at)
		4:
			title = "Punjab, August 1947"
			var passage := PackedStringArray([Text.LAST_WORDS,Text.CROSSINGS])
			if others!="":
				passage.append(others)
			_prose(passage,_face,_size(28),23,at)
		5:
			title = "Punjab, 1947    ·    The Crossing"
			_prose(PackedStringArray(Text.CREDITS),_face,_size(22),7,at)
	_label(title,LEFT,20,788,_serif,45,RED)
	var folio := "%02d" % page
	if spread_count>1:
		folio += "     /     %d of %d" % [section+1,spread_count]
	_label(folio,889,37,178,_heading,23,RED,true)


func _prose(lines: PackedStringArray,font: Font,points: int,gap: float,at: int) -> void:
	var leaves := _parts(lines,font,points,WIDTH,gap,BOTTOM-TOP)
	_choose(at,leaves.size())
	var here: Array = leaves[section]
	var y := TOP+0.35*(BOTTOM-TOP-_sum_height(here,font,points,WIDTH,gap))
	for s: String in here:
		var line := _label(s,LEFT,y,WIDTH,font,points,INK)
		y += line.size.y+gap


## Only the parts Kiran heard. A fact about the neighbour's door, for
## instance, cannot become a first-person account on an early train.
func _beliefs(at: int) -> void:
	var rows := []
	for id: String in Facts.FACTS:
		var parts: int = knots.ever.get(id,0) if knots!=null else 0
		if not parts&Facts.Part.WHAT:
			continue
		var fact: Dictionary = Facts.FACTS[id]
		var heard := str(fact.who)+"   ·   "+str(fact.what)
		var source := str(fact.cause) if parts&Facts.Part.CAUSE else "I did not hear how."
		var result: String = fact.was
		if memory.get("route","") in ["five","four","alone","with_him","two","found"]:
			result = Facts.FROM_AWAY.get(id,result)
		rows.append([heard,source,result])
	if rows.is_empty():
		_prose(["Nobody told me anything I could be sure of. I kept listening."],_serif,_size(30),16,at)
		return
	var spans := [329.0,248.0,315.0]
	var titles := ["What was said","How they knew","What I learned"]
	var points := _size(22)
	var top := TOP+47
	var y := top
	var split := [[]]
	for row: Array in rows:
		var h := 0.0
		for col in 3:
			h = maxf(h,_height(row[col],_face,points,spans[col]))
		if y>top and y+h>BOTTOM:
			y = top
			split.append([])
		split.back().append([y,row])
		y += h+17.0
	_choose(at,split.size())
	var x := LEFT
	for col in 3:
		_label(titles[col],x,TOP,spans[col],_heading,25,RED)
		for pair: Array in split[section]:
			_label(pair[1][col],x,pair[0],spans[col],_face,points,ASIDE if col==1 else INK)
		x += spans[col]+26.0


func _process(delta: float) -> void:
	_fade += delta
	if _input_pad!=Controls.pad:
		_guide()
	if not _leaving:
		var scale_now := clampf(maxf(Settings.text_size,Lettering.grow),1.0,1.44)
		if not is_equal_approx(scale_now,_font_scale):
			_show(page,section)
		_leaf.modulate.a = smoothstep(0.0,TURN,_fade)
		if is_instance_valid(coda) and coda.lifted and not uncovered and coda.over:
			uncovered = true
			_guide()
		return
	var u := smoothstep(0.0,TURN,_fade)
	_leaf.modulate.a = 1.0-u
	if u>=1.0:
		var target := section+_direction
		if target<0:
			_show(page-1,-1)
		elif target<spread_count:
			_show(page,target)
		elif page>=last:
			set_process(false)
			done.emit()
		else:
			_show(page+1)


func turn(direction := 1) -> void:
	if _leaving or _fade<TURN:
		return
	if coda!=null and not uncovered:
		if not coda.lifted and direction>0:
			rustle.emit("cup")
			coda.take()
			_hint.text = ""
		return
	if direction<0 and page==0 and section==0:
		return
	_direction = direction
	_leaving = true
	_fade = 0.0
	if last>0:
		rustle.emit("paper")


func _input(event: InputEvent) -> void:
	var forward := event.is_action_pressed("use") or event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_right")
	var backward := event.is_action_pressed("ui_left")
	if (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT) or (event is InputEventScreenTouch and event.pressed):
		backward = _previous.visible and event.position.x<_root.size.x*0.205
		forward = not backward
	if forward or backward:
		get_viewport().set_input_as_handled()
		turn(-1 if backward else 1)
