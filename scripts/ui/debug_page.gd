extends CanvasLayer
## F10: where the story stands, who is where, and what is believed next to what is so. While it is
## open, 1 to 9 start again at any part of the story, and 0 hears everything at once.

const Facts := preload("res://scripts/story/facts.gd")
const Lettering := preload("res://scripts/core/lettering.gd")
const Story := preload("res://scripts/story/story.gd")

var game: Node  # main.gd

var _words: Label
var _next := 0.0


func _init() -> void:
	layer = 18
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.position = Vector2(16, 60)
	box.add_theme_stylebox_override("panel", Lettering.box(15))
	_words = Lettering.label("", Lettering.sans(450), 14, Lettering.CREAM)
	box.add_child(_words)
	add_child(box)


func _process(delta: float) -> void:
	_next -= delta
	if _next > 0.0 or game.story == null:
		return
	_next = 0.2
	_words.text = report()
	(_words.get_parent() as Control).reset_size()


func report() -> String:
	var s: Story = game.story
	var p: Node3D = game.player
	var out: Array[String] = []
	out.append("F10  %d fps   %d draws   %.1f M primitives" % [Engine.get_frames_per_second(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])
	out.append("Part: %s (%s)   light: %s   told in July: %s   endings seen: %s" % [s.beat, s.month, s.stage.season.look, s.told if s.told != "" else "nothing", ", ".join(s.seen) if not s.seen.is_empty() else "none"])
	out.append("Child: %.2f, %.2f, %.2f   turned %.0f°   eyes %.2f m   pace %.1f m/s" % [p.global_position.x, p.global_position.y, p.global_position.z, rad_to_deg(p.yaw), p.eye, p.pace])
	var words: Array[String] = []
	for who: String in s.doings.told:
		words.append("%s: %s → %s" % [who, s.doings.told[who]["fact"], s.doings.outcome(who) if s.doings.outcome(who) != "" else "nothing comes of it"])
	out.append("In the bundle: %s   passed on: %s   coin: %s   answer: %s" % [", ".join(s.doings.carried) if not s.doings.carried.is_empty() else "nothing", ", ".join(words) if not words.is_empty() else "nothing", s.doings.coin if s.doings.coin != "" else "–", s.doings.answer if s.doings.answer != "" else "–"])
	if not s.doings.card.is_empty():
		out.append("On the card: %s   worth: %s%s" % [s.doings.card, s.doings.card_worth(), ", claims to have seen it" if s.doings.claimed else ""])
	for t in s.talks:
		out.append("Talk %s: %s, line %d of %d, wary %.0f%%%s" % [t.title, ["waiting", "talking", "hushed", "over"][t.state], t.at_line + 1, t.lines.size(), t.alarm * 100.0, ", child listens" if t.listening else ""])
	out.append("")
	out.append("Believed (what / how / when)  →  so in July / so in August")
	for id: String in Facts.FACTS:
		var bits := s.knots.parts(id)
		var dots := ""
		for part: int in Facts.PARTS:
			dots += "●" if bits & part else "○"
		var where := "corner %d" % (s.knots.corner_of(id) + 1) if s.knots.is_tied(id) else ("in mind" if bits else "not heard")
		out.append("%s  %s: %s, from %s  →  %s / %s" % [dots, Facts.name_of(id), where, s.knots.month(id) if bits else "–", "so" if Facts.is_so(id, Facts.JULY) else "not so", "so" if Facts.is_so(id, Facts.AUGUST) else "not so"])
	out.append("")
	var here: Array[String] = []
	for role: String in s.people:
		if s.person(role).visible:
			here.append("%s (%.1f, %.1f)" % [role, s.person(role).position.x, s.person(role).position.z])
	out.append("Here: " + ", ".join(here))
	out.append("1–9: start at " + ", ".join(Story.BEATS) + "     0: hear everything")
	return "\n".join(out)


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo or get_tree().paused or game.story == null:
		return
	var key: int = event.keycode
	if key == KEY_0:
		var s: Story = game.story
		for id: String in Facts.FACTS:
			for part: int in Facts.PARTS:
				s.knots.hear(id, part, s.month)
	elif key >= KEY_1 and key < KEY_1 + Story.BEATS.size():
		game.jump_to(Story.BEATS[key - KEY_1])
	else:
		return
	get_viewport().set_input_as_handled()
