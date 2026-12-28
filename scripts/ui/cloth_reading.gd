extends RefCounted
## The words Kiran could say to her father. Listening to a source
## and hearing the report itself are independent events.
const Facts := preload("res://scripts/story/facts.gd")
const Knots := preload("res://scripts/story/handkerchief.gd")
const Lettering := preload("res://scripts/core/lettering.gd")
const Caption := preload("res://scripts/core/caption_display.gd")
const MenuKit := preload("res://scripts/ui/menu_kit.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Pa := Caption.Punjabi
const FAINT := Color(Lettering.CREAM, .72)
const PART := {Facts.Part.WHAT: "What", Facts.Part.CAUSE: "How", Facts.Part.TIME: "When"}

var _faces: Array[FontVariation] = []
var _english := Lettering.sans(500)


func _init() -> void:
	for i in 3:
		_faces.append(Pa.typeface(i))


func write(page: VBoxContainer, knots: Knots, id: String, width: float, room: float) -> void:
	var script := Settings.punjabi
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 10)
	var title := MenuKit.title(Facts.name_of(id, knots.parts(id)), 31)
	var source := MenuKit.text(Facts.FACTS[id].who, 17, 0, FAINT)
	source.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	source.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	heading.add_child(title)
	heading.add_child(source)
	page.add_child(heading)
	if heading.get_combined_minimum_size().x > width:
		heading.remove_child(source)
		source.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		page.add_child(source)
	var labels: Array[Label] = []
	var words: Array[String] = []
	var inset := 55.0 * Lettering.grow
	for part: int in Facts.PARTS:
		var known := knots.knows(id, part)
		var row := HBoxContainer.new()
		row.name = PART[part]
		row.add_theme_constant_override("separation", 8)
		var tag := MenuKit.text(PART[part], 17, 0, Lettering.GOLD)
		tag.custom_minimum_size.x = inset
		tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(tag)
		var pair := MenuKit.column(0)
		row.add_child(pair)
		page.add_child(row)
		var heard := Facts.words(id,part,knots.month(id)) if known else "I did not hear that."
		if known and script < 3 and Pa.LINES.has(heard):
			var other := Lettering.label("", _faces[script], 20, Lettering.GOLD)
			other.name = "Punjabi"
			other.language = ["pa_Guru","pa_Arab","pa_Latn"][script]
			other.text_direction = Control.TEXT_DIRECTION_RTL if script == 1 else Control.TEXT_DIRECTION_LTR
			pair.add_child(other)
			labels.append(other)
			words.append(Pa.LINES[heard][script])
		var en := Lettering.label("", _english, 20, Lettering.CREAM if known else FAINT)
		pair.add_child(en)
		labels.append(en)
		words.append(heard)
	var pt := roundi(22.0 * Lettering.grow * clampf(Settings.text_size, 1., 1.22))
	var inner := width - inset - 13.
	while true:
		for n in labels.size():
			var label := labels[n]
			var face := label.get_theme_font("font")
			label.add_theme_font_size_override("font_size", pt)
			label.text = Caption.broken_lines(words[n],face,pt,inner)
		var need := page.get_combined_minimum_size()
		if pt <= 18 or need.y <= room and need.x <= width + 1.:
			break
		pt -= 1
