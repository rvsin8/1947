extends Control
## Five rivers rise in the hills. The wet ink runs downstream as we come
## closer. Only the red of the hesitating brush is ever taken back.
## Schematic geography, no district or province outlines (assets/CREDITS.md).

const Punjabi := preload("res://scripts/language/punjabi.gd")
const Waters := preload("res://scripts/intro/waters.gd")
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

const LAHORE := Vector2(74.34, 31.55)
const AMRITSAR := Vector2(74.87, 31.63)

const TEXT_INK := Color(0.13, 0.09, 0.07)
const TITLE_INK := Color(0.29, 0.19, 0.12)
const SEA_INK := Color(0.20, 0.22, 0.18)
const PAPER := Color(0.90, 0.81, 0.63)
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
]

const WATER := Color("144853")
const SILT := Color("457c75")
# Anchor and slant of the names in the reaches below the hills.
const REACHES := {
	"Jhelum": [Vector2(72.79, 32.64), -0.32],
	"Chenab": [Vector2(73.60, 32.12), -0.45],
	"Ravi": [Vector2(73.03, 31.01), -0.52],
	"Beas": [Vector2(76.04, 31.76), -0.12],
	"Sutlej": [Vector2(74.24, 30.45), -0.76],
}
const REGION := Vector2(76.30, 30.40)
const REFERENCE_SCALE := 128.0
var _beds: Dictionary[String, PackedVector2Array] = {}

# View state, driven by the intro director.
var view_center := Vector2(78.0, 22.0)
var zoom := 0.5
## Group name -> opacity of its lettering. "cities" marks Lahore and Amritsar for the wide view,
## "whole" letters the close view of undivided Punjab.
var lettering := {"title": 0.0, "places": 0.0, "cities": 0.0, "whole": 0.0}
var stain := 0.0
var flow := 0.0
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
	_material.set_shader_parameter("sheet_tex", load(TEXTURES + "subcontinent.webp"))
	_material.set_shader_parameter("punjab_tex", load(TEXTURES + "punjab.webp"))
	_material.set_shader_parameter("sheet_rect", SHEET_RECT)
	_material.set_shader_parameter("punjab_rect", PUNJAB_RECT)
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
		"river": _face("SourceSans3-Italic.ttf", 600, 2),
		"city": _face("CrimsonPro.ttf", 645, 0),
		"gurmukhi": _face("NotoSansGurmukhi.ttf", 560, 0),
		"shahmukhi": _face("NotoNaskhArabic.ttf", 600, 0),
		"sea": _face("SourceSans3-Italic.ttf", 420, 2),
	}
	_plan_brush()
	_trace()


func _face(file: String, weight: int, spacing: int) -> FontVariation:
	var face := FontVariation.new()
	face.base_font = load(FONTS + file)
	face.variation_opentype = {"weight": weight}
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
	m.set_shader_parameter("stain", stain)


func _draw() -> void:
	_run_water()
	for l in LABELS:
		var alpha: float = lettering[l[0]]
		if alpha > 0.0:
			var px := float(l[4]) * pow(_near / LETTER_ZOOM, float(l[6]))
			_letter(to_screen(l[1]), l[2], l[3], px, l[5], alpha, 0.5, l[7])
	_draw_cities()
	if lettering["whole"] > 0.0:
		_draw_province(lettering["whole"])
	if brush_t >= 0.0:
		_draw_brush()


## Text centred on `at` (or starting / ending there), on a soft patch of clear paper.
func _letter(at: Vector2, text: String, face: String, px: float, color: Color, alpha: float,
		align: float = 0.5, paper: Color = PAPER, tilt := 0.0) -> void:
	# Rasterise a little large and scale down, so a slow zoom does not step from size to size.
	var raster := ceili(px * 1.3)
	var font: FontVariation = _faces[face]
	var extent := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, raster)
	var from := Vector2(-extent.x * align, (font.get_ascent(raster) - font.get_descent(raster)) * 0.5)
	draw_set_transform(at, tilt, Vector2.ONE * (px / raster))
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
		draw_circle(Vector2.ZERO, 1.48 * grow, Color(TITLE_INK, marked), true, -1.0, true)
	var beside := Vector2(7.0 * grow, 0.0)
	if wide > 0.0:
		_letter(to_screen(LAHORE) - beside, "Lahore", "place", 17.0 * grow, TEXT_INK, wide, 1.0)
		_letter(to_screen(AMRITSAR) + beside, "Amritsar", "place", 17.0 * grow, TEXT_INK, wide, 0.0)
	if close > 0.0:
		# Close up, Lahore's name moves below its mark: the brush needs the space to its left.
		var type_size := lerpf(19.5, 28.0, smoothstep(1.70, 3.15, _near))
		_letter(to_screen(LAHORE) + Vector2(2, 21), "Lahore", "city", type_size, TEXT_INK, close, 0.0)
		_letter(to_screen(AMRITSAR) + Vector2(-18, -22), "Amritsar", "city", type_size - 1.0, TEXT_INK, close, 0.0)


func _trace() -> void:
	# Work in a local frame the size of the closing shot. On a slow push
	# only the transform changes. The original points stay on the paper.
	for river: String in REACHES:
		var stream: Array = Waters.STREAMS[river]
		var points := PackedVector2Array()
		for i in range(0, stream.size(), 2):
			var delta := Vector2(stream[i], stream[i + 1]) / 1000.0 - LAHORE
			var pos := delta * Vector2(1.0, -1.0) * REFERENCE_SCALE
			if points.is_empty() or points[-1].distance_squared_to(pos) >= 0.49:
				points.append(pos)
		# A sharp meander should never sprout spurs at a mitred ink join.
		# Round only those corners, on the scale of one stroke of the nib.
		var bed := PackedVector2Array([points[0]])
		for j in range(1, points.size()-1):
			var p := points[j]
			var inside := p.direction_to(points[j-1]).dot(p.direction_to(points[j+1]))
			if inside < -0.25:
				bed.append(p)
			else:
				bed.append(p.move_toward(points[j-1], minf(1.18, p.distance_to(points[j-1])*.37)))
				bed.append(p.move_toward(points[j+1], minf(1.18, p.distance_to(points[j+1])*.37)))
		bed.append(points[-1])
		_beds[river] = bed


func _run_water() -> void:
	if flow <= 0.0:
		return
	var scale_on_screen := _near * MAP_SCALE / REFERENCE_SCALE
	var strength := smoothstep(0.0, 0.18, flow)
	var i := 0
	for name_on_map: String in REACHES:
		var points := _beds[name_on_map]
		var reached := clampf((flow - i * .044) / .824, 0.0, 1.0)
		i += 1
		if reached < 0.001:
			continue
		if reached < 1.0:
			var part := reached * (points.size() - 1.0)
			var stop := floori(part)
			var tip := points[stop].lerp(points[stop + 1], part - stop)
			points = points.slice(0, stop + 1)
			points.append(tip)
		draw_set_transform(to_screen(LAHORE), 0.0, Vector2.ONE * scale_on_screen)
		draw_polyline(points, Color(SILT, 0.13 * strength), 8.0, true)
		draw_polyline(points, Color(SILT, 0.24 * strength), 4.3, true)
		draw_polyline(points, Color(WATER, 0.94 * strength), 1.85, true)
		if reached < 1.0:
			draw_circle(points[-1], 5.0, Color(SILT, 0.3 * strength * (1.0 - smoothstep(.9, 1.0, reached))))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var held := smoothstep(2.25, 3.05, _near) * float(lettering["whole"])
	if held > 0.0:
		for water: String in REACHES:
			var here: Array = REACHES[water]
			_letter(to_screen(here[0]), water, "river", 22.0, WATER, held, .5, PAPER, here[1])


func _draw_province(alpha: float) -> void:
	var at := to_screen(REGION)
	var rise := smoothstep(2.25, 2.85, _near)
	_letter(at, "PUNJAB", "title", 41.0, TITLE_INK, alpha)
	if rise <= 0.0:
		return
	var baseline := at + Vector2(0, 41)
	var a := alpha * rise
	_letter(baseline - Vector2(16, 0), Punjabi.SIGNS.punjab[0], "gurmukhi", 26.0, TITLE_INK, a, 1.0)
	_letter(baseline + Vector2(16, 0), Punjabi.SIGNS.punjab[1], "shahmukhi", 32.0, TITLE_INK, a, 0.0)
	var corners := PackedVector2Array()
	for i in 5:
		corners.append(baseline + Vector2.from_angle(i * PI * 0.5) * Vector2(4.2, 6))
	draw_polyline(corners, Color(LINE_RED, .85 * a), 1.3, true)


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
	# Turn the wrist as it passes the two towns. Keep the end in a hand
	# outside the frame through the entire descent, including in tall views.
	var angle := -0.92 - 0.45 * smoothstep(5.3, 8.5, brush_t) + 0.03 * sin(brush_t * 1.3)
	var reach_past := maxf(796, (size.y + 96.0) / .68 / absf(sin(angle)))
	var cast := Vector2(5.0, 6.0) + Vector2(13.0, 17.0) * lift
	draw_set_transform(tip + cast, angle + 0.04, Vector2.ONE * 0.70)
	_ferrule_and_stem(_brush_shadow, 16.0, reach_past, alpha * lerpf(0.55, 0.30, lift))
	draw_set_transform(tip + Vector2(0.0, -5.0) * lift, angle, Vector2.ONE * lerpf(0.70, 0.73, lift))
	_ferrule_and_stem(_brush, 0.0, reach_past, alpha)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _ferrule_and_stem(tex: Texture2D, margin: float, end: float, opacity: float) -> void:
	var h := float(tex.get_height())
	var white := Color(1, 1, 1, opacity)
	draw_texture_rect_region(tex, Rect2(-margin, -h*.5, 356+margin, h), Rect2(0, 0, 356+margin, h), white)
	draw_texture_rect_region(tex, Rect2(356, -h*.5, end-356, h), Rect2(356+margin, 0, 232, h), white)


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
	var side := (to - from).orthogonal().normalized()
	# Two continuous paper edges keep the wet mark translucent as it dries.
	var points := PackedVector2Array()
	var widths := PackedFloat32Array()
	for i in 33:
		var u := reach * i / 32.0
		var bend := (sin(u * 9.0) * 1.8 + sin(u * 23.0) * 0.7) * sin(PI*u)
		points.append(from.lerp(to, u) + side * bend)
		widths.append(1.75 + 0.86 * sin(u * 5.0 + 0.6) + 0.40 * sin(u * 17.0))
	for run in [2.7, 1.6, 0.45, 0.0]:
		var ribbon := PackedVector2Array()
		for j in points.size():
			ribbon.append(points[j] - side * (widths[j] + float(run)))
		for j in range(points.size()-1, -1, -1):
			ribbon.append(points[j] + side * (widths[j] + float(run)))
		draw_colored_polygon(ribbon, Color(LINE_RED, (.75 if run == 0.0 else .115) * fade))
	draw_polyline(points, Color(Color("862b17"), 0.30 * fade), 1.5, true)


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
