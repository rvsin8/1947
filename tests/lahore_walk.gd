extends SceneTree
## Follow the same route twice at the child's walking pace. No site selection.
const Review := preload("res://scripts/world/landmarks/review.gd")
const Lahore := preload("res://scripts/world/landmarks/lahore.gd")
var review := Review.new()
var points: Array[Vector2] = []
var ticks := 0
var origin: Node3D
var started := false


func _initialize() -> void:
	call_deferred("begin")


func begin() -> void:
	root.add_child(review)
	origin = review.site
	var d := Lahore.locate(Lahore.DERA)
	print("Dera ", d, " Pavilion ", Lahore.locate(Lahore.PAVILION))
	points = [
		Vector2(d.x, d.z + 3),
		Vector2(d.x + 2.7, d.z + 3),
		Vector2(d.x + 2.7, d.z - 3),
		Vector2(d.x, d.z - 3),
		Vector2(d.x, 311),
		Vector2(0, 311),
		Vector2(0, 295.5),
		Vector2(0, 279),
		Vector2(0, 183),
		Vector2(0, 148),
		Vector2(11, 94),
		Vector2(11, 67),
		Vector2(0, -6)
	]
	for i in range(points.size() - 2, -1, -1):
		points.append(points[i])
	Input.action_press("move_forward")
	started = true


func _physics_process(_delta: float) -> bool:
	if not started:
		return false
	ticks += 1
	var pos := review.child.position
	var to := points[0] - Vector2(pos.x, pos.z)
	if ticks > 5200 or pos.y < -4.1 or review.site != origin:
		push_error("Route failed at %s toward %s" % [pos, points[0]])
		quit(1)
		return false
	if to.length() < 0.13:
		print("Arrived ", points.pop_front(), " at ", pos)
		ticks = 0
		if points.is_empty():
			Input.action_release("move_forward")
			var ok: bool = (
				review.current == 0
				and review.visits[0].clock == review.visits[1].clock
				and review.encounter.clock.minute > 520
			)
			print("Continuous walk, clock minute ", review.encounter.clock.minute)
			quit(int(not ok))
			started = false
			return false
	review.child.yaw = atan2(-to.x, -to.y)
	return false
