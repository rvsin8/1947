extends TextureRect
## The same painted horizon wraps around the playable courtyard. The flock
## crosses in front of it on the director's clock, including when scrubbing.
const SKYLINE: Texture2D = preload("res://assets/textures/rooftops/lahore.webp")
const SkyShader: Shader = preload("res://shaders/skyline.gdshader")

var _sky := ShaderMaterial.new()
var _flock := Control.new()
var _seconds := 0.0
var _view := Rect2(0, 0, 1, 1)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	texture = SKYLINE
	_sky.shader = SkyShader
	material = _sky
	_flock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flock)
	_flock.draw.connect(_birds)


func show_at(seconds: float, travel: float, opacity: float) -> void:
	visible = opacity > 0.001
	modulate.a = opacity
	if not visible:
		return
	_seconds = seconds
	var shape := size.x / maxf(size.y, 1.0) / SKYLINE.get_size().aspect()
	var span := Vector2(minf(shape, 1.0), minf(1.0 / shape, 1.0)) / lerpf(1.01, 1.15, travel)
	var centre := Vector2(0.50, 0.50).lerp(Vector2(0.534, 0.55), travel)
	centre = centre.clamp(span * 0.5, Vector2.ONE - span * 0.5)
	_view = Rect2(centre - span * 0.5, span)
	_sky.set_shader_parameter("clock", seconds)
	_sky.set_shader_parameter("view", Vector4(_view.position.x, _view.position.y, span.x, span.y))
	_flock.queue_redraw()


func _birds() -> void:
	for i in 9:
		var phase := i * 2.399
		var time := _seconds - i * 0.27
		var rise := smoothstep(1.2, 6.0, time)
		if rise <= 0.0:
			continue
		var pos := Vector2(0.71 - time * 0.039 + 0.02 * cos(phase), 0.51 - rise * (0.18 + 0.032 * sin(phase)) - 0.014 * sin(time + phase))
		var body := (pos - _view.position) / _view.size * size
		var reach := size.y * (0.006 + 0.002 * cos(phase))
		var flap := sin(time * 31.0 + phase) * smoothstep(-0.5, 0.5, sin(time * 2.4 + phase))
		for side in [-1.0, 1.0]:
			var elbow := body + Vector2(side * 0.48, -0.27 + flap * 0.28) * reach
			var tip := body + Vector2(side * (1.0 - 0.2 * absf(flap)), -0.12 + flap * 0.68) * reach
			var wing := PackedVector2Array([body, elbow, tip, elbow + Vector2.DOWN * reach * 0.22, body + Vector2.DOWN * reach * 0.26])
			_flock.draw_colored_polygon(wing, Color(0.19, 0.14, 0.12, rise * 0.80))
