extends Control
## The child recalls one place at a time. No mark from a later discovery
## belongs in an earlier image, even after returning to the bench.
const INK := Color("344458")
const BRICK := Color("963e2e")
const BLUE := Color("44729a")
const PAPER := Color("f3dfb6")
var place := "bars"


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(210, 156)


func _line(points: Array, color := INK, weight := 2.0) -> void:
	draw_polyline(PackedVector2Array(points), color, weight, true)


func _draw() -> void:
	draw_set_transform(size * 0.5, -0.035, Vector2.ONE * minf(size.x / 210, size.y / 156))
	draw_rect(Rect2(-95, -67, 194, 140), Color("281916"))
	draw_rect(Rect2(-98, -71, 196, 140), PAPER)
	for i in range(-52, 65, 16):
		draw_line(Vector2(-98, i), Vector2(98, i), Color("405b7629"), 1.0)
	draw_line(Vector2(-80, -71), Vector2(-80, 69), Color("ab50335a"), 1.5)
	match place:
		"jars":
			for side in [-1, 1]:
				draw_set_transform(size * 0.5 + Vector2(side * 33, 0), -0.03)
				var body := PackedVector2Array()
				for i in 33:
					var a := -1.13 + 5.40 * i / 32.0
					body.append(Vector2(29 * cos(a), 6 + 33 * sin(a)))
				draw_colored_polygon(body, Color("c38559"))
				draw_polyline(body, INK, 2, true)
				_line([Vector2(-12,-23), Vector2(-13,-34), Vector2(13,-34), Vector2(12,-23)])
				draw_line(Vector2(-17,-35), Vector2(17,-35), INK, 5)
				_line([Vector2(-19,3),Vector2(-18,10),Vector2(-13,18)], PAPER, 3)
				_line([Vector2(-29,-2),Vector2(0,1),Vector2(29,-2)], BRICK)
		"bench", "pocket":
			var shirt := PackedVector2Array([Vector2(-15,-44),Vector2(-40,-37),Vector2(-65,-8),Vector2(-46,5),Vector2(-34,-9),Vector2(-37,43),Vector2(37,43),Vector2(34,-9),Vector2(46,5),Vector2(65,-8),Vector2(40,-37),Vector2(15,-44),Vector2(0,-31),Vector2(-15,-44)])
			draw_colored_polygon(shirt, BLUE)
			draw_polyline(shirt, INK, 2, true)
			draw_dashed_line(Vector2(0,-30),Vector2(0,42),PAPER,1.5,4)
			_line([Vector2(6,-18),Vector2(29,-18),Vector2(28,4),Vector2(17,10),Vector2(6,4),Vector2(6,-18)])
			if place == "pocket":
				draw_colored_polygon(PackedVector2Array([Vector2(17,-15),Vector2(17,-3),Vector2(26,-3)]), PAPER)
				_line([Vector2(10,0),Vector2(14,4),Vector2(22,4),Vector2(26,0)], Color("ffb29b"), 3)
		_:
			draw_line(Vector2(-82,45), Vector2(82,45), INK, 2)
			for x in [-54,-34,34,54]:
				draw_circle(Vector2(x,35),10,INK)
				draw_circle(Vector2(x,35),4,PAPER)
			draw_rect(Rect2(-72,-33,144,62), BRICK)
			_line([Vector2(-77,-32),Vector2(-69,-40),Vector2(69,-40),Vector2(77,-32)],INK,6)
			draw_line(Vector2(-75,27), Vector2(75,27), INK, 6)
			draw_line(Vector2(-72,12), Vector2(72,12), PAPER, 3)
			for x in [-59,-26,7,40]:
				draw_rect(Rect2(x,-24,24,27),PAPER)
				draw_rect(Rect2(x,-24,24,27),INK,false,2)
				for y in [-15,-6]:
					draw_line(Vector2(x,y),Vector2(x+24,y), INK, 2)
