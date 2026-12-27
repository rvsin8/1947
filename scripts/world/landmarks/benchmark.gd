extends Node
## Opt-in, local-only frame intervals for six repeatable landmark views.
const Review := preload("review.gd")
const Menu := preload("res://scripts/ui/menu_kit.gd")
const WARMUP := 2.0
const SAMPLE := 6.0
const VIEWS := [
	"Dera Sahib · approach",
	"Dera Sahib · hall",
	"Badshahi · court",
	"Badshahi · hall",
	"Durgiana · bridge",
	"Durgiana · circuit"
]

var game := Review.new()
var rows := PackedStringArray()
var interrupted := false


func _ready() -> void:
	game.automated_camera = true
	add_child(game)
	game.set_physics_process(false)
	game.set_process_unhandled_input(false)
	game.set_process_input(false)
	game.touch.process_mode = Node.PROCESS_MODE_DISABLED
	game.child.process_mode = Node.PROCESS_MODE_DISABLED
	game.subtitle.hide()
	get_window().focus_exited.connect(_interrupt)
	get_viewport().size_changed.connect(_interrupt)
	run.call_deferred()


func _interrupt() -> void:
	interrupted = true


func aim(index: int, t: float) -> void:
	var camera := game.child.camera
	var origin: Vector3 = game.starts[0] - Vector3(0, 0.02, 18)
	match index:
		0:
			camera.position = origin + Vector3(5 - 5 * t, 1.4, 19 - 10 * t)
			camera.look_at(origin + Vector3.UP * 5)
		1:
			camera.position = origin + Vector3(3.6 * sin(t * PI / 2), 1.4, 3.6 * cos(t * PI / 2))
			camera.look_at(origin + Vector3.UP * 2.3)
		2:
			camera.position = Vector3(11 * t, 1.4, 91)
			camera.look_at(Vector3(0, 4, -4))
		3:
			camera.position = Vector3(24 * t, 1.4, -10.5)
			camera.look_at(Vector3(24 * t, 10, -18))
		4:
			camera.position = Vector3(1, 1.4, 63 - 42 * t)
			camera.look_at(Vector3(0, 6, 0))
		5:
			camera.position = Vector3(6.3, 1.4, 6 - 12 * t)
			camera.look_at(Vector3(0, 2, 0))


static func metrics(intervals: Array[int]) -> Vector2:
	var total := 0
	for value in intervals:
		total += value
	if total <= 0:
		return Vector2.ZERO
	var sorted := intervals.duplicate()
	sorted.sort()
	return Vector2(intervals.size() * 1e6 / total, sorted[ceili(0.95 * sorted.size()) - 1] / 1000.0)


func run() -> void:
	for index in VIEWS.size():
		if index % 2 == 0:
			game.visit(index / 2)
			game.child.process_mode = Node.PROCESS_MODE_DISABLED
			game.encounter.clock.set_to(480)
			game._light_visit()
			game.subtitle.hide()
		var samples: Array[int] = []
		interrupted = false
		game.caption.text = "Frame test   %d / 6     %s" % [index + 1, VIEWS[index]]
		aim(index, 0)
		await RenderingServer.frame_post_draw
		if index == 0 and OS.has_feature("web"):
			JavaScriptBridge.eval("if(window.gameIsReady) gameIsReady()")
		var start := Time.get_ticks_usec()
		var previous := start
		while true:
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			if interrupted:
				_report("Window changed. Run again in landscape.")
				return
			var elapsed := (now - start) * 0.000001
			if (previous - start) * 0.000001 >= WARMUP:
				samples.append(now - previous)
			previous = now
			if elapsed >= WARMUP + SAMPLE and not samples.is_empty():
				break
			aim(index, clampf((elapsed - WARMUP) / SAMPLE, 0, 1))
		var result := metrics(samples)
		var percentile := "%.1f ms" % result.y if samples.size() >= 20 else "Under 20 frames"
		var line := (
			"%s    %.1f fps    %s    (%d)" % [VIEWS[index], result.x, percentile, samples.size()]
		)
		rows.append(line)
		print(line)
	_report("Mean fps     95th percentile frame time     (frames)")


func _report(title: String) -> void:
	game.queue_free()
	game.caption.hide()
	game.subtitle.hide()
	var centre := CenterContainer.new()
	add_child(centre)
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := Menu.panel(20)
	centre.add_child(panel)
	var list := Menu.column(5)
	panel.add_child(list)
	var window := get_window()
	list.add_child(
		Menu.text(
			(
				"Landmark frame test   %d × %d   ·   %d%% 3D scale"
				% [window.size.x, window.size.y, roundi(window.scaling_3d_scale * 100)]
			),
			24
		)
	)
	list.add_child(Menu.text(title, 20))
	for row in rows:
		list.add_child(Menu.text(row, 22))
	var close := Menu.button("Return to game", _leave)
	list.add_child(close)
	close.grab_focus()


func _leave() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval(
			"history.replaceState(null, '', location.pathname + location.search); location.reload()"
		)
	else:
		get_tree().quit()
