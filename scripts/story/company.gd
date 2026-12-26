extends RefCounted
## One set of footprints across the eastern edge of the fields, through
## the station square, and out the gate. The family's place is a function
## of their time on the road. Kiran can overtake them or fall behind.
const Fields := preload("res://scripts/world/detail/fields.gd")
const Road := preload("res://scripts/story/passage_time.gd")
const EAST := Vector3(Road.CITY,0,Road.CITY_Z)
const WALKERS := {"father":[5.0,0.98],"mother":[3.0,0.35],"sister":[2.25,-0.62],"grandfather":[0.2,1.04]}
const ORDER := {"mother":0.0,"sister":1.15,"father":2.8,"grandfather":4.4}
const PACE := 1.78
const REST_AT := 94.0
const REST_FOR := 14.0
const BOARD_AT := 239.0
const SIGN := Vector3(-9.50,1.86,4.60)


static func on_road(role: String, time: float, stop: Vector3) -> Vector3:
	var track: Array = WALKERS[role]
	var walked := time - clampf(time-REST_AT,0.0,REST_FOR)
	var end := EAST + stop
	var x: float = minf(end.x,26.7 + track[0] + walked * PACE)
	var from := Fields.path(x,track[1])
	# Keep clear of the benches and the two legs of the station sign.
	from.z = lerpf(from.z,EAST.z + 6.39 + track[1]*0.61,smoothstep(391.0,403.0,x))
	from.z = lerpf(from.z,end.z,smoothstep(412.0,end.x,x))
	return from


static func _along(points: Array, distance: float) -> Vector3:
	for i in range(1,points.size()):
		var here: Vector3 = points[i-1]
		var to: Vector3 = points[i]
		var metres := here.distance_to(to)
		if distance < metres:
			return here.lerp(to,clampf(distance / metres,0.0,1.0))
		distance -= metres
	return points.back()


## Alighting passengers turn away from the edge and follow the platform
## parallel to the train. They do not share the child's camera or velocity.
static func from_train(role: String, time: float, stop: Vector3) -> Vector3:
	var other := role in ["father","grandfather"]
	var door := Road.Shapes.DOORS[0] - Road.Shapes.DOORS[1] if other else 0.0
	var delay: float = ORDER[role] * 1.08
	var seconds := time - delay
	var from := Vector3(door,0,10.83)
	var around := Vector3(door + 1.88,0,7.09 if other else 7.55)
	return EAST + _along([from,around,stop],maxf(0.0,seconds) * 1.38)


## When Kiran goes through the arch ahead of the walkers, her father
## makes a separate search. He never walks straight to the same door.
static func to_pump(time: float, stop: Vector3, word: bool) -> Vector3:
	var path := [stop, Vector3(5.70,0,3.85),Vector3(6.27,0,1.39),Vector3(6.64,0,-0.36)]
	if word:
		path.append_array([Vector3(6.63,0,1.52),Vector3(4,0,2.63),Vector3(2.71,0,2.17)])
	return EAST+_along(path,maxf(0.0,time-2.50)*1.22)


## Two routes through the same archway wall. The group may follow Kiran
## into the lane even if she has stopped to talk to someone behind her.
static func through(role: String, time: float, stop: Vector3, rear: bool) -> Vector3:
	var row: float = ORDER[role]
	var side := -0.19 if role in ["sister","mother"] else 0.32
	var arch := (-10.0 if rear else 0.0) + side
	var path := [stop,Vector3(3.47+side,0,3.85),Vector3(3.45+side,0,0.02),Vector3(1.04+side,0,-3.86)]
	if rear:
		path = [stop,Vector3(-8.25+side,0,3.65),Vector3(arch,0,-3.28)]
	path.append_array([Vector3(arch,0,-6.64),Vector3(arch,0,-10.4),Vector3(4.4+side,0,-14.4)])
	var end := Vector3(3.76+row,0,-18.36+side)
	path.append(end)
	return EAST + _along(path,maxf(0.0,time-1.0-row*1.47)*1.38)
