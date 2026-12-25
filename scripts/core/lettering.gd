extends RefCounted
## The game's lettering in one place, after the project's reference pictures: a serif for titles, a
## narrow sans for captions and key hints, and gold-edged plates for dates and places.

const Controls := preload("res://scripts/core/controls.gd")
const Serif: FontFile = preload("res://assets/fonts/CrimsonPro.ttf")
const Sans: FontFile = preload("res://assets/fonts/ArchivoNarrow.ttf")
## Has the signs that the other two lack. A browser has no fonts of its own to help out with.
const Signs: FontFile = preload("res://assets/fonts/SourceSans3.ttf")

const CREAM := Color(0.95, 0.91, 0.82)
const GOLD := Color(0.89, 0.81, 0.64)
const PLATE := Color(0.205, 0.160, 0.122, 0.95)
const PLATE_EDGE := Color(0.70, 0.59, 0.42)
const BOX := Color(0.105, 0.085, 0.070, 0.80)

## How much larger small lettering is set on the small screen of a telephone.
static var grow := 1.0
## The width of the window, in the pixels that the interface is laid out in.
static var across := 1280.0


## Measures the window. Whatever is lettered afterwards can be read, and tapped, on this screen.
static func fit_to(window: Window) -> void:
	across = window.get_visible_rect().size.x
	var unit := minf(window.size.x / 1280.0, window.size.y / 720.0) / maxf(DisplayServer.screen_get_scale(), 1.0)
	grow = clampf(0.72 / maxf(unit, 0.01), 1.0, 1.45) if Controls.hand_held() else 1.0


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
	face.variation_opentype = {"wght": weight}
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


## A key hint for the bottom right corner of the screen.
static func hint(text: String) -> Label:
	var l := label(text, sans(500), 17, Color(CREAM, 0.80), 5)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	l.offset_left = -420.0 * grow
	l.offset_top = -36.0 * grow
	l.offset_right = -16.0
	return l


## The dark rounded box behind captions and the cover's notes.
static func box(size: int) -> StyleBoxFlat:
	return box_for(grown(size))


static func box_for(size: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = BOX
	style.set_corner_radius_all(roundi(size * 0.28))
	style.content_margin_left = size * 0.50
	style.content_margin_right = size * 0.50
	style.content_margin_top = size * 0.14
	style.content_margin_bottom = size * 0.22
	return style


## A plate for a date and place, meant to stand against the left edge of what it is added to.
static func plate(text: String) -> PanelContainer:
	var box := StyleBoxFlat.new()
	box.bg_color = PLATE
	box.border_color = PLATE_EDGE
	box.set_border_width_all(2)
	box.border_width_left = 0
	box.corner_radius_top_right = 6
	box.corner_radius_bottom_right = 6
	box.shadow_color = Color(0, 0, 0, 0.30)
	box.shadow_size = 3
	box.shadow_offset = Vector2(1, 2)
	box.content_margin_left = 18.0
	box.content_margin_right = 11.0
	box.content_margin_top = 3.0
	box.content_margin_bottom = 4.0
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", box)
	p.add_child(label(text, sans(600), 17, GOLD))
	return p
