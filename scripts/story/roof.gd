extends RefCounted
## Kiran crosses the south parapet of the north rooms on the courtyard
## ladder. The same action runs backwards coming home.
const Exchange := preload("res://scripts/story/operator.gd")
const Climbing := preload("res://scripts/world/detail/climbing.gd")
const Terrace := preload("res://scripts/world/detail/terrace.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Player := preload("res://scripts/world/player.gd")
const FOOT := Vector3(-.15,0,-2.72)
const LAND := Vector3(-.15,Terrace.FLOOR,-5.49)
const REST := Vector3(-.15,4.086,-4.690)
const BELOW := Vector3(-.15,1.54,-3.53)
const ABOVE := Vector3(-.15,4.230,-4.56)
const START := .81
const LENGTH := 4.69
const STEP_OVER := 1.43
const TRIP := START+LENGTH+STEP_OVER
const RISE := .34
const INCLINE := 17.5
const RUNGS := 13

var line := Exchange.new()
var climbing := false
var up := false
var time := 0.0
var _from := Vector3.ZERO
var _face := Vector2.ZERO
var _last := 0
var hands: Climbing


func begin(s: Node) -> void:
	line.begin(s)
	s.add_spot("up","climb to our roof",BELOW,_start.bind(s,true)).reaching(1.955).only(
		func() -> bool: return _near(s.player.position,true))
	s.add_spot("down","climb down to the courtyard",ABOVE,_start.bind(s,false)).reaching(1.79).only(
		func() -> bool: return _near(s.player.position,false))
	if climbing:
		_grip(s,true)


static func _near(at: Vector3, going_up: bool) -> bool:
	if going_up:
		return absf(at.y)<.15 and at.z>=-3.055 and at.distance_to(FOOT)<1.64
	return Terrace.upstairs(at) and at.distance_to(LAND)<1.55


func _start(s: Node, higher: bool) -> void:
	if climbing or s.choosing() or not _near(s.player.position,higher):
		return
	up = higher
	climbing = true
	time = 0.0
	_from = s.player.position
	_face = Vector2(s.player.yaw,s.player.pitch)
	_grip(s,false)
	s._keep()


func _grip(s: Node, continuing: bool) -> void:
	s.speaking = true
	if not is_instance_valid(hands):
		hands = Climbing.new()
		s.stage.add_child(hands)
	var child: Player = s.player
	child.can_move = false
	child.can_look = false
	child.seat_eye = Player.STAND_EYE
	child.velocity = Vector3.ZERO
	_move(child)
	if continuing:
		child._mark_eyes()
		child._eyes_before = child._eyes_now
		child._aim()
	_last = floori(_phase())


func _phase() -> float:
	return clampf((time-(START if up else STEP_OVER))/LENGTH,0.,1.)*RUNGS


func advance(s: Node, dt: float) -> void:
	line.advance(s,dt)
	if not climbing:
		return
	time += dt
	var rung := floori(_phase())
	var child: Player = s.player
	if rung>_last:
		s.sounds.play("rung",null,-3.)
		if rung in [4,10]:
			s.sounds.play("flex",child.position+Vector3.UP*.4,-10.,8.)
	_last = rung
	if time>=TRIP:
		var at := LAND if up else FOOT
		child.place(at,rad_to_deg(child.yaw),rad_to_deg(child.pitch))
		s.sounds.step(at,false)
		hands.visible = false
		climbing = false
		s.speaking = false
		s._free()
		s._keep()
		return
	_move(child)


func _move(child: Player) -> void:
	var enter := smoothstep(0.,START if up else STEP_OVER,time)
	var over := clampf((time-(START if up else STEP_OVER)-LENGTH)/(STEP_OVER if up else START),0.,1.)
	var rise := _phase()
	var fraction := rise-floorf(rise)
	if not Settings.steady_view:
		rise += (smoothstep(.075,.99,fraction)-fraction)*.60
	var step := rise if up else RUNGS-rise
	var along := maxf(0.,step*RISE-.06*smoothstep(0.,1.,step))
	var turn := deg_to_rad(INCLINE)
	var high := along*cos(turn)
	var p := Vector3(FOOT.x,high,FOOT.z-.29-along*sin(turn))
	var x := sin(step*PI)
	if not Settings.steady_view:
		p.x += x*.026
	var angle := lerpf(.219,-.318,smoothstep(5.,10.7,step)) if up else -.64
	if up:
		p = _from.lerp(p,enter)
		p = p.lerp(REST,smoothstep(0.,.48,over))
		p = p.lerp(LAND,smoothstep(.32,1.,over))
		angle = lerpf(angle,-.078,smoothstep(.38,1.,over))
	else:
		# Back over the wall to find the top rung with one foot.
		var on := smoothstep(0.,.60,enter)
		p = _from.lerp(REST,on).lerp(p,smoothstep(.39,1.,enter))
		p = p.lerp(FOOT,smoothstep(.02,.96,over))
		angle = lerpf(angle,-.073,smoothstep(.0,.83,over))
	var grip := smoothstep(.36,.91,enter) if up else 1.-smoothstep(.03,.64,over)
	hands.reach(p,step,grip)
	child.position = p
	if not Settings.steady_view:
		child.yaw = lerp_angle(_face.x,0.,enter)
		child.pitch = lerpf(_face.y,angle,enter)
	else:
		child.yaw = _face.x
		child.pitch = _face.y


## Reloading a climb restores the same step, never a fall in the yard.
func record() -> Dictionary:
	if not climbing:
		return {}
	return {"up":up,"time":time,"start":[_from.x,_from.y,_from.z,_face.x,_face.y]}


func read(data: Variant) -> void:
	if not data is Dictionary or not data.get("up") is bool:
		return
	var start: Variant = data.get("start")
	if not start is Array or start.size()!=5:
		return
	for v in start+[data.get("time")]:
		if (not v is int and not v is float) or not is_finite(v):
			return
	var at := Vector3(start[0],start[1],start[2])
	if not _near(at,data.up) or absf(start[3])>TAU or absf(start[4])>1.36 or data.time<0. or data.time>=TRIP:
		return
	time = data.time
	up = data.up
	_from = at
	_face = Vector2(start[3],start[4])
	climbing = true
