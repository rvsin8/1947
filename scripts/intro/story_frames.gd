extends Control
## The intro's split screen, as drawn in the project's reference pictures: two painted scenes, one
## above the other, each with a plate for its date and place and its own caption box. Each scene opens
## over whatever was in its half before: first the map underneath, then the earlier scene.

const Lettering := preload("res://scripts/core/lettering.gd")
const CaptionDisplay := preload("res://scripts/core/caption_display.gd")
const PaintingShader: Shader = preload("res://shaders/living_painting.gdshader")
const TEXTURES := "res://assets/textures/story/"

enum { TOP, BOTTOM }

## How far into the picture each half reaches, and the pale line between them, in parts of the height.
const HALF := 0.4972
const LINE := Color(0.875, 0.812, 0.690)
## Width to height of the painted scenes, which is that of half a 16:9 window.
const SHAPE := 2576.0 / 720.0
## [half, file, plate, opens, view at the start, view at the end, still nearness, dust, smoke].
## A view is [centre x, centre y, zoom, slide x, slide y]; slide is how far the nearest things move.
const SCENES: Array = [
	[TOP, "delhi", "JUNE 3, 1947 — NEW DELHI", 28.6, [0.500, 0.50, 1.045, 9.0, 0.0], [0.505, 0.47, 1.130, -9.0, 2.0], 0.45, 0.0, false],
	[BOTTOM, "punjab", "AUGUST 1947 — PUNJAB", 35.2, [0.490, 0.50, 1.050, 26.0, 0.0], [0.510, 0.50, 1.090, -26.0, 0.0], 0.40, 0.62, false],
	[TOP, "rail", "AUGUST 1947 — PUNJAB RAILWAYS", 41.4, [0.515, 0.50, 1.110, -20.0, 1.0], [0.495, 0.50, 1.050, 20.0, 0.0], 0.50, 0.0, true],
	[BOTTOM, "kafila", "AUGUST 1947 — THE KAFILA CONVOYS", 46.8, [0.505, 0.50, 1.090, 26.0, 0.0], [0.490, 0.50, 1.050, -26.0, 0.0], 0.40, 0.62, false],
]
const OPENING := 1.3
## How long a scene's slow move lasts.
const MOVE := 13.0

var captions: Array[CaptionDisplay] = []

var _halves: Array[Control] = []
var _paintings: Array[ColorRect] = []
var _plates: Array[PanelContainer] = []
var _line: ColorRect


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for half in 2:
		var h := Control.new()
		h.name = "Top" if half == TOP else "Bottom"
		h.clip_contents = true
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.anchor_right = 1.0
		h.anchor_top = 0.0 if half == TOP else 1.0 - HALF
		h.anchor_bottom = HALF if half == TOP else 1.0
		add_child(h)
		_halves.append(h)
	for scene: Array in SCENES:
		_add_scene(scene)
	for half in 2:
		var c := CaptionDisplay.new()
		c.name = "Caption"
		c.font_size = 20
		c.gap = 0.036
		_halves[half].add_child(c)
		captions.append(c)
	_line = ColorRect.new()
	_line.color = LINE
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.anchor_right = 1.0
	_line.anchor_top = HALF
	_line.anchor_bottom = 1.0 - HALF
	add_child(_line)


func _add_scene(scene: Array) -> void:
	var m := ShaderMaterial.new()
	m.shader = PaintingShader
	var file: String = TEXTURES + scene[1]
	m.set_shader_parameter("picture", load(file + ".webp"))
	m.set_shader_parameter("map_tex", load(file + "_map.png"))
	m.set_shader_parameter("pivot", scene[6])
	m.set_shader_parameter("dust", scene[7])
	m.set_shader_parameter("smoking", scene[8])
	if scene[8]:
		m.set_shader_parameter("sky_tex", load(file + "_sky.webp"))
		m.set_shader_parameter("drift_tex", load(file + "_drift.png"))
	var painting := ColorRect.new()
	painting.name = (scene[1] as String).capitalize()
	painting.material = m
	painting.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painting.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_halves[scene[0]].add_child(painting)
	_paintings.append(painting)
	var plate := Lettering.plate(scene[2])
	plate.position.y = 9.0 if scene[0] == TOP else 13.0
	_halves[scene[0]].add_child(plate)
	_plates.append(plate)


## Shows the split screen as it stands `t` seconds into the intro.
func show_at(t: float, opacity: float) -> void:
	visible = opacity > 0.001
	modulate.a = opacity
	if not visible:
		return
	for i in SCENES.size():
		var scene: Array = SCENES[i]
		var since: float = t - scene[3]
		var open := smoothstep(0.0, OPENING, since)
		var closed_over := _opened_over(i, t)
		_paintings[i].visible = open > 0.0 and not closed_over
		_paintings[i].modulate.a = open
		# The plate slides in from the edge once its scene is up, and goes when the next one opens.
		var plate := _plates[i]
		var out := smoothstep(OPENING * 0.6, OPENING * 0.6 + 0.8, since)
		plate.visible = out > 0.0 and not closed_over
		plate.position.x = (out - 1.0) * (plate.size.x + 8.0)
		if _paintings[i].visible:
			_aim(_paintings[i].material, scene, since)
	_line.modulate.a = smoothstep(0.0, OPENING, t - SCENES[0][3])


## Whether both halves are covered, so that nothing underneath can be seen.
static func covers_at(t: float) -> bool:
	return t >= SCENES[1][3] + OPENING


func _aim(m: ShaderMaterial, scene: Array, since: float) -> void:
	var u := clampf(since / MOVE, 0.0, 1.0)
	u = u * u * (3.0 - 2.0 * u) * 0.5 + u * 0.5
	var a: Array = scene[4]
	var b: Array = scene[5]
	# In a window of another shape the picture keeps its own, and loses what does not fit.
	var shape := _halves[TOP].size.x / maxf(_halves[TOP].size.y, 1.0) / SHAPE
	var span := Vector2(minf(shape, 1.0), minf(1.0 / shape, 1.0)) / lerpf(a[2], b[2], u)
	var centre := Vector2(lerpf(a[0], b[0], u), lerpf(a[1], b[1], u))
	centre = centre.clamp(span * 0.5, Vector2.ONE - span * 0.5)
	var corner := centre - span * 0.5
	m.set_shader_parameter("view", Vector4(corner.x, corner.y, span.x, span.y))
	m.set_shader_parameter("slide", Vector2(lerpf(a[3], b[3], u), lerpf(a[4], b[4], u)))
	m.set_shader_parameter("clock", since)


## Whether a later scene has fully opened over scene `i`.
func _opened_over(i: int, t: float) -> bool:
	for j in range(i + 1, SCENES.size()):
		if SCENES[j][0] == SCENES[i][0] and t >= SCENES[j][3] + OPENING:
			return true
	return false
