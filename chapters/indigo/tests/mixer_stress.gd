extends SceneTree
## godot --headless --fixed-fps 60 --script res://tests/mixer_stress.gd
## Exercise fast positional updates with a real mixer thread and no physics world.
const Game := preload("res://scripts/main.gd")
const FRAMES := 3600
const COUNT := 48
var voices: Array[AudioStreamPlayer3D] = []
var samples := PackedInt64Array()
var frame := 0
var advanced := false
var pending: Array[WeakRef] = []
var deadline := 0


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	var camera := Camera3D.new()
	root.add_child(camera)
	for i in COUNT:
		var voice := AudioStreamPlayer3D.new()
		voice.stream = load("res://assets/sounds/low.res")
		voice.volume_db = -42.0
		root.add_child(voice)
		voice.play()
		voices.append(voice)
	process_frame.connect(_advance)


func _advance() -> void:
	var before := Time.get_ticks_usec()
	Game.sync_mixer()
	if frame < FRAMES:
		samples.append(Time.get_ticks_usec() - before)
	frame += 1
	if frame <= FRAMES:
		if not advanced and voices[0].get_playback_position() > 0.0:
			advanced = true
		for i in COUNT:
			var voice := voices[i]
			voice.position = Vector3(sin(frame * 0.06 + i) * 3.0, 0, -2)
			if not voice.playing:
				voice.play()
		return
	if frame == FRAMES + 1:
		for voice in voices:
			if voice.has_stream_playback():
				pending.append(weakref(voice.get_stream_playback()))
			voice.stop()
			voice.queue_free()
		voices.clear()
		deadline = Time.get_ticks_msec() + 1000
		return
	if pending.any(func(ref: WeakRef) -> bool: return ref.get_ref() != null):
		if Time.get_ticks_msec() >= deadline:
			push_error("Mixer retained stopped playbacks")
			quit(1)
		return
	if frame > FRAMES + 2:
		if not advanced:
			push_error("The mixer did not play any frames")
			quit(1)
			return
		samples.sort()
		print("%d voices, %d moving frames. Mixer sync microseconds p50 %d, p99 %d, worst %d" % [
			COUNT, FRAMES, samples[samples.size() / 2], samples[int(samples.size() * 0.99)], samples[-1]])
		quit()
