extends "res://tests/crossing/light.gd"
## Run the independent lighting fixture repeatedly in one process.
## godot --headless --verbose --fixed-fps 60 --script res://tools/lighting_soak.gd
## Audio retires in real time even under a fixed simulation clock. Inspect the
## process log after exit as well as the orphan and resource counts below.

var cycles := 0


func _run() -> void:
	var baseline := 0
	var resources := 0
	for cycle in 4:
		await super()
		# As in the main suite, allow actual mixer buffers to drain and
		# deferred deletion to run before measuring a finished scene.
		OS.delay_msec(180)
		for i in 5:
			await process_frame
		var orphan := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		var loaded := int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
		if cycle == 0:
			baseline = orphan
			resources = loaded
		note("Teardown %d: %d orphan nodes, %d resources, %d bytes" % [cycle + 1, orphan, loaded, OS.get_static_memory_usage()])
		check(orphan <= baseline, "no orphan growth after removing Lahore")
		check(loaded <= resources, "no retained resources after removing Lahore")
	check(cycles == 4, "all four station builds reached teardown")
	super._report()


func _report() -> void:
	# The inherited light check would otherwise end the process on the
	# first teardown. Preserve every assertion until the combined report.
	cycles += 1
