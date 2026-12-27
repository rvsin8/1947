extends Control
## The granddaughter copies the kitchen-door marks onto the margin of her school map.
const Lettering := preload("res://scripts/core/lettering.gd")
const BLUE := Color("214669")
const RED := Color("972d25")
var height_marks := false
var with_question := false
var progress := 0.0


func begin(mark: String, question: bool) -> void:
	name = "DoorStrip"
	height_marks = mark == "height"
	with_question = question
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = 106
	create_tween().tween_method(_trace, 0.0, 1.0, 1.25)


func _trace(t: float) -> void:
	progress = t
	queue_redraw()


func _label(words: String, x: float, y: float, colour: Color) -> void:
	var face := Lettering.serif(600, 0)
	var wide := face.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	draw_string(face, Vector2(x - wide * 0.5, y), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, colour)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("eeddb8"))
	var scale_by := minf(1.20, size.x / 375.0)
	draw_set_transform(size * 0.5, 0, Vector2.ONE * scale_by)
	_label("Lahore", -131, -17, BLUE)
	_label("Amritsar", 131, -17, BLUE)
	var a := Vector2(-79, -25)
	var b := Vector2(73, -25)
	draw_line(a, b, BLUE, 2, true)
	draw_polyline(PackedVector2Array([b+Vector2(-9,-5), b, b+Vector2(-9,5)]), BLUE, 2, true)
	draw_circle(Vector2(130, 0), 4, RED)
	if with_question:
		_label("?", -130, 7, RED)
	# She lays the strip down from the Amritsar end. Its frayed edge stays free.
	var left := 138.0 - 245.0 * smoothstep(0.0, 0.7, progress)
	draw_rect(Rect2(left, 12, 152 - left, 27), Color("caa172"))
	for i in 8:
		draw_line(Vector2(left, 13 + 3*i), Vector2(left - 4 - (i*7)%9, 14 + 3*i), Color("b1875b"), 1.5)
	for x in [133, 98, 72, 48, 28, 13]:
		if x > left:
			draw_line(Vector2(x, 17), Vector2(x-1, 33), BLUE, 2, true)
	var t := smoothstep(0.7, 1.0, progress)
	if t > 0.0:
		for sign in [-1, 1]:
			var start := Vector2(-47 + sign * 9, 16)
			var end := Vector2(-47 + sign * (9 if height_marks else -9), 35)
			draw_line(start, start.lerp(end, t), RED, 3, true)
