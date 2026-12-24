extends Control
## Procedural map of the subcontinent, with an optional painted texture override.
## The outline, rivers and mountains are a STYLIZED approximation, not survey-accurate:
## UNVERIFIED as cartography. No internal or partition borders are ever drawn; the
## "hesitating brush" lifts and fades without leaving a line.

const MAP_SCALE := 40.0
const LON0 := 60.0
const LAT0 := 38.5
const MAP_TEXTURE := "res://assets/textures/map_india_1947.png"
const TEXTURE_BOUNDS := Rect2(0, 0, 1600, 1240)

const PAPER := Color(0.88, 0.80, 0.62)
const SEA := Color(0.62, 0.70, 0.70)
const INK := Color(0.22, 0.14, 0.10)
const RIVER := Color(0.30, 0.45, 0.62)
const BRUSH_INK := Color(0.20, 0.22, 0.46)

# Outline as [lon, lat], going around the coast then back along the land frontier.
const OUTLINE: Array[Vector2] = [
	Vector2(61.6, 25.2), Vector2(64.5, 25.2), Vector2(66.7, 25.4), Vector2(67.1, 24.8),
	Vector2(68.2, 23.8), Vector2(68.6, 23.2), Vector2(69.1, 22.4), Vector2(70.4, 21.0),
	Vector2(71.0, 20.7), Vector2(72.1, 21.8), Vector2(72.6, 22.3), Vector2(72.9, 21.2),
	Vector2(72.8, 19.0), Vector2(73.4, 16.5), Vector2(73.8, 15.4), Vector2(74.6, 13.0),
	Vector2(75.4, 11.7), Vector2(76.3, 9.9), Vector2(77.1, 8.5), Vector2(77.5, 8.1),
	Vector2(78.2, 8.8), Vector2(79.2, 9.3), Vector2(79.8, 10.3), Vector2(79.9, 11.3),
	Vector2(80.3, 13.1), Vector2(80.1, 15.0), Vector2(81.4, 16.4), Vector2(82.3, 17.0),
	Vector2(83.5, 18.2), Vector2(84.8, 19.3), Vector2(86.3, 20.0), Vector2(87.0, 21.3),
	Vector2(88.0, 21.7), Vector2(89.0, 21.8), Vector2(90.5, 22.1), Vector2(91.8, 22.3),
	Vector2(92.3, 22.6), Vector2(92.3, 24.0), Vector2(93.3, 24.2), Vector2(94.2, 24.2),
	Vector2(94.7, 25.5), Vector2(95.3, 26.8), Vector2(96.1, 27.3), Vector2(97.1, 28.1),
	Vector2(95.8, 29.1), Vector2(93.6, 28.7), Vector2(92.0, 27.8), Vector2(90.0, 28.0),
	Vector2(88.9, 27.3), Vector2(88.7, 27.9), Vector2(88.1, 27.9), Vector2(88.1, 26.5),
	Vector2(85.0, 26.8), Vector2(83.0, 27.4), Vector2(81.5, 28.5), Vector2(80.2, 28.9),
	Vector2(80.1, 29.9), Vector2(80.9, 30.2), Vector2(79.1, 31.4), Vector2(78.7, 31.8),
	Vector2(78.8, 32.5), Vector2(79.5, 33.2), Vector2(79.2, 34.5), Vector2(78.0, 35.5),
	Vector2(76.0, 36.0), Vector2(75.0, 37.0), Vector2(74.0, 37.0), Vector2(73.0, 36.8),
	Vector2(72.0, 36.7), Vector2(71.2, 36.5), Vector2(71.2, 35.5), Vector2(70.8, 34.7),
	Vector2(70.3, 34.0), Vector2(69.6, 33.0), Vector2(69.1, 31.9), Vector2(68.0, 31.6),
	Vector2(67.0, 31.2), Vector2(66.3, 30.1), Vector2(66.0, 29.2), Vector2(64.0, 29.5),
	Vector2(62.5, 29.4), Vector2(61.7, 28.4), Vector2(61.6, 26.5),
]

# The five rivers of Punjab plus the Indus, stylized.
const RIVERS: Array = [
	[Vector2(71.5, 33.8), Vector2(71.8, 32.0), Vector2(70.8, 30.0), Vector2(69.5, 28.0), Vector2(68.3, 26.0), Vector2(67.8, 24.4)],
	[Vector2(74.0, 33.9), Vector2(73.7, 32.9), Vector2(72.2, 31.9), Vector2(71.9, 30.9)],
	[Vector2(75.0, 33.0), Vector2(74.4, 32.3), Vector2(73.0, 31.2), Vector2(71.8, 30.5)],
	[Vector2(75.7, 32.5), Vector2(74.6, 31.9), Vector2(74.3, 31.6), Vector2(73.0, 30.8), Vector2(71.9, 30.0)],
	[Vector2(77.0, 32.0), Vector2(76.0, 31.5), Vector2(75.2, 31.2)],
	[Vector2(78.0, 31.5), Vector2(76.5, 31.0), Vector2(75.0, 31.1), Vector2(73.5, 30.0), Vector2(71.5, 29.3), Vector2(70.5, 28.7)],
]

const MOUNTAIN_SPINE: Array[Vector2] = [
	Vector2(72.0, 35.6), Vector2(76.0, 34.8), Vector2(79.0, 32.8), Vector2(81.0, 30.6),
	Vector2(84.0, 29.2), Vector2(88.0, 28.4), Vector2(92.0, 28.6),
]

const LAHORE := Vector2(74.35, 31.55)

# View state, driven by the intro director.
var view_center := Vector2(78.0, 22.0)
var zoom := 0.5
var punjab_wash := 0.0
var label_india := 0.0
var label_punjab := 0.0
var lahore_mark := 0.0
var brush_t := -1.0

var _layers: Array[ArrayMesh] = []
var _map_texture: Texture2D
var _coast_line := PackedVector2Array()
var _blots: Array = []
var _waves: Array = []
var _peaks: Array = []
var _brush_segments: Array = []


static func to_map(lonlat: Vector2) -> Vector2:
	return Vector2((lonlat.x - LON0) * MAP_SCALE, (LAT0 - lonlat.y) * MAP_SCALE)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(MAP_TEXTURE):
		_map_texture = load(MAP_TEXTURE) as Texture2D
		if _map_texture == null:
			push_error("MapPainting: failed to load map texture: " + MAP_TEXTURE)
	_bake()


func _bake() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1947
	var base := PackedVector2Array()
	for p in OUTLINE:
		base.append(to_map(p))
	var centroid := Vector2.ZERO
	for p in base:
		centroid += p
	centroid /= base.size()

	var specs := [
		[Color(0.86, 0.72, 0.46, 0.95), 1.0, Vector2.ZERO, 1.2],
		[Color(0.76, 0.58, 0.36, 0.35), 0.985, Vector2(3, 2), 2.0],
		[Color(0.62, 0.66, 0.40, 0.28), 0.93, Vector2(-2, 3), 2.5],
		[Color(0.90, 0.80, 0.56, 0.25), 0.80, Vector2(4, -3), 3.0],
	]
	for spec in specs:
		var pts := PackedVector2Array()
		var n := base.size()
		for i in n:
			var a := base[i]
			var b := base[(i + 1) % n]
			for k in 3:
				var q := a.lerp(b, k / 3.0)
				q += Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * float(spec[3])
				pts.append(centroid + (q - centroid) * float(spec[1]) + spec[2])
		var tris := Geometry2D.triangulate_polygon(pts)
		if tris.is_empty():
			push_warning("MapPainting: wash layer failed to triangulate; skipped")
			continue
		var colors := PackedColorArray()
		colors.resize(pts.size())
		colors.fill(spec[0])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = pts
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = tris
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_layers.append(mesh)
		if _coast_line.is_empty():
			_coast_line = pts.duplicate()
			_coast_line.append(pts[0])

	for i in 70:
		_blots.append({
			"pos": Vector2(rng.randf(), rng.randf()),
			"r": rng.randf_range(30.0, 140.0),
			"c": Color(rng.randf_range(0.55, 0.85), rng.randf_range(0.42, 0.68), rng.randf_range(0.28, 0.45), rng.randf_range(0.03, 0.08)),
		})

	for i in base.size():
		var p := base[i]
		var out := (p - centroid).normalized()
		for k in 2:
			var start := p + out * (7.0 + k * 9.0)
			_waves.append([start, start + out.orthogonal() * rng.randf_range(5.0, 9.0)])

	for i in 46:
		var t := rng.randf() * (MOUNTAIN_SPINE.size() - 1.001)
		var idx := int(t)
		var spine := to_map(MOUNTAIN_SPINE[idx].lerp(MOUNTAIN_SPINE[idx + 1], t - idx))
		_peaks.append({
			"pos": spine + Vector2(rng.randf_range(-12.0, 12.0), rng.randf_range(-6.0, 14.0)),
			"h": rng.randf_range(6.0, 12.0),
		})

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


func _process(_delta: float) -> void:
	if is_visible_in_tree() and modulate.a > 0.001:
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	for b in _blots:
		draw_circle((b["pos"] as Vector2) * size, b["r"], b["c"])

	var origin := size * 0.5 - to_map(view_center) * zoom
	draw_set_transform(origin, 0.0, Vector2(zoom, zoom))
	var px := 1.0 / zoom

	if _map_texture != null:
		draw_texture_rect(_map_texture, TEXTURE_BOUNDS, false)
	else:
		draw_rect(Rect2(-400, -400, 2600, 2300), Color(SEA.r, SEA.g, SEA.b, 0.35))
		for w in _waves:
			draw_line(w[0], w[1], Color(0.35, 0.45, 0.50, 0.35), 1.4 * px)

		for mesh in _layers:
			draw_mesh(mesh, null)
		if _coast_line.size() > 2:
			draw_polyline(_coast_line, Color(INK.r, INK.g, INK.b, 0.85), 2.2 * px)

		for peak in _peaks:
			var p: Vector2 = peak["pos"]
			var h: float = peak["h"]
			draw_colored_polygon(PackedVector2Array([p + Vector2(-h * 0.8, 0), p + Vector2(0, -h), p + Vector2(h * 0.8, 0)]), Color(0.52, 0.45, 0.40, 0.85))
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -h), p + Vector2(h * 0.8, 0), p + Vector2(h * 0.15, 0)]), Color(0.30, 0.28, 0.40, 0.55))

		var river_w := lerpf(1.4, 3.6, clampf((zoom - 0.5) / 2.5, 0.0, 1.0)) * px
		for r in RIVERS:
			var line := PackedVector2Array()
			for p in r:
				line.append(to_map(p))
			draw_polyline(line, Color(RIVER.r, RIVER.g, RIVER.b, 0.8), river_w, true)

	if punjab_wash > 0.0:
		var c := to_map(Vector2(73.8, 31.4))
		for i in 7:
			var rad := 150.0 - i * 16.0
			draw_circle(c + Vector2(sin(i * 2.1), cos(i * 1.7)) * 10.0, rad, Color(0.95, 0.70, 0.30, 0.05 * punjab_wash))

	if lahore_mark > 0.0:
		var lp := to_map(LAHORE)
		draw_circle(lp, 2.2, Color(0.55, 0.15, 0.10, 0.85 * lahore_mark))

	if brush_t >= 0.0:
		_draw_brush(origin, px)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var font := ThemeDB.fallback_font
	if label_india > 0.0:
		draw_string(font, origin + to_map(Vector2(71.5, 19.5)) * zoom, "BRITISH INDIA", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(INK.r, INK.g, INK.b, 0.6 * label_india))
	if label_punjab > 0.0:
		draw_string(font, origin + to_map(Vector2(72.6, 32.9)) * zoom, "Punjab", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(INK.r, INK.g, INK.b, 0.75 * label_punjab))
	if lahore_mark > 0.0:
		draw_string(font, origin + to_map(LAHORE) * zoom + Vector2(10, 5), "Lahore", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(INK.r, INK.g, INK.b, 0.8 * lahore_mark))


func _draw_brush(origin: Vector2, px: float) -> void:
	# Trails: each pen-down segment leaves paint that dries and fades away.
	for seg in _brush_segments:
		if not seg[4] or brush_t < seg[0]:
			continue
		var reach := clampf(inverse_lerp(float(seg[0]), float(seg[1]), brush_t), 0.0, 1.0)
		var a: Vector2 = seg[2]
		var b: Vector2 = (seg[2] as Vector2).lerp(seg[3], reach)
		var fade := 1.0 - clampf((brush_t - float(seg[1]) - 0.8) / 2.6, 0.0, 1.0)
		if fade <= 0.0:
			continue
		var col := Color(BRUSH_INK.r, BRUSH_INK.g, BRUSH_INK.b, 0.6 * fade)
		var held: bool = a.is_equal_approx(seg[3])
		if held:
			var pool := clampf(brush_t - float(seg[0]), 0.0, 1.6)
			draw_circle(to_map(a), (2.0 + pool * 1.8) * 1.0, col)
		else:
			draw_line(to_map(a), to_map(b), col, 4.5 * px, true)

	var st := brush_state(brush_t)
	var tip: Vector2 = to_map(st["pos"])
	var alpha := clampf(minf(brush_t / 0.6, (brush_duration() - brush_t) / 0.8), 0.0, 1.0)
	# Brush in screen space: tilted wooden handle, ferrule, bristles.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var s := tip * zoom + origin
	var dir := Vector2(0.55, -0.83)
	var bristle := s + dir * 26.0
	var ferrule := s + dir * 46.0
	var handle_end := s + dir * 190.0
	draw_line(ferrule, handle_end, Color(0.40, 0.25, 0.14, alpha), 7.0, true)
	draw_line(bristle, ferrule, Color(0.62, 0.62, 0.60, alpha), 8.0, true)
	draw_line(s, bristle, Color(BRUSH_INK.r, BRUSH_INK.g, BRUSH_INK.b, alpha), 7.0, true)
	draw_set_transform(origin, 0.0, Vector2(zoom, zoom))
