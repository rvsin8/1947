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
const Lettering := preload("res://scripts/core/lettering.gd")
const MorningText := preload("res://scripts/story/morning_text.gd")
const PauseMenu := preload("res://scripts/ui/pause_menu.gd")
const Player := preload("res://scripts/world/player.gd")
const ProceduralAudio := preload("res://scripts/audio/procedural_audio.gd")
const SaveGame := preload("res://scripts/core/save_game.gd")
const Settings := preload("res://scripts/core/settings.gd")
const SpotSounds := preload("res://scripts/audio/spot_sounds.gd")
const Story := preload("res://scripts/story/story.gd")
const Text := preload("res://scripts/story/script_text.gd")
const TouchControls := preload("res://scripts/ui/touch_controls.gd")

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
var touch: TouchControls

var _cover_layer: CanvasLayer
var _mouse_held := false
var _mouse_missing := 0.0
var _hint_before := ""
var _closing := false
var _was_simulating := false
var _corner_seen := 0.0
# Keep the browser callback alive until the game leaves the tree.
var _visibility_callback: JavaScriptObject


func _ready() -> void:
	# This node goes on while the tree is paused, so that Esc also ends a pause.
	process_mode = Node.PROCESS_MODE_ALWAYS
	# This world contains one scripted CharacterBody3D and static obstacles.
	# Jolt sweeps and ray casts read their transforms directly, even without
	# a dynamics step. Revisit before adding rigid bodies, areas or joints.
	var space := get_viewport().world_3d.space
	_was_simulating = PhysicsServer3D.space_is_active(space)
	PhysicsServer3D.space_set_active(space, false)
	Controls.register()
	if not Controls.in_browser and get_tree().current_scene == self:
		get_tree().auto_accept_quit = false
		get_window().close_requested.connect(_quit)
	if Controls.hand_held():
		Controls.pad = Controls.TOUCH
	Settings.load_all()
	Settings.apply(get_window())
	Lettering.fit_to(get_window())
	get_window().size_changed.connect(func() -> void:
		Lettering.fit_to(get_window())
		_watch_corner())
	_show_cover()
	# Built now, while the cover is still black, so that the intro starts without a pause.
	_build_world()
	if Controls.in_browser:
		_visibility_callback = JavaScriptBridge.create_callback(_visibility_changed)
		JavaScriptBridge.get_interface("document").addEventListener("visibilitychange", _visibility_callback)
		# The page keeps its own picture up until there is something to see.
		await RenderingServer.frame_post_draw
		JavaScriptBridge.eval("if (window.gameIsReady) gameIsReady();")


# ---------------------------------------------------------------- from hand to hand

func _show_cover(invitation := "") -> void:
	at = COVER
	Controls.hold_mouse(false)
	if frame_watch != null:
		frame_watch.set_process(false)
	_cover_layer = CanvasLayer.new()
	_cover_layer.name = "CoverLayer"
	_cover_layer.layer = 10
	add_child(_cover_layer)
	cover = CoverScreen.new()
	cover.name = "Cover"
	cover.invitation = invitation
	var kept := SaveGame.read()
	cover.can_continue = Text.PARTS.has(kept.get("beat", ""))
	if cover.can_continue:
		cover.kept_words = _where(kept) if SaveGame.retry() else "Unsaved · This session only"
		if kept.get("last_crossing") is Dictionary:
			cover.crossing = kept.last_crossing
	cover.begun.connect(_begin)
	cover.morning.connect(_begin_morning)
	cover.continued.connect(_go_on)
	cover.quitted.connect(_quit)
	cover.knocked.connect(func(sound: String) -> void: sounds.play(sound))
	_cover_layer.add_child(cover)


func _quit() -> void:
	if _closing:
		return
	_closing = true
	if at == PLAY:
		story.checkpoint_if_free()
	SaveGame.retry()
	await audio.drain(sounds.stop_for_exit())
	get_tree().quit()


func _watch_corner() -> void:
	_corner_seen = 0.0
	if Lettering.watch_corner(get_window()):
		get_tree().call_group(Lettering.IN_CORNER, "clear_corner")


## Where a kept story stands, in words.
func _where(kept: Dictionary) -> String:
	var arrived: bool = kept.get("hour") is Dictionary and kept.hour.has("arrival")
	var words: String = "Amritsar" if arrived else Text.PARTS[kept["beat"]]
	if SaveGame.recovered:
		return "Recovered · " + words
	if arrived:
		return words
	var morning: bool = kept["beat"] == "train"
	var seen: Variant = kept.get("mornings" if morning else "seen", [])
	var all: Array = MorningText.ALL_ENDS if morning else Text.ENDINGS.keys()
	var ways := 0
	if seen is Array:
		for e: String in all:
			ways += 1 if e in seen else 0
	return words if ways == 0 else "%s, %d of %d ways seen" % [words, ways, all.size()]


## The cover, call and station loading narration are entirely 2D.
## Leave input, sound and story ticks running while the 3D world is hidden.
func _step_player(active: bool) -> void:
	player.set_physics_process(active)


func _exit_tree() -> void:
	if _visibility_callback != null:
		JavaScriptBridge.get_interface("document").removeEventListener("visibilitychange", _visibility_callback)
		_visibility_callback = null
	PhysicsServer3D.space_set_active(get_viewport().world_3d.space, _was_simulating)


func _close_cover() -> void:
	_step_player(true)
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
		touch = TouchControls.new()
		touch.name = "Touch"
		touch.game = self
		add_child(touch)
	_new_story()
	story.arrange("radio")
	intro = IntroDirector.new()
	intro.stage = stage
	intro.audio = audio
	intro.finished.connect(func() -> void: _play("radio"))
	_playing(intro, "IntroDirector")
	intro.prepare()
	_step_player(false)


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
	story.player_steps.connect(_step_player)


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
	_start_anew()
	at = INTRO
	if DisplayServer.get_name() != "headless" and not Controls.touching():
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	frame_watch.set_process(true)
	intro.start()


## The morning of the train can be played by itself, as often as somebody likes.
func _begin_morning() -> void:
	_start_anew()
	_play("train")


## A new story, but the ways that it has already gone stay known.
func _start_anew() -> void:
	var before := SaveGame.read()
	_close_cover()
	story.recall_endings(before.get("seen", []))
	story.recall_mornings(before.get("mornings", []))
	story.recall_crossing(before.get("last_crossing"))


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
	Controls.hold_mouse(true)
	frame_watch.set_process(true)
	story.play(from)


## Back to the cover: from the pause, or after the last page.
func _leave() -> void:
	_resume()
	if debug != null:
		debug.queue_free()
		debug = null
	ink.visible = false
	var invitation := story.call_after
	_drop_story()
	_show_cover(invitation)
	_build_world()


# ---------------------------------------------------------------- pausing and the F keys

## The child looks about with the mouse now, or would.
func _wants_mouse() -> bool:
	return at == PLAY and pause == null and story != null and not story.choosing() and not story.reading()


## Godot 4.8 AudioServer::_cleanup_lists retires old spatial bus details
## after one more frame. A fast frame can overtake a preempted mixer
## between loading and copying those details in _mix_step. Let any
## in-flight native mix finish before the next cleanup. Never hold
## this lock across game logic, callbacks, allocations or an await.
static func sync_mixer() -> void:
	AudioServer.lock()
	AudioServer.unlock()


## A browser gives the mouse back by itself when Esc is pressed, without a word about the key, and it
## hands the mouse over only on a click.
func _process(delta: float) -> void:
	if not Controls.in_browser:
		sync_mixer()
	else:
		_corner_seen += delta
		if _corner_seen > 1.0:
			_watch_corner()
	if not Controls.in_browser or Controls.pad != "" or Controls.hand_held() or not _wants_mouse():
		_mouse_held = false
		_mouse_missing = 0.0
		return
	var held := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if _mouse_held and not held:
		_mouse_held = false
		_pause()
		return
	_mouse_held = held
	_mouse_missing = 0.0 if held else _mouse_missing + delta
	if _mouse_missing > 0.6:
		if hud.hint_text != Text.HINTS["click"]:
			_hint_before = hud.hint_text
		hud.hint(Text.HINTS["click"], 0.8)
	elif held and _hint_before != "":
		hud.hint(_hint_before)
		_hint_before = ""


func _pause() -> void:
	if pause != null or at != PLAY:
		return
	story.checkpoint_if_free()
	get_tree().paused = true
	if touch != null and touch.shown():
		touch.let_go()
	Controls.hold_mouse(false)
	hud.show_play(false)
	pause = PauseMenu.new()
	pause.name = "Pause"
	pause.recent = story.recent
	pause.chapter = story.beat
	if story.morning != null and is_instance_valid(story.morning.arrival) and story.morning.arrival_result == "":
		pause.notes = story.morning.platform_notes()
		pause.report = story.morning.report_words()
	if story.morning != null and story.morning.clock.going and player.can_move and (
			story.morning.how == "" or story.morning.search_route != ""):
		if story.morning.how == "":
			pause.times = story.morning.train_notes()
		if story.morning.search_route != "":
			pause.map_start = story.morning.search_route
		# A message is a request. Never consult the household's live positions.
		pause.left_message = story.morning.home.message_at >= 0
		var now := int(story.morning.clock.minute)
		pause.sighting_age = story.knots.sighting_age(now)
		pause.parcel_age = story.knots.sighting_age(now, "blue_parcel")
		pause.map_position = player.global_position
		pause.map_facing = -player.camera.global_basis.z
	pause.temporary = not SaveGame.retry()
	pause.resumed.connect(func() -> void:
		_resume()
		Controls.hold_mouse(_wants_mouse()))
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
	if hud.hint_text in [Text.HINTS.listen, Text.HINTS.listen_low]:
		hud.hint_text = Text.HINTS.listen_low if Settings.listen_low else Text.HINTS.listen
	hud.refresh()
	ink.visible = Settings.ink


## The tab may be hidden without a window blur. Wait for an explicit
## Resume even if the browser restores focus immediately afterwards.
func _visibility_changed(events: Array) -> void:
	if events[0].target.hidden:
		_pause()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_pause()
		return
	# Whoever looks at another window should not find the story further on afterwards.
	var left := what == NOTIFICATION_APPLICATION_FOCUS_OUT or (Controls.in_browser and what == NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	if left and at == PLAY and DisplayServer.get_name() != "headless":
		_pause()


func _input(event: InputEvent) -> void:
	Controls.notice(event)
	if Controls.in_browser and event is InputEventMouseButton and event.pressed and not Controls.touching() and _wants_mouse():
		Controls.hold_mouse(true)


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
	var mornings := story.mornings.duplicate()
	var crossing := story.last_crossing.duplicate()
	var knots := story.knots.to_save()
	var doings := story.doings.to_save()
	_new_story()
	story.knots.from_save(knots)
	story.doings.from_save(doings)
	story.recall_endings(seen)
	story.recall_mornings(mornings)
	story.recall_crossing(crossing)
	_play(beat)
