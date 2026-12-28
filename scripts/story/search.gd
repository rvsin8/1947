extends RefCounted
## Masi receives a copy, walks the width of the quilt-makers' lane,
## then comes back. Her turn can be interrupted at any point. Both
## legs are measured from the town clock and survive leaving the game.
const INSIDE := Vector3(6.94,0,-24.08)
const DOOR := Vector3(6.03,0,-21.34)
const STEP := Vector3(6.08,0,-20.05)
const FRONT := Vector3(-0.94,0,-10.18)
const BACK := Vector3(-10.46,0,-10.43)
const PACE := 1.38
const FACE_FOR := 11.75
const SET_OUT := 1.00
const AT_FRONT := 13.10
const LEAVE_FRONT := 30.3
const AT_BACK := 37.5
const LEAVE_BACK := 54.5
const HOME := 71.75
const WAY_OUT := [INSIDE, Vector3(6.07,0,-23.1), DOOR, STEP, FRONT]
const WAY_IN := [STEP,DOOR,Vector3(6.07,0,-23.1),INSIDE]


static func _walk(path: Array, along: float) -> Vector3:
	for i in range(1,path.size()):
		var start: Vector3 = path[i-1]
		var end: Vector3 = path[i]
		var distance := start.distance_to(end)
		if along<distance:
			return start.lerp(end,clampf(along/distance,0.0,1.0))
		along -= distance
	return path.back()


static func _searching(t: float) -> Vector3:
	if t<SET_OUT:
		return INSIDE
	if t<AT_FRONT:
		return _walk(WAY_OUT,(t-SET_OUT)*PACE)
	if t<LEAVE_FRONT:
		return FRONT
	if t<AT_BACK:
		return _walk([FRONT,BACK],(t-LEAVE_FRONT)*PACE)
	if t<LEAVE_BACK:
		return BACK
	return _walk([BACK]+WAY_IN,(t-LEAVE_BACK)*PACE)


static func at(t: float, turned := -1.0) -> Vector3:
	if turned<0.0 or t<turned:
		return _searching(t)
	# On the way in she can carry on. Near the door reverse her steps
	# without cutting through the thickness of the wall.
	if turned>=LEAVE_BACK:
		return _searching(t)
	var start := _searching(turned)
	var metres := (t-turned)*PACE
	if start.z<=-23.10:
		return _walk([start,INSIDE],metres)
	if start.z<=DOOR.z:
		return _walk([start]+WAY_IN.slice(2),metres)
	if start.z<=STEP.z:
		return _walk([start]+WAY_IN.slice(1),metres)
	return _walk([start]+WAY_IN,metres)


static func standing_at_an_arch(t: float) -> bool:
	return (t>=AT_FRONT and t<LEAVE_FRONT) or (t>=AT_BACK and t<LEAVE_BACK)


static func in_the_lane(t: float) -> bool:
	return t>=SET_OUT and t<HOME and _searching(t).z>DOOR.z
