extends Control
## A school diagram of the four tehsils, not a tracing of the boundary.
const Lettering := preload("res://scripts/core/lettering.gd")
const INK := Color("392c23")
const RIVER := Color("246083")
const PENCIL := Color("922f22")
var published := false
var progress := 0.0


func begin(august: bool) -> void:
	name = "RaviNotes"
	published = august
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = 114
	create_tween().tween_method(_trace, 0.0, 1.0, 0.86)


func _trace(t: float) -> void:
	progress = t
	queue_redraw()


func _label(words: String, x: float, baseline: float, colour: Color, point := 18) -> void:
	var font := Lettering.serif(600, 0)
	var width := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, point).x
	draw_string(font, Vector2(x - width * 0.5, baseline), words, HORIZONTAL_ALIGNMENT_LEFT, -1, point, colour)


func _bracket(left: float, right: float, t: float) -> void:
	var end := lerpf(left, right, t)
	draw_line(Vector2(left, 13), Vector2(end, 12), PENCIL, 2, true)
	draw_line(Vector2(left, 13), Vector2(left, 7), PENCIL, 2, true)
	if t >= 0.99:
		draw_line(Vector2(right, 12), Vector2(right, 6), PENCIL, 2, true)


func _draw() -> void:
	var zoom := minf(size.x / 460.0, size.y / 112.0)
	draw_set_transform(size * 0.5, 0.0, Vector2.ONE * zoom)
	_label("Gurdaspur district", 0, -35, INK, 20)
	_label("Shakargarh", -152, 0, INK)
	_label("Batala · Gurdaspur · Pathankot", 86, 0, INK)
	_label("Ravi", -69, -16, RIVER, 15)
	draw_polyline(PackedVector2Array([Vector2(-68,-12), Vector2(-72,-4), Vector2(-67,2), Vector2(-71,8)]), RIVER, 3, true)
	if published:
		_bracket(-217, -86, smoothstep(0.0, 0.46, progress))
		_bracket(-52, 219, smoothstep(0.42, 1.0, progress))
		_label("Pakistan", -152, 41, PENCIL, 20)
		_label("India", 86, 41, PENCIL, 20)
	else:
		_bracket(-217, 219, progress)
		_label("West Punjab  ·  provisional", 0, 41, PENCIL, 20)
