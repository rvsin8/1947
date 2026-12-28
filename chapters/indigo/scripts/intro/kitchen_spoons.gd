extends Control
## The granddaughter moves four spoons across a folded tea towel.
## Father, child, Mother, little sister. The larger pair have longer handles.
var progress := 0.0
var start := 0
var finish := 0
const POSITIONS := [
	[0.16, 0.25, 0.34, 0.43],
	[0.63, 0.25, 0.80, 0.89],
	[0.17, 0.25, 0.80, 0.89],
	[0.58, 0.68, 0.80, 0.89],
]


func begin(step: String) -> void:
	custom_minimum_size.y = 94
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	match step:
		"count_train":
			finish = 1
		"walk_back":
			start = 1
			finish = 2
		"count_again":
			start = 2
		"two_aboard":
			finish = 2
		"across":
			start = 2
			finish = 3
		"keep_places", "tree", "months", "pause_pair":
			start = 2
			finish = 2
	if start != finish:
		var slide := create_tween()
		slide.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		slide.tween_method(_move, 0.0, 1.0, 1.3)


func _move(value: float) -> void:
	progress = value
	queue_redraw()


func _draw() -> void:
	var width := minf(size.x, 420.0)
	var left := (size.x - width) * 0.5
	draw_rect(Rect2(left, 2, width, 90), Color("d4b685"))
	for edge in [7, 11, 82, 86]:
		draw_line(Vector2(left, edge), Vector2(left + width, edge), Color("954336"), 2)
	draw_line(Vector2(size.x / 2, 2), Vector2(size.x / 2, 92), Color("b48d60"), 4)
	for i in 4:
		var x := lerpf(POSITIONS[start][i], POSITIONS[finish][i], progress)
		var lift := 0.0
		if POSITIONS[start][i] != POSITIONS[finish][i]:
			lift = sin(PI * progress) * (12 if i == 0 else 5)
		var small := i % 2 == 1
		var at := Vector2(left + width * x, (36 if small else 26) - lift)
		for shadow in [true, false]:
			var tint := Color("382b2270") if shadow else Color("56514e")
			var offset := Vector2(2, 3 + lift * 0.35) if shadow else Vector2.ZERO
			draw_set_transform(at + offset, [-0.09, 0.12, 0.03, -0.13][i], Vector2.ONE * (0.73 if small else 1.0))
			draw_line(Vector2.ZERO, Vector2(0, 46), tint, 6, true)
			draw_circle(Vector2(0, 46), 4.0, tint, true, -1, true)
			if not shadow:
				draw_line(Vector2(-1, 8), Vector2(-1, 45), Color("e7e2cf"), 2, true)
			draw_set_transform(at + offset, [-0.09, 0.12, 0.03, -0.13][i], Vector2(1, 1.38) * (0.73 if small else 1.0))
			draw_circle(Vector2.ZERO, 9, tint, true, -1, true)
			if not shadow:
				draw_circle(Vector2.ZERO, 8, Color("ded9c6"), true, -1, true)
				draw_circle(Vector2(1, 1), 6, Color("92918c"), true, -1, true)
				draw_arc(Vector2.ZERO, 6, PI, 4.8, 12, Color.WHITE, 1.5, true)
	draw_set_transform(Vector2.ZERO)
