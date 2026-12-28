extends Control
## The credit entry remains exactly as it was. The word under the cup
## belongs to everyone who ever ate or drank in the sisters' shop.
const Dyer := preload("res://scripts/story/dyer.gd")
const Pencil := preload("res://scripts/ui/sketch.gd")
const Language := preload("res://scripts/language/punjabi.gd")
const Lettering := preload("res://scripts/core/lettering.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Copper := preload("res://shaders/last_cup.gdshader")
const Italic := preload("res://assets/fonts/SourceSans3-Italic.ttf")
const INK := Color("182c42")
const LAC := Color("892c1b")
const CENTRE := Vector2(551,303)
const RADIUS := 177.0
const TAKE := 1.13

var lifted := false
var over := false
var _seconds := 0.0
var _glass: ColorRect
var _words: Control
var _first := ""
var _knock := 0
var _stitches := ""
var _silk := LAC


func prepare(memory: Dictionary) -> void:
	_first = memory.get("first","")
	_knock = memory.get("rhythm",0)
	_stitches = memory.get("hem","")
	_silk = Dyer.INKS.get(memory.get("silk",""),LAC)
	name = "BesideMine"
	size = Vector2(1102,606)
	mouse_filter = MOUSE_FILTER_IGNORE
	_words = Control.new()
	_words.size = size
	_words.visible = false
	add_child(_words)
	var answers: Array = Language.IN_BOOK.human
	_word(answers[1],Language.FACES[0],66,204,"pa_Guru")
	# Naskh reserves space above and below a line for vowel marks.
	# Keep the ink in place while fitting its label between its neighbours.
	var naskh := FontVariation.new()
	naskh.base_font = Language.FACES[1]
	naskh.spacing_top = -34
	naskh.spacing_bottom = -55
	_word(answers[2],naskh,84,293,"pa_Arab")
	_word(answers[0],Lettering.serif(610,0),59,395,"en")
	_glass = ColorRect.new()
	var metal := ShaderMaterial.new()
	metal.shader = Copper
	metal.set_shader_parameter("motion",0.0 if Settings.steady_view else 1.0)
	metal.set_shader_parameter("noise_tex",preload("res://assets/textures/materials/noise.png"))
	_glass.material = metal
	_glass.size = Vector2.ONE*RADIUS*2.60
	_glass.pivot_offset = _glass.size*0.5
	_glass.position = CENTRE-_glass.pivot_offset
	_glass.draw.connect(_foam)
	add_child(_glass)
	set_process(false)


func _word(text: String,face: Font,points: int,y: float,language: String) -> void:
	var l := Label.new()
	l.name = language
	l.language = language
	l.text = text
	l.add_theme_font_override("font",face)
	l.add_theme_font_size_override("font_size",points)
	l.add_theme_color_override("font_color",INK)
	l.text_direction = Control.TEXT_DIRECTION_RTL if language=="pa_Arab" else Control.TEXT_DIRECTION_LTR
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size = Vector2(326,74)
	l.position = Vector2(CENTRE.x-l.size.x*0.5,y-l.size.y*0.5)
	_words.add_child(l)


func take(instant := false) -> void:
	lifted = true
	_words.visible = true
	if instant:
		_glass.hide()
		over = true
	else:
		set_process(true)


func _process(delta: float) -> void:
	_seconds += delta
	var u := smoothstep(0.0,TAKE,_seconds)
	(_glass.material as ShaderMaterial).set_shader_parameter("lifted",u)
	if not Settings.steady_view:
		_glass.scale = Vector2.ONE*(1.0+0.196*smoothstep(0.0,0.58,u))
		_glass.position = CENTRE-_glass.pivot_offset + Vector2(-76.0*u,565*u*u)
	_glass.modulate.a = 1.0-smoothstep(0.40 if Settings.steady_view else 0.67,0.995,u)
	if _seconds >= TAKE:
		over = true
		_glass.hide()
		set_process(false)


func _foam() -> void:
	var pen := RandomNumberGenerator.new()
	pen.seed = 171
	for i in 46:
		var rad := pen.randf_range(0.52,3.26)
		var phi := pen.randf_range(2.39,3.83) if i<29 else pen.randf_range(0.64,1.17)
		var dist := RADIUS*(0.841-pen.randf_range(0.0,0.017))-rad
		var at := _glass.pivot_offset + Vector2(cos(phi),sin(phi)/1.024)*dist+Vector2(-3.4,2.4)
		_glass.draw_circle(at,rad,Color("894826",0.61),true,-1,true)
		_glass.draw_arc(at,rad,3.69,5.98,9,Color("ffeec6",0.83),1.08,true)


func _draw() -> void:
	var pencil := Pencil.new(self,73)
	var nib := Lettering.serif(540,0)
	var slant := FontVariation.new()
	slant.base_font = Italic
	slant.variation_opentype = {"weight":525}
	var small := Lettering.sans(560)
	for i in 12:
		var y := 99+i*36
		draw_line(Vector2(24,y),Vector2(1072,y+1),Color("766754",0.16),1,true)
	pencil.ring(CENTRE,RADIUS-2,0.92)
	pencil.ring(CENTRE+Vector2(1,1),RADIUS-6,0.36)
	pencil.arc(555,428,94,3.6,1.6,LAC,PI*0.98,PI*2.1)
	draw_string(nib,Vector2(80,78),"Lahore",HORIZONTAL_ALIGNMENT_LEFT,-1,38,LAC)
	draw_string(nib,Vector2(725,78),"Amritsar",HORIZONTAL_ALIGNMENT_RIGHT,295,38,LAC)
	draw_string(small,Vector2(83,132),"July 1947",HORIZONTAL_ALIGNMENT_LEFT,-1,25,INK)
	draw_string(small,Vector2(725,132),"October 1947",HORIZONTAL_ALIGNMENT_RIGHT,295,25,INK)
	draw_set_transform(Vector2(99,227),-0.039,Vector2(0.91,0.91))
	match _first:
		"mother": pencil.plait()
		"father": pencil.bicycle()
		"grandfather": pencil.shoulders()
		_: pencil.cups(_knock)
	draw_set_transform(Vector2(766,246),0.025,Vector2(0.96,0.96))
	pencil.cups(_knock)
	draw_set_transform(Vector2.ZERO)
	for x: float in [182,885]:
		for i in _knock:
			pencil.arc(x+34*i-17*(_knock-1),455,8.1,8.1,2.0,LAC)
	draw_string(slant,Vector2(73,553),"Kiran Kaur",HORIZONTAL_ALIGNMENT_LEFT,-1,32,INK)
	for i in _stitches.length():
		var x := 897+i*27
		var dx := -8.5 if _stitches[i]=="l" else 8.5
		pencil.line(x+dx,532,x-dx,551,3.4,_silk)
	for y: float in [94.0,97.0,508.0]:
		draw_line(Vector2(25,y),Vector2(1072,y+1),Color(LAC,0.54),1.3,true)
