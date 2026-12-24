extends Node
## Starts the game and hands it on: the cover with its menu, the intro, the story, and the cover again.

const Controls := preload("res://scripts/core/controls.gd")
const CoverScreen := preload("res://scripts/intro/cover_screen.gd")
const DebugPage := preload("res://scripts/ui/debug_page.gd")
const FrameWatch := preload("res://scripts/core/frame_watch.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const InkOutline := preload("res://scripts/ui/ink_outline.gd")
const IntroDirector := preload("res://scripts/intro/intro_director.gd")
const LahoreStage := preload("res://scripts/world/lahore_stage.gd")
const PauseMenu := preload("res://scripts/ui/pause_menu.gd")
const Player := preload("res://scripts/world/player.gd")
const ProceduralAudio := preload("res://scripts/audio/procedural_audio.gd")
const SaveGame := preload("res://scripts/core/save_game.gd")
const Settings := preload("res://scripts/core/settings.gd")
const SpotSounds := preload("res://scripts/audio/spot_sounds.gd")
const Story := preload("res://scripts/story/story.gd")
const Text := preload("res://scripts/story/script_text.gd")

enum { COVER, INTRO, PLAY }

var at := COVER
var cover: CoverScreen
var intro: IntroDirector
var stage: LahoreStage
var audio: ProceduralAudio
var sounds: SpotSounds
var player: Player
var hud: Hud
var story: Story
var pause: PauseMenu
var ink: InkOutline
var debug: DebugPage
var frame_watch: FrameWatch

var _cover_layer: CanvasLayer


func _ready() -> void:
	# This node goes on while the tree is paused, so that Esc also ends a pause.
	process_mode = Node.PROCESS_MODE_ALWAYS
	Controls.register()
	Settings.load_all()
	Settings.apply(get_window())
	_show_cover()
	# Built now, while the cover is still black, so that the intro starts without a pause.
	_build_world()


# ---------------------------------------------------------------- from hand to hand

func _show_cover() -> void:
	at = COVER
	_hold_mouse(false)
	if frame_watch != null:
		frame_watch.set_process(false)
	_cover_layer = CanvasLayer.new()
	_cover_layer.name = "CoverLayer"
	_cover_layer.layer = 10
	add_child(_cover_layer)
	cover = CoverScreen.new()
	cover.name = "Cover"
	var kept := SaveGame.read()
	cover.can_continue = Text.PARTS.has(kept.get("beat", ""))
	if cover.can_continue:
		cover.kept_words = _where(kept)
	cover.begun.connect(_begin)
	cover.continued.connect(_go_on)
	cover.quitted.connect(func() -> void: get_tree().quit())
	_cover_layer.add_child(cover)


## Where a kept story stands, in words.
func _where(kept: Dictionary) -> String:
	var seen: Variant = kept.get("seen", [])
	var ways := 0
	if seen is Array:
		for e: String in Text.ENDINGS:
			ways += 1 if e in seen else 0
	var words: String = Text.PARTS[kept["beat"]]
	return words if ways == 0 else "%s, %d of %d ways seen" % [words, ways, Text.ENDINGS.size()]


func _close_cover() -> void:
	if _cover_layer != null:
		_cover_layer.queue_free()
	_cover_layer = null
	cover = null


## The world, the child and the family at home. The intro is laid over it.
func _build_world() -> void:
	if stage == null:
		stage = _playing(LahoreStage.new(), "Stage")
		stage.build()
		audio = _playing(ProceduralAudio.new(), "Audio")
		sounds = _playing(SpotSounds.new(), "SpotSounds")
		player = _playing(Player.new(), "Child")
		ink = InkOutline.new()
		player.camera.add_child(ink)
		frame_watch = _playing(FrameWatch.new(), "FrameWatch")
		frame_watch.set_process(false)
		frame_watch.made_lighter.connect(func() -> void:
			if at == PLAY and hud.hint_text == "":
				hud.hint(Text.HINTS["lighter"], 9.0))
	_new_story()
	story.arrange("radio")
	intro = IntroDirector.new()
	intro.stage = stage
	intro.audio = audio
	intro.finished.connect(func() -> void: _play("radio"))
	_playing(intro, "IntroDirector")
	intro.prepare()


## Adds something that stands still while the game is paused.
func _playing(node: Node, title: String) -> Node:
	node.name = title
	node.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(node)
	return node


func _new_story() -> void:
	_drop_story()
	hud = _playing(Hud.new(), "Hud")
	hud.visible = false
	story = _playing(Story.new(), "Story")
	story.setup(stage, player, hud, audio, sounds)
	story.finished.connect(_leave)


func _drop_story() -> void:
	if story != null:
		remove_child(story)
		story.queue_free()
		story = null
	if hud != null:
		remove_child(hud)
		hud.queue_free()
		hud = null


func _begin() -> void:
	# A new story, but the ways already taken through the night stay known.
	var before := SaveGame.read()
	_close_cover()
	story.recall_endings(before.get("seen", []))
	at = INTRO
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	frame_watch.set_process(true)
	intro.start()


func _go_on() -> void:
	var data := SaveGame.read()
	_close_cover()
	if story.restore(data):
		_play(story.beat)
	else:
		_play("radio")


func _play(from: String) -> void:
	at = PLAY
	if intro != null:
		intro.queue_free()
		intro = null
	get_viewport().disable_3d = false
	player.camera.make_current()
	ink.visible = Settings.ink
	hud.visible = true
	_hold_mouse(true)
	frame_watch.set_process(true)
	story.play(from)


## Back to the cover: from the pause, or after the last page.
func _leave() -> void:
	_resume()
	if debug != null:
		debug.queue_free()
		debug = null
	ink.visible = false
	_drop_story()
	_show_cover()
	_build_world()


# ---------------------------------------------------------------- pausing and the F keys

func _hold_mouse(on: bool) -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE


func _pause() -> void:
	if pause != null or at != PLAY:
		return
	get_tree().paused = true
	_hold_mouse(false)
	hud.show_play(false)
	pause = PauseMenu.new()
	pause.name = "Pause"
	pause.resumed.connect(func() -> void:
		_resume()
		_hold_mouse(story.kerchief == null and not story.reading()))
	pause.left.connect(_leave)
	pause.settings_changed.connect(_on_settings)
	add_child(pause)


func _resume() -> void:
	if pause == null:
		return
	pause.queue_free()
	pause = null
	hud.show_play(true)
	get_tree().paused = false


func _on_settings() -> void:
	hud.refresh()
	ink.visible = Settings.ink


func _notification(what: int) -> void:
	# Whoever looks at another window should not find the story further on afterwards.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and at == PLAY and DisplayServer.get_name() != "headless":
		_pause()


func _input(event: InputEvent) -> void:
	Controls.notice(event)


func _unhandled_input(event: InputEvent) -> void:
	if at != PLAY:
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_pause()
	elif event.is_action_pressed("ink"):
		Settings.ink = not Settings.ink
		Settings.save_all()
		ink.visible = Settings.ink
	elif event.is_action_pressed("month") and pause == null:
		story.preview_other_month()
	elif event.is_action_pressed("debug"):
		if debug != null:
			debug.queue_free()
			debug = null
			return
		debug = DebugPage.new()
		debug.name = "Debug"
		debug.game = self
		add_child(debug)


## For the F10 page and for tests: starts again at any part of the story.
func jump_to(beat: String) -> void:
	var seen := story.seen.duplicate()
	var knots := story.knots.to_save()
	_new_story()
	story.knots.from_save(knots)
	story.recall_endings(seen)
	_play(beat)
