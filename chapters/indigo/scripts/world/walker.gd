extends RefCounted
## Somebody on the way through the quarter. The town's clock moves them on, whether or not anybody
## is looking, and they come to the same place at the same minute either way.

const Person := preload("res://scripts/world/person.gd")
const Ways := preload("res://scripts/world/ways.gd")

var who: Person
var ways: Ways
var path: Array[Vector3] = []
var speed := 1.3
## So many metres somebody else goes first, so that two people do not walk inside each other.
var behind := 0.0
## The way to face on arriving, in degrees. NAN: as they came.
var facing := NAN
## Stands still on the way, for example because somebody is not coming along.
var waits := false


func _init(person: Person, net: Ways) -> void:
	who = person
	ways = net


## Sets out along the net of ways for each of these places in turn, then on through `beyond`, which lies
## off the net. `first` leads to the net, for example out of a door.
func go(to: Array[Vector3], fast: float, face := NAN, beyond: Array[Vector3] = [], first: Array[Vector3] = []) -> void:
	path.clear()
	path.append_array(first)
	var from := who.position if first.is_empty() else first[-1]
	for place in to:
		path.append_array(ways.way(from, place))
		from = place
	path.append_array(beyond)
	speed = fast
	facing = face
	behind = 0.0
	waits = false
	who.gaze = null


func stop() -> void:
	path.clear()
	who.halt()


func there() -> bool:
	return path.is_empty()


## Metres still to go.
func left() -> float:
	return Ways.length(who.position, path) + behind


## Minutes of the day that this takes at a pace of `seconds` to the minute.
func minutes_left(seconds: float) -> float:
	return left() / speed / seconds


func advance(seconds: float, child: Vector3) -> void:
	if seconds <= 0.0:
		return
	if path.is_empty() or waits:
		who.halt()
		who.give_way(child, seconds)
		return
	var metres := speed * seconds
	var lets_go := minf(behind, metres)
	behind -= lets_go
	who.go_along(path, metres - lets_go, seconds)
	who.give_way(child, seconds)
	if path.is_empty():
		who.halt()
		if not is_nan(facing):
			who.turn_to(who.global_position + Vector3(sin(deg_to_rad(facing)), 0, cos(deg_to_rad(facing))))


## An itinerary can loop back on itself. A destination alone cannot identify the
## part somebody has already walked, especially while searching for the child.
func to_save() -> Dictionary:
	var points: Array = []
	for at in path:
		points.append([at.x, at.y, at.z])
	return {"points": points, "speed": speed, "behind": behind, "waits": waits,
			"facing": null if is_nan(facing) else facing}


func from_save(data: Variant) -> bool:
	if not data is Dictionary or not data.get("points") is Array or data.points.size() > 256:
		return false
	if not _number(data.get("speed")) or data.speed <= 0 or data.speed > 6:
		return false
	if not _number(data.get("behind")) or data.behind < 0 or data.behind > 120:
		return false
	if data.get("facing") != null and not _number(data.facing):
		return false
	var remaining: Array[Vector3] = []
	for point: Variant in data.points:
		if not point is Array or point.size() != 3 or not point.all(_number):
			return false
		var at := Vector3(point[0], point[1], point[2])
		if not at.is_finite() or at.length() > 100.0:
			return false
		remaining.append(at)
	path = remaining
	speed = data.speed
	behind = data.behind
	waits = data.get("waits") == true
	facing = NAN if data.get("facing") == null else float(data.facing)
	return true


static func _number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))
