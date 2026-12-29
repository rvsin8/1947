extends Control
## The running stitch of the handkerchief, as a line on the screen. Under what the child has in mind it lies sewn; while a
## key is held down it is being sewn, stitch by stitch, and what is still to come shows as needle holes.

const Lettering := preload("res://scripts/core/lettering.gd")

const LONG := 11.0
const GAP := 6.0

var thread := Lettering.TURMERIC
## 0..1, how much of the line is sewn.
var sewn := 1.0:
	set(value):
		if not is_equal_approx(value, sewn):
			sewn = value
			queue_redraw()


func _init(colour := Lettering.TURMERIC) -> void:
	thread = colour
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = 4.0
	resized.connect(queue_redraw)


func _draw() -> void:
	var step := LONG + GAP
	var many := maxi(roundi((size.x + GAP) / step), 1)
	step = (size.x + GAP) / many
	for i in many:
		# No two stitches of a child are alike: a little long, a little low.
		var chance := fposmod(sin(i * 12.9898 + 4.1) * 43758.5453, 1.0)
		var from := Vector2(i * step + chance * 1.6, size.y * 0.5 + (chance - 0.5) * 1.3)
		var to := Vector2(from.x + step - GAP + chance * 1.2 - 0.6, size.y * 0.5 + (0.5 - fposmod(chance * 7.0, 1.0)) * 1.3)
		var share := clampf(sewn * many - i, 0.0, 1.0)
		if share < 1.0:
			# Short strokes, not draw_circle: under Vulkan that has a frame drawn even while drawing is switched off.
			for hole: Vector2 in [from, to]:
				draw_line(hole - Vector2(0.9, 0), hole + Vector2(0.9, 0), Color(Lettering.CREAM, 0.45), 1.8, true)
		if share > 0.0:
			draw_line(from + Vector2(0, 1.2), from.lerp(to, share) + Vector2(0, 1.2), Color(0.05, 0.02, 0.01, 0.5), 2.4, true)
			draw_line(from, from.lerp(to, share), thread, 2.4, true)
