extends Control
## The four marks retain the spacing between taps after the sound has faded.
var _places: Array[float] = []
var _pulse := [0.0, 0.0, 0.0, 0.0]
var _count := 0
var _ink: Color


func prepare(pattern: Array, colour: Color) -> void:
	_ink = colour
	custom_minimum_size = Vector2(150, 42)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var seconds := 0.0
	for gap: float in pattern:
		seconds += gap
		_places.append(seconds)
	for i in 4:
		# A minimum gutter separates even two taps only a tenth of a second apart.
		_places[i] = 0.25 * i / 3.0 + 0.75 * _places[i] / seconds
	set_process(false)


func strike() -> void:
	_pulse[_count] = 1.0
	_count += 1
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	var moving := false
	for i in _count:
		_pulse[i] = maxf(0.0, _pulse[i] - delta * 2.4)
		moving = moving or _pulse[i] > 0.0
	queue_redraw()
	set_process(moving)


func _draw() -> void:
	var y := size.y * 0.5
	draw_line(Vector2(16, y), Vector2(size.x - 16, y), Color(_ink, 0.28), 1.5, true)
	for i in _count:
		var at := Vector2(16 + (size.x - 32) * _places[i], y)
		draw_circle(at, 5.5, _ink, true, -1, true)
		var pulse: float = _pulse[i]
		if pulse > 0.0:
			draw_circle(at, 18.0 - 10 * pulse, Color(_ink, pulse), false, 2.0, true)
