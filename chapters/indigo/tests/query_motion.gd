extends SceneTree
## Run with --headless --fixed-fps 60 --script res://tests/query_motion.gd [-- simulate].
## Same Jolt shapes and swept motion, with or without the world's rigid-body step.
const Solid := preload("res://scripts/world/solid.gd")
const STEPS := 35000


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var simulate := "simulate" in OS.get_cmdline_user_args()
	var space := root.world_3d.space
	PhysicsServer3D.space_set_active(space, simulate)
	var room := Node3D.new()
	root.add_child(room)
	Solid.box(room, Vector3(0, -0.1, 0), Vector3(14, 0.2, 4))
	var door := Solid.box(room, Vector3(0, 1, 0), Vector3(0.1, 2, 1))
	var child := CharacterBody3D.new()
	var part := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.23
	shape.height = 1.48
	part.shape = shape
	part.position.y = 0.74
	child.add_child(part)
	room.add_child(child)
	child.position = Vector3(-2, 0.01, 0)
	var ray := PhysicsRayQueryParameters3D.create(Vector3(-1, 1, 0), Vector3(1, 1, 0))
	ray.exclude = [child.get_rid()]
	var path := PackedVector3Array()
	var start := Time.get_ticks_usec()
	for tick in STEPS:
		var phase := tick % 400
		if phase % 100 == 0:
			door.position.z = 0.0 if phase % 200 == 0 else 1.2
		if phase == 0:
			child.position = Vector3(-2, 0.01, 0)
		await physics_frame
		var blocked := not root.world_3d.direct_space_state.intersect_ray(ray).is_empty()
		child.velocity = Vector3(2.4 if phase < 200 else -2.4, -1, 0)
		child.move_and_slide()
		path.append(child.position)
		var missed_wall := phase % 200 == 99 and not child.is_on_wall()
		var missed_crossing := (phase == 199 and child.position.x < 3.5) or (phase == 399 and child.position.x > -3.5)
		if blocked != (phase % 200 < 100) or not child.is_on_floor() or missed_wall or missed_crossing:
			printerr("Unexpected floor, door or sightline at ", tick, " x=", child.position.x, " blocked=", blocked)
			quit(1)
			return
	print("simulate=", simulate, " steps=", STEPS, " elapsed_ms=", (Time.get_ticks_usec() - start) / 1000.0, " path=", hash(path))
	quit()
