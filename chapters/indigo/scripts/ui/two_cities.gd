extends Control
## A schematic, with no estimate of distance or position of the boundary.
const Lettering := preload("res://scripts/core/lettering.gd")
const INK := Color("302522")
const RED := Color("923522")
const BLUE := Color("193f5a")
const NAMES := [["Lahore", "ਲਾਹੌਰ", "لاہور", "Pakistan"], ["Amritsar", "ਅੰਮ੍ਰਿਤਸਰ", "امرتسر", "India"]]
const STOPS := [
	["4 March", "The Partition Museum dates the outbreak of communal violence in Amritsar to 4 March 1947. Violence broke out in Multan and Rawalpindi the next day. The June plan was still three months away."],
	["13 Aug east", "In one version of the story, a child leaves Lahore for Amritsar. The blue cloth that hung out to dry in July now holds the family’s things. The final boundary is still unpublished."],
	["13 Aug west", "At Amritsar the tailor’s daughter wants to go the other way. Her father copied the marks of her height from their doorway onto cloth. We never learn whether she reaches Lahore."],
	["17 Aug", "The boundary became public on 17 August. Lahore was in Pakistan and Amritsar in India. People fleeing violence crossed in both directions. Families were separated and trains carrying refugees came under attack."],
	["1948", "By 1948 the great wave of migration across Punjab had largely subsided. The Partition Museum describes decades of rebuilding. How long would you keep the key to a house you could no longer reach?"],
]
var stop := 0
var _ink := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = 138 * Lettering.grow
	set_process(stop in [1, 2, 3])


func _process(delta: float) -> void:
	_ink = minf(_ink + delta * 0.8, 1.0)
	queue_redraw()
	if _ink == 1.0:
		set_process(false)


func _word(face: Font, words: String, x: float, y: float, pixels: int, colour: Color) -> void:
	var pt := Lettering.grown(pixels)
	var width := face.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x
	draw_string(face, Vector2(x - width * 0.5, y * Lettering.grow), words, HORIZONTAL_ALIGNMENT_LEFT, -1, pt, colour)


func _thread(east: bool, y: float, colour: Color) -> void:
	var start := Vector2(size.x * (0.32 if east else 0.68), y * Lettering.grow)
	var finish := Vector2(size.x - start.x, start.y)
	# The girl tells us where she hopes to go. We see her only at Amritsar.
	var intended := stop == 2
	var tip := start.lerp(finish, smoothstep(0.0, 1.0, _ink) * (0.7 if intended else 1.0))
	var way := (finish - start).normalized()
	if intended:
		_word(Lettering.serif(600, 0), "?", finish.x, y + 6, 20, RED)
	else:
		draw_dashed_line(start, finish, Color(colour, 0.35), 2, 7)
	draw_circle(start, 4.0, colour)
	if start.distance_to(tip) < 12:
		return
	if intended:
		draw_dashed_line(start, tip, colour, 3, 7)
	else:
		draw_line(start, tip, colour, 3, true)
	for sign in [-1, 1]:
		draw_line(tip, tip - way * 10 + Vector2(0, sign * 7), colour, 3, true)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("f0dbb6"))
	draw_rect(Rect2(Vector2(6, 6), size - Vector2(12, 12)), Color("be9d71"), false, 1.5)
	var sans := Lettering.sans(550)
	for i in 2:
		var x := size.x * (0.17 if i == 0 else 0.83)
		var city: Array = NAMES[i]
		_word(Lettering.serif(600, 0), city[0], x, 34, 25, INK)
		_word(Lettering.GURMUKHI, city[1], x, 62, 21, BLUE)
		_word(Lettering.SHAHMUKHI, city[2], x, 91, 25, BLUE)
		if stop >= 3:
			_word(sans, city[3], x, 121, 19, RED)
	_word(sans, ["March 1947", "13 August 1947", "13 August 1947", "17 August 1947", "1948"][stop], size.x * 0.5, 34, 20, INK)
	if stop in [1, 3]:
		_thread(true, 61, BLUE)
	if stop in [2, 3]:
		_thread(false, 86, RED)
	if stop == 0:
		_word(sans, "Punjab", size.x * 0.5, 82, 24, RED)
	if stop == 4:
		_word(sans, "Two Punjabs", size.x * 0.5, 82, 21, RED)
	elif stop in [1, 2]:
		_word(sans, "East by train" if stop == 1 else "Looking west", size.x * 0.5, 119, 18, INK)
