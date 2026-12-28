extends RefCounted
## A game in the green window. Noor has to go in for supper, whether
## or not Kiran has found the tin. She finishes a call already connected.
const Phone := preload("res://scripts/world/detail/string_phone.gd")
const Terrace := preload("res://scripts/world/detail/terrace.gd")
const Clock := preload("res://scripts/world/town_clock.gd")
const Settings := preload("res://scripts/core/settings.gd")
const SUPPER := 17.*Clock.PACE
const AWAY := 2.46
const OPEN := [
	["noor","Lahore exchange. Number, please."],
	["child","Noor?"],
	["noor","If you say my name I have to start again."],
	["noor","Lahore exchange. Who do you want?"],
]
const DIAL := [
	["masi","Masi in Amritsar. At the shop."],
	["moon","The moon, please."],
	["self","Our own roof."],
]
const CALLS := {
	"masi":[
		["noor","One moment. She's gone to fetch the scales."],
		["child","Go on, then. Be Masi."],
		["noor","I'm coming. I'm coming. Who is it?"],
		["child","Masi? It's me."],
		["noor","Who is ‘me’? I have seventeen nieces."],
		["child","You've got two!"],
		["noor","Ah. The one who counts."],
	],
	"moon":[
		["noor","The moon is out."],
		["child","When will it be in?"],
		["noor","It comes in when the sun goes out. Shall I take a message?"],
		["child","Yes. My sister wants to know why it follows her."],
		["noor","She walks me home. I'm frightened of the dark."],
		["child","You said the moon was out."],
		["noor","I came back for my shoes."],
	],
	"self":[
		["noor","That number's busy."],
		["child","Who with?"],
		["noor","A girl with a tin stuck to her ear."],
		["child","Tell her it's me."],
		["noor","She says to come over. There's room on the bed for two."],
		["child","And where will I sleep?"],
		["noor","Move over a little."],
	],
}
const SPARROWS := [
	["child","My sister says it's her turn."],
	["noor","I put her through to the sparrows this morning."],
	["child","What did they say?"],
	["noor","Ask her. A telephone girl doesn't listen."],
]
const AGAIN := [
	["noor","Your turn. You be the exchange."],
	["child","Lahore exchange. Number, please."],
	["noor","Put me through to the kitchen. I can smell the onions burning."],
]
const QUIET := [
	["narrator","The other tin knocked against the wood."],
	["narrator","I could hear that much."],
]

var toy: Phone
var phase := ""
var next := 0
var leaving := 0.0
var lift := 0.0
var assisted := false
var _drawn := 0.0
var _answer := 0.0
var _under_load := false
var _just_heard := false
var _last_pose := Vector2(-1,-1)
var _knock := -1.0
var _focus := 0.0


func active() -> bool:
	return phase!=""


func connected() -> bool:
	return phase in ["hello","choose","answer","again"]


func _remaining(s: Node) -> float:
	return SUPPER-s.shops.elapsed


func _waiting(s: Node) -> bool:
	return s.doings.number==""


func _in(s: Node) -> bool:
	return _remaining(s)>0. or connected()


func begin(s: Node) -> void:
	if not is_instance_valid(toy):
		toy = Phone.new()
		s.stage.add_child(toy)
		toy.build()
	s.voices["noor"] = toy.noor
	if not Terrace.upstairs(s.player.position) or s.player.position.distance_to(Phone.SILL)>3.40:
		phase = ""
		lift = 0.
		next = 0
	if not _in(s) and leaving==0.:
		leaving = clampf(-_remaining(s)/AWAY,0.,1.)
	s.add_spot("tin","lift the tin on the thread",Phone.SILL,_take.bind(s)).reaching(1.37).only(
		func() -> bool: return Terrace.upstairs(s.player.position) and not s.player.crouching and not active())
	_pose(s,.0)
	if active():
		_limit(s)
		s.speaking = true
		_under_load = false
		if phase!="hold":
			_perform(s)
		else:
			s.hud.hint("Crouch to put the tin down.",5.)


func _limit(s: Node) -> void:
	s.player.tied_to = Vector2(Phone.RAIL.x,Phone.RAIL.z)
	s.player.reach = Phone.LENGTH+.472


func _take(s: Node) -> void:
	if active():
		return
	s.speaking = true
	_limit(s)
	_focus = .75
	phase = "hold"
	next = 0
	assisted = false
	_drawn = 0.
	_under_load = false
	s.sounds.play("tin",null,-5.)
	s.hud.hint("Crouch to put the tin down.",5.)
	s._keep()


func _pose(s: Node, dt: float) -> void:
	var occupied := active() or lift>0.
	if _in(s):
		toy.noor.gaze = s.player if occupied or s.player.position.y>3. else Phone.SILL
	var close := _in(s) and (connected() or occupied and toy.tension>.22)
	_answer = move_toward(_answer,1. if close else 0.,dt*2.72)
	var pos := Vector2(smoothstep(.0,1.,_answer),leaving)
	var ringing := toy.ringing(dt)
	var change := pos!=_last_pose
	if change:
		toy.balcony(pos.x,pos.y)
		_last_pose = pos
	if occupied:
		if assisted and (not _under_load or _drawn>0.):
			_drawn = move_toward(_drawn,maxf(0.,Phone.LENGTH-toy.relaxed_span+.004),dt*1.55)
		toy.lift(s.player,lift,_drawn,dt)
	elif change or ringing or is_instance_valid(toy.hand) and (toy.hand.visible or toy.end_a!=Phone.SILL):
		toy.put_back()


func _tap(s: Node, here: bool) -> void:
	toy.tap()
	s.sounds.play("twang" if here else "tin",null if here else Phone.SILL,-3. if here else -8.,18.)


func advance(s: Node, dt: float) -> void:
	if not is_instance_valid(toy):
		return
	if not _in(s):
		leaving = minf(1.,leaving+dt/AWAY)
	lift = move_toward(lift,1. if active() else .0,dt*2.66)
	_pose(s,dt)
	if not active():
		# Two taps can be heard from the ladder. The words are also
		# available to someone playing with no sound.
		if _knock>=.0:
			_knock -= dt
			if _knock<.0 and _in(s):
				_tap(s,false)
		if not _just_heard and _remaining(s)>.4 and s.player.position.y>3.1 and not s.speaking and not s.choosing() and _waiting(s):
			_just_heard = true
			_tap(s,false)
			_knock = .245
			s.hud.hint("Two taps from the little blue tin, past the water jars.",6.)
		return
	if _focus>.0:
		_focus = maxf(0.,_focus-dt)
		if not Settings.steady_view:
			var way: Vector3 = toy.noor.eyes()-s.player.eyes()
			s.player.yaw = lerp_angle(s.player.yaw,atan2(-way.x,-way.z),1.-exp(-dt*8.6))
			# Keep Noor near the upper third. A long line in two scripts
			# may occupy almost half the view between the player's thumbs.
			var space := atan(.36 * tan(deg_to_rad(s.player.camera.fov * .5)))
			var sight := atan2(way.y,Vector2(way.x,way.z).length())
			s.player.pitch = lerpf(s.player.pitch,sight-space,1.-exp(-dt*8.6))
	if phase!="hold":
		return
	var other: Vector3 = toy.end_b-s.player.eyes()
	if s.player.crouching or s.player.forward().dot(other)<-.3 or s.player.position.distance_to(Phone.SILL)>2.35 or not Terrace.upstairs(s.player.position):
		_leave(s)
		return
	var taut := lift>=.99 and toy.tension>=.99
	if taut and not _under_load:
		_tap(s,true)
	elif not taut and _under_load:
		s.sounds.play("thread",null,-4.)
	_under_load = taut


func offer(s: Node) -> void:
	if lift<.98:
		s.hud.prompt("")
		return
	if _under_load:
		s.hud.prompt("E: speak into the tin" if _in(s) else "E: tap the tin")
		if s._use_now:
			next = 0
			phase = ("hello" if _waiting(s) else "again") if _in(s) else "late"
			_focus = .65
			_perform(s)
	else:
		s.hud.prompt("Step back   ·   E: wind the slack" if not assisted else "Winding the thread…",toy.tension)
		if s._use_now and not assisted:
			assisted = true
			s.sounds.play("thread")
			s._keep()


func _line(s: Node, lines: Array) -> void:
	while next<lines.size():
		s._keep()
		var line: Array = lines[next]
		if line[0]=="noor":
			_tap(s,true)
		await s._say_one(line,Callable())
		next += 1
	next = 0


func _perform(s: Node) -> void:
	s.speaking = true
	s.player.can_move = false
	s.player.velocity = Vector3.ZERO
	s.hud.drop_hint()
	s.hud.prompt("")
	_under_load = true
	_tap(s,true)
	await _conversation(s)
	if phase!="slide":
		_leave(s)


func _conversation(s: Node) -> void:
	if phase=="hello":
		await _line(s,OPEN)
		phase = "choose"
	if phase=="choose":
		s._keep()
		s.doings.number = await s.ask(DIAL)
		phase = "answer"
	if phase=="answer" and CALLS.has(s.doings.number):
		var lines := []
		for choice: Array in DIAL:
			if choice[0]==s.doings.number:
				lines.append(["child",choice[1]])
		lines.append_array(CALLS[s.doings.number])
		lines.append_array(SPARROWS)
		await _line(s,lines)
	if phase=="again":
		await _line(s,AGAIN)
	if phase=="late":
		if s.doings.number=="":
			s.doings.number = "late"
		s.sounds.play("tin",Phone.RAIL,-4.)
		await _line(s,QUIET)


func _leave(s: Node) -> void:
	phase = ""
	assisted = false
	_drawn = 0.
	next = 0
	_focus = .0
	_under_load = false
	s.hud.drop_hint()
	s.hud.prompt("")
	s.sounds.play("tin",Phone.SILL,-8.)
	s.speaking = false
	s.player.reach = 0.
	s._free()
	s._keep()


func record() -> Dictionary:
	return {"phase":phase,"next":next,"leaving":leaving,"lift":lift,"wound":assisted,
		"drawn":_drawn,"answer":_answer,"heard":_just_heard}


static func _value(data: Dictionary,key: String,max_v := 1.) -> float:
	var v: Variant = data.get(key)
	return clampf(v,.0,max_v) if (v is float or v is int) and is_finite(v) else .0


func _phases() -> Array:
	return ["hold","hello","choose","answer","again","late"]


func read(data: Variant) -> void:
	if not data is Dictionary:
		return
	if data.get("phase") in _phases():
		phase = data.phase
		next = int(_value(data,"next",11.))
		assisted = is_same(data.get("wound"),true)
		_drawn = _value(data,"drawn",1.25) if assisted else .0
		_answer = _value(data,"answer")
		lift = _value(data,"lift") if phase=="hold" else 1.
	leaving = .0 if connected() else _value(data,"leaving")
	_just_heard = is_same(data.get("heard"),true)
