extends Control
## A pause-only sketch of the fictional neighbourhood. No timetable or family tracking.
const Ways := preload("res://scripts/world/ways.gd")
const Lettering := preload("res://scripts/core/lettering.gd")
const PAPER := Color("efdcb7")
const INK := Color("322522")
const BLUE := Color("174764")
const RED := Color("a32e1a")
const NAMES := {
	"court": ["Home", Vector2(-27, -28)],
	"shop": ["Shop", Vector2(-57, -18)],
	"carts": ["Carts", Vector2(-18, -20)],
	"square": ["Square", Vector2(-52, 46)],
	"ramp_top": ["Ramp", Vector2(-68, 37)],
	"hall": ["Station", Vector2(-82, 56)],
	"platform_far": ["Platform", Vector2(-122, 4)],
}
# Walk to the customer side of the stall and the foot of the steps.
const SEARCH := {
	"tea": Vector3(-10.35, Ways.STREET, 30.95),
	"clock": Vector3(-9.1, Ways.STREET, 36.45),
}
var here := Vector3.ZERO
var facing := Vector3.FORWARD
var target := "platform"
var net := Ways.new()


func point(p: Vector3) -> Vector2:
	return Vector2((p.z + 32.0) / 95.0, (54.0 - p.x) / 97.0) * size


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	draw_rect(Rect2(Vector2(8, 8), size - Vector2(16, 16)), Color("ba9974"), false, 1.5)
	# The railway runs down the right edge of the sheet.
	for x in range(-33, 18, 2):
		draw_line(point(Vector3(x,0,54)), point(Vector3(x,0,57)), INK, 2)
	for z in [54.6, 56.4]:
		draw_line(point(Vector3(-34,0,z)), point(Vector3(18,0,z)), INK, 2)
	for pair: Array in Ways.LINKS:
		draw_line(point(Ways.at(pair[0])), point(Ways.at(pair[1])), Color("947658"), 4, true)
	var fruit := Vector3(39.5, 0, 24.35)
	var roof := Vector3(42.4, 2.88, 34.5)
	for place in [fruit, roof]:
		draw_line(point(place), point(Vector3(27, 0, place.z)), Color("947658"), 4, true)
		draw_circle(point(place), 5, INK)
	draw_string(Lettering.serif(580, 0), point(fruit) + Vector2(-90, 6), "Market", HORIZONTAL_ALIGNMENT_LEFT, -1, 23, INK)
	draw_string(Lettering.serif(580, 0), point(roof) + Vector2(12, 6), "Roof", HORIZONTAL_ALIGNMENT_LEFT, -1, 23, INK)
	var path := PackedVector2Array([point(here)])
	var start := here
	if here.x > 30.0 and here.z > 20.0 and here.z < 37.0:
		# The child can leave the neighbours’ paths for the fruit court and roof.
		# Come down by the actual stair instead of walking through the railing.
		if here.y > 0.2:
			if here.x > 39 and absf(here.z - 34.5) > 0.05:
				path.append(point(Vector3(here.x, 0, 34.5)))
			path.append(point(Vector3(32, 0, 34.5)))
			start = Ways.at("cart_road_end")
		else:
			start = Vector3(27, 0, 24.35 if here.z < 28 else 30.85)
		path.append(point(start))
	var destination: Vector3 = SEARCH[target] if target in SEARCH else Ways.at(target)
	for p: Vector3 in net.way(start, destination):
		if point(p).distance_to(path[-1]) > 0.1:
			path.append(point(p))
	if path.size() > 1:
		draw_polyline(path, BLUE, 6, true)
	var font := Lettering.serif(580, 0)
	for key: String in NAMES:
		var at := point(Ways.at(key))
		draw_circle(at, 6, INK, true, -1, true)
		var pos: Vector2 = at + NAMES[key][1]
		draw_string_outline(font, pos, NAMES[key][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 23, 5, PAPER)
		draw_string(font, pos, NAMES[key][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 23, INK)
	for key: String in SEARCH:
		var dot := point(SEARCH[key])
		var label := "Tea" if key == "tea" else "Clock"
		var offset := Vector2(-49, 29) if key == "tea" else Vector2(-52, -22)
		draw_circle(dot, 5, INK, true, -1, true)
		draw_string_outline(font, dot + offset, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 4, PAPER)
		draw_string(font, dot + offset, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, INK)
	var end := point(destination)
	draw_arc(end, 12, 0, TAU, 32, BLUE, 4, true)
	var child := point(here)
	var ahead := (point(here + facing) - child).normalized()
	var side := ahead.orthogonal() * 11
	draw_circle(child, 16, PAPER, true, -1, true)
	draw_colored_polygon(PackedVector2Array([child + ahead*17, child - ahead*10 + side, child - ahead*6, child - ahead*10 - side]), RED)
