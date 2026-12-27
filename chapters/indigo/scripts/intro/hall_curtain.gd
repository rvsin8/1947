extends Control
## The brother gives himself away, then pulls back just a little at “No.”
var reach := 0.0


func begin(step: String) -> void:
	name = "HallCurtain"
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	custom_minimum_size.y = 91
	var movement := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if step == "curtain":
		movement.tween_interval(0.35)
		movement.tween_method(_move, 0.0, 0.55, 0.48)
		movement.tween_interval(0.22)
		movement.tween_method(_move, 0.55, 1.0, 0.38)
	else:
		_move(1.0)
		movement.tween_interval(1.35)
		movement.tween_method(_move, 1.0, 0.28, 0.31)
		movement.tween_method(_move, 0.28, 0.40, 0.24)


func _move(amount: float) -> void:
	reach = amount
	queue_redraw()


func _draw() -> void:
	var edge := size.x * 0.51
	draw_rect(Rect2(Vector2.ZERO, size), Color("dbb078"))
	draw_rect(Rect2(0, 37, size.x, 13), Color("985936"))
	draw_rect(Rect2(0, 40, size.x, 3), Color("f6cb83"))
	draw_rect(Rect2(0, 50, size.x, 42), Color("b07243"))
	for y in [53, 62, 76]:
		draw_line(Vector2(0,y), Vector2(size.x,y), Color("79412e"), 1)
		draw_line(Vector2(0,y+1), Vector2(size.x,y+1), Color("d18f54"), 1)
	draw_colored_polygon(PackedVector2Array([Vector2(edge-135,0), Vector2(edge-44,0),
			Vector2(edge-105,50), Vector2(edge-37,91), Vector2(edge-148,91), Vector2(edge-193,50)]), Color("fff0a952"))
	draw_rect(Rect2(edge-10, 51, size.x, 31), Color("321f304d"))
	# A knitted sock on the floor, with a worn toe and two bands of mustard.
	var toe := Vector2(edge + 17 - 91 * reach, 67)
	draw_set_transform(toe)
	draw_line(Vector2(-3,10), Vector2(95,10), Color("33192399"), 5, true)
	draw_rect(Rect2(0,-9,105,18), Color("9e3930"))
	draw_circle(Vector2.ZERO, 9, Color("dc7444"), true, -1, true)
	for x in [15,22]:
		draw_line(Vector2(x,-9), Vector2(x-3,8), Color("ffcc72"), 4, true)
	draw_line(Vector2(1,-6), Vector2(48,-6), Color("ffde9352"), 2, true)
	draw_line(Vector2(-3,7), Vector2(88,7), Color("63202a88"), 3, true)
	draw_set_transform(Vector2(edge,0))
	# The first fold lifts with the ankle. The rest keep their weight.
	var folds := [Color("26334c"),Color("354e6c"),Color("516b84"),Color("304662"),Color("18283d")]
	for i in range(ceili(size.x / 48.0)):
		var x := i * 48.0
		var y := 77.0 - (4.0 * reach if i == 0 else 0.0)
		for j in 5:
			var a := x + j * 9.6
			var b := a + 9.6
			var low := y + 3 * sin(j * TAU / 5)
			var high := y + 3 * sin((j+1) * TAU / 5)
			draw_colored_polygon(PackedVector2Array([Vector2(a+7,-2),Vector2(b+7.5,-2),
					Vector2(b+0.5,high),Vector2(a,low)]), folds[j])
			draw_line(Vector2(a,low-8),Vector2(b-3,high-8),Color("dfab66"),1.6,true)
