extends RefCounted
## The far end of the telephone made into a local measure.
## No timed keystrokes. Either step can wait for the child.
const Hands := preload("res://scripts/world/detail/yardstick.gd")
const Marks := preload("res://scripts/world/detail/height_marks.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Player := preload("res://scripts/world/player.gd")
const Person := preload("res://scripts/world/person.gd")
const ABOVE := .101
const OPEN := 2.56
const LOWER := 1.93
const WRITE := 2.08
const AT := Vector3(2.241,0,-4.196)
const BACK := Vector3(2.698,0,-3.308)
const WAY: Array[Vector3] = [Vector3(1.25,.0,-.1),Vector3(1.22,.0,-1.782),
	Vector3(1.91,.0,-2.927),Vector3(2.19,.0,-3.797),AT]
const SISTER := [
	["sister","Who's the blue one?"],
	["child","Salma. She's come from Amritsar."],
	["sister","She's taller than me."],
	["child","Only by that much."],
	["sister","When she grows again, what if we're gone?"],
	["child","I'll leave the pencil."],
	["sister","Turn it round. She might prick her finger."],
]
var phase := ""
var time := .0
var first := Vector3.ZERO
var hands: Hands
var next := 0
var _approach: Array[Vector3] = []
var _stood := false
var _walking := .0


func begin(s: Node) -> void:
	var h: Marks = s.stage.heights
	s.add_spot("measure","look at our heights",h.HERE,h.look.bind(s)).reaching(1.38).only(
		func() -> bool: return s.doings.measure!="spool")
	s.add_spot("hang","measure Salma with the blue thread",h.HERE,_start.bind(s)).reaching(1.39).only(
		func() -> bool: return s.doings.measure=="spool" and not s.player.crouching and s.player.position.y<.12)
	if phase!="":
		_enter(s,true)
	elif s.doings.measure=="mark":
		_stand(s)


func _start(s: Node) -> void:
	if s.doings.measure!="spool" or phase!="":
		return
	phase = "open"
	first = s.player.position
	_enter(s,false)
	s._keep()


func _enter(s: Node, restoring: bool) -> void:
	var child: Player = s.player
	s.speaking = true
	child.can_move = false
	child.seat_eye = Player.STAND_EYE
	child.velocity = Vector3.ZERO
	s.hud.drop_hint()
	if phase=="sister":
		_stand(s)
		_words(s)
		return
	if not is_instance_valid(hands):
		hands = Hands.new()
		s.stage.add_child(hands)
		hands.build()
	if not restoring:
		s.sounds.play("thread",null,-4.)
	_pose(s,0.)


func _since_start() -> float:
	match phase:
		"open":
			return time
		"lower":
			return OPEN+time
		"write":
			return OPEN+LOWER+time
	return OPEN+LOWER+WRITE


func _stand(s: Node) -> void:
	_stood = true
	var little: Person = s.person("sister")
	little.wear("girl_up")
	little.stand(AT,18.)
	little.be(true)
	little.gaze = s.player


## She comes around the bed while Kiran faces the post. The path is
## also traversed from the same end on a mid-action reload.
func _sister(s: Node, passed: float) -> void:
	if _stood or _since_start()<.83:
		return
	var little: Person = s.person("sister")
	if _approach.is_empty():
		little.wear("girl_up")
		little.be(true)
		little.gaze = Marks.HERE
		_approach = WAY.duplicate()
		passed = maxf(_walking,_since_start()-.83)
		_walking = .0
	_walking += passed
	little.go_along(_approach,passed*1.36,passed)
	if _approach.is_empty():
		little.halt()
		little.turn_to(BACK)
		_stood = true


func _pose(s: Node, dt: float) -> void:
	var child: Player = s.player
	var marks: Marks = s.stage.heights
	var clock := _since_start()
	var down := smoothstep(.12,.96,clock-OPEN)
	var writing := clock-OPEN-LOWER
	var stroke := smoothstep(.15,.93,writing)
	var retire := smoothstep(1.19,WRITE,writing)
	child.position = first.lerp(Hands.REST,smoothstep(.0,.84,clock)).lerp(BACK,retire)
	_sister(s,dt)
	var height := Marks.SALMA+ABOVE*(1.-down)
	var open := smoothstep(.88,2.03,clock)
	var raised := smoothstep(.55,1.21,clock)*(1.-smoothstep(1.,1.61,writing))
	# The pencil is put back above the old lines.
	hands.visible = raised>.05
	marks.pencil.visible = not hands.visible
	if hands.visible:
		hands.put(child.position,lerpf(.90,height,raised),stroke,open*raised)
	marks.mark(stroke)
	if Settings.steady_view:
		return
	var floor_view := smoothstep(1.18,2.54,clock)*(1.-smoothstep(.89,1.91,clock-OPEN))
	var high := lerpf(height,.117,floor_view)
	var target := Marks.BASE+Vector3(-.028,high,.0)
	target = target.lerp(Vector3(2.48,1.124,-4.206),retire)
	var sight := target-child.eyes()
	var a := 1.-exp(-dt*7.1)
	child.yaw = lerp_angle(child.yaw,atan2(-sight.x,-sight.z),a)
	child.pitch = lerpf(child.pitch,atan2(sight.y,Vector2(sight.x,sight.z).length())-.023,a)


func advance(s: Node, dt: float) -> void:
	if phase not in ["open","lower","write"]:
		return
	var duration := _duration(phase)
	time = minf(time+dt,duration)
	_pose(s,dt)
	if phase=="write" and time>=WRITE:
		s.doings.measure = "mark"
		s.hud.prompt("")
		phase = "sister"
		hands.visible = false
		_words(s)


func offer(s: Node) -> void:
	if phase not in ["open","lower"] or time<_duration(phase):
		s.hud.prompt("")
		return
	var string := phase=="open"
	s.hud.prompt("E: lower the knot to the stone" if string else "E: draw Salma’s line")
	if s._use_now:
		phase = "lower" if string else "write"
		time = 0.
		s.hud.prompt("")
		s.sounds.play("thread" if string else "pencil",null,-3.)
		s._keep()


func _words(s: Node) -> void:
	while next<SISTER.size():
		s._keep()
		await s._say_one(SISTER[next],Callable())
		next += 1
	phase = ""
	s.speaking = false
	s.player.seat_eye = .0
	s._free()
	s.look_ahead()
	s._keep()


static func _duration(p: String) -> float:
	return OPEN if p=="open" else (LOWER if p=="lower" else WRITE)


func record() -> Dictionary:
	if phase=="":
		return {}
	return {"phase":phase,"time":time,"next":next,"walk":_walking,"start":[first.x,first.y,first.z]}


func read(data: Variant, value: String) -> void:
	if not data is Dictionary or data.get("phase") not in ["open","lower","write","sister"]:
		return
	if value!=("mark" if data.phase=="sister" else "spool"):
		return
	var point: Variant = data.get("start")
	if not point is Array or point.size()!=3:
		return
	for x in point+[data.get("next"),data.get("time")]:
		if (not x is float and not x is int) or not is_finite(x):
			return
	first = Vector3(point[0],point[1],point[2])
	if first.distance_to(Marks.BASE)>1.46 or absf(first.y)>.16 or first.z<-4.32:
		return
	var walked: Variant = data.get("walk")
	if (walked is int or walked is float) and is_finite(walked):
		_walking = clampf(walked,.0,12.)
	phase = data.phase
	next = clampi(int(data.next),0,SISTER.size()-1)
	time = clampf(data.time,.0,_duration(phase))
