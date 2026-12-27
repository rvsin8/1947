extends "res://scripts/ui/reply_view.gd"
## A length of thread on a new piece of cloth. Each stitch is permanent.
## Kiran can put the work down halfway through. Looking at the underside
## shows the thread that joined the stitches between the two layers.
const Settings := preload("res://scripts/core/settings.gd")
const Square := preload("res://shaders/quilt_square.gdshader")
const BOUND := Vector2(1000,584)
const FLAX := Color("f9db9a")
const COAL := Color("132030")
const COPPER := Color("d88848")
const RED := Color("cf674a")
const SILK := Color("f9ebc7")
const SHADE := Color("1b1013",0.59)
const ACTIONS := [["l","Slant left"],["r","Slant right"],["fold","Put it down"]]
const TUG := 0.49

signal sewn(sequence: String)
signal turned

var stitches := ""
var silk := FLAX
var back := false
var _board: Control
var _layer: ColorRect
var _title: Label
var _face: Label
var _thread: Control
var _choice := 0
var _tug := TUG
var _swing := 1.0
var _sewing := false
var _direction := false
var _font_scale := 1.0
var _last := 0


func _ready() -> void:
	name = "Sewing"
	add_to_group(Lettering.IN_CORNER)
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	_root.add_child(MenuKit.shade(0.76))
	_board = Control.new()
	_board.size = BOUND
	_board.pivot_offset = BOUND*0.5
	_root.add_child(_board)
	_title = Lettering.label("Four stitches for Masi",Lettering.serif(580,0),39,FLAX)
	_title.position = Vector2(12,0)
	_board.add_child(_title)
	_face = Lettering.label("",Lettering.sans(530),25,SILK)
	_face.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_face.position = Vector2(616,13)
	_face.size = Vector2(371,43)
	_board.add_child(_face)
	_layer = ColorRect.new()
	_layer.size = Vector2(985,377)
	_layer.pivot_offset = _layer.size*0.5
	_layer.position = Vector2(7,79)
	var cloth := ShaderMaterial.new()
	cloth.shader = Square
	cloth.set_shader_parameter("noise_tex",preload("res://assets/textures/materials/noise.png"))
	_layer.material = cloth
	_board.add_child(_layer)
	_thread = Control.new()
	_thread.size = _layer.size
	_layer.add_child(_thread)
	_thread.draw.connect(_embroider)
	_thread.gui_input.connect(_pick)
	_box = PanelContainer.new()
	_box.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	_box.position = Vector2(9,483)
	_box.size = Vector2(982,80)
	_board.add_child(_box)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation",18)
	_box.add_child(row)
	for line: Array in lines:
		var id: String = line[0]
		var b := MenuKit.button(line[1],func() -> void: _say(id))
		b.name = "Say_"+id
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.custom_minimum_size = Vector2(314,75)
		b.focus_entered.connect(_select.bind(_buttons.size()))
		b.add_theme_font_override("font",Lettering.sans(560))
		row.add_child(b)
		_buttons.append(b)
	_root.resized.connect(_lay_out)
	_lay_out()
	_labels()
	_root.modulate.a = 0.0
	_buttons[0].grab_focus()


func _select(i: int) -> void:
	_last = i
	if i<2:
		_choice = i
	_thread.queue_redraw()


func _lay_out() -> void:
	var room := _root.size-Vector2(22,22)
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
	_font_scale = Settings.text_size
	for button in _buttons:
		button.add_theme_font_size_override("font_size",clampi(roundi(29*_font_scale),26,36))
	_face.add_theme_font_size_override("font_size",clampi(roundi(26*_font_scale),24,32))


func _labels() -> void:
	var whole := stitches.length()==4
	_face.text = ("Underneath" if back else "The front") if whole else "Choose the slant     %d / 4" % (stitches.length()+1)
	_buttons[0].text = "Turn it over" if whole else ACTIONS[0][1]
	_buttons[1].visible = not whole
	_buttons[2].text = "Fold the cloth" if whole else ACTIONS[2][1]
	if whole and _last==1:
		_buttons[0].grab_focus()
	(_layer.material as ShaderMaterial).set_shader_parameter("reverse",back)
	_thread.queue_redraw()


func _pick(event: InputEvent) -> void:
	if stitches.length()>=4:
		return
	var touch: bool = event is InputEventScreenTouch and event.pressed
	var click: bool = event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT
	if not (touch or click or event is InputEventMouseMotion):
		return
	var at: Vector2 = event.position
	var c := _middle(stitches.length())
	if absf(at.x-c.x)>80 or absf(at.y-c.y)>92:
		return
	var i := 0 if ((at.x>c.x)==(at.y>c.y)) else 1
	_buttons[i].grab_focus()
	if click or touch:
		_say(ACTIONS[i][0])
		_thread.accept_event()


func _say(id: String) -> void:
	if _age<BREATH or _done or _sewing or _swing<1.0:
		return
	if id=="fold":
		_done = true
		said.emit(id)
		return
	if stitches.length()==4:
		_direction = not back
		_swing = 0.0
		turned.emit()
		return
	if id not in ["l","r"]:
		return
	stitches += id
	_tug = 0.0
	_sewing = true
	sewn.emit(stitches)
	_thread.queue_redraw()


func _process(delta: float) -> void:
	_age += delta
	_root.modulate.a = smoothstep(0,0.26,_age)
	if not is_equal_approx(_font_scale,Settings.text_size):
		_lay_out()
	if get_viewport().gui_get_focus_owner()==null:
		_buttons[_last].grab_focus()
	if _sewing:
		_tug = minf(TUG,_tug+delta)
		if _tug>=TUG:
			_sewing = false
			_labels()
		_thread.queue_redraw()
	if _swing<1.0:
		_swing = minf(1.0,_swing+delta*2.12)
		if _swing>=0.5 and back!=_direction:
			back = _direction
			_labels()
		if not Settings.steady_view:
			_layer.scale.y = maxf(0.001,absf(cos(_swing*PI)))


func _middle(i: int) -> Vector2:
	return Vector2(270.0+148.0*i,189.0)


## Front stitches run down. On the reverse, the thread leaves the last
## puncture for the next. The view flips around the horizontal axis.
func _point(i: int,first: bool) -> Vector2:
	var x := -1.0 if stitches[i]=="l" else 1.0
	return _middle(i)+Vector2(x*46.0,-47.0)*(1.0 if first else -1.0)


func _embroider() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8123
	for i in 76:
		var x := 40.0+11.9*i
		for y: float in [45.0,332.0]:
			var off := rng.randf_range(-1.9,1.9)
			_thread.draw_line(Vector2(x,y+off),Vector2(x+7,y+off*0.65),Color(FLAX,0.86),2.1,true)
	for side in 2:
		var pos := Vector2(116+side*752,189)
		for k in 4:
			var d := Vector2.RIGHT.rotated(PI*k*0.5)
			var v := d.orthogonal()
			for u in range(-10,11):
				var start := 11.0+absf(u)*2.26
				var end := 68.0-absf(u)*3.04
				var col := [RED,COPPER,FLAX,RED][k] as Color
				var h := pos+v*u*2.6
				_thread.draw_line(h+d*start,h+d*end,col*rng.randf_range(0.64,1.0),2.33,true)
		_thread.draw_circle(pos,6.5,FLAX)
	for i in 4:
		var pos := _middle(i)
		for x: int in [-1,1]:
			for y: int in [-1,1]:
				var hole := pos+Vector2(x*46,y*47)
				_thread.draw_circle(hole,7.2,Color(COPPER,0.32),false,2.3,true)
				_thread.draw_circle(hole,5.0,COAL,true,-1,true)
		if i>=stitches.length():
			continue
		var a := _point(i,true)
		var b := _point(i,false)
		var active := _sewing and i==stitches.length()-1
		if back:
			if i==0:
				_knot(Vector2(a.x,378-a.y))
			else:
				var prev := _point(i-1,false)
				_strand(Vector2(prev.x,378-prev.y),Vector2(a.x,378-a.y),1.0)
			if i==3:
				_knot(Vector2(b.x,378-b.y))
		else:
			_strand(a,b,smoothstep(0.0,TUG,_tug) if active and not Settings.steady_view else 1.0)
	if stitches.length()<4 and not _sewing:
		var centre := _middle(stitches.length())
		var v := Vector2(-46 if _choice==0 else 46,-47)
		_thread.draw_dashed_line(centre+v,centre-v,Color(silk,0.74),2.7,6.0,true,true)
		_thread.draw_circle(centre+v,10.5,FLAX,false,2.5,true)
		_needle(centre+v,_choice==0)
	elif _sewing and not Settings.steady_view:
		var i := stitches.length()-1
		_needle(_point(i,true).lerp(_point(i,false),smoothstep(0,TUG,_tug)),stitches[i]=="l")


func _strand(a: Vector2,b: Vector2,part: float) -> void:
	var stop := a.lerp(b,part)
	var axis := (b-a).normalized().orthogonal()
	_thread.draw_line(a+Vector2(3,4),stop+Vector2(3,4),SHADE,11.0,true)
	_thread.draw_line(a,stop,Color("ba7849") if silk==FLAX else silk.darkened(0.35),9.4,true)
	_thread.draw_line(a-axis*0.7,stop-axis*0.7,silk,7.6,true)
	_thread.draw_line(a-axis*1.8,stop-axis*1.8,SILK if silk==FLAX else silk.lightened(0.58),2.6,true)
	for i in range(1,int(a.distance_to(stop)/4.5)):
		var middle := a+(b-a).normalized()*i*4.5
		_thread.draw_line(middle-axis*3,middle+axis*3+Vector2(2,0),Color(COAL,0.15),1.0,true)


func _knot(position: Vector2) -> void:
	_thread.draw_circle(position,7.4,Color("ca9561"))
	_thread.draw_arc(position,5.7,-PI*0.6,PI*0.9,14,SILK,4,true)
	_strand(position,position+Vector2(15,10),1.0)


func _needle(position: Vector2,left: bool) -> void:
	var axis := Vector2(-0.826 if left else 0.826,-0.563)
	var end := position+axis*141.0
	var points := PackedVector2Array()
	for i in 41:
		points.append(end.bezier_interpolate(end+Vector2(-140,-46),end+Vector2(-110,111),Vector2(18,43),i/40.0))
	_thread.draw_polyline(points,Color(COAL,0.60),6.0,true)
	_thread.draw_polyline(points,silk,3.5,true)
	_thread.draw_line(position+Vector2(4,5),end+Vector2(4,5),SHADE,6.8,true)
	_thread.draw_line(position,end,Color("a09381"),5.3,true)
	_thread.draw_line(position+axis.orthogonal(),end+axis.orthogonal(),Color("faf5e9"),2.3,true)
	_thread.draw_arc(end,4.1,0.0,TAU,17,Color("d6c9a3"),2.4,true)
