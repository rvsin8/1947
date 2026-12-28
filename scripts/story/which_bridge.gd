extends Node3D
## An address that can mean two different places. The two women
## leave their waiting places and eventually find each other unaided.
## If the child knows where to look, one of them can start earlier.
const Person := preload("res://scripts/world/person.gd")
const Text := preload("script_text.gd")
const Street := preload("res://scripts/world/landmarks/footbridge.gd")
const Craft := preload("res://scripts/world/detail/craft.gd")
const Things := preload("res://scripts/world/detail/things.gd")
const PATH := [Vector3(4.51,.0,45.081),Vector3(1.381,.0,46.719),
	Vector3(1.352,.0,65.4),Vector3(1.395,.0,89.63),Vector3(.956,.0,108.69),
	Vector3(-.357,.0,111.18),Vector3(-16.538,.0,111.47)]
const NAMES := ["devki","bimla"]
const LEAVE := [154.,187.]
const SPEED := [1.153,1.087]
const HOME := 1.021
const GAP := 1.12
const REST := 19.87
const SHAWL := Color(.75,.224,.073)
const WHEN := ["notice","pump","cup","entrust","pass","door"]
var c: Node
var s: Node
var j: RefCounted
var women: Array[Person] = []
var length := .0
var lengths: Array[float] = []
var starting := Vector2.ZERO
var meet := .0
var there := .0
var home := .0
var _seen := ""
var _arrived := false


func settle(chapter: Node) -> void:
	c = chapter
	s = c.story
	j = c.j
	name = "OneWordTwoBridges"
	position.x = Street.CROSS
	for n in range(1,PATH.size()):
		var span: float = PATH[n].distance_to(PATH[n-1])
		length += span
		lengths.append(span)
	for i in 2:
		var p := Person.new(Text.NAMES[NAMES[i]],"aunt" if i==0 else "mother")
		add_child(p)
		p.shod(true)
		women.append(p)
		s.voices[NAMES[i]] = p
		if i==0:
			_shawl(p)
		else:
			var parcel := p.carry("bundle",Vector3(-.061,1.078,.311),{"size":.134,"cloth":"khes"})
			p.handle_block(parcel.to_global(Vector3(-.009,.004,.034)),1.)
	_times()
	_arrived = j.elapsed>=meet
	_place(.0)
	if not s.spots.is_empty():
		register()


func _shawl(p: Person) -> void:
	var k := Craft.new(183)
	k.steady = true
	Things.folded(k,[SHAWL,Color(.824,.61,.274),SHAWL],Vector2(.39,.311))
	for i in 15:
		var end := Vector3(-.169+i*.024,.113,.155)
		var low := end+Vector3(.005*sin(i*3.),-.061+.018*cos(i),.037)
		k.wire("cloth",[end,end+Vector3(.0,-.018,.032),low],.0047,SHAWL)
		k.lump("cloth",low,Vector3(.007,.011,.006),SHAWL)
	var cover := p.carry_piece("cover",k.hang(self,"ForTheEvening"),Vector3(-.042,1.013,.337),Vector3(8.,4.,-6.))
	p.handle_block(cover.to_global(Vector3(-.068,-.019,.018)),1.)


## The first time that the lengths travelled from the two ends add up
## to the gap between them. Either woman may still be standing still.
func _times() -> void:
	starting = Vector2(LEAVE[0],LEAVE[1])
	if j.found_bridge>=.0:
		var i := NAMES.find(j.sent)
		if i>=0:
			starting[i] = minf(starting[i],j.found_bridge)
	var gap := length-GAP
	var together: float = (gap+starting.x*SPEED[0]+starting.y*SPEED[1])/(SPEED[0]+SPEED[1])
	meet = minf(together,minf(starting.x+gap/SPEED[0],starting.y+gap/SPEED[1]))
	there = maxf(.0,meet-starting.x)*SPEED[0]
	home = meet+REST+(there+GAP)/HOME


func _point(distance: float) -> Vector3:
	var left := maxf(.0,distance)
	for i in lengths.size():
		if left<=lengths[i]:
			return PATH[i].lerp(PATH[i+1],left/lengths[i])
		left -= lengths[i]
	return PATH.back()


func where(i: int, at: float) -> Vector3:
	if at<meet:
		var walked: float = maxf(.0,at-starting[i])*SPEED[i]
		return _point(walked if i==0 else length-walked)
	var back := maxf(.0,at-meet-REST)*HOME
	var along := there+GAP*i
	var spot := _point(maxf(.0,along-back))
	if i==1 and back>.0:
		# Fall beside her at the door, with room for the child to pass.
		spot = spot.lerp(Vector3(5.123,.0,45.893),smoothstep(maxf(.0,along-1.78),along,back))
	return spot


func _place(dt: float) -> void:
	var at: float = j.elapsed
	for i in 2:
		var p := women[i]
		var next := where(i,at)
		var shift := next-p.position
		var moving := shift.length_squared()>.00000002 and dt>.0
		if dt==.0:
			var turn := 157. if i==0 else -89.
			var ahead := where(i,at+.2)-next
			if ahead.length_squared()>.001:
				turn = rad_to_deg(atan2(ahead.x,ahead.z))
			elif at>=meet:
				var face := where(1-i,at)-next
				turn = rad_to_deg(atan2(face.x,face.z))
			p.stand(next,turn)
			p.be(true)
		elif moving:
			var path: Array[Vector3] = [next]
			p.go_along(path,shift.length(),dt)
			p.give_way(s.player.global_position,dt)
		else:
			p.halt()
		var near: bool = p.global_position.distance_squared_to(s.player.global_position)<7.14
		var other: Person = women[1-i]
		if near and (at<meet or at>home or _seen in NAMES):
			p.gaze = s.player
			if not moving:
				p.turn_to(s.player.global_position)
		elif at>=meet and not moving:
			p.gaze = other
			p.turn_to(other.global_position)
		else:
			p.gaze = null
			if not moving:
				p.turn_to(to_global(Vector3(.0,.0,36.) if not i else Vector3(-21.,.0,116.)))


func register() -> void:
	if j.step not in WHEN:
		return
	for i in 2:
		var role: String = NAMES[i]
		s.add_spot(role,"speak to "+Text.NAMES[role],women[i],_talk.bind(i)).reaching(2.22)


func advance(dt: float) -> void:
	if j.step not in WHEN:
		if visible:
			visible = false
			for woman in women:
				woman.be(false)
		return
	_place(dt)
	if not _arrived and j.elapsed>=meet:
		_arrived = true
		var near: bool = s.player.global_position.distance_to(women[0].global_position)<6.7
		if near and _seen=="" and not s.speaking and not s.choosing() and s.player.can_move and c._doing=="":
			_together()


const DOOR := "Farida gave me the key. Her Salma cut all those lines in the post."
const SIDING := "We said we'd meet at the bridge. I've been watching those stairs since the train came in."
const WATER := "My sister Devki. She said the bridge. I've been up and down it twice."
const SEND_ON := ["Bimla's at the other bridge. The one over the water.",
	"Devki's by the railway. She's brought you a shawl."]


func _mark(voice: String, line: String, _seconds: float) -> void:
	var fact := ""
	match line:
		DOOR:
			fact = "salma"
			if j.paper.taken>=.0:
				j.paper.named = true
		SIDING,WATER:
			fact = voice
	if fact!="" and fact not in j.talked:
		j.talked.append(fact)
		c.checkpoint()


func _together() -> void:
	if _seen!="":
		return
	_seen = "together"
	if "by_the_bridge" not in j.talked:
		j.talked.append("by_the_bridge")
		c.checkpoint()
		await s.say([["bimla","I said the bridge."],["devki","So did I."],
			["bimla","You've brought that awful shawl."],["devki","Put it on then."]])
	elif j.sent!="":
		await s.say([["devki","There she is. That's the little girl I was telling you about."],
			["bimla","Next time you arrange it for us."]])
	else:
		await s.say([["bimla","I heard her laugh before I saw her."]])
	_seen = ""


func _talk(i: int) -> void:
	if _seen!="":
		return
	if j.elapsed>=meet and (j.elapsed<home or i==1 or "salma" in j.talked):
		await _together()
		return
	var who: String = NAMES[i]
	_seen = who
	var other: String = NAMES[1-i]
	if j.elapsed>=home:
		await s.say([["child","Is this your house?"],["devki",DOOR],
			["devki","She asked me to air the room. I did ask before I put my sister in it."]],false,_mark)
	elif j.elapsed>=starting[i]:
		var line := "I'm going to try the tank." if i==0 else "I ought to have tried the railway first."
		await s.say([[who,line]])
	elif other in j.talked and j.elapsed<starting[1-i] and j.found_bridge<.0:
		# There is no map marker. The player has to have been there and heard
		# the second woman. It is still possible to find her already on her way.
		j.sent = who
		j.found_bridge = j.elapsed
		_times()
		c.checkpoint()
		var line := "The water. Of course." if i==0 else "The railway bridge. She never did listen."
		await s.say([["child",SEND_ON[i]],[who,line]])
	elif who in j.talked:
		var line := "Bimla says she'll never wear this shawl again. That's how I know to bring it." if i==0 else "She'll have a shawl with her. The colour of a carrot."
		await s.say([[who,line]])
	elif i==0:
		var words := [["devki","Come down those steps, did you? Was there a woman asking for Devki?"],
			["child","Is that you?"],["devki","My sister Bimla's coming from Lahore."],["devki",SIDING]]
		if "salma" not in j.talked:
			words.append_array([["child","Is that her door?"],["devki",DOOR],
				["devki","She said we could have the front room till she comes back. I'm to leave the table where it is."]])
		await s.say(words,false,_mark)
	else:
		await s.say([["bimla","I'm beginning to know everybody who comes across."],
			["child","Who are you waiting for?"],["bimla",WATER]],false,_mark)
	_seen = ""
