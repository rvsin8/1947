extends Control
## Her paper clock. Both hands travel continuously across the hour.
var minutes := 560.0


func set_back(extra_four := false) -> void:
	minutes = 520.0 if extra_four else 560.0
	var turn := create_tween()
	turn.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	turn.tween_method(_show_time, minutes, 516.0 if extra_four else 520.0, 1.15)


func _show_time(value: float) -> void:
	minutes = value
	queue_redraw()


func _draw() -> void:
	var centre := size * 0.5
	var r := minf(size.x, size.y) * 0.47
	var ink := Color("21334a")
	draw_circle(centre, r, Color("c88b53"), true, -1, true)
	draw_circle(centre, r * 0.94, Color("f4e1bb"), true, -1, true)
	for i in 60:
		var ray := Vector2.UP.rotated(TAU * i / 60.0) * r
		var major := i % 5 == 0
		draw_line(centre + ray * (0.74 if major else 0.86), centre + ray * 0.91, ink, 2 if major else 1, true)
	for period in [720.0, 60.0]:
		var tip := Vector2.UP.rotated(TAU * minutes / period)
		draw_line(centre - tip * r * 0.11, centre + tip * r * (0.54 if period == 720 else 0.79), ink, r * (0.09 if period == 720 else 0.05), true)
	draw_circle(centre, r * 0.08, Color("ae442d"), true, -1, true)
