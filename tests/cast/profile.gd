extends SceneTree
## What the family costs, old figures against new: triangles and draw calls at three distances, and the time the adapter
## and the skeletons take on the processor. Needs a renderer for the first part; pictures are not judged here.
##   godot --path . --resolution 1280x720 --fixed-fps 60 --script res://tests/cast/profile.gd

const Cast := preload("res://scripts/cast/cast.gd")
const Person := preload("res://scripts/world/person.gd")
const FAMILY := [["Mother", "mother"], ["Father", "father"], ["Grandfather", "elder_up"], ["Little sister", "girl_up"]]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	print("RUN ", RenderingServer.get_current_rendering_method(), " | ", RenderingServer.get_video_adapter_name(), " | ", root.size)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.fov = 70.0
	camera.make_current()
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-36, -53, 0)
	sun.shadow_enabled = true
	root.add_child(sun)
	await _steps(4)
	var empty := _counts()
	for fresh: bool in [false, true]:
		var people: Array[Node3D] = []
		for i in FAMILY.size():
			var p := Person.new(FAMILY[i][0], FAMILY[i][1])
			root.add_child(p)
			p.stand(Vector3(-1.05 + 0.7 * i, 0, 0), 0.0)
			p.be(true)
			if fresh:
				Cast.attach(p)
			people.append(p)
		await _steps(6)
		var words := "new" if fresh else "old"
		for far: float in [1.6, 5.0, 14.0]:
			camera.position = Vector3(0, 1.4, far)
			camera.look_at(Vector3(0, 1.1, 0))
			await _steps(5)
			var now := _counts()
			print("COUNT %s | %4.1f m | triangles with shadows %d | draw calls %d" % [words, far, now.x - empty.x, now.y - empty.y])
		print("MEMORY %s | video %.1f MB | textures %.1f MB | buffers %.1f MB" % [words, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576.0])
		camera.position = Vector3(0, 1.4, 2.4)
		for how: String in ["standing", "walking"]:
			if how == "walking":
				for p in people:
					p.walk([p.position + Vector3(0, 0, 60)] as Array[Vector3], 1.1)
			var times: Array[float] = []
			for i in 90:
				camera.position.z = people[0].position.z + 2.4
				await process_frame
				if i > 15:
					times.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
			times.sort()
			print("PROCESS %s | four %s | median %.2f ms a frame" % [words, how, times[times.size() / 2]])
		for p in people:
			p.free()
		await _steps(4)
	quit()


func _counts() -> Vector2i:
	return Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


func _steps(n: int) -> void:
	for i in n:
		await RenderingServer.frame_post_draw
