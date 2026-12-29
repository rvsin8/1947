extends Node
## The train is the one Kiran boarded. The village halt and the bridge
## are also places her feet can take her on the September road.
const Country := preload("res://scripts/world/country.gd")
const Crossing := preload("res://scripts/story/crossing.gd")
const East := preload("res://scripts/world/east.gd")
const Fields := preload("res://scripts/world/detail/fields.gd")
const Household := preload("res://scripts/story/household.gd")
const Journey := preload("res://scripts/story/journey.gd")
const Person := preload("res://scripts/world/person.gd")
const Player := preload("res://scripts/world/player.gd")
const Road := preload("res://scripts/story/passage_time.gd")
const Settings := preload("res://scripts/core/settings.gd")
const Shapes := preload("res://scripts/world/rail/train_shapes.gd")
const Solid := preload("res://scripts/world/solid.gd")
const Station := preload("res://scripts/world/rail/station.gd")
const Train := preload("res://scripts/world/rail/train.gd")
const Words := preload("res://scripts/story/passage_text.gd")
const Company := preload("res://scripts/story/company.gd")
const BY_THE_WAY := {
	"seam":Words.IN_CAR, "wheel":Words.WELL, "orchard":Words.MANGO,
	"canal":Words.CANAL, "child":Words.CHALK,
}
const AISLE := Rect2(-23.53,-1.08,10.72,0.88)

var story: Node
var child: Player
var land: Country
var east: East
var station: Station
var train: Train
var j: Journey
var road: Road
var live := false
var shared := false
var _doing := ""
var _save := 0.0
var _aim := ""
var _busy := false
var _carry: Node3D
var _going_down := false
var _old_hour := -1.0
var _seats: Dictionary = {}


func _init(teller: Node) -> void:
	story = teller
	child = story.player
	j = story.journey
	road = j.road


func inherit_train(at: Station) -> void:
	shared = true
	station = at
	train = station.train
	road.time = sqrt(2.0*maxf(train.gone,0.0)/Train.PULLS)
	road.apart = story.morning.home.apart
	_keep_position()


func play() -> void:
	child.can_move = false
	child.can_look = false
	story.hud.hush()
	story.hud.drop_hint()
	story._thoughts.clear()
	if not shared:
		story.hud.lids.closure = 1.0
		story.get_viewport().disable_3d = true
	story._air("train")
	if story.land == null:
		story.prepare_land()
	land = story.land
	if not land.ready_to_travel:
		await story.until(func() -> bool: return land.ready_to_travel)
	land.welcome(j.by_rail())
	if j.by_rail() and train == null:
		station = Station.new()
		await station.build(story.stage)
		train = station.train
		station.let_go()
	if not j.by_rail():
		Fields.rails(land,22.0,140)
	east = East.new()
	add_child(east)
	east.build(false)
	east.reflect(j,true)
	east.street_edge.collision_layer = Solid.Layer.EDGE if j.by_rail() else 0
	story.voices["naseem"] = land.woman
	story.month = "august"
	child.camera.far = 184
	if j.by_rail():
		_ride()
	else:
		_walk()
	story.get_viewport().disable_3d = false
	live = true
	_tick(0.0)
	story.ticked.connect(_tick)
	if not shared:
		# Don't run out the remaining words behind closed eyelids.
		story.hud.lids.move_to(0.0,1.89 if road.voice == "" else 0.0)
	story._free()
	story.hud.plate("THE LINE EAST   ·   13 AUGUST 1947" if j.by_rail() else "THE CART ROAD   ·   SEPTEMBER 1947")
	checkpoint()
	if road.scrap=="kept":
		_carry_scrap()
	if "start" not in road.seen:
		road.seen.append("start")
		road.at_line("opening")
		checkpoint()
	if road.voice == "opening":
		await story.wait(maxf(0.,1.13-road.elapsed_line))
		road.at_line("start")
	if road.voice == "start":
		if road.apart and j.route in ["five","four"]:
			await _read("start",[["father","Your mother is in the next carriage."],["child","When we get off, don't walk any faster than me."]])
		else:
			await _read("start", Words.RAIL[j.route] if j.by_rail() else Words.WALK[j.route])
	if road.voice in ["request","answer","acknowledge","echo"] or road.offer=="invited":
		await _naseem()
	elif road.voice in BY_THE_WAY:
		await _visit(road.voice)
	_listen()
	await story.until(func() -> bool: return _going_down)
	story.spots.clear()
	story.hud.aim("")
	story.hud.drop_hint()
	if j.by_rail():
		await _step_down()
	live = false
	story.ticked.disconnect(_tick)
	story.voices.clear()
	child.camera.far = 189.0
	if is_instance_valid(_carry):
		_carry.queue_free()
	story.stage.lane.field_edge.collision_layer = Solid.Layer.EDGE
	east.street_edge.collision_layer = Solid.Layer.EDGE
	j.enter_town()
	var at := child.position - East.ORIGIN
	j.position = [at.x,at.z,rad_to_deg(child.yaw),rad_to_deg(child.pitch)]
	for role: String in Crossing.WITH_US[j.route]:
		var p: Person = story.person(role)
		if p.get_parent()!=story.stage:
			p.reparent(story.stage)
		p.halt()
	if train != null:
		train.puffed.disconnect(_chuff)
		train.bowls_touched.disconnect(_clink)
		east.receive(train)
		station.clear()
		station = null
	story.hud.hush()


func _ride() -> void:
	train.puffed.connect(_chuff)
	train.bowls_touched.connect(_clink)
	var motion := road.locomotive()
	train.travel(motion,Road.grade(motion.x))
	var seat := Vector3(Train.door(Train.OURS,1).x,Shapes.FLOOR,-0.62)
	var yaw := 0.0
	var pitch := -2.0
	if not road.where.is_empty():
		seat.x = clampf(road.where[0],AISLE.position.x,AISLE.end.x)
		seat.z = clampf(road.where[1],AISLE.position.y,AISLE.end.y)
		yaw = wrapf(road.where[2],-180,180)
		pitch = clampf(road.where[3],-76.0,76.0)
	child.place(train.global_position+seat,yaw,pitch)
	child.ride(train)
	child.aisle = AISLE
	for role: String in story.people:
		var p: Person = story.person(role)
		if role not in Crossing.WITH_US[j.route]:
			p.be(false)
			continue
		if not shared:
			var at: Array = Household.ELSEWHERE[role] if road.apart and Household.ELSEWHERE.has(role) else Household.INSIDE[role]
			p.wear(Crossing.FAMILY[role][0])
			p.reparent(train,false)
			p.stand(at[0]-Vector3(0,Train.RAIL,Train.TRACK),at[1])
			p.be(true)
		p.shod(true)
		p.gaze = null
	# Give the sliding window a clear berth at either end of the aisle.
	for i in 2:
		var door := Node3D.new()
		door.name = "Step"+str(i)
		train.add_child(door)
		door.position = Vector3(Train.door(Train.OURS,i).x,Shapes.FLOOR+0.86,-Shapes.HALF)
		_seats[str(i)] = door


func _walk() -> void:
	story.stage.set_month(true)
	story.stage.lane.field_edge.collision_layer = 0
	var at := Vector3(27.1,0.06,-18.5)
	var yaw := -90.0
	var pitch := 0.0
	if not road.where.is_empty():
		var x: float = clampf(road.where[0],20.37,407.58)
		at = Fields.path(x)
		at.z = clampf(road.where[1],maxf(at.z-13.7,-24.53),minf(at.z+13.7,51.15))
		at.y += 0.026
		yaw = wrapf(road.where[2],-180,180)
		pitch = clampf(road.where[3],-76.0,76.0)
	child.place(at,yaw,pitch)
	for p: Person in story.people.values():
		p.be(false)
	for role: String in Crossing.WITH_US[j.route]:
		story._bring({role:[Crossing.FAMILY[role][0],Vector3.ZERO,90.0]})
		story.person(role).shod(true)
		if role in ["father","mother"]:
			story.person(role).carry("bundle",Vector3(0,1.07,0.24),{"size":0.16,"cloth":"madder" if role=="father" else "khes"})



func _keep_position() -> void:
	var at := child.global_position
	if j.by_rail() and is_instance_valid(train):
		at -= train.global_position
	road.where = [at.x,at.z,rad_to_deg(child.yaw),rad_to_deg(child.pitch)]


func checkpoint() -> void:
	if not live or _going_down:
		return
	_save = 0.0
	_keep_position()
	story._keep()


func _clink(at: Vector3) -> void:
	story.sounds.play("cup",at,-12.0,21.0)


func _chuff(at: Vector3,_speed: float) -> void:
	story.sounds.play("chuff",at,-5.0,92.0)


func _tick(delta: float) -> void:
	if not live:
		return
	_save += delta
	var before := road.time
	road.advance(delta)
	var here := child.global_position
	land.move(road.time,delta,here)
	land.parcel.visible = road.offer in ["","invited"]
	if is_instance_valid(_carry) and not Settings.steady_view:
		_carry.position.y = -0.222+0.0035*sin(road.time*(3.0+0.5*child.pace))
	if j.by_rail():
		var motion := road.locomotive()
		train.travel(motion,Road.grade(motion.x))
		if story.ambience != null:
			story.ambience.city_hum = 0.26
			story.ambience.steam = 0.22 + 0.27 * motion.y / Train.FASTEST
		if before<Road.AT_HALT-1.0 and road.time>=Road.AT_HALT-1.0:
			story.sounds.play("hiss",Vector3(200,1,52),-4.0,65)
		if before<Road.LEAVE_HALT-5.0 and road.time>=Road.LEAVE_HALT-5.0:
			story.sounds.play("whistle",train.global_position+Vector3(16,3,0),1.0,133.0)
		if before<Road.END-1.55 and road.time>=Road.END-1.55:
			story.sounds.play("hiss",train.global_position+Vector3(13,1,0),-2,84)
		if road.time >= Road.AT_HALT and road.time<Road.LEAVE_HALT:
			land.woman.gaze = child
	else:
		if story.ambience != null:
			story.ambience.city_hum = lerpf(0.02,0.56,smoothstep(345.0,411.0,here.x))
			story.ambience.breeze = 0.82
			story.ambience.birds = 0.71
		_family(delta)
		if here.x > 407.3 and not _busy and not story.speaking:
			_going_down = true
	if road.time-_old_hour > 0.26:
		_old_hour = road.time
		if j.by_rail():
			var t := road.time / Road.END
			if t<0.57:
				story.stage.season.between("morning","noon",smoothstep(0.06,0.57,t))
			else:
				story.stage.season.between("noon","katra",smoothstep(0.57,1.0,t))
		else:
			story.stage.season.between("morning","katra_forenoon",smoothstep(0.0,206.0,road.time))
		_directions()
	if _save > 4.0 or (not j.by_rail() and before < Road.CART_LEAVES and road.time>=Road.CART_LEAVES) or (j.by_rail() and before < Road.LEAVE_HALT and road.time>=Road.LEAVE_HALT):
		checkpoint()


func _family(delta: float) -> void:
	for role: String in Crossing.WITH_US[j.route]:
		var p: Person = story.person(role)
		Country.walk_to(p,Company.on_road(role,road.time,Crossing.FAMILY[role][1]),delta)
		p.give_way(child.global_position,delta)


func _directions() -> void:
	if _busy or _going_down:
		return
	var goal := ""
	if j.by_rail():
		if road.time >= Road.END:
			goal = "Amritsar. Step down through either open carriage door."
		elif road.time >= Road.LEAVE_HALT:
			goal = "Stay aboard to Amritsar. Walk along the aisle to look out."
		elif road.offer != "":
			goal = "The whistle will sound before we leave. Look through the windows."
		elif road.time >= Road.AT_HALT-6:
			goal = "At the front door, a woman holds out blue cloth. The train won’t wait."
		else:
			goal = "Walk the aisle. Watch for the blue shelter on the platform side."
	else:
		var x := child.position.x
		if x<159:
			goal = "Follow the cart road east. The westbound cart is due to leave the blue shelter."
		elif x < 199 and road.time < Road.CART_LEAVES and road.offer=="":
			goal = "By the cart a woman holds out blue cloth. She’ll leave with the driver."
		elif x < 250:
			goal = "Follow the road across the low stone bridge beside the railway."
		elif x < 348:
			goal = "Past the orchard and the drying bricks, keep the railway on your right."
		else:
			goal = "Go into Amritsar. Look for the red awning by the station."
	if goal != _aim:
		_aim = goal
		story.hud.aim(goal)



func _listen() -> void:
	story.add_spot("naseem","listen to the woman with the blue cloth",land.woman, _naseem).reaching(3.02).only(_reachable)
	if j.by_rail():
		for n in 2:
			var id := str(n)
			story.add_spot("down"+id,"step down in Amritsar",_seats[id],func() -> void:
				_doing = id
				_going_down = true).reaching(1.82).only(func() -> bool: return not _busy and road.time>=Road.END)
		_contour("seam","listen to the brass bowls",train.basket,2.62)
	else:
		_contour("wheel","stand by the water wheel",Country.WELL+Vector3.UP*1.15,3.69)
		_contour("orchard","ask about the fruit",Country.ORCHARD+Vector3.UP*0.73,3.17)
		_contour("canal","lean on the stone rail",Country.BRIDGE+Vector3.UP*0.7,2.88)
		_contour("child","see what the children are selling",Vector3(357.46,0.2,40.0),2.87)
	if road.scrap=="kept":
		_offer_scrap()


func _reachable() -> bool:
	if _busy or _going_down or road.offer!="":
		return false
	if j.by_rail():
		return road.time >= Road.AT_HALT and road.time < Road.LEAVE_HALT and absf(child.position.x-Road.HALT_X)<1.24
	return road.time < Road.CART_LEAVES


func _contour(id: String, label: String, where: Variant, reach: float) -> void:
	story.add_spot(id,label,where,_visit.bind(id)).reaching(reach).only(
		func() -> bool: return not _busy and not id in road.seen)


func _visit(id: String) -> void:
	_busy = true
	if not id in road.seen:
		road.seen.append(id)
	story.hud.aim("")
	_aim = ""
	await _read(id,BY_THE_WAY[id],true)
	_busy = false
	_directions()


## The journey keeps going during the conversation. On Continue the
## listener only owes the unread part of the current line.
func _read(scene: String, lines: Array, freeze := false) -> void:
	var could := child.can_move
	if freeze:
		child.can_move = false
	story.speaking = true
	if road.voice != scene or road.line >= lines.size():
		road.at_line(scene)
	for n in range(road.line,lines.size()):
		if road.line != n:
			road.at_line(scene,n)
		checkpoint()
		await story._say_one(lines[n],Callable(),road.elapsed_line)
	road.at_line("")
	story.speaking = false
	if freeze:
		child.can_move = could
	checkpoint()


func _naseem() -> void:
	_busy = true
	_aim = ""
	story.hud.aim("")
	if road.offer == "" or road.offer == "invited":
		road.offer = "invited"
		if road.voice != "answer":
			await _read("request",Words.ASK,true)
			road.at_line("answer")
			checkpoint()
		road.offer = await story.ask(Words.NAME)
		if road.offer != "declined":
			road.scrap = "kept"
			_carry_scrap()
			_offer_scrap()
			story.sounds.play("cloth")
		road.at_line("acknowledge")
	if road.voice == "acknowledge":
		await _read("acknowledge",Words.ANS[road.offer])
	if j.by_rail() and road.offer == "known":
		await _read("echo",Words.ECHO)
	story.look_ahead()
	_busy = false
	_directions()


func _carry_scrap() -> void:
	if is_instance_valid(_carry):
		return
	_carry = Country.scrap(child.camera)
	_carry.position = Vector3(0.193,-0.22,-0.46)
	_carry.rotation_degrees = Vector3(21,10,11)


func _offer_scrap() -> void:
	if not "word" in road.seen:
		road.seen.append("word")
		story.hud.hint("A torn corner for Sakina. Look for her at Amritsar station.",6.7)


func _step_down() -> void:
	child.can_move = false
	var door: Node3D = _seats[_doing]
	var exit := door.global_position
	var start := child.global_position
	child.aisle = Rect2()
	child.vehicle = null
	var t := 0.0
	while t < 1.0:
		t += (await story.ticked)*0.50
		# Feet in line with the step before we pass through the aperture.
		child.position.x = lerpf(start.x,exit.x,smoothstep(0.0,0.36,t))
		child.position.z = lerpf(start.z,East.ORIGIN.z+10.07,smoothstep(0.3,1.0,t))
		child.position.y = lerpf(start.y,0.02,smoothstep(0.5,0.90,t))
		if t >= 0.64 and not "arrived" in road.seen:
			road.seen.append("arrived")
			story.sounds.play("step_2",child.position,1)
	child.seat_eye = 0.0


func _exit_tree() -> void:
	if is_instance_valid(_carry):
		_carry.queue_free()
	if is_instance_valid(station) and not station.is_queued_for_deletion():
		station.clear()
	if is_instance_valid(child):
		child.aisle = Rect2()
		child.vehicle = null
		child.seat_eye = 0.0
		child.camera.far = 300.0
	if is_instance_valid(story.stage):
		story.stage.lane.field_edge.collision_layer = Solid.Layer.EDGE
