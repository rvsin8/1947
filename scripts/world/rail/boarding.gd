extends RefCounted
## Draw a person from the same cloth and meshes while stepping
## between two crowds. Both the route and the stride come from the
## station clock. Looking at the steps cannot postpone a departure.
const Crowd := preload("crowd.gd")
const Train := preload("train.gd")
const Stride := preload("res://scripts/world/stride.gd")
const Person := preload("res://scripts/world/person.gd")
const BASE := Vector3(.0,Train.RAIL,Train.TRACK)
const DOORSTEP := 52.764
const AISLE := Train.TRACK-.914
const PASS := 52.315
const HOME := 0
const WALK := 1
const THERE := 2


class Walk:
	var who: int
	var slot: int
	var path: Array[Vector3] = []
	var distances: Array[float] = []
	var total := .0
	var from_turn := .0
	var to_turn := .0
	var speed := 1.03
	var first := .0
	var last := .0
	var door := .0
	var offset := .0
	var style := ""
	var colour: Color
	var actor: Node3D
	var feet := Stride.new()
	var scale := 1.
	var phase := -1
	var here := Vector3.ZERO

	func through(at: Vector3) -> void:
		if not path.is_empty():
			var d := at.distance_to(path.back())
			if d<.0001:
				return
			total += d
		distances.append(total)
		path.append(at)

	func plan(turn1: float, turn2: float, metres: float) -> void:
		from_turn = deg_to_rad(turn1)
		to_turn = deg_to_rad(turn2)
		speed = metres
		first = door-offset/(speed*Train.SECONDS)
		last = first+total/(speed*Train.SECONDS)

	func sample(along: float) -> Vector3:
		if along<=.0:
			return path.front()
		for i in range(1,distances.size()):
			if along<=distances[i]:
				var f := (along-distances[i-1])/(distances[i]-distances[i-1])
				return path[i-1].lerp(path[i],f)
		return path.back()

	func state(at: float) -> int:
		return HOME if at<first else (WALK if at<last else THERE)

	func place(station: Node3D, state_now: int, minute: float, child: Vector3) -> void:
		if phase!=state_now:
			if phase==WALK:
				actor.visible = false
				actor.queue_free()
				actor = null
			phase = state_now
			if phase!=WALK:
				here = path.front() if phase==HOME else path.back()
				return
			feet.fit(style,Crowd.height(style))
			scale = Person.ADULT/float(Person.MODELLED.get(style,Person.ADULT))
			actor = Crowd.walker(station,"OnTheSteps",style,colour,scale,feet)
		if phase!=WALK:
			return
		var along := clampf((minute-first)*Train.SECONDS*speed,.0,total)
		here = sample(along)
		var ahead := sample(along+.173)-sample(along-.173)
		var angle := atan2(ahead.x,ahead.z)
		var start := smoothstep(.0,.37,along)
		var end := smoothstep(.0,.452,total-along)
		angle = lerp_angle(from_turn,angle,start)
		angle = lerp_angle(to_turn,angle,end)
		actor.rotation.y = angle
		# Yield towards the buildings if a child occupies the edge.
		# The last steps through the narrow door stay on the ramp.
		var avoidance := 1.-smoothstep(.197,.987,here.distance_to(child))
		var side := smoothstep(50.99,51.72,here.z)*(1.-smoothstep(52.318,52.647,here.z))
		var moving := minf(start,end)
		actor.position = here-Vector3.BACK*(moving*side*avoidance*.42)
		var stride := along*PI/(feet.span*scale)
		feet.pose(stride)
		if actor.has_method("go"):
			actor.call("go",moving,stride)
			return
		for part: MultiMeshInstance3D in actor.get_children():
			part.set_instance_shader_parameter(&"plant_l",feet.left)
			part.set_instance_shader_parameter(&"plant_r",feet.right)
			part.set_instance_shader_parameter(&"pelvis",feet.body)
			part.set_instance_shader_parameter(&"gait",Vector2(moving,stride))
			if style=="elder_up":
				part.set_instance_shader_parameter(&"staff",feet.staff)


var passengers: Array[Walk] = []
var down: Walk
var back: Walk
var _driver := -1
var _woman: Walk


func fit(station: Node3D) -> void:
	var people: Array = station.waiting.get_meta("each")
	var places: Array = station.aboard.get_meta("each")
	for i in station.BOARDING.size():
		var b: Array = station.BOARDING[i]
		var who: int = b[0]
		var at: Vector3 = people[who].at
		var place: Vector3 = BASE+places[i].at
		var w := _walker(station,who)
		w.slot = i
		w.door = b[1]
		var x := _gate(b[2],at.x,place.x,station.PLATFORM_WEST)
		var where: float = station.FLOOR
		var bend := signf(x-at.x)
		w.through(at)
		var approach := at.x
		match who:
			1: approach = -15.125
			3: approach = -18.996
			8: approach = 4.649
			9: approach = 7.822
			12: approach = -24.799
			17: approach = -35.686
		if at.z<50.61:
			w.through(Vector3(approach,where,50.836))
		w.through(Vector3(approach+bend*.087,where,52.335 if who in [12,15] else 51.944))
		if absf(x-approach)>.715:
			w.through(Vector3(x-bend*.355,where,PASS))
		w.through(Vector3(x,where,DOORSTEP))
		w.through(Vector3(x,place.y,Train.TRACK-Train.Shapes.HALF))
		w.offset = w.total
		w.through(Vector3(x,place.y,AISLE))
		w.through(Vector3(place.x,place.y,AISLE))
		w.through(place)
		var speed := (.864 if w.style=="elder_up" else (1.146 if w.style=="girl_up" else 1.081))
		w.plan(station.WAITING[who][3],b[5],speed)
		passengers.append(w)
		if who==station.WOMAN:
			_woman = w
	_cab(station,people[station.DRIVER].at)


func _walker(station: Node3D, who: int) -> Walk:
	var w := Walk.new()
	w.who = who
	w.style = station.WAITING[who][0]
	w.colour = station.WAITING[who][4]
	return w


static func _gate(car: int, x: float, end: float, west: float) -> float:
	var a := Train.door(car,0).x
	var b := Train.door(car,1).x
	if a<west:
		return b
	var left := absf(a-x)+absf(a-end)
	var right := absf(b-x)+absf(b-end)
	return a if left<right else b


func _cab(station: Node3D, on_platform: Vector3) -> void:
	var engine: Train = station.train
	var cab: Vector3 = BASE+engine.crew.get_parent().position+engine.crew.get_meta("each")[0].at
	var steps := Train.FRONT-10.523
	var facing: float = station.WAITING[station.DRIVER][3]
	down = _walker(station,station.DRIVER)
	down.through(cab)
	down.through(Vector3(steps,cab.y,Train.TRACK-1.02))
	down.through(Vector3(steps,1.43,Train.TRACK-1.31))
	down.through(Vector3(steps,.959,Train.TRACK-1.427))
	down.through(Vector3(steps,station.FLOOR,52.6))
	down.through(Vector3(steps+.391,station.FLOOR,52.236))
	down.through(on_platform)
	down.offset = down.total
	down.door = station.DRIVER_ABOUT[0]
	down.plan(126.,facing,.934)
	back = _walker(station,station.DRIVER)
	for i in range(down.path.size()-1,-1,-1):
		back.through(down.path[i])
	back.door = station.DRIVER_ABOUT[1]
	back.plan(facing,126.,.982)


func move(station: Node3D, minute: float, child: Vector3) -> void:
	for w in passengers:
		var next := w.state(minute)
		if next!=w.phase:
			Crowd.be(station.waiting,w.who,next==HOME)
			Crowd.be(station.aboard,w.slot,next==THERE)
		if next!=w.phase or next==WALK:
			w.place(station,next,minute,child)
	var arriving := down.state(minute)
	var departing := back.state(minute)
	var driver := HOME if arriving==HOME or departing==THERE else (
		WALK if arriving==WALK or departing==WALK else THERE)
	if driver!=_driver:
		Crowd.be(station.waiting,station.DRIVER,driver==THERE)
		Crowd.be(station.train.crew,0,driver==HOME)
		_driver = driver
	down.place(station,arriving,minute,child)
	back.place(station,departing,minute,child)


func woman_position(train: Train) -> Vector3:
	if _woman.phase==THERE:
		return _woman.here+train.position-BASE
	if _woman.phase==WALK:
		return _woman.actor.position
	return _woman.path.front()


func aboard(who: int) -> bool:
	for w in passengers:
		if w.who==who:
			return w.phase==THERE
	return false
