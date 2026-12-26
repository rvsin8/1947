extends Control
## The gap after the last wheel beat is the part the grandparent remembers.
const GAPS := [0.40, 0.16, 0.34, 0.18, 0.44, 0.26]
const RECOIL := 0.08
const RIM := Color("f7dfb6")
var strikes := 0
var knocked := false
var _swing := 0.0
var _ring := 0.0


func begin(sound: Callable) -> void:
	name = "MugTrain"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = 98
	var play := create_tween()
	for i in GAPS.size():
		var side := -1.0 if i % 2 == 0 else 1.0
		var remaining: float = GAPS[i] - (RECOIL if i > 0 else 0.0)
		var travel := minf(0.14, remaining)
		if remaining > travel:
			play.tween_interval(remaining - travel)
		play.tween_method(_move, 0.0, side, travel).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		play.tween_callback(_hit.bind(sound))
		play.tween_method(_move, side, 0.0, RECOIL).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	play.tween_interval(0.95 - RECOIL)
	play.tween_callback(func() -> void:
		knocked = true
		_ring = 1.0
		sound.call("knock")
		queue_redraw())


func _move(value: float) -> void:
	_swing = value
	queue_redraw()


func _hit(sound: Callable) -> void:
	strikes += 1
	_ring = 1.0
	sound.call("cup_tap")
	queue_redraw()


func _process(delta: float) -> void:
	if _ring > 0.0:
		_ring = maxf(0.0, _ring - delta * (1.6 if knocked else 5.0))
		queue_redraw()


func _draw() -> void:
	var unit := minf(1.0, size.x / 286.0)
	draw_set_transform(size * 0.5, 0.0, Vector2.ONE * unit)
	for side: int in [-1, 1]:
		var c := Vector2(side * 48, -4)
		var glaze := Color("74a5b4") if side < 0 else Color("d98159")
		draw_circle(c + Vector2(2, 5), 32, Color(0, 0, 0, 0.32), true, -1, true)
		draw_circle(c + Vector2(side * 32, 0), 10, glaze, false, 6, true)
		draw_circle(c, 31, glaze, true, -1, true)
		draw_circle(c, 27, RIM, true, -1, true)
		draw_circle(c, 24, Color("47291e"), true, -1, true)
		draw_circle(c + Vector2(0, 2), 21, Color("ad663a"), true, -1, true)
		draw_arc(c, 18, 3.52, 4.63, 18, RIM, 1.6, true)
		if not knocked and _ring > 0 and side == (1 if strikes % 2 == 0 else -1):
			draw_circle(c, 17 - 13 * _ring, Color(RIM, _ring), false, 2, true)
	var bowl := Vector2(10 * _swing, -4)
	draw_line(Vector2(0, 40), bowl, Color("a8b2b6"), 4, true)
	draw_circle(Vector2(0, 40), 3.5, RIM, true, -1, true)
	draw_set_transform(size * 0.5 + bowl * unit, _swing * 0.22, Vector2(unit, 1.48 * unit))
	draw_circle(Vector2.ZERO, 7, Color("c8d3d6"), true, -1, true)
	draw_circle(Vector2(1, 0), 5, Color("758792"), true, -1, true)
	if knocked:
		draw_set_transform(size * 0.5, 0, Vector2.ONE * unit)
		for i in 3:
			var ray := Vector2.RIGHT.rotated((i - 1) * 0.52)
			draw_line(Vector2(98, -4) + ray * 8, Vector2(98, -4) + ray * (18 + _ring * 14), RIM, 3, true)
