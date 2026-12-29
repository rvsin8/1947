extends "res://tests/run_tests.gd"
## Exercise the native mixer with a moving listener, pauses and a live
## scene exit. Run at both --fixed-fps 60 and --max-fps 60 with --headless.

class ObservedSounds extends "res://scripts/audio/spot_sounds.gd":
	var handoffs := 0
	var while_paused := 0

	func _sync_mixer() -> void:
		super._sync_mixer()
		handoffs += 1
		if get_tree().paused:
			while_paused += 1


func _run() -> void:
	await process_frame
	var listener := Camera3D.new()
	root.add_child(listener)
	listener.make_current()
	var baseline := process_frame.get_connections().size()
	for cycle in 4:
		var sounds := ObservedSounds.new()
		root.add_child(sounds)
		var deadline := Time.get_ticks_msec() + 60_000
		while not sounds.is_ready() and Time.get_ticks_msec() < deadline:
			await process_frame
		if not check(sounds.is_ready(), "the native sound bank is ready"):
			sounds.free()
			break
		check(not sounds.is_processing(), "bank generation finished")
		var start := sounds.handoffs
		var peak := -200.0
		var pending: Array[WeakRef] = []
		for tick in 96:
			# Alternate short bursts with gaps longer than the old 4.25 ms cutoff.
			if tick % 6 == 0:
				OS.delay_msec(8)
			listener.position.x = 2.0 * sin(tick * 0.14)
			if tick % 5 == 0:
				sounds.step(Vector3(0, 0, -2), true)
			if tick % 12 == 0:
				sounds.play("handbell", Vector3(1, 0, -3), -12.0)
			if tick == 32:
				paused = true
			if tick == 40:
				paused = false
			await process_frame
			peak = maxf(peak, AudioServer.get_bus_peak_volume_left_db(0, 0))
		same(sounds.handoffs - start, 96, "one mixer handoff on every frame")
		same(sounds.while_paused, 8, "the pause did not stop the handoffs")
		check(peak > -70.0, "moving sources reached the master bus")
		for player: AudioStreamPlayer3D in sounds.get_children():
			if player.has_stream_playback():
				pending.append(weakref(player.get_stream_playback()))
		check(not pending.is_empty(), "exit with active playbacks")
		if cycle % 2 == 0:
			var before_exit := sounds.handoffs
			root.remove_child(sounds)
			same(sounds.handoffs - before_exit, 1, "final handoff as the players leave")
			same(process_frame.get_connections().size(), baseline, "detached from this tree")
			root.add_child(sounds)
			await process_frame
			same(sounds.handoffs - before_exit, 2, "resumed on re-entry")
		sounds.queue_free()
		await process_frame
		same(process_frame.get_connections().size(), baseline, "no frame callback left after exit")
		deadline = Time.get_ticks_msec() + 2000
		while pending.any(_retained) and Time.get_ticks_msec() < deadline:
			await process_frame
		check(not pending.any(_retained), "the mixer let go of each playback")
		note("Cycle %d: peak %.1f dB, %d active at exit" % [cycle + 1, peak, pending.size()])
	listener.free()
	_report()


func _retained(playback: WeakRef) -> bool:
	return playback.get_ref() != null
