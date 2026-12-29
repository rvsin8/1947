extends RefCounted
## What the family does on the morning of 13 August, minute by minute, whether or not the child is
## there. Everybody has a plan of their own, made of what they know and what they believe, and the
## town's clock moves it on. No rule here knows how the story ought to go: who is on the train at
## twenty to nine comes out of it.

const Person := preload("res://scripts/world/person.gd")
const Player := preload("res://scripts/world/player.gd")
const Shapes := preload("res://scripts/world/rail/train_shapes.gd")
const Solid := preload("res://scripts/world/solid.gd")
const TownClock := preload("res://scripts/world/town_clock.gd")
const Train := preload("res://scripts/world/rail/train.gd")
const Walker := preload("res://scripts/world/walker.gd")
const Ways := preload("res://scripts/world/ways.gd")

## Somebody says something: a name from MorningText.CALLS or SCENES. Whether anybody hears it is
## another matter.
signal said(role: String, what: String)
signal began(role: String, what: String)
## Somebody's hands are busy with the packing.
signal works(role: String)

const ROLES: Array[String] = ["father", "mother", "sister", "grandfather", "lampman"]
const LANE := Ways.LANE
const HOUR := 60.0

# What the plans are made of, in minutes after midnight.
const MOTHER_TAKES_BLANKET := 7 * HOUR + 17
const FATHER_CALLS_ON_HER := 7 * HOUR + 26
const FATHER_GOES_AHEAD := 7 * HOUR + 46
const MOTHER_LOOKS_OUT := 7 * HOUR + 48
const MOTHER_GOES := 8 * HOUR + 9
const MOTHER_WAITS_UNTIL := 8 * HOUR + 22
const TIME_TO_GO := 8 * HOUR + 31
const THEY_SET_OUT := 8 * HOUR + 42
## From now on there is no room any more at the door of the family's carriage.
const FULL := 8 * HOUR + 32
const LAST_SEARCH := 8 * HOUR + 35.5
const LAST_MINUTE := 8 * HOUR + 38.6
const DOORS_SHUT := 8 * HOUR + 39.8
const LAMPMAN_REACHES_SHELTER := 7 * HOUR + 31
const LAMPMAN_GOES_HOME := 8 * HOUR + 4

## What each of them carries, and how: where the hands are, and what it is.
const BLANKET_AT := Vector3(0.0, 1.156, 0.318)
const LUGGAGE := {
	"father": [Vector3(0.0, 1.10, 0.27), {"size": 0.19, "cloth": "madder"}],
	"mother": [Vector3(0.0, 1.02, 0.25), {"size": 0.15, "cloth": "khes"}],
}
const AT_HOME := {
	"father": ["ties", "over", "with_her", "back", "asks", "asks_him"],
	"mother": ["packs", "strips", "carries", "looks", "looks_out", "returns", "calls"],
}
## What they have before them while they tie and pack.
const WORK := {"ties": Vector3(1.06, 0.94, 2.68), "packs": Vector3(-1.66, 0.62, -1.66)}

const WALK := 1.3
const HURRY := 2.0
const OLD := 0.95

## Where they stand at home, and which way they face. The two who sit there get up at these places.
const HOME := {
	"father": [Vector3(1.05, 0, 3.30), 212.0],
	"mother": [Vector3(-0.82, 0, -1.95), -84.0],
	"sister": [Vector3(0.2, 0, -1.2), -100.0],
	"grandfather": [Vector3(1.75, 0, -0.35), 20.0],
}
## Beside the child's own bed.
const BY_BED := Vector3(-1.06, 0, 0.22)
const BY_NEIGHBOUR := Vector3(-6.72, LANE, 4.05)
# His place is one bay north of the usual entrance. Turn on the lane side of
# the middle post, keeping the same walking distance in both directions.
const MIDDLE_POST := preload("res://scripts/world/lane.gd").SHELTER + Vector3(1.25,0,0)
const LAMPMAN_IN_SHELTER := Vector3(-8.15, LANE, -2.35)
const BY_LAMPMAN := Vector3(-7.15, LANE, -1.75)
const LAMPMAN_AT_SHOP := Vector3(6.62, LANE, -11.30)
const AT_LANE_DOOR := Vector3(-5.6, -0.06, 3.05)
## Beside the open door of the carriage, not in its way.
const BY_DOOR := Vector3(-12.25, Ways.PLATFORM, 51.95)
## Their places in the carriage, right of its door.
const INSIDE := {
	"father": [Vector3(-12.25, 1.0, 53.62), 215.0],
	"mother": [Vector3(-12.05, 1.0, 54.62), 230.0],
	"sister": [Vector3(-12.75, 1.0, 55.40), 20.0],
	"grandfather": [Vector3(-11.42, 1.0, 55.05), -90.0],
}
## If they get in one carriage further on.
const ELSEWHERE := {
	"mother": [Vector3(-26.35, 1.0, 53.75), 200.0],
	"sister": [Vector3(-26.0, 1.0, 54.45), 200.0],
}

var clock: TownClock
var ways := Ways.new()
var people: Dictionary
var child: Player
var train: Train
var walkers: Dictionary = {}

## What everybody is doing, and since which minute.
var doing := {"father": "ties", "mother": "packs", "sister": "plays", "grandfather": "sits", "lampman": "comes"}
var since := {}
## The minute in which Father believed it; below 0 as long as he goes by the clerk's word.
var told_at := -1.0
var mother_knows := false
## With whom the child said that it would go: "father", "mother" or "".
var said_with := ""
## Mother got in one carriage further on.
var apart := false
## Father has called on the neighbour, and Mother has looked out for the child.
var called_on_her := false
var looked_out := false
## Mother has taken the blanket off the child's bed.
var took_blanket := false
## Where one of them last saw the child.
var last_seen := Vector3(0.45, 0, 1.75)
## When the child was last at the train while the others were there.
var seen_at_train := -1.0
## After the train has left: Father has met the child again.
var met := false
## Whoever talks with the child stays where they are until that is over.
var held := ""
## Who has left with the train.
var travelling: Array[String] = []
var _called := 0.0

# Private to this morning. The shared last_seen can be Mother's observation,
# and is still the only one used to plan a search.
var _father_saw: Variant = null
var _next_check := {"father": 1.65, "mother": 0.44}
var _looks_back := false
var _looks_up := false


func _init(day: TownClock, folk: Dictionary, eleven_years_old: Player, morning_train: Train) -> void:
	clock = day
	people = folk
	child = eleven_years_old
	train = morning_train
	for role in ROLES:
		walkers[role] = Walker.new(people[role], ways)
		since[role] = clock.minute


# ---------------------------------------------------------------- what is so

func knows() -> bool:
	return told_at >= 0.0


## Still at home or about the lane, with everything yet to be carried.
func at_home(role: String) -> bool:
	return doing[role] in AT_HOME[role]


func _takes(role: String) -> void:
	people[role].carry("bundle", LUGGAGE[role][0], LUGGAGE[role][1])
	if role == "mother":
		took_blanket = true


## The child stands in the family's carriage.
func child_aboard() -> bool:
	var p := child.global_position
	return p.z > Train.TRACK - Shapes.HALF and absf(p.x - train.position.x - Train.middle(Train.OURS)) < Shapes.LONG * 0.5 and p.y > 0.8


func aboard(role: String) -> bool:
	return doing[role] in ["holds", "aboard", "enters"]


## Father steps out to wait for Kiran. The doorway is still open for the
## last 1.6 seconds after he tells Mother to keep their places.
func _follow_last_boarder() -> void:
	if doing["father"] == "stays" and aboard("mother") and child_aboard():
		begin("father", "enters")


## The train moves: whoever still had a foot on the platform is inside now.
func finish_entering() -> void:
	# Continue at departure also comes here, without another tick of the clock.
	_follow_last_boarder()
	for role: String in ["father", "mother", "sister", "grandfather"]:
		if doing[role] == "enters":
			var w: Walker = walkers[role]
			if not w.there():
				(people[role] as Person).stand(w.path[-1], w.facing)
				w.stop()
			doing[role] = "holds" if role == "father" else "aboard"


func near(role: String, metres: float) -> bool:
	return (people[role] as Person).visible and people[role].global_position.distance_to(child.global_position) < metres


func child_at_train() -> bool:
	return child_aboard() or child.global_position.distance_to(Ways.at("our_door")) < 8.0


## Somebody who looks for the child sees it over a distance, unless a wall is in between.
func sees(role: String, far: float, wide := 80.0) -> bool:
	var p: Person = people[role]
	if not p.visible or not p.is_inside_tree():
		return false
	var way := child.eyes() - p.eyes()
	var flat := Vector3(way.x, 0, way.z)
	if flat.length() > far:
		return false
	if flat.length() > 2.0 and rad_to_deg(p.facing().angle_to(flat)) > wide:
		return false
	var ray := PhysicsRayQueryParameters3D.create(p.eyes(), child.eyes(), Solid.SIGHT)
	return p.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## Minutes from where somebody stands to a place, at a given speed.
func minutes_to(role: String, place: Vector3, speed: float) -> float:
	var from: Vector3 = people[role].position
	return Ways.length(from, ways.way(from, place)) / speed / TownClock.PACE


## Who is on the train at twenty to nine: the name of what became of the morning.
func outcome() -> String:
	var parents := aboard("father") and aboard("mother")
	if child_aboard():
		if parents:
			return "five" if aboard("grandfather") else "four"
		return "with_him" if aboard("grandfather") else "alone"
	if aboard("mother"):
		return "found" if aboard("father") else "two"
	return "missed"


# ---------------------------------------------------------------- the morning goes on

func begin(role: String, what: String) -> void:
	if _next_check.has(role):
		(people[role] as Person).performance.release()
		_next_check[role] = 1.65 if role == "father" else 0.44
	doing[role] = what
	since[role] = clock.minute
	_set_out(role, what)
	began.emit(role, what)


func _for(role: String) -> float:
	return clock.minute - float(since[role])


## Father has been told, and believes it.
func tell_father() -> void:
	told_at = clock.minute
	if doing["father"] == "ties":
		mother_knows = true


func tick(seconds: float) -> void:
	for role: String in ["father", "mother"]:
		var seen := near(role, 11.0) and sees(role, 11.0, 100.0)
		if seen:
			last_seen = child.global_position
			if role == "father":
				_father_saw = child.eyes()
		_glance(role, seconds, seen)
	if _minds("father"):
		_father()
	if _minds("mother"):
		_mother()
	if doing["sister"] == "enters" and _minds("sister") and _there("sister"):
		begin("sister", "aboard")
	if _minds("grandfather"):
		_grandfather()
	if _minds("lampman"):
		_lampman()
	for role: String in walkers:
		# The little one waits for whom she goes with.
		if not role in travelling and role != held and not (role == "sister" and held == "mother"):
			(walkers[role] as Walker).advance(seconds, child.global_position)


func _glance(role: String, seconds: float, seen: bool) -> void:
	var p: Person = people[role]
	if not _minds(role) or not p.visible:
		p.performance.release()
		return
	_next_check[role] -= seconds
	if _next_check[role] > 0.0:
		return
	if WORK.has(doing[role]) and _there(role):
		# The hands' work, and every now and then a look at who is standing there.
		_looks_up = not _looks_up
		var up := _looks_up and seen and near(role, 4.2)
		_next_check[role] = 1.5 if up else 4.6
		p.performance.cue(child.eyes() if up else WORK[doing[role]], 1.2 if up else 4.2, 0.02 if up else 0.07)
		if not up:
			works.emit(role)
		return
	if role == "mother":
		_next_check[role] = 3.75
		if doing[role] in ["goes", "sets_out", "calls", "enters"]:
			if seen and near(role, 6.5):
				p.performance.cue(child.eyes(), 0.90, 0.045)
			else:
				var sister: Person = people["sister"]
				if sister.visible and p.eyes().distance_to(sister.eyes()) < 3.0 and p.can_see(sister.eyes(), false):
					p.performance.cue(sister.eyes(), 0.82, 0.06)
	else:
		_next_check[role] = 2.65
		if doing[role] in ["ahead", "waits", "enters", "holds", "searches", "brings", "door", "last_look"]:
			_looks_back = not _looks_back
			var door := BY_DOOR + Vector3(0.0, 1.4, 1.2)
			p.performance.cue(_father_saw if _looks_back and _father_saw != null else door, 1.26)


## Goes about their own plans: neither in a talk with the child nor away with the train.
func _minds(role: String) -> bool:
	return role != held and not role in travelling


func _there(role: String) -> bool:
	return (walkers[role] as Walker).there()


func _father() -> void:
	var now := clock.minute
	match doing["father"]:
		"ties":
			if knows():
				if now >= maxf(told_at + 1.2, FATHER_GOES_AHEAD):
					begin("father", "ahead")
			elif now >= FATHER_CALLS_ON_HER and now < FATHER_CALLS_ON_HER + 20.0 and not called_on_her:
				called_on_her = true
				begin("father", "over")
			elif now >= THEY_SET_OUT:
				_all_set_out()
		"over":
			if _there("father"):
				begin("father", "with_her")
		"with_her":
			if _for("father") >= 4.0 or knows():
				begin("father", "back")
			elif _for("father") >= 0.4 and _called < float(since["father"]):
				_called = now
				said.emit("father", "gives_key")
		"back":
			if _there("father"):
				begin("father", "ties")
				if knows() and not mother_knows:
					mother_knows = true
					said.emit("father", "brings_word")
		"asks":
			if _there("father"):
				begin("father", "asks_him")
				if doing["lampman"] == "rests":
					said.emit("father", "father_asks")
		"asks_him":
			if _for("father") >= 1.4:
				if doing["lampman"] == "rests":
					told_at = now
				else:
					said.emit("father", "nobody_there")
				begin("father", "back")
		"ahead":
			if _there("father"):
				begin("father", "enters" if train.standing else "waits")
		"waits":
			if train.standing and now < DOORS_SHUT:
				begin("father", "enters")
		"enters":
			if _there("father"):
				begin("father", "holds")
				said.emit("father", "father_in")
		"holds":
			_father_holds(now)
		"searches":
			if sees("father", 20.0):
				_father_saw = child.eyes()
				said.emit("father", "found")
				begin("father", "brings")
			elif now + minutes_to("father", BY_DOOR, HURRY) >= LAST_MINUTE or _there("father"):
				begin("father", "last_look")
			elif now - _called > 2.4:
				_called = now
				said.emit("father", "calls_child")
		"brings":
			_father_brings(now)
		"last_look", "door":
			if not _there("father"):
				return
			if child_aboard():
				begin("father", "enters")
			elif now >= DOORS_SHUT:
				begin("father", "stays")
			elif sees("father", 25.0, 120.0) and now - _called > 0.7:
				_called = now
				said.emit("father", "hurry")
		"stays":
			_follow_last_boarder()
		"looks_on":
			if near("father", 3.2) or sees("father", 13.0):
				met = true
				begin("father", "stands")
			elif _there("father"):
				begin("father", "looks_on")


## In the carriage: he waits for the others, and counts.
func _father_holds(now: float) -> void:
	if now >= Train.LEAVES:
		return
	if not aboard("mother"):
		var comes: bool = doing["mother"] == "enters" or (doing["mother"] == "goes" and now + (walkers["mother"] as Walker).minutes_left(TownClock.PACE) < DOORS_SHUT - 0.2)
		if now >= LAST_MINUTE and not comes:
			said.emit("father", "father_off" if child_aboard() else "father_off_alone")
			begin("father", "down")
		return
	if seen_at_train < 0.0:
		seen_at_train = now
	if child_at_train():
		seen_at_train = now
		# From the door he can still wave in somebody who stands right before it.
		if now >= DOORS_SHUT - 0.8 and not child_aboard():
			said.emit("father", "hurry")
			begin("father", "door")
		return
	# If Mother got in further on, each of them believes that the child is with the other.
	if apart:
		return
	if now - seen_at_train < 0.7:
		return
	if now < LAST_SEARCH:
		said.emit("father", "where_child")
		begin("father", "searches")
	else:
		begin("father", "door")


## He has found the child and takes it to the train, no faster than it comes along.
func _father_brings(now: float) -> void:
	var w: Walker = walkers["father"]
	var needs := minutes_to("father", BY_DOOR, HURRY)
	var off := (people["father"] as Person).position.distance_to(child.global_position)
	if child_aboard():
		w.waits = false
		w.speed = 3.4
	elif now + needs >= LAST_MINUTE + 0.4:
		# Then at least he holds the door.
		w.waits = false
		w.speed = HURRY + 0.4
	else:
		var ahead := child.global_position.distance_to(Ways.at("our_door")) < (people["father"] as Person).position.distance_to(Ways.at("our_door"))
		w.waits = off > 6.0 and not ahead
		w.speed = 3.2 if ahead and off > 2.0 else HURRY + 0.4
		if w.waits:
			(people["father"] as Person).gaze = child
			if now - _called > 2.0:
				_called = now
				said.emit("father", "hurry")
			if off > 22.0 and not sees("father", 24.0, 180.0):
				begin("father", "searches")
				return
	if w.there():
		begin("father", "door")


func _mother() -> void:
	var now := clock.minute
	match doing["mother"]:
		"packs":
			if mother_knows:
				if now >= _mother_goes_at():
					if near("mother", 8.0) or said_with == "father" or now >= MOTHER_WAITS_UNTIL:
						_mother_goes()
					else:
						begin("mother", "calls")
			elif not took_blanket and now >= MOTHER_TAKES_BLANKET and now < MOTHER_LOOKS_OUT - 4.0:
				begin("mother", "strips")
			elif now >= MOTHER_LOOKS_OUT and not looked_out:
				looked_out = true
				begin("mother", "looks")
			elif now >= TIME_TO_GO and now < THEY_SET_OUT - 1.0 and not near("mother", 12.0):
				begin("mother", "calls")
		"strips":
			if _there("mother") and _for("mother") >= 0.55:
				took_blanket = true
				works.emit("mother")
				begin("mother", "carries")
		"carries":
			if _there("mother"):
				people["mother"].put_down("folded_blanket")
				begin("mother", "packs")
		"looks":
			if _there("mother"):
				begin("mother", "looks_out")
				said.emit("mother", "look_out")
		"looks_out":
			if _for("mother") >= 1.5:
				begin("mother", "returns")
		"returns":
			if _there("mother"):
				begin("mother", "packs")
		"calls":
			if not _there("mother"):
				return
			if now - _called > 1.9:
				_called = now
				said.emit("mother", "time" if _for("mother") < 2.5 else "time_again")
			if mother_knows and (near("mother", 4.5) or now >= MOTHER_WAITS_UNTIL or said_with == "father") and now >= _mother_goes_at():
				_mother_goes()
			elif not mother_knows and near("mother", 4.5):
				begin("mother", "returns")
		"goes":
			if _there("mother"):
				if now >= DOORS_SHUT:
					begin("mother", "stands")
				else:
					begin("mother", "enters")
					if apart:
						said.emit("mother", "no_room")
		"enters":
			if _there("mother"):
				begin("mother", "aboard")
				if not apart:
					said.emit("mother", "mother_in")


func _mother_goes_at() -> float:
	return maxf(told_at + 4.0, MOTHER_GOES) if told_at < 8 * HOUR + 14 else told_at + 2.2


## With the little one by the hand. If the child is not there, it must have run ahead.
func _mother_goes() -> void:
	said.emit("mother", "come" if near("mother", 8.0) else "ran_ahead")
	if doing["grandfather"] == "sits":
		said.emit("grandfather", "behind")
	apart = false
	var needs := minutes_to("mother", Ways.at("our_door"), WALK)
	apart = clock.minute + needs >= FULL and clock.minute + needs * WALK / HURRY >= FULL
	begin("mother", "goes")


## Nobody has told them better: they set out for a train at twenty past nine.
func _all_set_out() -> void:
	said.emit("father", "sets_out")
	if not near("mother", 12.0):
		said.emit("mother", "ran_ahead")
	if doing["grandfather"] == "sits":
		said.emit("grandfather", "behind")
	for role: String in ["father", "mother"]:
		begin(role, "sets_out")


## He goes only while the child walks beside him.
func _grandfather() -> void:
	var now := clock.minute
	var w: Walker = walkers["grandfather"]
	match doing["grandfather"]:
		"rises":
			if _for("grandfather") >= 1.2:
				begin("grandfather", "walks")
		"walks":
			var alone := not near("grandfather", 6.5)
			if alone and not w.waits and near("grandfather", 16.0):
				said.emit("grandfather", "waits_for_him")
			w.waits = alone
			if now >= Train.LEAVES:
				begin("grandfather", "stands")
			elif w.there():
				begin("grandfather", "enters" if train.standing else "rests")
		"rests":
			if train.standing and now < DOORS_SHUT:
				begin("grandfather", "enters")
		"enters":
			if w.there():
				begin("grandfather", "aboard")
				said.emit("grandfather", "grandfather_in")
		"aboard":
			# He does not travel by himself.
			if now >= DOORS_SHUT - 0.5 and now < Train.LEAVES and not (child_aboard() or aboard("father") or aboard("mother")):
				begin("grandfather", "down")


## Home from the night, first to the counter, then to the shelter, then to bed.
func _lampman() -> void:
	var now := clock.minute
	match doing["lampman"]:
		"comes":
			if _there("lampman"):
				begin("lampman", "talks")
		"talks":
			if now >= LAMPMAN_REACHES_SHELTER:
				begin("lampman", "crosses")
		"crosses":
			if _there("lampman"):
				begin("lampman", "rests")
		"rests":
			if now >= LAMPMAN_GOES_HOME and not doing["father"] in ["asks", "asks_him"]:
				begin("lampman", "leaves")
		"leaves":
			if _there("lampman"):
				begin("lampman", "gone")


# ---------------------------------------------------------------- where that leads them

## The way out of the family's carriage.
static func _out() -> Array[Vector3]:
	return [Train.door(Train.OURS, 1) + Vector3(0, 0, 0.25), Ways.at("our_door")]


func _set_out(role: String, what: String) -> void:
	var w: Walker = walkers[role]
	var p: Person = people[role]
	match role + " " + what:
		"father ties", "mother packs":
			pass
		"father over":
			w.go([BY_NEIGHBOUR], WALK, -62.0)
		"father back":
			w.go([HOME["father"][0]], WALK + 0.2, HOME["father"][1])
		"father asks":
			w.go([BY_LAMPMAN], WALK + 0.4, -120.0)
		"father ahead":
			_takes("father")
			w.go([BY_DOOR], WALK if clock.minute < 8 * HOUR + 16 else HURRY, 0.0)
		"father enters", "mother enters", "grandfather enters", "sister enters":
			var other: bool = apart and ELSEWHERE.has(role)
			var place: Array = (ELSEWHERE if other else INSIDE)[role]
			var door := Train.door(Train.OURS + 1, 1) if other else Train.door(Train.OURS, 1)
			w.go([Ways.at("other_door" if other else "our_door")], 1.1, place[1], [door, place[0]])
		"father down", "grandfather down":
			if role=="grandfather":
				p.wear("elder_up")
				p.shod(true)
			w.go([], 1.6, 20.0, [BY_DOOR if role == "father" else Ways.at("our_door") + Vector3(-1.1, 0, -0.4)], _out())
		"father searches":
			w.go([last_seen, Ways.at("forecourt"), Ways.at("road"), Ways.at("lane_door"), Ways.at("shelter"), Ways.at("lane_middle"), Ways.at("court")], HURRY, NAN, [], _out())
		"father brings", "father last_look":
			w.go([BY_DOOR], HURRY, 180.0)
		"father door":
			if p.position.z > 52.8:
				w.go([], HURRY, 180.0, [BY_DOOR], _out())
			elif p.position.distance_to(BY_DOOR) > 0.6:
				w.go([BY_DOOR], HURRY, 180.0)
		"father stays":
			w.stop()
			p.turn_to(p.position + Vector3(0, 0, 4))
			said.emit("father", "stay_in")
		"father looks_on":
			# Under the clock first: that is what was agreed. Then home, and everywhere on the way.
			w.go([Vector3(-8.0, Ways.STREET, 36.7), Ways.at("road"), Ways.at("lane_door"), Ways.at("court"), Ways.at("shelter"), Ways.at("shop"),
					Ways.at("dyers_corner"), Ways.at("dyers_end"), Ways.at("cart_road_field"), Ways.at("forecourt_east"), Ways.at("square_east"), Ways.at("platform_east"), Ways.at("platform_engine")], WALK + 0.4)
		"mother strips":
			w.go([], WALK, -72.0, [BY_BED])
		"mother carries":
			p.carry("folded_blanket", BLANKET_AT)
			w.go([], WALK, HOME["mother"][1], [HOME["mother"][0]])
		"mother looks", "mother calls":
			w.go([AT_LANE_DOOR], WALK, -90.0)
		"mother returns":
			w.go([HOME["mother"][0]], WALK, HOME["mother"][1])
		"mother goes":
			_takes("mother")
			var to := Ways.at("other_door" if apart else "our_door")
			var needs := minutes_to("mother", to, WALK)
			w.go([to], WALK if clock.minute + needs < FULL else HURRY, 0.0)
			_little_one(w.speed, to, what)
		"father sets_out", "mother sets_out":
			_takes(role)
			# Separate the three silhouettes against the empty tracks. The youngest
			# turns back to her mother while the parents look for the train.
			var middle := Ways.at("platform_middle")
			var rest := Vector3(-0.44, 0, 0.14) if role == "father" else Vector3(0.69, 0, -0.22)
			w.go([middle + rest], WALK, 0.0 if role == "father" else -44.0)
			if role == "mother":
				w.behind = 1.6
				_little_one(WALK, middle + Vector3(1.47, 0, -0.69), what)
				(walkers["sister"] as Walker).facing = -63.0
		"sister goes", "sister sets_out":
			pass
		"grandfather rises":
			p.wear("elder_up")
			p.shod(true)
			p.stand(HOME["grandfather"][0], HOME["grandfather"][1])
			p.be(true)
		"grandfather walks":
			w.go([Ways.at("our_door")], OLD, 0.0)
		"grandfather aboard":
			p.wear("elder")
			p.shod(true)
			p.stand(INSIDE["grandfather"][0], INSIDE["grandfather"][1])
			p.be(true)
		"grandfather stands", "father stands", "mother stands":
			w.stop()
		"lampman comes":
			w.go([LAMPMAN_AT_SHOP], 1.35, 118.0)
		"lampman crosses":
			w.go([LAMPMAN_IN_SHELTER], WALK, 62.0)
			_round_post(w)
		"lampman leaves":
			w.go([Ways.at("dyers_east")], 1.15)
			_round_post(w)
		"lampman gone":
			p.be(false)
	if role == "mother" and what == "enters":
		begin("sister", "enters")
		(walkers["sister"] as Walker).behind = 0.9


## The regular walk already goes through shelter_north. A position
## from an older save can put the middle post across the first step.
static func _round_post(w: Walker) -> void:
	if w.path.is_empty():
		return
	var start := w.who.position
	var nearest := Geometry3D.get_closest_point_to_segment(MIDDLE_POST, start, w.path[0])
	const CLEAR := .07 + .24
	if nearest.distance_to(MIDDLE_POST) >= minf(CLEAR, start.distance_to(MIDDLE_POST)):
		return
	# Get clear on the side we started on, then turn on the lane side.
	var z := start.z
	if start.x < MIDDLE_POST.x:
		var side := -1. if z < MIDDLE_POST.z else 1.
		z = MIDDLE_POST.z + side * maxf(.48, absf(z - MIDDLE_POST.z))
		w.path.push_front(Vector3(start.x, LANE, z))
		w.path.insert(1, Vector3(MIDDLE_POST.x + .80, LANE, z))
	else:
		w.path.push_front(Vector3(MIDDLE_POST.x + .80, LANE, z))


## The little one goes where Mother goes, one step behind her.
func _little_one(speed: float, to: Vector3, what: String) -> void:
	var p: Person = people["sister"]
	if p.seated:
		p.wear("girl_up")
		p.shod(true)
		p.stand(HOME["sister"][0], HOME["sister"][1])
		p.be(true)
	doing["sister"] = what
	since["sister"] = clock.minute
	var w: Walker = walkers["sister"]
	w.go([to], speed, 0.0)
	# She sets out so that she comes after her, wherever she was.
	w.behind = maxf(0.0, (walkers["mother"] as Walker).left() + 0.85 - w.left())


# ---------------------------------------------------------------- keeping the story

func to_save() -> Dictionary:
	var places := {}
	for role in ROLES:
		var p: Person = people[role]
		places[role] = {"doing": doing[role], "since": since[role], "at": [p.position.x, p.position.y, p.position.z], "turn": p.rotation_degrees.y, "figure": p.figure,
				"walk": (walkers[role] as Walker).to_save()}
	return {"people": places, "called": _called, "told_at": told_at, "seen_at_train": seen_at_train, "mother_knows": mother_knows, "said_with": said_with, "apart": apart, "called_on_her": called_on_her,
			"looked_out": looked_out, "took_blanket": took_blanket, "last_seen": [last_seen.x, last_seen.y, last_seen.z]}


## Reads it back. False if it cannot be used: then the morning begins again.
static func valid_record(data: Variant) -> bool:
	if not (data is Dictionary) or not (data.get("people") is Dictionary):
		return false
	var forms := {"father":["father"], "mother":["mother"], "sister":["girl","girl_up"],
			"grandfather":["elder","elder_up"], "lampman":["lampman"]}
	var walking := 0
	for role in ROLES:
		var one: Variant = data["people"].get(role)
		if not one is Dictionary or not one.get("doing") is String or not _place(one.get("at")) is Vector3:
			return false
		if one.get("figure") not in forms[role]:
			return false
		if one.has("walk"):
			if not Walker.valid_walk(one.walk):
				return false
			walking += 1
	return walking == 0 or walking == ROLES.size()


func from_save(data: Variant) -> bool:
	if not valid_record(data):
		return false
	_called = _number(data.get("called"), 0.0)
	told_at = _number(data.get("told_at"), -1.0)
	seen_at_train = _number(data.get("seen_at_train"), -1.0)
	mother_knows = is_same(data.get("mother_knows"), true)
	said_with = str(data.get("said_with", "")) if str(data.get("said_with", "")) in ["father", "mother"] else ""
	apart = is_same(data.get("apart"), true)
	called_on_her = is_same(data.get("called_on_her"), true)
	looked_out = is_same(data.get("looked_out"), true)
	# A morning kept by an older game knows nothing of the blanket. By this minute she has it.
	took_blanket = is_same(data.get("took_blanket", clock.minute >= MOTHER_LOOKS_OUT - 4.0), true)
	var seen: Variant = _place(data.get("last_seen"))
	if seen is Vector3:
		last_seen = seen
	for role in ROLES:
		var one: Dictionary = data["people"][role]
		var p: Person = people[role]
		p.wear("elder_up" if role=="grandfather" and one.doing in ["down","stands"] else one["figure"])
		p.shod(role!="grandfather" or one.doing!="sits")
		p.stand(_place(one["at"]), _number(one.get("turn"), 0.0))
		p.be(one["doing"] != "gone")
		doing[role] = one["doing"]
		since[role] = _number(one.get("since"), clock.minute)
	# Everybody goes on from where they were.
	_father_saw = null
	_looks_back = false
	_next_check = {"father": 1.65, "mother": 0.44}
	# The child's sister may still be a pace behind Mother. Starting Mother's walk
	# again would also restart the sister's, sometimes even after she had boarded.
	if data.people.father.has("walk"):
		for role in ROLES:
			if not (walkers[role] as Walker).resume_walk(data.people[role].get("walk")):
				return false
		if doing.father in ["ahead", "waits", "enters", "holds", "door", "searches", "last_look", "brings", "down", "stays", "sets_out"]:
			_takes("father")
		if doing.mother in ["goes", "enters", "aboard", "stands", "sets_out"]:
			_takes("mother")
		elif doing.mother == "carries":
			people.mother.carry("folded_blanket", BLANKET_AT)
		return true
	# Older saves lack individual paths.
	for role in ROLES:
		if role != "sister" and not doing[role] in ["rises", "aboard", "stays"]:
			_set_out(role, doing[role])
	return true


static func _place(v: Variant) -> Variant:
	if v is Array and v.size() == 3 and v.all(func(x: Variant) -> bool: return (x is float or x is int) and is_finite(x) and absf(x)<200.0):
		return Vector3(v[0], v[1], v[2])
	return null


static func _number(v: Variant, otherwise: float) -> float:
	return float(v) if (v is float or v is int) and is_finite(v) and absf(v)<100000.0 else otherwise
