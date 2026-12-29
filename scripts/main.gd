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
var _mouse_tip_shown := false
var _corner_seen := 0.0
var _closing := false
var _intro_held_for_rotation := false
var _turn_seen := false
var world_ready := false
var _web_frames: JavaScriptObject


func _ready() -> void:
	# This node goes on while the tree is paused, so that Esc also ends a pause.
	process_mode = Node.PROCESS_MODE_ALWAYS
	if Controls.in_browser:
		_web_frames = JavaScriptBridge.get_interface("courtyardFrames")
		if _web_frames != null:
			RenderingServer.frame_post_draw.connect(_frame_submitted)
	Controls.register()
	if Controls.hand_held():
		Controls.pad = Controls.TOUCH
	Settings.load_all()
	Settings.apply(get_window())
	Lettering.fit_to(get_window())
	get_window().size_changed.connect(func() -> void:
		if Controls.in_browser:
			Settings.apply_render_scale(get_window())
			_check_phone_cover.call_deferred()
		Lettering.fit_to(get_window())
		_watch_corner())
	if (Controls.in_browser and JavaScriptBridge.eval("location.hash === '#landmark-test'")) or "--landmark-test" in OS.get_cmdline_user_args():
		add_child(preload("res://scripts/world/landmarks/benchmark.gd").new())
		return
	# From here on this node closes the window itself, after the story is kept. See _close_game().
	get_tree().auto_accept_quit = Controls.in_browser
	get_viewport().disable_3d = true
	_show_cover()
	stage = _playing(LahoreStage.new(), "Stage")
	stage.process_mode = Node.PROCESS_MODE_DISABLED
	var pieces := stage.tasks()
	cover.stitch(0.0)
	for i in pieces.size():
		await get_tree().process_frame
		if _closing:
			return
		# The previous stitch has had a frame to draw. Let the web page
		# show the cover, but keep input locked until the menu is ready.
		if _web_frames != null and i > 0:
			_web_frames.stitch(i, pieces.size() + 1)
		pieces[i].call()
		cover.stitch(float(i+1)/(pieces.size()+1))
	stage.process_mode = Node.PROCESS_MODE_PAUSABLE
	_build_world()
	world_ready = true
	cover.stitch(1.0)
	if Controls.in_browser:
		# The page keeps its own picture up until there is something to see.
		await RenderingServer.frame_post_draw
		JavaScriptBridge.eval("if (window.gameIsReady) gameIsReady();")


# ---------------------------------------------------------------- from hand to hand

func _show_cover() -> void:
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
	var kept := SaveGame.read(Story.playable)
	cover.can_continue = Text.PARTS.has(kept.get("beat", ""))
	if cover.can_continue:
		cover.kept_words = _where(kept)
		if SaveGame.recovered:
			cover.kept_words = "Recovered  ·  " + cover.kept_words
	else:
		cover.unreadable = SaveGame.has_files()
	cover.begun.connect(_begin)
	cover.morning.connect(_begin_morning)
	cover.places.connect(_visit)
	cover.continued.connect(_go_on)
	cover.quitted.connect(_close_game)
	_cover_layer.add_child(cover)


## The HTML portrait cover hides the whole game. Read its actual visibility so
## the phone rule lives in one place even when Safari changes its toolbars.
func _check_phone_cover() -> void:
	if _web_frames == null:
		return
	_turn_seen = _web_frames.phoneCover()
	_set_phone_cover(_turn_seen)


func _set_phone_cover(covered: bool) -> void:
	if covered:
		if touch != null:
			touch.let_go()
		if at == PLAY:
			# Checkpoint exactly like Pause. Only the player can choose Go on.
			_pause()
		elif at == INTRO and not get_tree().paused:
			_intro_held_for_rotation = true
			get_tree().paused = true
	elif _intro_held_for_rotation:
		_intro_held_for_rotation = false
		if at == INTRO and not _closing:
			get_tree().paused = false


func _watch_corner() -> void:
	_corner_seen = 0.0
	if Lettering.watch_corner(get_window()):
		get_tree().call_group(Lettering.IN_CORNER, "clear_corner")


## Where a kept story stands, in words.
func _where(kept: Dictionary) -> String:
	if kept["beat"] in ["passage","crossing","after"]:
		return Text.PARTS[kept.beat]
	if kept["beat"] in ["errand_out","errand_back"] and kept.get("shops") is Dictionary:
		var afternoon := Story.ShopHour.new()
		afternoon.read(kept.shops)
		return Text.PARTS[kept.beat]+"   ·   "+afternoon.time_on_clock()
	var morning: bool = kept["beat"] == "train"
	if morning and kept.get("hour") is Dictionary:
		var minute: Variant = kept.hour.get("minute")
		if (minute is float or minute is int) and is_finite(minute) and minute >= 420 and minute <= 520:
			return Text.PARTS.train + "   ·   " + Text.morning_time(minute)
	var seen: Variant = kept.get("mornings" if morning else "seen", [])
	var all: Array = MorningText.ALL_ENDS if morning else Text.ENDINGS.keys()
	var ways := 0
	if seen is Array:
		for e: String in all:
			ways += 1 if e in seen else 0
	var words: String = Text.PARTS[kept["beat"]]
	return words if ways == 0 else "%s, %d of %d ways seen" % [words, ways, all.size()]


func _close_cover() -> void:
	if _cover_layer != null:
		_cover_layer.queue_free()
	_cover_layer = null
	cover = null


## The world, the child and the family at home. The intro is laid over it.
func _build_world() -> void:
	if audio == null:
		audio = _playing(ProceduralAudio.new(), "Audio")
		sounds = _playing(SpotSounds.new(), "SpotSounds")
		player = _playing(Player.new(), "Child")
		ink = InkOutline.new()
		player.camera.add_child(ink)
		frame_watch = _playing(FrameWatch.new(), "FrameWatch")
		frame_watch.set_process(false)
		frame_watch.made_lighter.connect(func() -> void:
			# An automatic adjustment is allowed during a conversation
			# or an insert. Only give the tip during free movement.
			if _wants_mouse() and player.can_move and not story.speaking and hud.hint_text.is_empty() and hud.prompt_text.is_empty():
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
	intro.sister = story.person("sister")
	intro.finished.connect(func() -> void: _play("radio"))
	_playing(intro, "IntroDirector")
	intro.prepare()
	# The new figures have never been tried in a browser and would take it past what it can draw at one go
	# (`world` in tests/checks.gd). OpenGL keeps the figures it was tested with.
	if not Settings.on_opengl():
		add_child(load("res://scripts/cast/company.gd").new())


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
	_start_anew()
	at = INTRO
	if DisplayServer.get_name() != "headless" and not Controls.touching():
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	frame_watch.set_process(true)
	intro.start()
	if Controls.in_browser:
		_check_phone_cover()


## The morning of the train can be played by itself, as often as somebody likes.
func _begin_morning() -> void:
	_start_anew()
	_play("train")


## A new story, but the ways that it has already gone stay known.
func _start_anew() -> void:
	var before := SaveGame.read(Story.playable)
	_close_cover()
	story.recall_endings(before.get("seen", []))
	story.recall_mornings(before.get("mornings", []))


func _go_on() -> void:
	var data := SaveGame.read(Story.playable)
	_close_cover()
	if story.restore(data):
		_play(story.beat)
	else:
		# The record may have changed while the menu was open. Do not
		# overwrite it with the opening scene on a request to continue.
		_show_cover()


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
	# Continue and The morning train can finish fading after a rotation.
	if Controls.in_browser:
		_check_phone_cover()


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


## A visit has its own time. The save on the cover stays in place.
func _visit() -> void:
	if _closing:
		return
	_closing = true
	if is_instance_valid(audio):
		audio.quiet()
		await get_tree().create_timer(.14,true,false,true).timeout
	get_tree().auto_accept_quit = true
	get_tree().change_scene_to_file("res://scenes/landmark_review.tscn")


func touch_active() -> bool:
	touch.watch_only = hud != null and hud.at_counter
	return _wants_mouse()


func touch_cloth() -> bool:
	return story != null and story.knots_given()


func touch_prompt() -> bool:
	if hud==null or hud.prompt_text=="" or story==null:
		return false
	if player.can_look:
		return true
	if story.beat=="crossing" and is_instance_valid(story.crossing):
		return story.journey.paper.phase=="place"
	if story.beat=="train" and is_instance_valid(story.morning):
		return story.morning.watching or (story.morning.printers and story.morning.printers.phase=="place")
	return false


# ---------------------------------------------------------------- pausing and the F keys

## The child looks about with the mouse now, or would.
func _wants_mouse() -> bool:
	return at == PLAY and pause == null and story != null and not story.choosing() and not story.reading()


## A browser gives the mouse back by itself when Esc is pressed, without a word about the key, and it
## hands the mouse over only on a click.
func _frame_submitted() -> void:
	if not get_viewport().disable_3d:
		_web_frames.submitted()


func _process(delta: float) -> void:
	if _web_frames != null:
		# Observe the DOM cover independently of GPU fences and window signals.
		var covered: bool = _web_frames.phoneCover()
		if covered != _turn_seen:
			_turn_seen = covered
			_set_phone_cover(covered)
		RenderingServer.render_loop_enabled = _web_frames.ready()
	if Controls.in_browser:
		_corner_seen += delta
		if _corner_seen > 1.0:
			_watch_corner()
	if not Controls.in_browser or Controls.pad != "" or Controls.hand_held() or not _wants_mouse():
		_mouse_held = false
		_mouse_missing = 0.0
		_mouse_tip_shown = false
		return
	var held := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if _mouse_held and not held:
		_mouse_held = false
		_pause()
		return
	_mouse_held = held
	_mouse_missing = 0.0 if held else _mouse_missing + delta
	if held:
		if _mouse_tip_shown and hud.hint_text == Text.HINTS["click"]:
			hud.drop_hint()
		_mouse_tip_shown = false
	elif _mouse_missing > 0.6 and not _mouse_tip_shown and hud.hint_text.is_empty() and not story.speaking:
		# Keep the line free for the family. A keyboard player never has to click.
		_mouse_tip_shown = true
		hud.hint(Text.HINTS["click"], 4.0)


func _pause() -> void:
	if pause != null or at != PLAY:
		return
	story.checkpoint()
	get_tree().paused = true
	Controls.hold_mouse(false)
	hud.show_play(false)
	pause = PauseMenu.new()
	pause.recent = hud.recent.duplicate()
	pause.save_ok = story.save_ok
	pause.name = "Pause"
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
	hud.refresh()
	ink.visible = Settings.ink


## The mixer retains playbacks for one more audio buffer when they cease.
## Close the save first, stop mixing and let that buffer finish.
func _close_game() -> void:
	if _closing:
		return
	_closing = true
	if at == PLAY and story != null:
		story.checkpoint()
	get_tree().paused = true
	Controls.hold_mouse(false)
	if is_instance_valid(audio):
		audio.quiet()
	if is_instance_valid(sounds):
		for sound in sounds.get_children():
			if sound is AudioStreamPlayer or sound is AudioStreamPlayer3D:
				sound.stop()
	await get_tree().create_timer(0.14,true,false,true).timeout
	get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if not Controls.in_browser:
			_close_game()
		elif story != null and at == PLAY:
			story.checkpoint()
		return
	# Whoever looks at another window should not find the story further on afterwards.
	var left := what == NOTIFICATION_APPLICATION_FOCUS_OUT or (Controls.in_browser and what == NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	if left and at == PLAY and DisplayServer.get_name() != "headless":
		_pause()


func _input(event: InputEvent) -> void:
	Controls.notice(event)
	if Controls.in_browser and event is InputEventMouseButton and event.pressed and not Controls.touching() and _wants_mouse():
		Controls.hold_mouse(true, true)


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
	elif OS.is_debug_build() and event.is_action_pressed("month") and pause == null:
		story.preview_other_month()
	elif OS.is_debug_build() and event.is_action_pressed("debug"):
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
	var knots := story.knots.to_save()
	var doings := story.doings.to_save()
	_new_story()
	story.knots.from_save(knots)
	story.doings.from_save(doings)
	story.recall_endings(seen)
	story.recall_mornings(mornings)
	_play(beat)


func _exit_tree() -> void:
	if _web_frames != null:
		RenderingServer.frame_post_draw.disconnect(_frame_submitted)
		_web_frames.clear()
		RenderingServer.render_loop_enabled = true
