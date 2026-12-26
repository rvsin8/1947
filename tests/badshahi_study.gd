extends SceneTree
const Mosque := preload("res://scripts/world/landmarks/badshahi.gd")
var child := CharacterBody3D.new()
var steps := 0


func _initialize() -> void:
	root.add_child(Mosque.new())
	var shape := CapsuleShape3D.new()
	shape.height = 1.48
	shape.radius = 0.23
	var body := CollisionShape3D.new()
	body.shape = shape
	body.position.y = 0.74
	child.add_child(body)
	child.floor_snap_length = 0.3
	child.floor_max_angle = deg_to_rad(50)
	child.position = Vector3(0, -3.72, 182)
	root.add_child(child)


func _physics_process(_delta: float) -> bool:
	steps += 1
	if steps < 3:
		return false
	child.velocity = Vector3(0, -0.3, -2.4)
	child.move_and_slide()
	if steps > 5500 or child.position.y < -4:
		push_error("Blocked or fell at %s" % child.position)
		quit(1)
	elif child.position.z < -21:
		var space := child.get_world_3d().direct_space_state
		for side in [-1, 1]:
			for i in 5:
				var x: float = side * (12.2 + 6.4 * i)
				var ray := PhysicsRayQueryParameters3D.create(
					Vector3(x, 1.4, 3), Vector3(x, 1.4, -4)
				)
				if not space.intersect_ray(ray).is_empty():
					push_error("Side opening obstructed at %s" % x)
					quit(1)
					return false
		print(
			"East stair, gate, courtyard and central passage crossed in ",
			steps,
			" ticks. Ten side openings clear."
		)
		quit()
	return false
