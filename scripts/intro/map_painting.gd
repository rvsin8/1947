extends Control
## The intro's map: pen relief on parchment, with the partition plan painted over Punjab and then
## washed away again. Coasts, rivers and hills come from public map data (assets/CREDITS.md); the
## province shapes are today's, used as stand-ins, so treat them as UNVERIFIED for 1947.
## The "hesitating brush" tries to redraw the line, lifts, and leaves nothing behind.

const SheetShader: Shader = preload("res://shaders/map_sheet.gdshader")
const TEXTURES := "res://assets/textures/map/"
const FONTS := "res://assets/fonts/"

## Canvas pixels per degree when zoom is 1.
const MAP_SCALE := 40.0
## The farthest view the intro asks for; in a 16:9 window it shows nearly the whole sheet.
const WIDEST := 0.52
# West, north, width, height in degrees. All sheets are linear in longitude and latitude.
const SHEET_RECT := Vector4(49.0, 39.6, 62.0, 35.2)
const PUNJAB_RECT := Vector4(68.0, 36.4, 13.0, 9.8)
const INK_RECT := Vector4(67.0, 35.6, 26.6, 15.2)

const LAHORE := Vector2(74.34, 31.55)
const AMRITSAR := Vector2(74.87, 31.63)

const TEXT_INK := Color(0.13, 0.09, 0.07)
const TITLE_INK := Color(0.29, 0.19, 0.12)
const SEA_INK := Color(0.20, 0.22, 0.18)
const PAPER := Color(0.90, 0.81, 0.63)
const PAPER_GREEN := Color(0.78, 0.84, 0.64)
const PAPER_ORANGE := Color(0.95, 0.79, 0.55)
const LINE_RED := Color(0.62, 0.14, 0.09)

## Zoom at which lettering has its natural size. Labels are printed on the map, so they scale
## with it.
const LETTER_ZOOM := 0.64

# [group, lon/lat, text, face, size, colour, how much of the map's zoom the lettering follows,
# paper behind it]
const LABELS: Array = [
	["title", Vector2(79.1, 23.0), "SOUTH ASIA  ·  1947", "title", 33, TITLE_INK, 1.0, PAPER],
	["places", Vector2(76.6, 34.0), "KASHMIR", "place", 18, TEXT_INK, 1.0, PAPER],
	["places", Vector2(65.7, 28.2), "BALUCHISTAN", "place", 18, TEXT_INK, 1.0, PAPER],
	["places", Vector2(68.75, 25.65), "SINDH", "place", 18, TEXT_INK, 1.0, PAPER],
	["places", Vector2(90.1, 24.35), "BENGAL", "place", 18, TEXT_INK, 1.0, PAPER],
	["places", Vector2(65.4, 14.4), "ARABIAN SEA", "sea", 17, SEA_INK, 1.0, PAPER],
	["places", Vector2(89.2, 17.6), "BAY OF BENGAL", "sea", 17, SEA_INK, 1.0, PAPER],
	["divided", Vector2(71.8, 30.62), "WEST", "strong", 17, TEXT_INK, 1.0, PAPER_GREEN],
	["divided", Vector2(71.8, 29.98), "PUNJAB", "strong", 17, TEXT_INK, 1.0, PAPER_GREEN],
	["divided", Vector2(71.8, 29.42), "(PAKISTAN)", "place", 13, TEXT_INK, 1.0, PAPER_GREEN],
	["divided", Vector2(75.95, 30.42), "EAST", "strong", 17, TEXT_INK, 1.0, PAPER_ORANGE],
	["divided", Vector2(75.95, 29.78), "PUNJAB", "strong", 17, TEXT_INK, 1.0, PAPER_ORANGE],
	["divided", Vector2(75.95, 29.22), "(INDIA)", "place", 13, TEXT_INK, 1.0, PAPER_ORANGE],
	["divided", Vector2(83.6, 33.25), "PUNJAB", "strong", 21, TEXT_INK, 1.0, PAPER],
	["divided", Vector2(83.6, 32.45), "(PARTITIONED)", "place", 16, TEXT_INK, 1.0, PAPER],
	["whole", Vector2(76.0, 30.55), "PUNJAB", "title", 40, TITLE_INK, 0.0, PAPER],
]
## Leader line from "PUNJAB (PARTITIONED)" to the province.
const CALLOUT: Array[Vector2] = [Vector2(81.45, 33.1), Vector2(80.95, 33.1), Vector2(77.2, 30.95)]

# View state, driven by the intro director.
var view_center := Vector2(78.0, 22.0)
var zoom := 0.5
## Group name -> opacity of its lettering. "cities" marks Lahore and Amritsar for the wide view,
## "whole" letters the close view of undivided Punjab.
var lettering := {"title": 0.0, "places": 0.0, "divided": 0.0, "cities": 0.0, "whole": 0.0}
var divided_spread := 0.0
var divided_strength := 0.0
var line_drawn := 0.0
var line_strength := 0.0
var whole_spread := 0.0
var whole_strength := 0.0
var brush_t := -1.0

## What is really shown. The sheet has to fill windows of every shape: where it would end inside the
## window, the view comes a little closer and keeps away from the edge.
var _near := 0.5
var _middle := Vector2(78.0, 22.0)

var _sheet: ColorRect
var _material: ShaderMaterial
var _faces: Dictionary = {}
var _brush: Texture2D
var _brush_shadow: Texture2D
var _brush_segments: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_material = ShaderMaterial.new()
	_material.shader = SheetShader
	for pair in [["sheet_tex", "subcontinent"], ["punjab_tex", "punjab"],
			["divided_tex", "wash_divided"], ["whole_tex", "wash_whole"], ["ink_tex", "partition_ink"]]:
		_material.set_shader_parameter(pair[0], load(TEXTURES + pair[1] + ".webp"))
	_material.set_shader_parameter("sheet_rect", SHEET_RECT)
	_material.set_shader_parameter("punjab_rect", PUNJAB_RECT)
	_material.set_shader_parameter("ink_rect", INK_RECT)
	_sheet = ColorRect.new()
	_sheet.name = "Sheet"
	_sheet.material = _material
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.show_behind_parent = true
	add_child(_sheet)
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_brush = load(TEXTURES + "brush.webp")
	_brush_shadow = load(TEXTURES + "brush_shadow.webp")
	_faces = {
		"title": _face("CrimsonPro.ttf", 500, 4),
		"place": _face("SourceSans3.ttf", 480, 0),
		"strong": _face("SourceSans3.ttf", 720, 0),
		"sea": _face("SourceSans3-Italic.ttf", 420, 2),
	}
	_plan_brush()


func _face(file: String, weight: int, spacing: int) -> FontVariation:
	var face := FontVariation.new()
	face.base_font = load(FONTS + file)
	face.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	face.spacing_glyph = spacing
	return face


func _plan_brush() -> void:
	# Hesitating brush: [t0, t1, from, to, pen_down] in lon/lat. Every trail fades out.
	_brush_segments = [
		[0.0, 2.0, Vector2(77.5, 34.6), Vector2(74.2, 32.5), false],
		[2.0, 3.6, Vector2(74.2, 32.5), Vector2(74.0, 31.6), true],
		[3.6, 5.2, Vector2(74.0, 31.6), Vector2(74.0, 31.6), true],
		[5.2, 6.8, Vector2(74.0, 31.6), Vector2(74.3, 32.3), false],
		[6.8, 8.4, Vector2(74.3, 32.3), Vector2(73.3, 30.6), false],
		[8.4, 9.8, Vector2(73.3, 30.6), Vector2(73.6, 30.0), true],
		[9.8, 11.4, Vector2(73.6, 30.0), Vector2(73.6, 30.0), true],
		[11.4, 13.6, Vector2(73.6, 30.0), Vector2(78.0, 34.5), false],
	]


func brush_duration() -> float:
	return _brush_segments[_brush_segments.size() - 1][1]


## Brush tip in lon/lat at time t, with whether the pen is down. Deterministic.
func brush_state(t: float) -> Dictionary:
	for seg in _brush_segments:
		if t >= seg[0] and t <= seg[1]:
			var u := inverse_lerp(float(seg[0]), float(seg[1]), t)
			u = u * u * (3.0 - 2.0 * u)
			var pos: Vector2 = (seg[2] as Vector2).lerp(seg[3], u)
			var held: bool = (seg[2] as Vector2).is_equal_approx(seg[3])
			if held:
				# Ease the tremble in and out so the tip does not jump where segments meet.
				var settle := clampf(minf(t - float(seg[0]), float(seg[1]) - t) / 0.25, 0.0, 1.0)
				pos += Vector2(sin(t * 17.0), cos(t * 13.0)) * 0.035 * settle
			return {"pos": pos, "down": seg[4], "held": held}
	var last: Array = _brush_segments[_brush_segments.size() - 1]
	return {"pos": last[3], "down": false, "held": false}


func to_screen(lonlat: Vector2) -> Vector2:
	var d := lonlat - _middle
	return size * 0.5 + Vector2(d.x, -d.y) * _near * MAP_SCALE


func _process(_delta: float) -> void:
	if is_visible_in_tree() and modulate.a > 0.001:
		_fit()
		_update_sheet()
		queue_redraw()


func _fit() -> void:
	var needed := maxf(size.x / SHEET_RECT.z, size.y / SHEET_RECT.w) / MAP_SCALE
	_near = zoom + maxf(needed - WIDEST, 0.0) * (1.0 - smoothstep(WIDEST, 2.0, zoom))
	_near = maxf(_near, needed)
	var half := size / (_near * MAP_SCALE) * 0.5
	_middle = view_center.clamp(
			Vector2(SHEET_RECT.x, SHEET_RECT.y - SHEET_RECT.w) + half,
			Vector2(SHEET_RECT.x + SHEET_RECT.z, SHEET_RECT.y) - half)


func _update_sheet() -> void:
	var m := _material
	m.set_shader_parameter("view_center", _middle)
	m.set_shader_parameter("view_span", size / (_near * MAP_SCALE))
	m.set_shader_parameter("punjab_mix", smoothstep(1.0, 1.9, _near))
	m.set_shader_parameter("divided_spread", divided_spread)
	m.set_shader_parameter("divided_strength", divided_strength)
	m.set_shader_parameter("whole_spread", whole_spread)
	m.set_shader_parameter("whole_strength", whole_strength)
	m.set_shader_parameter("line_drawn", line_drawn)
	m.set_shader_parameter("line_strength", line_strength)


func _draw() -> void:
	for l in LABELS:
		var alpha: float = lettering[l[0]]
		if alpha > 0.0:
			var px := float(l[4]) * pow(_near / LETTER_ZOOM, float(l[6]))
			_letter(to_screen(l[1]), l[2], l[3], px, l[5], alpha, 0.5, l[7])
	_draw_cities()
	if lettering["divided"] > 0.0:
		_draw_callout(lettering["divided"])
		_draw_legend(lettering["divided"])
	if brush_t >= 0.0:
		_draw_brush()


## Text centred on `at` (or starting / ending there), on a soft patch of clear paper.
func _letter(at: Vector2, text: String, face: String, px: float, color: Color, alpha: float,
		align: float = 0.5, paper: Color = PAPER) -> void:
	# Rasterise a little large and scale down, so a slow zoom does not step from size to size.
	var raster := ceili(px * 1.3)
	var font: FontVariation = _faces[face]
	var extent := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, raster)
	var from := Vector2(-extent.x * align, (font.get_ascent(raster) - font.get_descent(raster)) * 0.5)
	draw_set_transform(at, 0.0, Vector2.ONE * (px / raster))
	if face != "sea" and face != "title":
		for halo in [[13, 0.16], [9, 0.26], [5, 0.34]]:
			draw_string_outline(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, raster, halo[0],
					Color(paper, float(halo[1]) * alpha))
	draw_string(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, raster, Color(color, 0.92 * alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_cities() -> void:
	var wide: float = lettering["cities"]
	var close: float = lettering["whole"]
	var marked := maxf(wide, close)
	if marked <= 0.0:
		return
	var grow := pow(_near / LETTER_ZOOM, 0.32)
	var mark := PackedVector2Array()
	for i in 7:
		mark.append(Vector2.from_angle(i * TAU / 6.0 + 0.4) * 3.6 * grow)
	for at in [to_screen(LAHORE), to_screen(AMRITSAR)]:
		draw_set_transform(at, 0.0, Vector2.ONE)
		draw_colored_polygon(mark.slice(0, 6), Color(PAPER, 0.85 * marked))
		draw_polyline(mark, Color(TEXT_INK, 0.95 * marked), 1.3 * grow, true)
	var beside := Vector2(7.0 * grow, 0.0)
	if wide > 0.0:
		_letter(to_screen(LAHORE) - beside, "Lahore", "place", 17.0 * grow, TEXT_INK, wide, 1.0)
		_letter(to_screen(AMRITSAR) + beside, "Amritsar", "place", 17.0 * grow, TEXT_INK, wide, 0.0)
	if close > 0.0:
		# Close up, Lahore's name moves below its mark: the brush needs the space to its left.
		_letter(to_screen(LAHORE) + Vector2(2.0, 19.0), "Lahore", "place", 28.0, TEXT_INK, close, 0.0)
		_letter(to_screen(AMRITSAR) + beside, "Amritsar", "place", 28.0, TEXT_INK, close, 0.0)


func _draw_callout(alpha: float) -> void:
	var line := PackedVector2Array()
	for p in CALLOUT:
		line.append(to_screen(p))
	draw_polyline(line, Color(TEXT_INK, 0.92 * alpha), 1.7, true)


## Key at the top of the frame, as on the reference sheet.
func _draw_legend(alpha: float) -> void:
	var at := Vector2(size.x * 0.5 + 2.0, size.y * 0.039)
	var x := at.x
	for dash in [12.0, 3.0, 12.0]:
		draw_line(Vector2(x, at.y), Vector2(x + dash, at.y), Color(LINE_RED, alpha), 2.0, true)
		x += dash + 4.5
	_letter(Vector2(at.x + 44.0, at.y), "PUNJAB", "strong", 21.0, TEXT_INK, alpha, 0.0)
	_letter(Vector2(at.x + 44.0, at.y + 21.5), "Divided between Pakistan & India", "place", 16.0,
			TEXT_INK, alpha, 0.0)


func _draw_brush() -> void:
	# Trails: each pen-down stroke leaves wet paint that dries and fades away.
	for seg in _brush_segments:
		if not seg[4] or brush_t < seg[0]:
			continue
		var fade := 1.0 - clampf((brush_t - float(seg[1]) - 0.8) / 2.6, 0.0, 1.0)
		if fade <= 0.0:
			continue
		var from := to_screen(seg[2])
		if (seg[2] as Vector2).is_equal_approx(seg[3]):
			_draw_pool(from, clampf(brush_t - float(seg[0]), 0.0, 1.6), fade)
		else:
			var reach := clampf(inverse_lerp(float(seg[0]), float(seg[1]), brush_t), 0.0, 1.0)
			_draw_stroke(from, to_screen(seg[3]), reach * reach * (3.0 - 2.0 * reach), fade)

	var alpha := clampf(minf(brush_t / 0.6, (brush_duration() - brush_t) / 0.8), 0.0, 1.0)
	if alpha <= 0.0:
		return
	var st := brush_state(brush_t)
	var tip := to_screen(st["pos"])
	var lift := _brush_lift(brush_t)
	var angle := -0.98 + 0.05 * sin(brush_t * 1.3)
	var cast := Vector2(5.0, 6.0) + Vector2(13.0, 17.0) * lift
	draw_set_transform(tip + cast, angle + 0.04, Vector2.ONE * 0.56)
	draw_texture(_brush_shadow, Vector2(-16.0, -_brush_shadow.get_height() * 0.5),
			Color(1, 1, 1, alpha * lerpf(0.55, 0.30, lift)))
	draw_set_transform(tip + Vector2(0.0, -5.0) * lift, angle, Vector2.ONE * lerpf(0.56, 0.585, lift))
	draw_texture(_brush, Vector2(0.0, -_brush.get_height() * 0.5), Color(1, 1, 1, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 0 with the tip on the paper, 1 with the brush raised; eased so it never snaps.
func _brush_lift(t: float) -> float:
	var down := 0.0
	for seg in _brush_segments:
		if seg[4]:
			var landed := smoothstep(float(seg[0]) - 0.45, float(seg[0]), t)
			var lifted := smoothstep(float(seg[1]), float(seg[1]) + 0.45, t)
			down = maxf(down, minf(landed, 1.0 - lifted))
	return 1.0 - down


## A loaded stroke: swells, thins where the hand hesitates, and never runs quite straight.
func _draw_stroke(from: Vector2, to: Vector2, reach: float, fade: float) -> void:
	if reach <= 0.01:
		return
	var steps := 26
	var side := (to - from).orthogonal().normalized()
	var last := from
	for i in range(1, steps + 1):
		var u := reach * i / steps
		var p := from.lerp(to, u) + side * (sin(u * 9.0) * 1.8 + sin(u * 23.0) * 0.7)
		var w := 3.4 + 1.7 * sin(u * 5.0 + 0.6) + 0.8 * sin(u * 17.0)
		draw_line(last, p, Color(LINE_RED, 0.20 * fade), w + 3.5, true)
		draw_line(last, p, Color(LINE_RED, 0.80 * fade), w, true)
		last = p


## Paint gathering under a brush that will not move.
func _draw_pool(at: Vector2, seconds: float, fade: float) -> void:
	for ring in [[1.35, 0.18], [1.0, 0.62], [0.55, 0.35]]:
		var blob := PackedVector2Array()
		for i in 28:
			var a := i * TAU / 28.0
			var uneven := 1.0 + 0.10 * sin(a * 3.0 + 1.0) + 0.06 * sin(a * 7.0)
			var r := (3.0 + seconds * 4.2) * float(ring[0]) * uneven
			blob.append(at + Vector2.from_angle(a) * r)
		draw_colored_polygon(blob, Color(LINE_RED, float(ring[1]) * fade))
