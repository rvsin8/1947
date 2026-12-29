extends RefCounted
## The game's lettering in one place, after the project's reference pictures: a serif for titles, a
## narrow sans for captions and key hints. What the child thinks to herself, and the heads of days and places, are in the
## serif; what others say, and what a key does, in the sans. The only ornament is a running stitch, hers.

const Controls := preload("res://scripts/core/controls.gd")
const Serif: FontFile = preload("res://assets/fonts/CrimsonPro.ttf")
const Sans: FontFile = preload("res://assets/fonts/ArchivoNarrow.ttf")
## Has the signs that the other two lack. A browser has no fonts of its own to help out with.
const Signs: FontFile = preload("res://assets/fonts/SourceSans3.ttf")

const CREAM := Color(0.95, 0.91, 0.82)
const GOLD := Color(0.89, 0.81, 0.64)
const PLATE := Color(0.205, 0.160, 0.122, 0.95)
const PLATE_EDGE := Color(0.70, 0.59, 0.42)
## Lamp-black with a little madder in it, and how far its edge runs out.
const BOX := Color(0.085, 0.058, 0.050, 0.88)
const SHADE := Color(0.085, 0.058, 0.050, 0.68)
const SOFT := 30
## The threads of the handkerchief.
const MADDER := Color(0.72, 0.20, 0.13)
const TURMERIC := Color(0.93, 0.70, 0.27)

## How much larger small lettering is set on the small screen of a telephone.
static var grow := 1.0
## The width of the window, in the pixels that the interface is laid out in.
static var across := 1280.0
## What is taken of the lower right corner, in the same pixels: whoever serves the page of a browser
## may put a sign there. Nothing that is read or tapped lies under it.
static var corner := Vector2.ZERO
## Whoever puts something into that corner belongs to this group and has a method `clear_corner`.
const IN_CORNER := "in_corner"


## Measures the window. Whatever is lettered afterwards can be read, and tapped, on this screen.
static func fit_to(window: Window, touch_layout := false) -> void:
	across = window.get_visible_rect().size.x
	var unit := minf(window.size.x / 1280.0, window.size.y / 720.0) / maxf(DisplayServer.screen_get_scale(), 1.0)
	grow = clampf(0.72 / maxf(unit, 0.01), 1.0, 1.45) if touch_layout or Controls.hand_held() else 1.0


## Asks the browser's page about the lower right corner. True if the answer has changed.
static func watch_corner(window: Window) -> bool:
	var now := Vector2.ZERO
	if Controls.in_browser:
		var parts := str(JavaScriptBridge.eval("window.cornerTaken ? cornerTaken() : ''")).split_floats(",")
		if parts.size() == 2:
			now = window.get_visible_rect().size * Vector2(parts[0], parts[1])
	if now.is_equal_approx(corner):
		return false
	corner = now
	return true


## Titles are large enough anywhere; everything else grows.
static func grown(size: int) -> int:
	return size if size > 30 else roundi(size * grow)


## A width for text that grows along, but never beyond the window.
static func wide(width: float) -> float:
	return minf(width * grow, across * 0.92)


static func serif(weight: int, spacing: int) -> FontVariation:
	return _face(Serif, weight, spacing)


static func sans(weight: int, spacing := 0) -> FontVariation:
	return _face(Sans, weight, spacing)


static func _face(base: FontFile, weight: int, spacing: int) -> FontVariation:
	var face := FontVariation.new()
	face.base_font = base
	face.fallbacks = [Signs]
	face.variation_opentype = {"weight": weight}
	face.spacing_glyph = spacing
	return face


## A label in the given face, with a soft dark edge so that it reads over any picture.
static func label(text: String, face: Font, size: int, color: Color, edge := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", face)
	l.add_theme_font_size_override("font_size", grown(size))
	l.add_theme_color_override("font_color", color)
	if edge > 0:
		l.add_theme_color_override("font_outline_color", Color(0.10, 0.07, 0.05, 0.70))
		l.add_theme_constant_override("outline_size", edge)
	return l


## The narrowest width at which a text needs no more lines than at `widest`. Its lines come out nearly
## even, and no word is left alone on the last one.
static func even_width(text: String, face: Font, size: int, widest: float) -> float:
	var set_text := TextParagraph.new()
	set_text.add_string(text, face, size)
	set_text.width = widest
	var lines := set_text.get_line_count()
	var fits := widest
	var too_narrow := widest * 0.3
	while fits - too_narrow > 2.0:
		set_text.width = (fits + too_narrow) * 0.5
		if set_text.get_line_count() > lines:
			too_narrow = set_text.width
		else:
			fits = set_text.width
	return minf(ceilf(fits) + 1.0, widest)


## A key hint for the bottom right corner of the screen, boxed so that it reads on a pale map as well.
static func hint(text: String) -> Label:
	var l := label(text, sans(500), 17, Color(CREAM, 0.90))
	l.add_theme_stylebox_override("normal", box(17))
	l.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	l.grow_vertical = Control.GROW_DIRECTION_BEGIN
	l.offset_top = -8.0
	l.offset_bottom = -8.0
	set_aside(l)
	return l


## Puts a key hint into the corner, or beside what is there already.
static func set_aside(l: Label) -> void:
	# No wider than its words: it grows to the left.
	l.offset_right = -16.0 - corner.x
	l.offset_left = l.offset_right


## The dark behind captions and hints: no box, but a shade without an edge, as if the picture itself were a little
## deeper there. On a white wall at noon it still leaves cream letters with six times the light of what is behind them.
static func box(size: int) -> StyleBox:
	return box_for(grown(size))


static func box_for(size: int) -> StyleBox:
	var style := StyleBoxTexture.new()
	style.texture = _shade()
	style.set_texture_margin_all(SOFT)
	style.set_expand_margin_all(SOFT * 0.62)
	style.modulate_color = SHADE
	style.content_margin_left = size * 0.50
	style.content_margin_right = size * 0.50
	style.content_margin_top = size * 0.14
	style.content_margin_bottom = size * 0.22
	return style


static var _soft: ImageTexture

## A square that is full in the middle and goes to nothing over SOFT pixels, quickly at first.
static func _shade() -> ImageTexture:
	if _soft == null:
		var side := SOFT * 2 + 4
		var image := Image.create(side, side, false, Image.FORMAT_RGBA8)
		for y in side:
			for x in side:
				var d := Vector2(maxf(SOFT - x - 0.5, maxf(x + 0.5 - side + SOFT, 0.0)), maxf(SOFT - y - 0.5, maxf(y + 0.5 - side + SOFT, 0.0))).length() / SOFT
				image.set_pixel(x, y, Color(1, 1, 1, (1.0 - smoothstep(0.0, 1.0, d))))
		_soft = ImageTexture.create_from_image(image)
	return _soft


## Date and place, set like the head of a letter: the day small, the place large under it. `text` is "PLACE · DAY".
static func plate(text: String) -> VBoxContainer:
	var parts := text.split("·")
	var day := _as_written(parts[-1].strip_edges())
	var place := _as_written("·".join(parts.slice(0, -1)).strip_edges())
	var head := VBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", -6)
	var under := box_for(22) as StyleBoxTexture
	under.modulate_color = Color(SHADE, 0.42)
	head.draw.connect(func() -> void: head.draw_style_box(under, Rect2(Vector2(-10, 0), head.size + Vector2(20, 0))))
	head.add_child(_shadowed(label(day, serif(480, 0), 24, CREAM)))
	if place != "":
		head.add_child(_shadowed(label(place, serif(420, 0), 50, CREAM)))
	return head


static func _shadowed(l: Label) -> Label:
	l.add_theme_color_override("font_shadow_color", Color(0.06, 0.04, 0.03, 0.50))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.add_theme_constant_override("shadow_outline_size", 3)
	return l


## The script has places and days in capitals. AM and PM stay so.
static func _as_written(words: String) -> String:
	var out := PackedStringArray()
	for word in words.split(" "):
		out.append(word if word in ["AM", "PM", "–", "-"] or word == "" or not word.left(1).to_upper() == word.left(1) or word != word.to_upper() else word.left(1) + word.substr(1).to_lower())
	return " ".join(out)
