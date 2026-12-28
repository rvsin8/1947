extends "res://tests/run_tests.gd"
## godot --headless --path . --script res://tests/rail_departure/shelter.gd
## Walkers follow their paths without sliding against the world. Check whole
## segments, including the short stretch between two physics samples.

const Household := preload("res://scripts/story/household.gd")
const Lane := preload("res://scripts/world/lane.gd")
const Person := preload("res://scripts/world/person.gd")
const TownClock := preload("res://scripts/world/town_clock.gd")
const Walker := preload("res://scripts/world/walker.gd")
const Ways := preload("res://scripts/world/ways.gd")
const POST := Lane.SHELTER + Vector3(1.25, 0, 0)
const CLEAR := 0.07 + 0.24  # Middle post and adult radii.


func _run() -> void:
	await process_frame
	var people := {}
	for role in Household.ROLES:
		people[role] = Person.new(role)
	var home := Household.new(TownClock.new(), people, null, null)
	_leg(home, "crosses", Household.LAMPMAN_AT_SHOP, Household.LAMPMAN_IN_SHELTER)
	_leg(home, "leaves", Household.LAMPMAN_IN_SHELTER, Ways.at("dyers_east"))
	for person: Person in people.values():
		person.free()
	for words in complaints.take():
		check(false, words)
	_report()


func _leg(home: Household, action: String, start: Vector3, goal: Vector3) -> void:
	_group = action
	var walker: Walker = home.walkers["lampman"]
	walker.who.position = start
	home.begin("lampman", action)
	var direct := home.ways.way(start, goal)
	var route := walker.path.duplicate()
	var ticks := 60.0 / walker.speed
	same(route[-1], goal, "destination")
	same(ceili(Ways.length(start, route) * ticks), ceili(Ways.length(start, direct) * ticks), "arrival tick")
	check(_clear(start, route), "the lampman clears the middle post")
	check(_resumes(home, start, route), "resume on the current route")
	# Include both routes used by older saves. One passed between the
	# two bays. The next went around the post by a detour in the lane.
	for turn in [Ways.at("shelter"), Vector3(-7.50, Ways.LANE, -.111)]:
		var old := direct.duplicate()
		var i := old.find(Ways.at("shelter_north"))
		if check(i>=0,"regular walk uses the north bay"):
			old[i] = turn
			check(_resumes(home,start,old),"resume on former route via "+str(turn))
	for delta in [Vector3(-.04,0,.07), Vector3(.04,0,-.04), Vector3(.03,0,.08)]:
		var at: Vector3 = POST + delta
		walker.who.position = at
		home._set_out("lampman", action)
		check(_clear(at,walker.path) and walker.path[-1]==goal,"step clear of the post on restore")


func _resumes(home: Household, start: Vector3, path: Array[Vector3]) -> bool:
	# Rebuild the walk as from_save does, at points along both versions.
	var walker: Walker = home.walkers["lampman"]
	var a := start
	for b in path:
		for sample in 30:
			var pos := a.lerp(b, sample / 30.0)
			walker.who.position = pos
			home._set_out("lampman", home.doing["lampman"])
			if not _clear(pos, walker.path) or walker.path[-1] != path[-1]:
				note("resuming at %s" % pos)
				return false
		a = b
	return true


func _clear(start: Vector3, path: Array[Vector3]) -> bool:
	var a := start
	for b in path:
		# An older save may already overlap the post. In that case the very
		# first segment must move out without passing any closer to the post.
		var nearest := Geometry3D.get_closest_point_to_segment(POST, a, b)
		if nearest.distance_to(POST) + 0.00001 < minf(CLEAR, a.distance_to(POST)) or b.distance_to(POST) < CLEAR:
			return false
		a = b
	return true
