extends PanelContainer
## A page in the granddaughter's school notebook. Clip the already shaped line
## from its leading edge so joined letters retain their final forms as ink appears.
const Lettering := preload("res://scripts/core/lettering.gd")
const INK := Color("27334a")
const RULE := Color("a9a490")
const LINES := [["ਘਰ", "ਅਸੀਂ ਘਰ ਆ ਗਏ ਆਂ।"], ["گھر", "اسیں گھر آ گئے آں۔"]]
var _word := -1
var _strokes: Array[Label] = []
var _frames: Array[Control] = []
var _progress := [0.0, 0.0]


func compose(width: float, shown: int, fresh: int, word := -1) -> void:
	_word = word
	name = "Notebook"
	var sheet := StyleBoxFlat.new()
	sheet.bg_color = Color("f1dfb9")
	sheet.set_content_margin_all(12)
	sheet.set_corner_radius_all(3)
	add_theme_stylebox_override("panel", sheet)
	var rows := VBoxContainer.new()
	add_child(rows)
	for i in 2:
		var header := Lettering.label(["Gurmukhi    ·    left to right", "Shahmukhi    ·    right to left"][i], Lettering.sans(540), 15, INK)
		header.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		rows.add_child(header)
		var frame := Control.new()
		frame.clip_contents = true
		rows.add_child(frame)
		_frames.append(frame)
		var face: Font = Lettering.GURMUKHI if i == 0 else Lettering.SHAHMUKHI
		var words: String = LINES[i][1] if shown == 3 else LINES[i][0]
		var writing := Lettering.label(words, face, 33 if i == 0 else 38, INK)
		writing.language = "pa_Guru" if i == 0 else "pa_Arab"
		writing.text_direction = Control.TEXT_DIRECTION_LTR if i == 0 else Control.TEXT_DIRECTION_RTL
		writing.name = "Gurmukhi" if i == 0 else "Shahmukhi"
		var clip := Control.new()
		clip.clip_contents = true
		frame.add_child(clip)
		if _word >= 0:
			var mark := ColorRect.new()
			mark.name = "Word"
			mark.color = Color("f2bb62")
			mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			clip.add_child(mark)
		clip.add_child(writing)
		_strokes.append(writing)
		var extent := writing.get_combined_minimum_size()
		writing.size = extent
		frame.custom_minimum_size = Vector2(width - 24, maxf(extent.y, 52.0 if i == 0 else 78.0))
		frame.resized.connect(_fit.bind(i))
		# Font shaping can finish after the container's initial layout.
		writing.resized.connect(_fit.bind(i), CONNECT_DEFERRED)
		_fit.call_deferred(i)
		var rule := ColorRect.new()
		rule.color = RULE
		rule.custom_minimum_size.y = 1
		rows.add_child(rule)
		if (shown & (1 << i)) != 0:
			if _word < 0 and (i == fresh or shown == 3):
				var tween := create_tween()
				tween.tween_interval(0.15 + (i * 0.55 if shown == 3 else 0.0))
				tween.tween_method(_ink.bind(i), 0.0, 1.0, 1.15 if shown == 3 else 0.65)
			else:
				_progress[i] = 1.0
		_fit(i)


func _ink(amount: float, i: int) -> void:
	_progress[i] = amount
	_fit(i)


func _fit(i: int) -> void:
	var writing := _strokes[i]
	var frame := _frames[i]
	writing.size = writing.get_combined_minimum_size()
	var width := writing.size.x
	writing.visible = _progress[i] > 0
	if not writing.visible:
		return
	var shown := width * float(_progress[i])
	# Reveal whole shaped text through a moving clip, never by reversing code points.
	var edge := 0.0 if i == 0 else frame.size.x - shown
	var clip := writing.get_parent() as Control
	clip.size = Vector2(shown, frame.size.y)
	clip.position.x = edge
	writing.position.x = 0.0 if i == 0 else shown - width

	if _word >= 0:
		# Use glyph clusters from the shaped label, including vowel marks and
		# right-to-left placement. Never split a joined word into small labels.
		var first := 0 if _word == 0 else writing.text.find(" ") + 1
		var last := writing.text.find(" ", first)
		var bounds := writing.get_character_bounds(first)
		for pos in range(first + 1, last):
			bounds = bounds.merge(writing.get_character_bounds(pos))
		var mark := clip.get_node("Word") as ColorRect
		mark.position = Vector2(bounds.position.x - 2, 0)
		mark.size = Vector2(bounds.size.x + 4, writing.size.y)
