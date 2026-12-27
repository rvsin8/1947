extends Control
## A child copies the clipped corner and slanting thread into her exercise book.
var middle := ""
var ending := ""
var progress := 0.0


func begin(step: String, who: String) -> void:
	middle = who
	ending = step
	name = "StitchDrawing"
	custom_minimum_size.y = 112
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var start := 0.0 if step == "patch" else 5.0
	progress = start
	var finish := 5.0 if step == "patch" else 7.0
	create_tween().tween_method(_reveal, start, finish, (finish - start) * 0.18)


func _reveal(value: float) -> void:
	progress = value
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("eedcb7"))
	for y in range(12, int(size.y), 16):
		draw_line(Vector2(0, y), Vector2(size.x, y), Color("baad98"), 1)
	var scale_by := minf(1.0, size.x / 400.0)
	draw_set_transform(size * 0.5, -0.025, Vector2.ONE * scale_by)
	var patch := PackedVector2Array([Vector2(-152,-46), Vector2(118,-46), Vector2(152,-10), Vector2(151,43), Vector2(-151,45), Vector2(-152,-46)])
	draw_colored_polygon(patch.slice(0,5), Color("233b61"))
	draw_polyline(patch, Color("132339"), 2.0, true)
	var repair := PackedVector2Array([Vector2(-123,-36), Vector2(92,-37), Vector2(124,-7), Vector2(123,33), Vector2(-122,34)])
	draw_colored_polygon(repair, Color("e5cda2"))
	for i in 7:
		var drawn := clampf(progress - i, 0, 1)
		if drawn <= 0:
			break
		var a := Vector2((i - 2) * 40 - 13, 4 - i * 2)
		if i >= 5:
			a = Vector2(114 if i == 5 else -135, 2) if ending == "ends" else Vector2(-33 if i == 5 else 7, 25)
		var b := a + Vector2(25 if i < 5 else 21, -3)
		if i < 5:
			_person(i, a + Vector2(13, -1), drawn)
		draw_line(a, a.lerp(b, drawn), Color("9c261b") if i < 5 else Color("dc992d"), 6, true)


## One small pencil figure per red stitch. The gold marks are the children in Canada.
func _person(i: int, at: Vector2, amount: float) -> void:
	var ink := Color("443b3c", smoothstep(0.12, 0.9, amount))
	var tall := middle == "grandfather" and i == 2
	var small := middle == "sister" and i == 2
	var neck := at + Vector2(1, -20 if tall else (-10 if small else -14))
	draw_arc(neck + Vector2(0, -5), 5, -0.15, TAU, 18, ink, 2, true)
	draw_line(neck, at, ink, 2, true)
	for side: int in [-1, 1]:
		var shoulder := neck + Vector2(0, 3)
		var joined := middle == "sister" and (i == 2 or i + side == 2)
		var hand := at + Vector2(side * (20 if joined else 9), -9 - side if joined else -5)
		draw_line(shoulder, hand, ink, 2, true)
		if joined:
			draw_circle(hand, 2.2, ink, true, -1, true)
		var foot := at + Vector2(side * (10 if tall else 5), 15 if tall else 9)
		draw_line(at, foot, ink, 2, true)
		if tall:
			draw_line(foot, foot + Vector2(side * 8, -1), ink, 3, true)
