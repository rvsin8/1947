extends Control
## The child's eyelids: they close over the whole screen and open again. 0 is open, 1 is shut.

const SKIN := Color(0.045, 0.025, 0.030, 1.0)
const LASHES := Color(0.050, 0.020, 0.030, 0.45)

var closure := 0.0:
	set(value):
		closure = clampf(value, 0.0, 1.0)
		if is_node_ready():
			_draw_lids()

var _top: Polygon2D
var _bottom: Polygon2D
var _top_soft: Polygon2D
var _bottom_soft: Polygon2D
var _tween: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_soft = _part(LASHES)
	_bottom_soft = _part(LASHES)
	_top = _part(SKIN)
	_bottom = _part(SKIN)
	resized.connect(_draw_lids)
	_draw_lids()


func _part(color: Color) -> Polygon2D:
	var p := Polygon2D.new()
	p.color = color
	add_child(p)
	return p


## Closes or opens the eyes over some seconds.
func move_to(goal: float, seconds: float) -> void:
	if _tween != null:
		_tween.kill()
	if seconds <= 0.0 or not is_inside_tree():
		closure = goal
		return
	_tween = create_tween()
	_tween.tween_property(self, "closure", goal, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _draw_lids() -> void:
	var w := size.x
	var h := size.y
	var c := closure
	var shapes: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array(), PackedVector2Array(), PackedVector2Array()]
	if c > 0.001:
		# The opening is an almond: the lids meet at the sides first and at the centre last, at 1.
		for i in 4:
			var edge := 0.0 if i % 2 == 0 else h
			shapes[i].append(Vector2(0, edge))
			shapes[i].append(Vector2(w, edge))
		var steps := 32
		var soft := 26.0 * c
		for i in range(steps, -1, -1):
			var u := float(i) / steps
			var side := pow(2.0 * u - 1.0, 2.0)  # 0 at the centre, 1 at the sides.
			var y := h * 0.5 * minf(c * (1.0 + 0.6 * side), 1.0)
			shapes[0].append(Vector2(u * w, y))
			shapes[1].append(Vector2(u * w, h - y))
			shapes[2].append(Vector2(u * w, y + soft))
			shapes[3].append(Vector2(u * w, h - y - soft))
	_top.polygon = shapes[0]
	_bottom.polygon = shapes[1]
	_top_soft.polygon = shapes[2]
	_bottom_soft.polygon = shapes[3]
