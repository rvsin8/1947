extends RefCounted
## People walking one behind the other along a way: the family behind the child, the child behind a
## lamp. Everybody's place is a distance along the way, measured from how far the child has come.

const Person := preload("res://scripts/world/person.gd")

var way: Array[Vector3] = []
## How far along the way the child has come, in metres. Never goes back.
var come := 0.0
var length := 0.0

var _marks: Array[float] = []
var _walkers: Array = []  # [person, metres behind the child, metres to the side]


func _init(points: Array[Vector3]) -> void:
	way = points
	_marks.append(0.0)
	for i in range(1, way.size()):
		length += way[i - 1].distance_to(way[i])
		_marks.append(length)


## `behind` may be negative for somebody who goes ahead.
func add(who: Person, behind: float, aside := 0.0) -> void:
	_walkers.append([who, behind, aside])


## Finds where the child is now, anywhere along the way.
func begin(child: Vector3) -> void:
	come = 0.0
	var least := INF
	for i in range(0, ceili(length * 2.0)):
		var d := at(i * 0.5).distance_to(child)
		if d < least:
			least = d
			come = i * 0.5


func remove(who: Person) -> void:
	_walkers = _walkers.filter(func(w: Array) -> bool: return w[0] != who)


func at(metres: float) -> Vector3:
	var s := clampf(metres, 0.0, length)
	for i in range(1, way.size()):
		if s <= _marks[i]:
			var span := _marks[i] - _marks[i - 1]
			return way[i - 1].lerp(way[i], (s - _marks[i - 1]) / span if span > 0.0 else 0.0)
	return way[-1]


## The point of the way nearest to `p`, as metres from its start. Looks only a little ahead of what
## is known, so that a bend is not cut by a wall's breadth.
func nearest(p: Vector3) -> float:
	var best := come
	var least := INF
	for i in range(1, way.size()):
		if _marks[i] < come - 1.0 or _marks[i - 1] > come + 7.0:
			continue
		var a := Vector2(way[i - 1].x, way[i - 1].z)
		var b := Vector2(way[i].x, way[i].z)
		var u := clampf((Vector2(p.x, p.z) - a).dot(b - a) / maxf((b - a).length_squared(), 0.0001), 0.0, 1.0)
		var d := (a + (b - a) * u).distance_to(Vector2(p.x, p.z))
		if d < least:
			least = d
			best = lerpf(_marks[i - 1], _marks[i], u)
	return best if least < 5.0 else come


func advance(child: Vector3) -> void:
	come = maxf(come, nearest(child))
	for w: Array in _walkers:
		var who: Person = w[0]
		var s := come - float(w[1])
		var here := at(s)
		var on := at(s + 0.3) - at(s - 0.3)
		var side := Vector3(-on.z, 0, on.x).normalized() * float(w[2])
		who.keep_up(here + side)
