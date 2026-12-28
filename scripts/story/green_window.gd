extends "res://scripts/story/operator.gd"
## Sunday. The other child has come from the city Kiran hopes to reach.
## She cannot bring the marks her mother made on their old door.
const Reel := preload("res://scripts/world/detail/reel.gd")
const SEWING := 40.*Clock.PACE
const COUSIN := [
	["noor","Can you hear me? I have to go for my fitting at twenty to ten."],
	["child","I can hear you. Who's there with you?"],
	["noor","Salma. My cousin. She and her mother came from Amritsar last night."],
	["noor","She wants her door."],
	["child","Which door?"],
	["noor","The blue one with a bird on it. Her mother stood her up against the post every year."],
	["child","For her height? We've got one too."],
	["noor","I cut a thread just as tall as she is now. Have you room on yours?"],
]
const ROOM := [
	["room","Between my sister and me. Send it over."],
	["here","Keep it where she can see it."],
]
const BED := [
	["child",ROOM[1][1]],
	["noor","We could do it by the window."],
	["child","Open the shutter first."],
	["noor","I know. The paint sticks. We'll have to do it on the shutter."],
]
const SEND := [
	["child",ROOM[0][1]],
	["noor","Here it comes. Put your end down a little."],
]
const ARRIVED := [
	["child","Got it."],
	["noor","The knot goes at her feet."],
	["child","Tell her we'll put her on the post by the ladder."],
	["noor","She says take a bit off for her plait."],
	["child","Then I'd have to take a bit off mine."],
]
const FITTING := [
	["narrator","The red tin was on the sill. When I tapped mine I could see hers move."],
]
const AGAIN_SOON := [
	["noor","She's asking how tall she'll be next year."],
	["child","Tell her we'll have to do it again."],
]
var reel := Reel.new()
var send := false
var _catch_time := .0


func _remaining(s: Node) -> float:
	return SEWING-s._packing.elapsed


func _waiting(s: Node) -> bool:
	return s.doings.measure==""


func connected() -> bool:
	return phase in ["slide","arrived"] or super.connected()


func _phases() -> Array:
	return super._phases()+["slide","arrived"]


func _conversation(s: Node) -> void:
	if phase=="hello":
		await _line(s,COUSIN)
		phase = "choose"
	if phase=="choose":
		s._keep()
		send = (await s.ask(ROOM))=="room"
		phase = "answer"
	if phase=="answer":
		if send:
			await _line(s,SEND)
			phase = "slide"
		else:
			s.doings.measure = "declined"
			await _line(s,BED)
	if phase=="slide":
		_answer = 1.
		_pose(s,.0)
		reel.hang(toy)
		s._keep()
	if phase=="arrived":
		reel.hang(toy)
		await _line(s,ARRIVED)
		reel.ring.visible = false
	if phase=="late":
		if s.doings.measure=="":
			s.doings.measure = "late"
		await _line(s,FITTING)
	if phase=="again":
		await _line(s,AGAIN_SOON)


func _pose(s: Node, dt: float) -> void:
	toy.lowered = reel.drop if phase in ["slide","arrived"] else -1.
	super._pose(s,dt)


func advance(s: Node, dt: float) -> void:
	super.advance(s,dt)
	if phase=="arrived" and is_instance_valid(reel.ring):
		_catch_time += dt
		reel.drop = move_toward(reel.drop,.30,dt*.80)
		reel.swing *= exp(-dt*9.)
		reel._pose(toy)
		if _catch_time<1.46:
			_follow(s,dt,.0)
		elif _catch_time-dt<1.46:
			_focus = .69
		return
	if phase!="slide":
		return
	var caught := reel.advance(s,toy,dt)
	_follow(s,dt,reel.speed*.21)
	if caught:
		s.doings.measure = "spool"
		phase = "arrived"
		s.hud.prompt("")
		s.sounds.play("tin",null,-4.)
		await _conversation(s)
		_leave(s)


## Look just ahead of the falling spool so its knot stays above the
## caption. Steady view leaves the angle entirely to the player.
func _follow(s: Node, dt: float, lead: float) -> void:
	if Settings.steady_view:
		return
	var u := maxf(Reel.END,lerpf(1.-Reel.END,Reel.END,reel.along)-lead/toy.span)
	var sight: Vector3 = toy.point(u)-s.player.eyes()
	var dist := Vector2(sight.x,sight.z).length()
	var pitch := atan2(sight.y-.110,dist)-.054
	s.player.pitch = lerpf(s.player.pitch,pitch,1.-exp(-dt*6.1))
	s.player.yaw = lerp_angle(s.player.yaw,atan2(-sight.x,-sight.z)+.067,1.-exp(-dt*5.7))


func _leave(s: Node) -> void:
	var carrying := phase=="arrived"
	super._leave(s)
	if carrying:
		s.hud.hint("Our heights are on the doorpost beside the ladder. The blue thread is in my pocket.",10.)


func offer(s: Node) -> void:
	if phase!="slide":
		super.offer(s)
		return
	if s._use_now:
		reel.low = not reel.low
		s.sounds.play("twang",null,-7.)
		s._keep()
	s.hud.prompt("E: raise the tin to slow the spool" if reel.low else "E: lower the tin to bring the spool over",reel.along)


func record() -> Dictionary:
	var data := super.record()
	data["reel"] = reel.record()
	data["send"] = send
	data["catch"] = _catch_time
	return data


func read(data: Variant) -> void:
	super.read(data)
	if data is Dictionary:
		reel.read(data.get("reel"))
		_catch_time = _value(data,"catch",32.)
		send = is_same(data.get("send"),true)
		if phase in ["slide","arrived"]:
			_answer = 1.
