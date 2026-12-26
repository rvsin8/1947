extends SceneTree
const Temple := preload("res://scripts/world/landmarks/durgiana.gd")
const Solid := preload("res://scripts/world/solid.gd")
const PATH: Array[Vector2] = [
	Vector2(1.44, 6.3),
	Vector2(6.3, 6.3),
	Vector2(6.3, -6.3),
	Vector2(-6.3, -6.3),
	Vector2(-6.3, 6.3),
	Vector2(1.44, 6.3),
	Vector2(1.44, 69)
]
var temple := Temple.new()
var child := CharacterBody3D.new()
var ticks := 0
var index := 0


func _initialize() -> void:
	root.add_child(temple)
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.48
	capsule.radius = 0.23
	var body := CollisionShape3D.new()
	body.shape = capsule
	body.position.y = 0.74
	child.add_child(body)
	child.collision_mask = Solid.WALKER
	child.position = Vector3(1.44, 0.02, 69)
	child.floor_snap_length = 0.3
	root.add_child(child)


func _physics_process(_delta: float) -> bool:
	ticks += 1
	if ticks < 3:
		return false
	var distance := PATH[index] - Vector2(child.position.x, child.position.z)
	if ticks > 4900 or child.position.y < -0.06:
		push_error("Walk failed at %s" % child.position)
		quit(1)
		return false
	if distance.length() < 0.04:
		index += 1
		if index == PATH.size():
			check_edges()
			return false
	var direction := distance.normalized()
	child.velocity = Vector3(direction.x * 2.4, -0.3, direction.y * 2.4)
	child.move_and_slide()
	return false


func check_edges() -> void:
	var surfaces := 0
	for node in temple.get_children():
		if node is MeshInstance3D and node.mesh is PlaneMesh:
			surfaces += 1
			var extent: Vector2 = node.mesh.size
			if not extent.is_equal_approx(Vector2(164.8968, 131.6736)):
				push_error("Water extent differs from the gazetteer dimensions")
				quit(1)
				return
	if surfaces != 1:
		push_error("Expected a single tank surface")
		quit(1)
		return
	var space := child.get_world_3d().direct_space_state
	for side in [-1, 1]:
		for z in [16, 40, 65]:
			var ray := PhysicsRayQueryParameters3D.create(
				Vector3(0, 0.5, z), Vector3(4 * side, 0.5, z), Solid.WALKER
			)
			if space.intersect_ray(ray).is_empty():
				push_error("Missing bridge rail")
				quit(1)
				return
	for i in 4:
		var axis := Vector3.BACK.rotated(Vector3.UP, i * PI / 2)
		var ray := PhysicsRayQueryParameters3D.create(
			axis * 4.1 + Vector3.UP, Vector3.UP, Solid.WALKER
		)
		if space.intersect_ray(ray).is_empty():
			push_error("Sanctum boundary open")
			quit(1)
			return
	print(
		"Bridge, full circuit and return in ",
		ticks,
		" ticks. Six rail and four sanctum checks passed."
	)
	quit()
