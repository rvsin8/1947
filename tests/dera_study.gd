extends SceneTree
const Dera := preload("res://scripts/world/landmarks/dera_sahib.gd")


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var study := Dera.new()
	root.add_child(study)
	await physics_frame
	await physics_frame
	var space := study.get_world_3d().direct_space_state
	for i in 4:
		var rotation := Basis(Vector3.UP, i * PI / 2)
		for x in [-4, -2, 0, 2, 4]:
			var ray := PhysicsRayQueryParameters3D.create(
				rotation * Vector3(x, 1.4, 7), rotation * Vector3(x, 1.4, 3)
			)
			if space.intersect_ray(ray).is_empty() != (abs(x) < 4):
				push_error("Unexpected passage at face %d, x %d" % [i, x])
				quit(1)
				return
		var centre := PhysicsRayQueryParameters3D.create(
			rotation * Vector3(0, 0.8, 3), Vector3.UP * 0.8
		)
		if space.intersect_ray(centre).is_empty():
			push_error("Missing platform boundary")
			quit(1)
			return
	var model := study.get_child(-1) as MeshInstance3D
	print(
		"Dera study: 20 passage checks, triangles ", model.mesh.surface_get_array_index_len(0) / 3
	)
	quit()
