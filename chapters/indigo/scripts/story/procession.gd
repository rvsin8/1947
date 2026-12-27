extends RefCounted
## People walking one behind the other along a way: the family behind the child, the child behind a
## lamp. Everybody's place is a distance along the way, measured from how far the child has come.
## Somebody who has fallen behind catches up along the way, and never through a wall.

const Person := preload("res://scripts/world/person.gd")

## Faster than anybody walks here: the legs decide (see LEASH).
const HURRY := 3.3
## So far somebody's place runs ahead of them, at most.
const LEASH := 1.2
## The child has turned back once it is this far behind the point it had reached.
const TURNED := 2.5
## Farther from the way than this, the child is not on it.
const BESIDE := 5.0


class Walker:
	var who: Person
	## Metres behind the child; negative for somebody who goes ahead.
	var behind := 0.0
	var aside := 0.0
	## Where they stand until their turn comes.
	var home := Vector3.ZERO
	## How far along the way they are, or less than nothing while they are still at home.
	var along := -1.0


var way: Array[Vector3] = []
## How far along the way the child has come, in metres. Goes back only if the child turns back.
var come := 0.0
var length := 0.0

var _marks: Array[float] = []
var _walkers: Array[Walker] = []
## How far along the way the house door is, and what tells whether a point lies inside of it. The
## child inside is not on the way outside, however near that is behind the wall.
var _door := 0.0
var _inside: Callable


func _init(points: Array[Vector3], door: Vector3, inside: Callable) -> void:
	way = points
	_marks.append(0.0)
	for i in range(1, way.size()):
		length += way[i - 1].distance_to(way[i])
		_marks.append(length)
	_inside = inside
	_door = mark(door)


## `behind` may be negative for somebody who goes ahead: they set off from where they stand.
func add(who: Person, behind: float, aside := 0.0) -> void:
	var w := Walker.new()
	w.who = who
	w.behind = behind
	w.aside = aside
	w.home = who.position
	if behind < 0.0:
		w.along = mark(who.position)
	_walkers.append(w)


## Somebody goes on so far to one side of the way. Returns where they went before.
func step_aside(who: Person, aside: float) -> float:
	for w in _walkers:
		if w.who == who:
			var before := w.aside
			w.aside = aside
			return before
	return 0.0


## Somebody who had stopped on the way falls in again from where they stand.
func rejoin(who: Person, behind: float, aside := 0.0) -> void:
	add(who, behind, aside)
	_walkers[-1].along = mark(who.position)


func remove(who: Person) -> void:
	_walkers = _walkers.filter(func(w: Walker) -> bool: return w.who != who)


## Finds where the child is now, anywhere along the way.
func begin(child: Vector3) -> void:
	come = _nearest(child, 0.0, length)[0]


func at(metres: float) -> Vector3:
	var s := clampf(metres, 0.0, length)
	for i in range(1, way.size()):
		if s <= _marks[i]:
			var span := _marks[i] - _marks[i - 1]
			return way[i - 1].lerp(way[i], (s - _marks[i - 1]) / span if span > 0.0 else 0.0)
	return way[-1]


## The point of the whole way nearest to `p`, as metres from its start.
func mark(p: Vector3) -> float:
	return _search(p, 0.0, length)[0]


func advance(child: Vector3, delta: float) -> void:
	# Looks only a little ahead and back first, so that a bend is not cut by a wall's breadth.
	var found := _nearest(child, come - 5.0, come + 7.0)
	if found[1] > BESIDE:
		found = _nearest(child, 0.0, length)
	if found[1] < BESIDE:
		come = clampf(come, found[0], found[0] + TURNED)
	for w in _walkers:
		_lead(w, minf(come - w.behind, length), delta)


## One after the other they leave their places at home, and go back to them if the child comes home.
func _lead(w: Walker, want: float, delta: float) -> void:
	if w.along < 0.0:
		if want <= 0.0:
			return
		w.along = 0.0
	var gap := _place(w) - w.who.position
	if Vector2(gap.x, gap.z).length() < LEASH:
		w.along = move_toward(w.along, maxf(want, 0.0), HURRY * delta)
	if w.along <= 0.0 and want <= 0.0:
		w.along = -1.0
		w.who.keep_up(w.home)
	else:
		w.who.keep_up(_place(w))


func _place(w: Walker) -> Vector3:
	var on := at(w.along + 0.3) - at(w.along - 0.3)
	return at(w.along) + Vector3(-on.z, 0, on.x).normalized() * w.aside


## The corners somebody still passes on the way, up to and with the one at `last`.
func on_to(who: Person, last: Vector3) -> Array[Vector3]:
	return _corners(_along(who), mark(last) + 0.01)


## The corners somebody passes on the way back to a point beside the way.
func back_to(who: Person, last: Vector3) -> Array[Vector3]:
	var points := _corners(mark(last), _along(who))
	points.reverse()
	return points


## Somebody leaves the procession and goes back to where they stood at home.
func send_home(who: Person, speed: float) -> void:
	for w in _walkers:
		if w.who == who and w.along >= 0.0:
			var points := back_to(who, w.home)
			points.append(w.home)
			who.walk(points, speed)
	remove(who)


func _along(who: Person) -> float:
	for w in _walkers:
		if w.who == who:
			return maxf(w.along, 0.0)
	return 0.0


func _corners(from: float, to: float) -> Array[Vector3]:
	var points: Array[Vector3] = []
	for i in way.size():
		if _marks[i] > from and _marks[i] < to:
			points.append(way[i])
	return points


## [metres, distance] of the point nearest to the child, on its own side of the house door.
func _nearest(child: Vector3, from: float, to: float) -> Array[float]:
	if _inside.call(child):
		return _search(child, from, minf(to, _door))
	return _search(child, maxf(from, _door), to)


## [metres, distance] of the point nearest to `p` between two marks of the way.
func _search(p: Vector3, from: float, to: float) -> Array[float]:
	var best: Array[float] = [come, INF]
	for i in range(1, way.size()):
		if _marks[i] < from or _marks[i - 1] > to:
			continue
		var a := Vector2(way[i - 1].x, way[i - 1].z)
		var b := Vector2(way[i].x, way[i].z)
		var u := clampf((Vector2(p.x, p.z) - a).dot(b - a) / maxf((b - a).length_squared(), 0.0001), 0.0, 1.0)
		var s := clampf(lerpf(_marks[i - 1], _marks[i], u), from, to)
		var here := at(s)
		var d := Vector2(here.x - p.x, here.z - p.z).length()
		if d < best[1]:
			best = [s, d]
	return best
