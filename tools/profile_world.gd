extends SceneTree
## Measure renderer-dependent construction of the static part of Lahore.
const Stage := preload("res://scripts/world/lahore_stage.gd")
const Gather := preload("res://scripts/world/gather.gd")
var stage: Stage

func _initialize() -> void:
	_bench.call_deferred()

func _bench() -> void:
	root.disable_3d = true
	stage = Stage.new()
	stage.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(stage)
	var sum := Time.get_ticks_msec()
	var work := stage.tasks()
	for i in work.size()-1:
		var stamp := Time.get_ticks_msec()
		work[i].call()
		print(work[i].get_method(), "  ",Time.get_ticks_msec()-stamp," ms")
	stage.set_month(false)
	var apart := Gather.held_by(stage)+Gather.held_by(stage.lane)
	var lamps: Array[Vector3] = [Stage.HOME_LAMP, stage.lane.room_lamp.position, stage.lane.shop_lamp.position, Vector3(17.4, 1.0, -21.0)]
	var heaps := {}
	for piece: Node3D in [stage.get_node("Courtyard"),stage.lane,stage.get_node("Town")]:
		Gather._collect(piece,Transform3D.IDENTITY,apart,piece.name=="Town",lamps,heaps)
	for group: Array in heaps.values():
		var pieces := 0
		var items := 0
		var length := 0
		var name := str(group[0][0].name)
		var stamp := Time.get_ticks_msec()
		for heap: Array in Gather._by_squares(group):
			pieces += heap.size()
			var joined := Gather._one(heap)
			length += joined.surface_get_array_len(0)
			items += 1
		var cost := Time.get_ticks_msec()-stamp
		if cost>=5:
			print("Join ", name, "   ", pieces, " pieces -> ",items," meshes, ",length," points  ",cost," ms")
	for season: Node3D in [stage.july,stage.august,stage.lane.july,stage.lane.august]:
		var stamp := Time.get_ticks_msec()
		var how := Gather.join(season,[season],apart)
		print("Season ",how," ",Time.get_ticks_msec()-stamp," ms")
	print("All ",Time.get_ticks_msec()-sum," ms")
	await RenderingServer.frame_post_draw
	stage.queue_free()
	await process_frame
	await process_frame
	quit()
