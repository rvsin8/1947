extends CanvasLayer
## What is drawn over the world while playing: captions, the child's aim, key hints, what has just
## been heard, the plate with date and place, and the eyelids.

const CaptionDisplay := preload("res://scripts/core/caption_display.gd")
const Controls := preload("res://scripts/core/controls.gd")
const Eyelids := preload("res://scripts/core/eyelids.gd")
const Facts := preload("res://scripts/story/facts.gd")
const Lettering := preload("res://scripts/core/lettering.gd")
const RunningStitch := preload("res://scripts/ui/running_stitch.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Text := preload("res://scripts/story/script_text.gd")
const TouchControls := preload("res://scripts/ui/touch_controls.gd")
const PaintPost: Shader = preload("res://shaders/paint_post.gdshader")

const FADE := 0.35
const RECENT_LIMIT := 24

var captions: CaptionDisplay
var lids: Eyelids
## The line on screen, for tests and for the debug page.
var spoken := ""
var original := ""
## The last captions actually shown in this play session. An overheard
## voice we could not make out is never copied here, even while paused.
var recent: Array[Array] = []
var _pending := false
var _speaker := ""
var aim_text := ""
var hands_busy := false
var hint_text := ""
var prompt_text := ""
var heard_text := ""

var _screen: Control
var _post: ShaderMaterial
var _aim: Label
var _aim_box: PanelContainer
var _hint: PanelContainer
var _hint_label: Label
var _prompt: PanelContainer
var _prompt_label: Label
var _bar: RunningStitch
var _seam: RunningStitch
var _dot: Panel
var _heard: VBoxContainer
var _plate_home: Control
var _plate: Control
var _spoken_left := 0.0
var _spoken_for := 0.0
var _aim_fresh := 0.0
var _hint_left := 0.0
var _heard_left := 0.0
var _plate_age := -1.0
var _hold := 0.0
var _below_hands := false
var _knocking := false
var _attention := 0.0
var _shade := -1.0
var _laid: Dictionary = {}
var _pad := ""
var at_counter := false
var _doll := false


func _init() -> void:
	layer = 4


func _ready() -> void:
	_screen = _full(Control.new())
	add_child(_screen)
	var paint := _full(ColorRect.new()) as ColorRect
	paint.name = "PaintPost"
	_post = ShaderMaterial.new()
	_post.shader = PaintPost
	_post.set_shader_parameter("vignette", 0.16)
	_post.set_shader_parameter("grain", 0.012)
	paint.material = _post
	_screen.add_child(paint)

	_dot = Panel.new()
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var round_dot := StyleBoxFlat.new()
	round_dot.bg_color = Color(0.1,0.045,0.013,0.17)
	round_dot.border_color = Color(Lettering.CREAM, 0.78)
	round_dot.set_border_width_all(1)
	round_dot.set_corner_radius_all(4)
	_dot.add_theme_stylebox_override("panel", round_dot)
	_dot.custom_minimum_size = Vector2(8, 8)
	_dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_screen.add_child(_dot)

	_aim_box = PanelContainer.new()
	_aim_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aim_box.add_theme_stylebox_override("panel", Lettering.box(20))
	_aim_box.position = Vector2(16, 14)
	_aim_box.position = Vector2(26, 20)
	var thought := VBoxContainer.new()
	thought.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thought.add_theme_constant_override("separation", 1)
	_aim = Lettering.label("", Lettering.serif(540, 0), 24, Lettering.CREAM)
	_seam = RunningStitch.new(Lettering.MADDER.lightened(0.12))
	thought.add_child(_aim)
	thought.add_child(_seam)
	_aim_box.add_child(thought)
	_screen.add_child(_aim_box)

	_hint = _note(19)
	_hint_label = _hint.get_child(0)
	_prompt = _note(22)
	_prompt_label = _prompt.get_child(0)
	_bar = RunningStitch.new()
	_screen.add_child(_bar)

	_heard = VBoxContainer.new()
	_heard.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heard.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_heard.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_heard.offset_right = -16
	_heard.offset_top = 14
	_screen.add_child(_heard)

	_plate_home = _full(Control.new())
	_screen.add_child(_plate_home)

	captions = CaptionDisplay.new()
	captions.name = "Captions"
	captions.font_size = roundi(27 * Settings.text_size)
	_screen.add_child(captions)

	lids = Eyelids.new()
	lids.name = "Eyelids"
	_screen.add_child(lids)
	for box: Control in [_aim_box, _hint, _prompt, _bar, _dot]:
		box.visible = false
	_make_room()
	get_window().size_changed.connect(refresh)
	add_to_group(Lettering.IN_CORNER)


func clear_corner() -> void:
	_make_room()


func _full(c: Control) -> Control:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _note(font_size: int) -> PanelContainer:
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel", Lettering.box(font_size))
	box.add_child(Lettering.label("", Lettering.sans(500), font_size, Lettering.CREAM))
	_screen.add_child(box)
	return box


## The thumbs lie on the lower corners of the screen, and a button in the upper right one.
func _make_room() -> void:
	var taken := TouchControls.taken() if Controls.touching() else Vector2.ZERO
	captions.offset_left = 0.0 if at_counter else taken.x
	captions.offset_right = 0.0 if at_counter or _doll else -taken.y
	captions.anchor_right = 0.59 if at_counter else (0.63 if _doll else 1.0)
	captions.room = 0.98 if Controls.touching() else 0.86
	_write_prompt()
	_heard.offset_right = -16.0 - (84.0 * Lettering.grow if Controls.touching() else 0.0)


## The last close-up leaves a patch of wall above the keepsakes, to the
## left of the sister. The thumb controls are hidden during this shot.
func beside_cup(on: bool) -> void:
	at_counter = on
	captions.gap = 0.51 if on else CaptionDisplay.DEFAULT_GAP
	_make_room()


## Keep the thumb controls active while carrying her sister’s doll.
func beside_doll(on: bool) -> void:
	_doll = on
	_make_room()


## Shows or hides everything but the eyelids, for example under the pause menu.
func show_play(on: bool) -> void:
	for box: Control in [_aim_box, _hint, _prompt, _bar, _dot, _heard, _plate_home, captions]:
		box.modulate.a = 1.0 if on else 0.0


# ---------------------------------------------------------------- lines and hints

## One spoken line. `who` may be empty for the child's own thoughts.
func say(who: String, text: String, seconds: float) -> void:
	original = text
	_pending = true
	_speaker = who
	spoken = text if who == "" else "%s: “%s”" % [who, text]
	_spoken_for = seconds
	_spoken_left = seconds


## Somebody is talking, but it cannot be made out.
func murmur(seconds: float) -> void:
	if _spoken_left <= 0.1 or spoken == "( voices )":
		original = ""
		spoken = "( voices )"
		_spoken_for = seconds
		_spoken_left = seconds


func hush() -> void:
	_spoken_left = 0.0
	spoken = ""


func aim(text: String) -> void:
	if text == aim_text:
		return
	aim_text = text
	_aim.text = text
	_aim_box.reset_size()
	_aim_box.visible = text != ""
	_aim_fresh = 7.0


## Brings the aim back to full strength, for example when the handkerchief is opened.
func remind() -> void:
	_aim_fresh = 4.0


func hint(text: String, seconds := 9.0) -> void:
	hint_text = text
	_say_hint()
	_hint_left = seconds


func _say_hint() -> void:
	if Settings.tap_listen and hint_text == Text.HINTS["listen"]:
		_hint_label.text = Controls.words("Press E to listen. Press again to stop.")
	else:
		_hint_label.text = Controls.words(hint_text)


func drop_hint() -> void:
	_hint_left = minf(_hint_left, FADE)


## Once the child has found her sister, make room for the exchange.
## Retain warnings, and fade the location from its present opacity.
func at_the_counter() -> void:
	aim("")
	if hint_text in [Text.HINTS["walk"], Text.HINTS["click"]]:
		drop_hint()
	if _plate_age >= 0.0 and is_instance_valid(_plate):
		_plate_age = maxf(_plate_age, 6.0 + maxf(0.0, 0.8 - _plate_age))


## What E does here. `hold` 0..1 shows how far a held key has got; below 0, it is only pressed.
func prompt(text: String, hold := -1.0, below_hands := false, at_door := false) -> void:
	_knocking = at_door
	_hold = hold
	_below_hands = below_hands
	if text != prompt_text:
		prompt_text = text
		_write_prompt()


## A long instruction must leave the same space for both thumbs as a caption.
func _write_prompt() -> void:
	var words := Controls.words(prompt_text)
	if Controls.touching() and not words.is_empty():
		var padding := _prompt.get_theme_stylebox("panel").get_minimum_size().x
		var width := _screen.size.x + captions.offset_right - captions.offset_left - padding - 4.0
		words = CaptionDisplay.broken_lines(words, _prompt_label.get_theme_font("font"), _prompt_label.get_theme_font_size("font_size"), width)
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.text = words


## Something was heard: its name, and which of its three parts are known.
func show_heard(id: String, parts: int, renewed := false) -> void:
	for old in _heard.get_children():
		old.queue_free()
	heard_text = Facts.name_of(id, parts)
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel", Lettering.box(20))
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", -2)
	row.add_child(Lettering.label(("Heard again: " if renewed else "Heard: ") + heard_text, Lettering.sans(560), 20, Lettering.GOLD))
	var words := ""
	for part: int in Facts.PARTS:
		words += ("●  " if parts & part else "○  ") + str(Facts.PART_NAMES[part]).to_lower() + "     "
	row.add_child(Lettering.label(words.strip_edges(), Lettering.sans(480), 16, Lettering.CREAM))
	box.add_child(row)
	_heard.add_child(box)
	_heard_left = 6.0


func plate(text: String) -> void:
	for old in _plate_home.get_children():
		old.queue_free()
	_plate = Lettering.plate(text)
	_plate.position = Vector2(32.0, 78.0 * Lettering.grow)
	_plate.modulate.a = 0.0
	_plate_home.add_child(_plate)
	_plate_age = 0.0


## 0..1: how closely the child is listening. The edges of the view darken.
func attend(amount: float) -> void:
	_attention = amount
	# Once the child can hear them, let the instruction to approach recede.
	var guide := 1.0 - smoothstep(0.04, 0.91, amount) if aim_text == Text.AIMS.whisper else 1.0
	_aim_box.self_modulate.a = guide
	_aim.self_modulate.a = guide


func _process(delta: float) -> void:
	_spoken_left = maxf(_spoken_left - delta, 0.0)
	var a := minf(_spoken_left / FADE, 1.0) * minf((_spoken_for - _spoken_left) / 0.18 + 0.15, 1.0)
	captions.show_caption(spoken if _spoken_left > 0.0 else "", a, original if _spoken_left > 0.0 else "")
	if _pending:
		_pending = false
		if original != "" and captions.is_visible_in_tree() and captions.alpha > 0.0:
			recent.append([_speaker, original])
			if recent.size() > RECENT_LIMIT:
				recent.pop_front()
	if _spoken_left <= 0.0:
		spoken = ""

	# A new thought is sewn under once, and then lies there quietly.
	_aim_fresh = maxf(_aim_fresh - delta, 0.0)
	_seam.sewn = 1.0 if Settings.steady_view else smoothstep(0.0, 1.3, 7.0 - _aim_fresh)
	_aim.modulate.a = lerpf(_aim.modulate.a, 1.0 if _aim_fresh > 0.0 else 0.88, minf(delta * 3.0, 1.0))

	if _pad != Controls.pad:
		_pad = Controls.pad
		_make_room()
		_say_hint()
	_hint_left = maxf(_hint_left - delta, 0.0)
	# At her door the next action replaces both directions. Keep the
	# remaining time on the hint so a child who turns away can find it.
	_hint.visible = _hint_left > 0.0 and not (_knocking and hint_text == Text.HINTS.knock)
	_hint.modulate.a = minf(_hint_left / FADE, 1.0)
	if _hint_left <= 0.0:
		hint_text = ""
	_centre(_hint, 96.0)

	_prompt.visible = prompt_text != ""
	var by_hand := aim_text == Text.AIMS.path_hand and _prompt.visible
	_dot.visible = _prompt.visible and not hands_busy and not by_hand
	var replaced := by_hand or (_knocking and aim_text == Text.AIMS.path_door)
	_aim_box.visible = aim_text != "" and not hands_busy and not replaced
	_centre(_prompt, _screen.size.y * (.845 if hands_busy or _below_hands else .65), captions.free_height() - 10.0)
	_bar.visible = _prompt.visible and _hold >= 0.0
	_bar.size = Vector2(maxf(_prompt.size.x - 16.0, 0.0), 4.0)
	_bar.sewn = clampf(_hold, 0.0, 1.0)
	_bar.position = _prompt.position + Vector2(8.0, _prompt.size.y - 1.0)

	_heard_left = maxf(_heard_left - delta, 0.0)
	_heard.visible = _heard_left > 0.0
	_heard.modulate.a = minf(_heard_left / FADE, 1.0)
	if _heard_left <= 0.0:
		heard_text = ""

	if _plate_age >= 0.0 and is_instance_valid(_plate):
		_plate_age += delta
		var out := smoothstep(0.0, 0.8, _plate_age) * (1.0 - smoothstep(6.0, 6.8, _plate_age))
		_plate.modulate.a = out
		_plate.position.y = maxf(78.0 * Lettering.grow, _aim_box.position.y + _aim_box.size.y + 16.0 if _aim_box.visible else 0.0)
		if _plate_age > 7.0:
			_plate_age = -1.0
			_plate.queue_free()
	if not is_equal_approx(_shade, _attention):
		_shade = _attention
		_post.set_shader_parameter("vignette", lerpf(0.16, 0.52, _attention))


## Lays a box out anew only when its words or the window have changed: this is costly.
func _centre(box: PanelContainer, y: float, bottom := INF) -> void:
	var taken := TouchControls.taken() if box == _prompt and Controls.touching() else Vector2.ZERO
	var now := [(box.get_child(0) as Label).text, _screen.size, y, bottom, taken]
	if _laid.get(box) == now:
		return
	_laid[box] = now
	box.reset_size()
	var x := (_screen.size.x - box.size.x) * 0.5
	if taken != Vector2.ZERO:
		x = clampf(x, taken.x, _screen.size.x - taken.y - box.size.x)
		bottom = minf(bottom, _screen.size.y - 8.0)
	box.position = Vector2(x, minf(y, bottom - box.size.y)).round()


## The caption size follows the settings.
func refresh() -> void:
	_say_hint()
	_make_room()
	captions.set_size_now(roundi(27 * Settings.text_size))
