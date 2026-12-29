extends Node3D
## Two women using the same bench. They can miss each other and the
## child can miss either of them. No conversation delays a departure.
const Table := preload("res://scripts/world/detail/printing_table.gd")
const Person := preload("res://scripts/world/person.gd")
const Byway := preload("res://scripts/world/landmarks/byway.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Controls := preload("res://scripts/core/controls.gd")
const Clock := preload("res://scripts/world/town_clock.gd")
const Text := preload("script_text.gd")
const NAMES := ["shanti","farida"]
const DEPART := [474.,430.]
const SPEED := [1.09,1.18]
const WORK := [Table.HERE+Vector3(-.34,.0,-.652),Table.HERE+Vector3(.571,.0,-.681)]
const PERIOD := [3.27,3.96]
const READ := [
	[["shanti","Take your elbow off that. The last length is still damp."],
	["child","Are you taking your table too?"],
	["shanti","My brother says he can get it on the cart. I told him to try it on the stairs first."],
	["shanti","I go at six minutes to eight. There's time for one on your cloth."]],
	[["farida","Do you know where I can get a length of good cotton?"],
	["child","Where did you get it before?"],
	["farida","Three doors down from my own. In Amritsar."],
	["farida","My Salma stamped this bird on our blue door. In the market over the railway."],
	["farida","Do you want to see how it comes out?"]]
]
const RECOGNISE := [
	["farida","Kiran? Noor said you'd be wearing green."],
	["child","You're Salma's mother."],
	["farida","She's sent you a berry. There. In that bird's beak."],
	["farida","She tried it on our front door. On the way to Durgiana, just over the railway."],
	["farida","I'll show you where to put your hand."]
]
const IN_PASSING := [
	[["shanti","My brother said he'd wait for me beside Dera Sahib. I'm to look for a man with a cart."],
	["child","There are ever so many."],
	["shanti","That's what I said."]],
	[["farida","The printing table. Is it still by the well?"],
	["child","Do you know the way?"],
	["farida","I could draw it for you. I drew it three times last night."]]
]
const TOGETHER := [
	["shanti","She can use my table while I'm gone. I said nothing about selling it."],
	["farida","I can't buy your table, Shanti. I've still got the rent on my own."]
]
const AFTER := [
	["shanti","Don't fold it yet. It'll come off on the other half."],
	["farida","You can barely see its feet on the block. Look how clear they come out."]
]
const ORDER := [
	["child","Their feet are all mixed up."],
	["child","I think this one's asking for a bite."],
	["child","They're leaving at the same time."]
]
var m: Node
var s: Node
var table: Table
var women: Array[Person] = []
var paths: Array = []
var started := [false,false]
var finished := [false,false]
var minutes := .0
var working := [0.,0.]
var striking := [-1.,-1.]
var visited: Array[String] = []
var phase := ""
var which := 0
var across := .3
var age := 0.
var before := Vector3.ZERO
var angle := Vector2.ZERO


func begin(morning: Node, saved: Variant) -> void:
	name = "InTheLane"
	m = morning
	s = m.story
	if saved is Dictionary:
		_restore(saved)
	var entry := Vector3(-19.2,.95,33.0)
	s.add_spot("garden_road","look down the lane past the tea stall",entry,_directions).reaching(4.)
	if m.station.byway._done>=4:
		_build()
	advance(0.0)


func _directions() -> void:
	if m.how!="":
		return
	await s.say([["narrator","The blue doors. The printers’ well. Further on, Hazuri Bagh."],
		["child","Ten minutes to the garden. Ten back. If I don't stop."]])
	s.look_ahead()


func _build() -> void:
	table = Table.new()
	add_child(table)
	table.build()
	# Leave the middle of the lane clear for other travellers.
	var street: Array[Vector3] = [Vector3(-71.8,Byway.STREET,17.09),
		Vector3(-71.9,Byway.STREET,22.66),Vector3(-83.4,Byway.STREET,22.67),
		Vector3(-125.,Byway.STREET,22.66),Vector3(-125.,Byway.STREET,5.51)]
	var on: Array[Vector3] = [WORK[0],Vector3(-74.87,Byway.STREET,16.58),
		Vector3(-75.12,Byway.STREET,23.97),Vector3(-84.21,Byway.STREET,23.92),
		Vector3(-126.29,Byway.STREET,23.90),Vector3(-126.29,Byway.STREET,5.51)]
	for p in [Vector2(-45.,293.32),Vector2(-11.31,293.32),Vector2(-11.31,311.4),
			Vector2(149.35,311.4),Vector2(151.44,314.3)]:
		on.append(Byway.local_to_world(Vector3(p.x,Byway.Garden.GROUND,p.y)))
	var from: Array[Vector3] = []
	for p in [Vector2(-2.7,183.63),Vector2(-2.7,278.),Vector2(-10.18,281.3),
			Vector2(-10.22,295.),Vector2(-46.,294.6)]:
		from.append(Byway.local_to_world(Vector3(p.x,Byway.Garden.GROUND,p.y)))
	street.reverse()
	from.append_array(street)
	from.append(WORK[1])
	paths = [on,from]
	for i in 2:
		var role: String = NAMES[i]
		var woman := Person.new(Text.NAMES[role],["mother","aunt"][i])
		add_child(woman)
		var start: Vector3 = paths[i].pop_front()
		woman.stand(start,-5. if i==0 else 80.)
		woman.shod(true)
		var parcel := Vector3(-.019,1.119,.312) if i==0 else Vector3(-.011,1.041,.36)
		woman.carry_piece("block",table.travelling[i],parcel,Vector3(4.,-9.,-14.))
		woman.be(true)
		s.voices[role] = woman
		women.append(woman)
		s.add_spot(role,"talk to "+Text.NAMES[role],woman,_talk.bind(i)).reaching(2.54).only(
			func() -> bool: return m.how=="" and phase=="")
		s.add_spot("press_"+role,["print the long tail","print the bird with the berry"][i],
			Table.HERE+Vector3(Table.SIDES[i]*Table.PLATE,Table.HEIGHT+.08,Table.SEAT),_start.bind(i)).reaching(1.65).only(
			func() -> bool: return _available(i) and s.player.position.z>Table.HERE.z+.47)
	_walk(0.)
	if phase!="":
		_enter(true)


func _working(i: int) -> bool:
	return not started[0] if i==0 else finished[1]


func _available(i: int) -> bool:
	return phase=="" and m.how=="" and _working(i) and s.doings.impressions[i]<.0


func _walk(dt: float) -> void:
	var now: float = m.clock.minute
	for i in 2:
		var woman := women[i]
		if not finished[i] and now>=DEPART[i]:
			var distance: float = (now-maxf(DEPART[i],minutes))*Clock.PACE*SPEED[i]
			var path: Array[Vector3] = paths[i]
			started[i] = true
			woman.go_along(path,distance,maxf(.001,dt))
			if path.is_empty():
				finished[i] = true
				woman.stand(woman.position,-9.0 if i else -102.)
				woman.be(true)
			else:
				woman.give_way(s.player.position,dt)
		var work := _working(i)
		table.at_bench(i,work,phase!="" and which==i)
		var remote: bool = woman.position.x<-124 and woman.position.z<7 and not m.station.byway.garden
		if remote==woman.visible:
			woman.be(not remote)
		if work:
			_at_table(i,now,dt)
		elif woman.gaze!=null or working[i]>.0:
			woman.gaze = null
			woman.handle_block(woman.position,0.)
			working[i] = .0
	minutes = now


func _at_table(i: int, now: float, dt: float) -> void:
	var woman := women[i]
	var d := woman.position.distance_squared_to(s.player.position)
	if d>24.*24.:
		striking[i] = -1.
		return
	var offer := d<2.45*2.45 or phase!=""
	var rhythm := fposmod((now-420.)*Clock.PACE/PERIOD[i]+.35*i,1.)
	# Set the block down within reach while the child looks.
	working[i] = move_toward(working[i],0. if offer else 1.,dt*1.69)
	var amount := smoothstep(.0,1.,working[i])
	if phase!="" and which==i:
		woman.handle_block(Table.HERE,0.)
		woman.gaze = table.blocks[i]
	else:
		var hand := table.printing(i,rhythm,smoothstep(.38,1.,amount))
		woman.handle_block(hand,amount)
		woman.gaze = s.player if offer else hand
		if rhythm<.13 and striking[i]>.86 and amount>.96 and dt>0.:
			s.sounds.play(Table.SOUND[i],hand,-1.5,22.)
	striking[i] = rhythm


func _talk(i: int) -> void:
	if not _working(i):
		await s.say(IN_PASSING[i])
		s.look_ahead()
		return
	var role: String = NAMES[i]
	if role not in visited:
		var recognise: bool = i==1 and s.doings.measure in ["spool","mark","declined"]
		await s.say(RECOGNISE if recognise else READ[i],true)
		if i==1:
			s.doings.farida = true
		visited.append(role)
	elif _working(0) and _working(1) and "together" not in visited:
		await s.say(TOGETHER,true)
		visited.append("together")
	else:
		await s.say([[role,"I've promised him I won't be late." if not i else "You'll have blue fingers for a week."]])
	if _available(i):
		s.hud.hint("Look at the wooden block beside my hand." if i==0 else "Look at the block with two brass pins.",6.)
	s.look_ahead()
	m.checkpoint()


func _start(i: int) -> void:
	if not _available(i):
		return
	if NAMES[i] not in visited:
		await _talk(i)
		if not _available(i):
			return
	which = i
	before = s.player.position
	angle = Vector2(s.player.yaw,s.player.pitch)
	age = 0.
	phase = "lift"
	across = .317 if not i else .683
	_enter(false)
	m.checkpoint()


func _enter(kept: bool) -> void:
	s.speaking = true
	s.player.velocity = Vector3.ZERO
	s.player.can_move = false
	s.player.can_look = false
	s.player.seat_eye = 1.4
	s.hud.drop_hint()
	if not kept:
		s.sounds.play("cloth",Table.HERE,-5.)
	_pose()


func _pose() -> void:
	var u := smoothstep(.0,.611,age) if phase=="lift" else 1.
	var raised := smoothstep(.52,1.28,age) if phase=="lift" else 1.
	var down := .0
	var away := 1.-smoothstep(.21,.55,age) if phase=="lift" else 0.
	if phase=="press":
		down = smoothstep(0.,.31,age)-smoothstep(.63,.99,age)
		raised = 1.-smoothstep(1.0,1.68,age)
		away = smoothstep(1.56,1.97,age)
	table.press(which,s.doings.impressions,across,raised,down,away)
	var player: Node = s.player
	player.position = before.lerp(Table.AT,u)
	player.seat_eye = lerpf(1.4,1.271,u)
	player.lean = Table.lean_for(which,raised,away) if not Settings.steady_view else Vector3.ZERO
	player.yaw = lerp_angle(angle.x,0.,u)
	player.pitch = lerpf(angle.y,-.698,u)


func _done(received: bool) -> void:
	var both: bool = s.doings.impressions.x>=0 and s.doings.impressions.y>=0
	table.finish(which)
	s.player.seat_eye = 0.
	s.player.lean = Vector3.ZERO
	s.player.can_move = true
	s.player.can_look = true
	s.speaking = false
	s.hud.prompt("")
	phase = ""
	m.checkpoint()
	if m.how!="":
		return
	if received:
		if both:
			var d: float = s.doings.impressions.y - s.doings.impressions.x
			await s.say([ORDER[0 if absf(d)<.22 else (1 if d>0 else 2)]])
		elif _working(which):
			await s.say([AFTER[which]])
		s.hud.hint("Tab: open Mother's handkerchief to see the print.",6.)
	elif not _working(which):
		s.think("She had to take the block with her.")
	s.look_ahead()


func advance(dt: float) -> void:
	if table==null:
		if m.station.byway._done<4:
			return
		_build()
	_walk(dt)
	if phase=="":
		if m.how=="":
			_notice()
		return
	if m.how!="" or (phase!="press" and not _working(which)):
		_done(false)
		return
	age += dt
	match phase:
		"lift":
			if age>=1.32:
				phase = "place"
				age = 0.
		"place":
			age = minf(2.,age)
		"press":
			if age>=.302 and s.doings.impressions[which]<.0:
				s.doings.impressions[which] = across
				s.sounds.play(Table.SOUND[which],Table.HERE+Table.BED,-2.)
				m.checkpoint()
			if age>2.27:
				_done(true)
				return
	_pose()


func offer(dt: float) -> void:
	if phase!="place":
		s.hud.prompt("")
		return
	var slide := Input.get_axis("move_left","move_right")
	across = clampf(across+slide*dt*.456,.15,.85)
	var mark: float = s.doings.impressions[1-which]
	var overlap := mark>=0. and absf(across-mark)<.22
	var side := "over the first bird" if overlap else ("on the left" if across<.5 else "on the right")
	s.hud.prompt("E: print "+side+"   ·   Move sideways to place it or back to put it down")
	if age>.1:
		# A sideways swipe can drift down a little. Only a deliberate pull puts the block down.
		var back := Input.is_action_pressed("move_back")
		if Controls.touching():
			back = Input.get_action_strength("move_back") > .7 and absf(slide) < .5
		if back:
			_done(false)
		elif s._use_now:
			phase = "press"
			age = 0.
			m.checkpoint()


func _notice() -> void:
	var p: Vector3 = s.player.position
	if p.x> -19. or p.z>=38. or s.speaking or s.choosing():
		return
	if "well" not in visited and p.x<-59. and p.x>-79. and p.z>14. and p.z<30.:
		visited.append("well")
		s.think("I could hear printing blocks from the lane. Thump, and a little pause. Thump.")
		s.hud.hint("The printers work beside the well. The far lane leads to Hazuri Bagh.",6.)
	if "bagh" not in visited and p.x<-95. and p.z<4.:
		visited.append("bagh")
		s.hud.hint("Hazuri Bagh   ·   Left at the pavilion for Badshahi Mosque. Straight on, then right, for Dera Sahib.",9.)
	if "home" not in visited and "bagh" in visited and p.x>-126. and p.x<-89. and p.z>19.:
		visited.append("home")
		s.hud.hint("Past the well and the bicycle to the station.",5.)


func record() -> Dictionary:
	var kept := {"seen":visited.duplicate()}
	if phase!="":
		kept["hand"] = [phase,which,across,age,before.x,before.y,before.z,angle.x,angle.y]
	return kept


func _restore(kept: Dictionary) -> void:
	var heard: Variant = kept.get("seen")
	if heard is Array:
		for name_seen in ["shanti","farida","together","well","bagh","home"]:
			if name_seen in heard:
				visited.append(name_seen)
	var saved: Variant = kept.get("hand")
	if saved is not Array or saved.size()!=9 or saved[0] not in ["lift","place","press"]:
		return
	for n in range(1,9):
		if not (saved[n] is int or saved[n] is float) or not is_finite(saved[n]):
			return
	if (saved[1]!=0 and saved[1]!=1) or saved[2]<.15 or saved[2]>.85 or saved[3]<.0 or saved[3]>2.28:
		return
	var start := Vector3(saved[4],saved[5],saved[6])
	if start.distance_to(Table.HERE)>2.2 or start.z<Table.HERE.z+.45 or absf(start.y-Table.HERE.y)>.17:
		return
	if s.player.position.distance_to(Table.HERE)>2.3 or absf(saved[7])>1770. or absf(saved[8])>1.58:
		return
	which = int(saved[1])
	if s.doings.impressions[which]>=0 and saved[0]!="press":
		return
	before = start
	phase = saved[0]
	across = saved[2]
	age = saved[3]
	angle = Vector2(saved[7],saved[8])
