extends Node
## Two people talking, and a child who may or may not be there. They go on as long as they feel
## unwatched. If one of them sees the child, or hears running feet, they say something harmless and
## wait until the child has gone. What is said is only understood while the child listens closely.

const Person := preload("res://scripts/world/person.gd")
const Player := preload("res://scripts/world/player.gd")

## A line begins. `clear` is false when the child only hears that somebody is talking.
signal said(who: String, text: String, seconds: float, clear: bool)
signal learned(id: String, part: int)
signal hushed(by: String)
signal went_on
## The end of the conversation has been reached.
signal ended

enum { WAITING, TALKING, HUSHED, OVER }

## A child standing still can make out a whisper this far away; one leaning in, a little farther.
const EARSHOT := 5.2
## Out to here the child notices that people are talking.
const MURMUR := 9.0
## Running feet are heard this far.
const FOOTFALL := 4.5
## They go on once the child has been out of sight for so long. Somebody small who keeps low and
## still is forgotten as well, only more slowly.
const PAUSE := 3.2
const FORGETTING := 0.38

var title := ""
var state := WAITING
var people: Dictionary = {}
var lines: Array = []
var cover: Array = []
## Where they stand, for measuring earshot.
var middle := Vector3.ZERO
## How sure they are that somebody is there, 0..1.
var alarm := 0.0
## True while the child is close enough and leaning in.
var listening := false
var times_hushed := 0
var at_line := -1
## Starts from the beginning again after the end, so that nothing is lost for good.
var repeats := true
## Set for a talk that nobody minds the child hearing.
var open := false

var _left := 0.0
var _length := 1.0
var _heard := 0.0
var _gone := 0.0
var _calm := 0.0
var _cover_at := 0


func setup(talk: Dictionary, who: Dictionary) -> void:
	title = talk.get("title", "")
	lines = talk["lines"]
	cover = talk.get("cover", [])
	open = talk.get("open", false)
	repeats = talk.get("repeats", true)
	middle = Vector3.ZERO
	for role: String in talk["people"]:
		people[role] = who[role]
		middle += (who[role] as Person).global_position
	middle /= maxf(people.size(), 1.0)


func begin() -> void:
	if state == WAITING:
		state = TALKING
		at_line = -1
		_left = 0.4


func finish() -> void:
	state = OVER
	for role: String in people:
		(people[role] as Person).gaze = null


func distance(child: Player) -> float:
	var nearest := INF
	for role: String in people:
		var p := people[role] as Person
		if p.visible:
			nearest = minf(nearest, p.global_position.distance_to(child.global_position))
	return nearest


## True if the child is near enough to be told that listening is possible.
func in_earshot(child: Player) -> bool:
	return state in [TALKING, HUSHED] and distance(child) < EARSHOT


func advance(delta: float, child: Player, leaning_in: bool) -> void:
	if state == WAITING or state == OVER:
		return
	var far := distance(child)
	listening = leaning_in and far < EARSHOT and state == TALKING
	if not open:
		_watch(delta, child, far)
	if state == HUSHED:
		_look_at_child(child)
		if _seen_by(child) == "":
			_gone += delta
		elif child.crouching and child.pace < 0.2 and far > 1.6:
			_gone += delta * FORGETTING
		else:
			_gone = 0.0
		if _gone > PAUSE:
			_go_on()
		return
	_left -= delta
	if listening or (open and far < EARSHOT):
		_heard += delta
	if _left <= 0.0:
		_next(child)


## Who can see the child just now, or "".
func _seen_by(child: Player) -> String:
	for role: String in people:
		for point in child.visible_points():
			if (people[role] as Person).can_see(point, child.crouching):
				return role
	return ""


func _watch(delta: float, child: Player, far: float) -> void:
	_calm = maxf(0.,_calm-delta)
	if _calm > 0.0:
		return
	var by := _seen_by(child)
	var rate := -0.35
	if by != "":
		rate = lerpf(1.9, 0.75, clampf(far / Person.SIGHT_FAR, 0.0, 1.0)) * (0.6 if child.crouching else 1.0)
	elif child.pace > 2.9 and far < FOOTFALL:
		rate = 1.2
	alarm = clampf(alarm + rate * delta, 0.0, 1.0)
	if alarm >= 1.0 and state == TALKING:
		_hush(by if by != "" else people.keys()[0], child)


func _hush(by: String, child: Player) -> void:
	state = HUSHED
	times_hushed += 1
	_gone = 0.0
	_heard = 0.0
	_look_at_child(child)
	hushed.emit(by)
	if not cover.is_empty():
		var line: Array = cover[_cover_at % cover.size()]
		_cover_at += 1
		said.emit(line[0], line[1], reading_time(line[1]), true)


func _go_on() -> void:
	state = TALKING
	alarm = 0.0
	# Time to turn their heads back to each other.
	_calm = 1.6
	for role: String in people:
		(people[role] as Person).gaze = _other(role)
	# They pick up the thread at the line they broke off.
	at_line = maxi(at_line - 1, -1)
	_left = 0.8
	went_on.emit()


func _look_at_child(child: Player) -> void:
	for role: String in people:
		(people[role] as Person).gaze = child


func _next(child: Player) -> void:
	_learn()
	at_line += 1
	if at_line >= lines.size():
		ended.emit()
		if not repeats or state == OVER:
			finish()
			return
		at_line = -1
		_left = 5.0
		_heard = 0.0
		_length = 0.0
		return
	var line: Array = lines[at_line]
	_length = reading_time(line[1])
	_left = _length + 0.45
	_heard = 0.0
	for role: String in people:
		var p := people[role] as Person
		if role == line[0]:
			p.gaze = _other(role)
		else:
			p.gaze = people[line[0]]
	if distance(child) < MURMUR:
		said.emit(line[0], line[1], _length, listening or open)


## Whom someone speaks to.
func _other(role: String) -> Variant:
	for r: String in people:
		if r != role:
			return people[r]
	return null


## A line counts as heard if the child listened to most of it.
func _learn() -> void:
	if at_line < 0 or at_line >= lines.size() or _heard < _length * 0.55:
		return
	var line: Array = lines[at_line]
	if line.size() > 2:
		learned.emit(line[2], line[3])


static func reading_time(text: String) -> float:
	return clampf(1.1 + text.length() * 0.052, 1.9, 6.5)


## The errand can be resumed in the middle of a sentence. Keep what
## the child already heard, including a hush, without counting the time
## spent outside the game as listening.
func snapshot() -> Dictionary:
	return {"state":state,"line":at_line,"left":_left,"length":_length,"heard":_heard,
			"gone":_gone,"alarm":alarm,"calm":_calm,"cover":_cover_at,"hushed":times_hushed}


static func _value(d: Dictionary, key: String, most: float, fallback := 0.0) -> float:
	var v: Variant = d.get(key)
	return clampf(v,0,most) if (v is float or v is int) and is_finite(v) else fallback


func take_up(record: Variant) -> void:
	if not record is Dictionary:
		return
	# JSON makes even an enum a float. Array membership distinguishes
	# integer 1 and float 1.0, so a valid sentence used to restart.
	var mode: Variant = record.get("state")
	if not (mode is int or mode is float) or (mode!=TALKING and mode!=HUSHED):
		return
	var line: Variant = record.get("line")
	if not (line is float or line is int) or not is_finite(line) or line!=floorf(line) or line< -1 or line>=lines.size():
		return
	at_line = int(line)
	state = int(mode)
	_length = reading_time(lines[at_line][1]) if at_line>=0 else 0.0
	_left = _value(record,"left",_length+.45 if at_line>=0 else 5.0,.4)
	_heard = _value(record,"heard",_length+.45)
	_gone = _value(record,"gone",PAUSE)
	_calm = _value(record,"calm",1.6)
	alarm = _value(record,"alarm",1.0)
	_cover_at = int(_value(record,"cover",512))
	times_hushed = int(_value(record,"hushed",512))
