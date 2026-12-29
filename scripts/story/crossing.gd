extends Node
## The eastward leg. The volunteer's board and the copy carried away by
## the runner are different objects. Kiran can change one after losing the other.
const Mill := preload("res://scripts/story/mill.gd")
const Returned := preload("res://scripts/ui/returned_card.gd")
const Bridges := preload("res://scripts/story/which_bridge.gd")
const Slip := preload("res://scripts/world/detail/in_the_fold.gd")
const Unpacked := preload("res://scripts/world/detail/unpacked.gd")
const Tin := preload("res://scripts/world/detail/tea_tin.gd")
const Reverse := preload("res://scripts/story/card_back.gd")
const September := preload("res://scripts/story/september.gd")
const Dyer := preload("res://scripts/story/dyer.gd")
const Hank := preload("res://scripts/world/detail/hank.gd")
const Search := preload("res://scripts/story/search.gd")
const Company := preload("res://scripts/story/company.gd")
const Country := preload("res://scripts/world/country.gd")
const PassageWords := preload("res://scripts/story/passage_text.gd")
const East := preload("res://scripts/world/east.gd")
const Journey := preload("res://scripts/story/journey.gd")
const Words := preload("res://scripts/story/crossing_text.gd")
const Solid := preload("res://scripts/world/solid.gd")
const Person := preload("res://scripts/world/person.gd")
const Text := preload("res://scripts/story/script_text.gd")
const Sewing := preload("res://scripts/ui/sewing.gd")
const Book := preload("res://scripts/ui/shop_book.gd")
const Tea := preload("res://scripts/story/tea.gd")
const Shopkeeper := preload("res://scripts/world/detail/shopkeeper.gd")
const ShortLens := preload("res://scripts/ui/short_lens.gd")
const TeaService := preload("res://scripts/world/detail/tea_service.gd")
const Offer := preload("res://scripts/world/detail/offer.gd")
const Settings := preload("res://scripts/core/settings.gd")

const WITH_US := {
	"five":["mother","sister","father","grandfather"], "four":["mother","sister","father"],
	"alone":[], "with_him":["grandfather"], "two":["father"], "found":["father"],
	"gate":["mother","sister","father","grandfather"], "door":["mother","sister","father","grandfather"],
	"dawn":["mother","sister","father","grandfather"]
}
const FAMILY := {
	"father":["father",Vector3(3.84,0,6.62),-13.0,Vector3(3.28,0,-26.17),-119.0],
	"mother":["mother",Vector3(2.7,0,6.04),-12.0,Vector3(8.41,0,-29.96),-67.0],
	"sister":["girl_up",Vector3(1.76,0,5.72),13.0,Vector3(5.798,0.014,-29.054),4.0],
	"grandfather":["elder_up",Vector3(4.55,0,5.72),-46.0,Vector3(8.79,0.433,-25.62),-113.0],
}
const PUBLIC := {
	"leela":["aunt",Vector3(1.99,0,1.32),-25],
	"sakina":["mother",East.SHADE,50],
	"dyer":["reader",Dyer.STALL,-62],
	"baldev":["keeper",Vector3(1.27,0,-7.04),-28],
	"runner":["lampman",Vector3(-2.9,0,0.9),105],
}
const STEPS_AWAY := [Vector3(-3.01,0,0.9),Vector3(-3.12,0,-4.83),Vector3(-1.30,0,-6.6),Vector3(12.2,0,-6.65),Vector3(17,0,-5.9)]

var story: Node
var east: East
var j: Journey
var _doing := ""
var _live := false
var _since_save := 0.0
var _held: Offer
var _extend := 0.0
var _carry := 0.0
var _glance := 0.0
var _search_open := false
var _winding: Hank
var _raised := 0.0
var _lower := -1.0
var _under := false
var _left_stall := false
var _time_cue := ""
var _last_turn := ""
var bridges: Bridges
var _keeper: Shopkeeper
var _last_cup: Camera3D
var _close_time := 0.0
var _answered_at := -1.0
var _night: September
var _tin: Node3D


func _init(teller: Node) -> void:
	story = teller
	j = story.journey


func play() -> void:
	var arrived: bool = story.passage!=null and is_instance_valid(story.passage.east)
	if not arrived:
		story.hud.lids.closure = 1.0
	story.player.can_move = false
	story.player.can_look = false
	story.get_viewport().disable_3d = not arrived
	story.hud.aim("")
	story.hud.drop_hint()
	story.hud.hush()
	story._thoughts.clear()
	story._air("line")
	if story.ambience != null:
		story.ambience.radio = 0.0
		story.ambience.steam = 0.50 if j.by_rail() else 0.0
		story.ambience.city_hum = 0.68
		story.ambience.breeze = 0.56
	if arrived:
		east = story.passage.east
		east.reparent(self)
	else:
		await story.ticked
		east = East.new()
		add_child(east)
		east.build(j.by_rail())
	east.reflect(j,true)
	_cast()
	if not arrived:
		_place()
	if j.road.scrap=="given":
		_show_token()
	if east.train != null:
		east.train.puffed.connect(func(at: Vector3,_speed: float) -> void: story.sounds.play("chuff",at,-6.0,62.0))
	story.stage.season.change("october" if j.reached("tap") else ("evening" if j.by_rail() else "forenoon"))
	if j.step=="watch":
		_night = September.new(self)
		_night.prepare()
	story.get_viewport().disable_3d = false
	story.ticked.connect(_tick)
	# Returning to a saved step must not spend time under the fade.
	_live = arrived or j.position.is_empty()
	_plate()
	story.player.can_look = _live
	if not arrived:
		story.hud.lids.move_to(0.0,1.8)
		await story.wait(1.54)
	_live = true
	story._free()
	j.paper.resume(self)
	while j.step != "done":
		story.spots.clear()
		story.look_ahead()
		_doing = ""
		j.paper.register(self)
		if bridges!=null:
			bridges.register()
		match j.step:
			"arrive": await _arrive()
			"notice": await _notice()
			"pump": await _pump()
			"cup": await _cup()
			"entrust": await _entrust()
			"pass": await _pass()
			"door": await _choose_door()
			"home": await _home()
			"watch": await _watch()
			"tap": await _sisters()
			"book": await _write()
			"leave": await _close()
	_live = false
	story.ticked.disconnect(_tick)
	story.spots.clear()
	story.hud.aim("")
	story.hud.drop_hint()
	story.hud.hush()
	story.voices.clear()


func _plate() -> void:
	var when := "13 AUGUST 1947" if j.by_rail() else "SEPTEMBER 1947"
	if j.step=="watch":
		when = "SEPTEMBER 1947"
	if j.reached("tap"):
		when = "OCTOBER 1947"
	story.hud.plate("AMRITSAR   ·   "+when)


func _cast() -> void:
	for role: String in PUBLIC:
		var spec: Array = PUBLIC[role]
		var p := Person.new(Text.NAMES[role],spec[0])
		east.add_child(p)
		p.stand(spec[1],spec[2])
		p.shod(true)
		p.be(true)
		story.voices[role] = p
	# A runner holding a ledger has no reason to be classed as police or an official.
	if j.copied != "":
		_send_copy()
	for role: String in story.people:
		var p: Person = story.person(role)
		p.be(false)
		p.halt()
		p.gaze = null
		p.put_down("bundle")
	for role: String in WITH_US[j.route]:
		var actor: Array = FAMILY[role]
		story._bring({role:[actor[0],East.ORIGIN+actor[1],actor[2]]})
		story.person(role).shod(true)
	_company(0.0)
	_looking(0.0)
	_to_the_carts(0.0)
	if j.reached("home"):
		_at_home(j.reached("tap"))
		if j.reached("tap"):
			east.close_yard()


## Leave only as much space at a carriage door as a person can use.
## Farther west the road is already drawn during a continuous crossing.
## A saved game that resumes in the square draws walkers at its edge.
func _company(delta: float) -> void:
	if j.reached("watch"):
		return
	var taking_lane := j.reached("door") and j.opened_at >= 0.0
	var rear := j.by_washing()
	var delay := 3.8 if not "separated" in j.talked else 14.0
	var walking := j.elapsed - maxf(j.opened_at + delay,j.party_at_board())
	for role: String in WITH_US[j.route]:
		var p: Person = story.person(role)
		var stop: Vector3 = FAMILY[role][1]
		var target := East.ORIGIN + stop
		var at := target
		var shown := true
		if taking_lane and walking > 0.0 and role=="father" and j.separates():
			at = Company.to_pump(walking, stop, j.board!="blank" or j.copied not in ["","blank"])
		elif taking_lane and walking > 0.0:
			at = Company.through(role,walking,stop,rear)
		elif j.arrival >= 0.0 and j.by_rail():
			at = Company.from_train(role,j.elapsed,stop)
			shown = j.elapsed >= Company.ORDER[role]*1.08
		elif j.arrival >= 0.0:
			at = Company.on_road(role,j.company_time(),stop)
			shown = at.x > East.ORIGIN.x - 15.92 or story.land != null
		if not shown:
			p.be(false)
			continue
		if at.is_equal_approx(target):
			if not p.position.is_equal_approx(at) or not p.visible or delta <= 0.0:
				var angle := deg_to_rad(float(FAMILY[role][2]))
				var settle := delta > 0.0 and p.visible and p.position.distance_to(at)<0.5
				p.stand(at,rad_to_deg(p.rotation.y) if settle else float(FAMILY[role][2]))
				if settle:
					p.turn_to(at+Vector3(sin(angle),0,cos(angle)))
				p.be(true)
			else:
				p.halt()
			if p.gaze == null and not story.speaking:
				p.gaze = story.player if p.global_position.distance_to(story.player.global_position)<6.0 else East.ORIGIN+East.SLATE
			continue
		if not p.visible or delta <= 0.0:
			p.stand(at,152.0 if j.by_rail() else 90.0)
			p.be(true)
		Country.walk_to(p,at,delta)
		p.give_way(story.player.global_position,delta)


func _arrive() -> void:
	if j.early():
		var opener: Array = Words.ARRIVAL[j.route]
		if opener[0][0]=="narrator":
			await story.say([opener[0]])
		await story.say(Words.FIRST_HERE)
	elif j.copied_early:
		await story.say(Words.BEHIND)
	else:
		await story.say(Words.ARRIVAL[j.route])
	_next("notice")


func _stay() -> void:
	# Waiting advances the same clock, including runner, bells and address.
	var held: bool = story.player.can_move
	story.player.can_move = false
	story.hud.aim("")
	story.hud.lids.move_to(1.0,0.44)
	await story.wait(0.53)
	var remaining := maxf(0.0,j.party_at_board()-j.elapsed-9.0)
	if remaining>0.0:
		_tick(remaining)
		_company(0.0)
	j.talked.append("waited")
	checkpoint()
	story.hud.lids.move_to(0.0,0.80)
	await story.wait(1.25)
	await story.say(Words.WAIT)
	story.player.can_move = held


func _place() -> void:
	var pos := Vector3(0,0.02,9.9) if j.by_rail() else Vector3(11.6,0.02,5.7)
	var yaw := 0.0 if j.by_rail() else 69.0
	var pitch := 0.0
	if j.step=="watch":
		pos = Journey.Homecoming.BEGIN
		yaw = 161.0
		pitch = -5.5
	if j.reached("tap"):
		pos = Vector3(6,0.02,-24.0)
		yaw = 0.0
		pitch = -4.0
	if not j.position.is_empty():
		var flat := Vector2(j.position[0],j.position[1])
		pos = Vector3(flat.x,.018+East.Footbridge.ground_at(flat),flat.y)
		east.south.approach(pos)
		yaw = wrapf(j.position[2],-180,180)
		pitch = clampf(j.position[3],-79,79)
	story.player.place(East.ORIGIN+pos,yaw,pitch)
	if j.step == "cup":
		_hold_cup()


func _exit_tree() -> void:
	if is_instance_valid(_held):
		_held.queue_free()


func checkpoint() -> void:
	if not _live:
		return
	_since_save = 0.0
	var p: Node = story.player
	var here: Vector3 = p.global_position-East.ORIGIN
	j.position = [here.x,here.z,rad_to_deg(p.yaw),rad_to_deg(p.pitch)]
	story._keep()


func _next(to: String) -> void:
	j.step = to
	east.reflect(j)
	checkpoint()


func _spot(id: String, prompt: String, place: Variant, reach := 2.15, hold := 0.0) -> void:
	var at: Variant = place + East.ORIGIN if place is Vector3 else place
	story.add_spot(id,prompt,at,func() -> void: _doing = id).reaching(reach).holding(hold)


func _act() -> String:
	await story.until(func() -> bool: return _doing != "")
	story.spots.clear()
	var was := _doing
	_doing = ""
	return was


func underfoot() -> String:
	var p: Vector3 = story.player.global_position-East.ORIGIN
	if p.y>.036 and p.x>=East.Footbridge.FLIGHT.x and p.z<East.Footbridge.FOOT:
		return "span"
	if p.z>=East.Footbridge.STREET+50.:
		return "paving"
	return ""


func _turn(at: Vector3) -> void:
	if story.reading() or story.choosing() or not story.player.can_move or _time_cue!="":
		return
	var note := ""
	if at.z>112. and at.z<116. and at.x>14.:
		note = "Durgiana Mandir. The crossing is at the other end of this bank."
	elif at.z>37. and at.z<48.:
		if j.paper.knows(story) and j.paper.taken<.0:
			note = "A bird on a blue door. Left side of the market."
		else:
			note = "The market. Back up the steps for the station."
	elif at.x>14.3 and at.z<10. and at.z>5.7 and at.x<17.:
		note = "Over the railway to the market and Durgiana Mandir."
	if note!="" and note!=_last_turn:
		story.hud.hint(note,5.0)
		_last_turn = note


func _tick(delta: float) -> void:
	if not _live:
		return
	if _last_cup:
		_frame_answer(delta)
	var here: Vector3 = story.player.global_position-East.ORIGIN
	east.south.approach(here)
	if bridges==null and east.south.temple!=null and j.step in Bridges.WHEN:
		bridges = Bridges.new()
		east.south.add_child(bridges)
		bridges.settle(self)
	elif bridges!=null:
		bridges.advance(delta)
	j.paper.tick(self,delta)
	if is_instance_valid(_held):
		var step: float = story.player.velocity.length()
		_carry += delta*(3.2+step)
		_held.carry(story.player.camera,step,_carry,_extend,delta)
		_seen_from_the_arch(delta)
	if is_instance_valid(_winding):
		_raised += delta
		if _lower>=0.0:
			_lower += delta
		_winding.present(story.player.camera,_raised,_lower)
	if j.reached("tap"):
		return
	if j.step=="watch":
		if _night!=null:
			_night.tick(delta)
			_since_save += delta
			if _since_save>=3.0:
				checkpoint()
		return
	_since_save += delta
	var before := j.elapsed
	var ahead := j.early()
	var took_copy := j.advance(delta)
	if ahead and not j.early() and j.step == "notice" and story.player.can_move:
		story.hud.aim("Ask about my family at the board under the red awning.")
	_company(delta)
	_looking(delta)
	_to_the_carts(delta)
	if before<Dyer.at_bar(j)+0.68 and Dyer.unbarred(j):
		if east.back.lift<0.1:
			story.sounds.play("bar",East.ORIGIN+East.BACK)
			if here.distance_to(East.BACK)<32.:
				_time_cue = "( The bar behind the washing goes up. )"
		east.reflect(j)
		checkpoint()
	if _under and Dyer.unbarred(j) and story.player.global_position.z<East.ORIGIN.z-8.47 and _doing=="":
		_doing="under"
	if j.step=="door" and not story.spots.is_empty():
		_lane_aim()
	east.advance(j)
	if story.ambience != null and j.by_rail():
		story.ambience.steam = 0.52*(1.0-smoothstep(54.0,84.0,j.elapsed))*(1.-smoothstep(17.,55.,here.z))
	if before < Journey.TRAIN_MOVES and j.elapsed >= Journey.TRAIN_MOVES and j.by_rail():
		story.sounds.play("whistle",East.ORIGIN+Vector3(3,2,14),-8.0,48.0)
		if here.distance_to(Vector3(3,2,14))<48.:
			_time_cue = "( The engine whistles. The carriages move away. )"
	if before < Journey.COPY_AT*0.5 and j.elapsed >= Journey.COPY_AT*0.5:
		story.sounds.play("handbell",East.ORIGIN+East.SLATE,-1.0,50.0)
		if here.distance_to(East.SLATE)<50.:
			_time_cue = "( First bell. At the next one he'll copy the board. )"
	if took_copy:
		east.reflect(j)
		_send_copy()
		story.sounds.play("handbell",East.ORIGIN+East.SLATE,1.0,65.0)
		if here.distance_to(East.SLATE)<65.:
			_time_cue = "( Second bell. The runner has taken his copy. )"
	if j.copied != "":
		_move_runner(delta)
	_turn(here)
	if _time_cue != "" and not story.choosing() and not story.reading():
		story.hud.hint(_time_cue,5.0)
		_time_cue = ""
	if _since_save >= 5.0 or took_copy:
		checkpoint()


func _send_copy() -> void:
	var runner: Person = story.voices.runner
	runner.carry("newspaper",Vector3(0.07,1.02,0.31),{"wide":0.28,"tall":0.16},Vector3(23,0,0))
	_move_runner(0.05)


## Reconstruct the walk from the clock even if the game stopped mid-stride.
func _move_runner(delta: float) -> void:
	var runner: Person = story.voices.runner
	if not runner.visible:
		return
	var left := (j.elapsed-Journey.COPY_AT)*1.75
	for i in range(1,STEPS_AWAY.size()):
		var start: Vector3 = STEPS_AWAY[i-1]
		var end: Vector3 = STEPS_AWAY[i]
		var length := start.distance_to(end)
		if left < length:
			var stride := minf(left,delta*1.75)
			runner.position = start.lerp(end,(left-stride)/length)
			runner.go_along([end],stride,delta)
			return
		left -= length
	runner.be(false)


func _hold_cup() -> void:
	if is_instance_valid(_held):
		return
	_held = Offer.new()
	add_child(_held)
	Tea._held(Tea.tumbler(_held,1),true)
	_held.fill()
	_held.wear_low(j.cuff=="down",true)
	_held.carry(story.player.camera,0.0,0.0,0.0,0.0)


## The child crossing in front of the red awning cannot be seen through
## the slate. Only an uninterrupted look in reach of Baldev counts.
func _seen_from_the_arch(delta: float) -> void:
	if j.wrist_seen or j.step!="cup" or _extend>0.0:
		return
	if _held.covered:
		_glance = 0.0
		return
	var watcher: Person = story.voices.baldev
	var near := _held.to_global(Offer.WRIST)
	var way := near-watcher.eyes()
	if way.length_squared()>5.9*5.9 or watcher.facing().dot(way.normalized())<0.57:
		_glance = 0.0
		return
	var query := PhysicsRayQueryParameters3D.create(watcher.eyes(),near,Solid.SIGHT)
	if not watcher.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
		_glance = 0.0
		return
	_glance += minf(0.1,delta)
	if _glance<0.36:
		return
	j.wrist_seen = true
	watcher.gaze = story.player
	watcher.turn_to(near)
	story.hud.say("","( The man at the arch looks down at my wrist. )",3.2)
	checkpoint()


func _notice() -> void:
	if j.early() and not "waited" in j.talked:
		story.hud.aim("Ask at the red awning, or wait for my family by the station sign. The clock keeps going.")
		story.add_spot("wait_family","wait for my family here",East.ORIGIN+Company.SIGN,func() -> void: _doing = "wait_family").reaching(3.4).holding(0.85).only(j.early)
	else:
		story.hud.aim("Ask about my family at the board under the red awning.")
	_spot("names","ask who can see the names",East.SLATE,2.85)
	_spot("leela","speak to the woman keeping the list",story.voices.leela,2.15)
	if await _act()=="wait_family":
		await _stay()
		return
	var gone := j.copied_early
	await story.say(Words.SLATE_LATE if gone else Words.SLATE,true)
	j.board = await story.ask(Words.NAME)
	if not gone and j.copied_early:
		await story.say([["leela","There goes the boy. I can still write it here."]])
	j.first_board = j.board
	story.sounds.play("cloth")
	_next("pump")
	await story.say(Words.CHALK[j.board]+Words.WATER,true)


func _change() -> void:
	j.board = await story.ask(Words.NAME)
	story.sounds.play("cloth")
	east.reflect(j)
	checkpoint()
	var what := "The chalk comes off. He still has the paper." if j.copied != "" else "His page is still empty."
	await story.say([["narrator",what]])


func _edit() -> void:
	_spot("edit","change my own line",East.SLATE+Vector3.DOWN*0.45,2.24,0.42)


func _pump() -> void:
	story.hud.aim("Fill the brass cup at the pump under the tree, right of the board.")
	_edit()
	_spot("fill","work the pump",East.PUMP+Vector3.UP*0.84,2.0,1.15)
	if await _act() == "edit":
		await _change()
		return
	story.sounds.play("pump",East.ORIGIN+East.PUMP)
	east.water.visible = true
	await story.wait(1.24)
	east.water.visible = false
	_hold_cup()
	_next("cup")


func _show_token() -> void:
	if story.voices.sakina.has_node("TheMissingCorner"):
		return
	var corner := Country.scrap(story.voices.sakina)
	corner.position = Vector3(0.045,1.14,0.342)
	corner.rotation_degrees = Vector3(68.0,-12.0,12.0)


func _cup() -> void:
	story.hud.aim("Take the water to the woman under the blue awning.")
	if j.cuff=="":
		story.hud.hint("Look down at my wrist. I can pull my sleeve over the steel kara.",8.0)
	_spot("drink","give Sakina the water",story.voices.sakina,2.50,0.47)
	var adjust := "push my cuff back up" if _held.covered else "pull my sleeve over my kara"
	story.add_spot("sleeve",adjust,_held,func() -> void: _doing="sleeve").reaching(0.80).holding(0.34).only(func() -> bool: return story.player.pitch<-0.58)
	var how := await _act()
	story.hud.drop_hint()
	if how=="sleeve":
		j.cuff = "up" if _held.covered else "down"
		_held.wear_low(j.cuff=="down")
		story.sounds.play("cloth")
		checkpoint()
		await story.wait(0.45)
		return
	story.voices.sakina.gaze = _held
	while _extend < 1.0:
		_extend = minf(1.0,_extend + (await story.ticked) / 0.59)
	j.water = true
	_held.queue_free()
	_held = null
	story.sounds.play("cup",East.ORIGIN+East.SHADE)
	var carrying := j.road.scrap=="kept"
	if carrying:
		j.road.scrap = "given"
		_show_token()
	_next("entrust")
	if carrying:
		await story.say(Words.BLUE.slice(0,3)+PassageWords.TELL+Words.BLUE.slice(6),true)
	else:
		await story.say(Words.BLUE,true)


func _entrust() -> void:
	story.hud.aim("Sakina wants her address taken off the board. Decide what to leave instead.")
	_edit()
	_spot("blue","take Sakina's address off the board",East.SLATE+Vector3.DOWN*0.11,2.37,0.67)
	_spot("ask_leela","speak to Leela about Sakina",story.voices.leela,2.18)
	if await _act() == "edit":
		await _change()
		return
	if j.road.scrap=="given":
		await story.say([["sakina","Now I know where they are. Rub it off. There's nothing else he needs to write."]],true)
		j.message = "corner"
	else:
		await story.say(Words.REQUEST,true)
		j.message = await story.ask(Words.MESSAGE)
	j.address = false
	story.sounds.play("cloth")
	_next("pass")
	if j.copied_address:
		await story.say(Words.LATE)
	elif j.message == "corner":
		await story.say([["leela","I'll wipe the duster too."],["child","Is there any chalk left?"],["leela","For you? Plenty."]])
	elif j.message == "refuse":
		await story.say([["leela","I'll deal with the board. You see to your own name."],["child","Will you go with her?"],["leela","I'll go with her as far as the carts."]])
	elif j.message == "stitch":
		await story.say([["leela","The blue quilt is finished. I'll put that where her name was."]])
	else:
		await story.say([["leela","He's by the desk with the red book. If he goes, he goes. You can tell me instead."]])
	story.look_ahead()


func _pass() -> void:
	var carry_word := j.message == "private" and not ("runner" in j.talked or "blue" in j.talked)
	var aim := "Try the striped arch or the small arch behind the washing."
	if carry_word:
		aim = "Tell the runner or Leela about the quilt, or go on to either arch."
	story.hud.aim(aim)
	_edit()
	_spot("arch","ask the man to lift the bar",story.voices.baldev,2.6)
	_spot("short","slip behind the washing",East.BACK+Vector3.UP,2.07,0.7)
	if carry_word:
		_spot("whisper","whisper the message to the runner",story.voices.runner,2.62)
		_spot("keep","tell Leela quietly",story.voices.leela,2.17)
	if not "road" in j.talked:
		_spot("word","ask which way to the quilt-makers",story.voices.sakina,2.25)
	if j.copied == "":
		_spot("dawdle","wait here until he takes his copy",East.SLATE+Vector3(-2.32,-0.64,-0.91),1.8,1.50)
	_under = true
	var how := await _act()
	_under = false
	match how:
		"edit":
			await _change()
			return
		"dawdle":
			_tick(maxf(0.0,Journey.COPY_AT-0.18-j.elapsed))
			await story.wait(0.82)
			return
		"whisper":
			j.talked.append("runner")
			checkpoint()
			await story.say(Words.QUICK)
			return
		"keep":
			j.talked.append("blue")
			checkpoint()
			await story.say([["leela","The blue quilt is finished."],["child","Will you remember?"],["leela","I stitched the border. I'll remember."]])
			return
		"word":
			j.talked.append("road")
			checkpoint()
			await story.say([["sakina","Either arch. My aunt and yours used to sew together."],["child","How do you know who I am?"],["sakina","You both make that face when you ask a question."]])
			return
		"under":
			j.record_claim("back")
			_next("door")
			await story.say([["narrator","Somebody had left the bar up. I didn't have to give him an answer."]])
		"short":
			j.record_claim("back")
			story.sounds.play("bar",East.ORIGIN+East.BACK)
			_next("door")
			await story.say(Words.SHORTCUT,true)
		"arch":
			await story.say(Words.at_arch(j.board),true)
			j.record_claim(await story.ask(Words.IDENTITY))
			story.sounds.play("bar",East.ORIGIN+(East.BACK if j.by_washing() else East.ARCH))
			_next("door")
			await story.say(Words.AT_GATE[j.claim],true)
			if j.overheard:
				await story.say(Words.CONTRADICTION,true)
			elif j.wrist_seen and j.claim=="hindu":
				await story.say(Words.WATCHED,true)
			elif j.wrist_seen and j.claim in ["aunt","sikh"]:
				await story.say(Words.SAW_STEEL,true)
	if "road" in j.talked:
		await story.say([["narrator","The two openings led into the very same lane."]])
	story.look_ahead()


func _to_the_carts(delta: float) -> void:
	var p: Person = story.voices.dyer
	if not Dyer.here(j):
		if p.visible:
			p.be(false)
		return
	if j.elapsed<Dyer.departure(j):
		if not story.speaking:
			var close: bool = p.global_position.distance_squared_to(story.player.global_position)<14.0
			p.gaze = story.player if close else East.ORIGIN+Dyer.RACK.madder
			p.turn_to(story.player.global_position if close else East.ORIGIN+Dyer.RACK.madder)
		return
	if not _left_stall:
		_left_stall = true
		p.carry("bundle",Vector3(0.091,1.04,0.228),{"size":0.19,"cloth":"khes"})
		p.gaze = null
		if delta>0.0 and p.global_position.distance_to(story.player.global_position)<8.0:
			story.sounds.play("cloth",p.global_position)
			_time_cue = "( Bashir takes his bundle. )"
	var at := Dyer.at(j)
	if delta<=0.0:
		p.stand(at,0.0 if at.z>=Dyer.TURN.z else -67.0)
	Country.walk_to(p,at,delta)
	p.give_way(story.player.global_position,delta)


func _at_the_dyer() -> void:
	if j.silk!="":
		return
	var active := func() -> bool: return Dyer.working(j)
	if not "wind" in j.talked:
		_spot("wind","speak to the dyer",story.voices.dyer,2.66)
		story.spots.back().only(active)
	else:
		for colour: String in Dyer.COLOURS:
			_spot(colour,"hold the "+colour+" thread",Dyer.RACK[colour],2.61,0.38)
			story.spots.back().only(active)
	if not "dyer_gone" in j.talked:
		_spot("empty_bench","look at the work he left",Vector3(11.12,0.717,-15.32),2.5,0.4)
		story.spots.back().only(func() -> bool: return not Dyer.working(j))


func _at_work(what: String) -> void:
	story.hud.aim("")
	var worker: Person = story.voices.dyer
	if what=="empty_bench":
		j.talked.append("dyer_gone")
		checkpoint()
		await story.say(Dyer.GONE)
		return
	worker.gaze = story.player
	worker.turn_to(story.player.global_position)
	if what=="wind":
		j.talked.append("wind")
		checkpoint()
		await story.say(Dyer.OFFER,true)
		return
	j.silk = what
	checkpoint()
	var could: bool = story.player.can_move
	story.player.can_move = false
	story.hud.drop_hint()
	_winding = Hank.new()
	add_child(_winding)
	_winding.build(Dyer.DYES[what],j.cuff=="down")
	_raised = 0.0
	_lower = -1.0
	_winding.present(story.player.camera,0.0)
	worker.gaze = _winding
	story.sounds.play("cloth")
	await story.wait(0.69)
	story.sounds.play("thread")
	await story.wait(0.78)
	await story.say(Dyer.HUES[what])
	story.sounds.play("thread")
	_lower = 0.0
	await story.wait(Hank.DOWN)
	worker.gaze = story.player if Dyer.working(j) else null
	_winding.queue_free()
	_winding = null
	story.player.can_move = could
	if Dyer.working(j):
		await story.say(Dyer.THANKS)
		if Dyer.working(j):
			await story.say(Dyer.NOTE)
	else:
		await story.say([["narrator","He was already walking. In my hand he'd left a little skein."]])


func _aunt() -> Person:
	if not story.voices.has("aunty"):
		var aunt := Person.new("Masi","aunt")
		east.add_child(aunt)
		aunt.stand(Search.INSIDE,-36)
		aunt.be(true)
		story.voices.aunty = aunt
	return story.voices.aunty


func _looking(delta: float) -> void:
	if not j.aunt_out():
		return
	if not _search_open:
		_search_open = true
		east.reflect(j,delta<=0.0)
		story.sounds.play("door",East.ORIGIN+East.THIRD,-6.0,17.0)
	var aunt := _aunt()
	aunt.shod(true)
	var at := j.where_is_masi()
	var time := j.elapsed-Journey.COPY_AT_LANE
	if delta<=0.0:
		var dir := Search.at(time+0.04,j.met_at-Journey.COPY_AT_LANE)-at
		aunt.stand(at,rad_to_deg(atan2(dir.x,dir.z)) if dir.length_squared()>0.00001 else 0.0)
	var stopped := at.is_equal_approx(Search.INSIDE) or j.greeting() or (j.met_at<0 and Search.standing_at_an_arch(time))
	if stopped:
		if not aunt.position.is_equal_approx(at):
			aunt.stand(at,rad_to_deg(aunt.rotation.y))
		aunt.halt()
		var close: bool = aunt.global_position.distance_squared_to(story.player.global_position)<25.0
		if close:
			aunt.gaze = story.player
			aunt.turn_to(story.player.global_position)
		else:
			var gate := East.BACK if time>=Search.AT_BACK else East.ARCH
			aunt.gaze = East.ORIGIN+gate+Vector3(0,1.4,3.0)
			aunt.turn_to(East.ORIGIN+gate+Vector3(0,1.4,3.0))
	else:
		aunt.gaze = null
		Country.walk_to(aunt,at,delta)
		aunt.give_way(story.player.global_position,delta)
	if not j.searching() or "heard_masi" in j.talked or story.speaking or story.choosing():
		return
	if aunt.global_position.distance_squared_to(story.player.global_position)<58.0 and story.player.global_position.z < East.ORIGIN.z-6.6:
		var word := "Billo?" if j.copied=="pet" else "Kiran Kaur?"
		j.talked.append("heard_masi")
		story.hud.say("A woman in the lane",word,2.8)
		story.sounds.speak("aunty",aunt,1.3,1.0)
		aunt.speak_pose(word,1.3)
		checkpoint()


func _lane_aim() -> void:
	var z: float = story.player.global_position.z-East.ORIGIN.z
	var side := j.by_washing()
	var place := "Go through the little arch by the washing." if side else "Go through the wide striped arch."
	var knows: bool = story.knots.is_tied("aunt_house") or "road" in j.talked
	var which := "Third door. A tree in the wall." if knows else "Find my aunt among the quilt-makers."
	if z> -8.4:
		story.hud.aim(place+" "+which)
	elif j.searching() and "heard_masi" in j.talked:
		story.hud.aim("A woman in blue called my name. I can answer her or go to the house.")
	elif j.silk=="" and story.player.global_position.distance_squared_to(East.ORIGIN+Dyer.STALL)<22.0 and Dyer.working(j):
		if "wind" in j.talked:
			story.hud.aim("Look up to choose a thread before Bashir leaves.")
		else:
			story.hud.aim("The dyer could use another pair of hands. "+which)
	elif j.aunt_out():
		story.hud.aim("Call for Masi through the open door by the little tree.")
	else:
		story.hud.aim(which)


func _choose_door() -> void:
	if j.met_at>=0.0:
		await _threshold()
		return
	_lane_aim()
	_at_the_dyer()
	var caller := _aunt()
	story.add_spot("find_masi","answer the woman looking for me",caller,func() -> void: _doing="find_masi").reaching(3.24).only(func() -> bool:
		return j.searching() and story.player.global_position.z<East.ORIGIN.z-8.4)
	for i in 3:
		var id: String = Journey.HOME[i]
		_spot(id,"knock on the "+id+" door",Vector3((i-1)*6,1.12,-21.92),2.18,0.45)
	_spot("inside","call for Masi",Search.INSIDE,2.20)
	story.spots.back().only(func() -> bool: return j.aunt_out() and story.player.global_position.z < East.ORIGIN.z-22.5)
	var chosen := await _act()
	if chosen in ["wind","empty_bench"] or chosen in Dyer.COLOURS:
		await _at_work(chosen)
		return
	if chosen in ["find_masi","inside"]:
		await _threshold(chosen=="find_masi")
		return
	var again := chosen in j.doors
	if not again:
		j.doors.append(chosen)
	checkpoint()
	story.sounds.play("knock_low")
	await story.wait(0.51)
	if chosen != "third":
		if again:
			await story.say([["voice","The third door, child. The one with the little tree."]])
		else:
			await story.say(Words.FIRST_DOOR if chosen=="first" else Words.SECOND_DOOR)
		return
	await _threshold()


func _threshold(met := false) -> void:
	story.hud.aim("")
	var on_her_way := j.searching()
	if j.met_at<0.0:
		j.met_at = j.elapsed
		if met:
			j.talked.append("found_masi")
		elif on_her_way:
			j.talked.append("summoned")
		elif j.aunt_heard() and j.elapsed>=Journey.COPY_AT_LANE+Search.HOME:
			j.talked.append("missed_masi")
		checkpoint()
	if "found_masi" in j.talked:
		await story.say(Words.FOUND_MASI)
	elif "summoned" in j.talked:
		await story.say(Words.SUMMONED)
	elif "missed_masi" in j.talked:
		await story.say(Words.MISSED_MASI,true)
	elif j.aunt_heard() and j.met_at>=Journey.COPY_AT_LANE:
		await story.say([["aunty","Billo?" if j.copied=="pet" else "Kiran Kaur?"],["child","You knew?"],["aunty","A boy read me your name. I've been telling the kettle to wait."]],true)
	else:
		await story.say([["aunty","Who's asking?"],["child","My mother says you never finish sewing the border."],["aunty","My sister says that? Come here, let me see you."]],true)
	if "separated" in j.talked:
		await story.say(Words.LEFT_WORD if j.board!="blank" or j.copied not in ["","blank"] else Words.LEFT_NO_WORD,true)
	if j.route in ["alone","with_him"]:
		await story.say([["aunty","And where's the little one?"],["child","I don't know."],["aunty","Stay here. I'll be the one who goes to ask."]],true)
	elif j.route not in ["two","found"] and not story.doings.card.is_empty():
		if story.doings.claimed:
			await story.say([["aunty","I got your card. And you saw all that, with these two eyes?"],["narrator","I was very busy taking off my shoes."]],true)
		elif story.doings.card.what == "well":
			await story.say([["aunty","I know your writing. Five, you wrote."],["child","Did I spell it right?"],["aunty","I know that word by heart now."]])
		else:
			await story.say([["aunty","Your card is under the tea tin so that I can find it."]])
	if not j.aunt_out():
		story.sounds.play("door",East.ORIGIN+East.THIRD)
	_next("home")
	_at_home(false)


func _at_home(later: bool) -> void:
	if not later and j.route in ["two","found"]:
		story._bring({"sister":["girl_up",East.ORIGIN+Vector3(5.45,0,-24.39),-9.0],
				"mother":["mother",East.ORIGIN+Vector3(4.15,0,-25.43),20.0]})
		story.person("sister").gaze = story.player
		story.person("mother").gaze = story.player
	var p := _aunt()
	if not later and j.aunt_out():
		return
	p.stand(Vector3(4.287,0,-30.124) if later else Search.INSIDE,-36 if not later else 93)
	p.shod(false)
	p.be(true)
	p.gaze = story.player
	if not later:
		return
	# No October scene with a grandfather who stayed behind in Lahore.
	for role: String in FAMILY:
		if role == "grandfather" and role not in WITH_US[j.route]:
			continue
		var spec: Array = FAMILY[role]
		story._bring({role:["elder" if role=="grandfather" else spec[0],East.ORIGIN+spec[3],spec[4]]})
		story.person(role).put_down("bundle")
	p.gaze = story.person("mother")
	story.person("mother").gaze = p
	story.person("father").gaze = East.ORIGIN+Vector3(2.53,0.91,-25.66)
	story.person("sister").gaze = story.player
	Unpacked.lay_out(east, story.doings.carried)
	if not story.doings.card.is_empty() and _tin==null:
		_tin = Tin.on_table(east,East.COUNTER+Vector3(0.812,0.72,0.194))
	_keeper = Shopkeeper.new()
	if not _keeper.fit(story.person("sister")._holder):
		_keeper.free()
		_keeper = null
	story.person("grandfather").gaze = story.person("sister")
	for role: String in PUBLIC:
		story.voices[role].be(false)
	if east.train != null:
		east.train.visible = false
	if story.ambience != null:
		story.ambience.steam = 0.0
		# Across the border, the same air and the same game of shop.
		story.ambience.courtyard = 0.48
		story.ambience.city_hum = 0.20
		story.ambience.breeze = 0.22
		story.ambience.birds = 0.10
		story.ambience.crickets = 0.0


func _home() -> void:
	if not j.where_is_masi().is_equal_approx(Search.INSIDE):
		story.hud.aim("Follow Masi. The door with the tree in the wall.")
		await story.until(func() -> bool: return j.where_is_masi().is_equal_approx(Search.INSIDE))
	story.hud.aim("Go inside. Take my aunt's hand.")
	_spot("in","take my aunt's hand",story.voices.aunty,1.64,0.60)
	await _act()
	story.player.can_move = false
	story.hud.aim("")
	if j.route in ["two","found"]:
		await story.say([["sister","You were supposed to wait under the clock!"],["child","I did. The wrong clock." if "clock" in j.train_notes else "I thought it was you who had to wait."]])
	story.hud.lids.move_to(1.0,1.5)
	await story.wait(1.65)
	if j.copied_address:
		await story.say([["narrator","Leela had sent word that the address was out. Bashir left his work early. She kept his house key sewn into her sleeve."]])
	elif j.message == "stitch" or "runner" in j.talked or "blue" in j.talked:
		await story.say([["narrator","A woman came to ask where the blue quilt was. I told her. Only her."]])
	j.advance(Journey.COPY_AT+20.0)
	if j.returns_at_night():
		story.player.place(East.ORIGIN+Journey.Homecoming.BEGIN,161.0,-5.5)
		j.step = "watch"
		_night = September.new(self)
		_night.prepare()
		checkpoint()
		_plate()
		story.hud.lids.move_to(0.0,1.65)
		await story.wait(1.43)
		story._free()
		return
	await story.say([["narrator","I thought we'd be going back after the rains. Then it was October."]])
	await _october()


func _watch() -> void:
	await _night.play()
	story.hud.lids.move_to(1.0,1.6)
	await story.wait(1.96)
	_night = null
	await _october()


func _october() -> void:
	if not j.reached("tap"):
		story.player.place(East.ORIGIN+Vector3(6,0.02,-24.0),0,-5)
		_next("tap")
	_at_home(true)
	# The cut is forward in time. The part of the lane we knew has moved on.
	east.close_yard()
	story.stage.season.change("october")
	_plate()
	story.hud.lids.move_to(0.0,1.7)
	await story.wait(1.6)
	story._free()


## Optional work before the account is opened. Every length of thread
## stays where it went in, including a single stitch on a quiet route.
func _offer_cloth() -> void:
	Mill.new().offer(story,east.mill)
	var prompt := "sew with Masi" if j.hem.is_empty() else ("look at my stitches" if j.hem.length()==4 else "pick up the needle")
	_spot("needle",prompt,story.voices.aunty,1.96)
	_spot("hem",prompt,east.sampler,1.82)
	if east.bookmark!=null:
		_spot("paper","hold up the rubbing",east.bookmark,1.85)
	if _tin!=null:
		_spot("tin","read the card under the tea tin",_tin,1.94)


func _mark(sound: String) -> void:
	story.sounds.play(sound)
	checkpoint()


func _our_paper() -> void:
	story.hud.aim("")
	story.hud.drop_hint()
	story.sounds.play("paper")
	var slip := Slip.new()
	story.player.can_move = false
	story.player.can_look = false
	slip.take(story.player.camera,east.bookmark,j.paper.taken)
	await story.wait(.64)
	var lines := East.Footbridge.Door.caught(j.paper.taken)
	var known := j.paper.named
	if j.paper.lifted:
		await story.say([["sister","Give it here. I know which page it goes on."]])
	else:
		await story.say([["sister","Which way up does it go?"]])
		if not known:
			await story.say([["child","That way. It's a child's height. From one of the houses over the railway."],
				["sister","Which child?"],["child","I don't know."]])
		elif lines[0]==0:
			await story.say([["child","This is how small Salma used to be."],
				["sister","Was I that small?"],["child","You could walk under the table."]])
		elif lines.has(5) and story.doings.measure=="mark":
			await story.say([["child","This one was Salma before she came to Lahore."],["sister","And the one at home was her this year."],
				["child","Which home?"],["sister","Ours. The one with the ladder."]])
		else:
			await story.say([["child","It's Salma. I got as much of her door as I could."],
				["sister","You should have taken a bigger piece of paper."]])
		await story.say([["sister","Here. Leave a bit of room at the top."]])
		j.paper.lifted = true
		checkpoint()
	slip.tuck()
	story.sounds.play("paper")
	await story.wait(.59)
	story._free()
	story.look_ahead()


func _read_card() -> void:
	var d: RefCounted = story.doings
	story.hud.aim("")
	story.hud.drop_hint()
	if d.reading=="":
		d.reading = "front"
		_mark("paper")
	var aunt: Person = story.voices.aunty
	aunt.turn_to(story.player.global_position)
	aunt.gaze = story.player
	if d.reading!="speak":
		var reply := Returned.new()
		reply.d = d
		reply.changed.connect(_mark)
		await story.ask(Reverse.CHOICES.read,reply)
	if d.reading=="speak" and Reverse.WORDS.has(d.pencil):
		await story.say(Reverse.WORDS[d.pencil],true)
		d.reading = ""
		checkpoint()
	aunt.turn_to(story.person("mother").global_position)
	aunt.gaze = story.person("mother")
	story.look_ahead()


## A saved line is already on the card even if we closed the game
## before the pencil lifted. Stay with that moment on resuming.
func _at_table() -> bool:
	if _tin!=null and story.doings.reading!="":
		await _read_card()
		return true
	_offer_cloth()
	match await _act():
		"paper":
			await _our_paper()
			return true
		"needle","hem":
			await _sew()
			return true
		"tin":
			await _read_card()
			return true
	return false


func _sew() -> void:
	story.hud.aim("")
	story.hud.drop_hint()
	var aunt: Person = story.voices.aunty
	aunt.turn_to(story.player.global_position)
	aunt.gaze = story.player
	if not "sewing" in j.talked:
		if j.silk!="":
			await story.say([["aunty","I know that thread. Where did you find Bashir?"],["child","By the window. He left me enough for an edge."],["aunty","Then let's give him an edge."]],true)
		await story.say(Words.HEM,true)
		j.talked.append("sewing")
		checkpoint()
	aunt.gaze = east.sampler
	var sewing := Sewing.new()
	sewing.stitches = j.hem
	sewing.silk = Dyer.SILKS.get(j.silk,sewing.silk)
	sewing.sewn.connect(_stitch)
	sewing.turned.connect(_turn_square)
	_turn_square()
	await story.ask(Sewing.ACTIONS,sewing)
	_turn_square()
	east.reflect(j)
	aunt.gaze = story.player
	if j.hem.length()==4 and not "stitched" in j.talked:
		var echo := j.road.scrap=="given" and j.hem in ["lllr","rrrl"]
		await story.say(Words.FOURTH if echo else Words.STITCHED,true)
		j.talked.append("stitched")
		checkpoint()
	aunt.turn_to(story.person("mother").global_position)
	aunt.gaze = story.person("mother")
	story.look_ahead()


func _turn_square() -> void:
	story.sounds.play("cloth")


func _stitch(new_hem: String) -> void:
	j.hem = new_hem
	story.sounds.play("thread")
	checkpoint()


func _sisters() -> void:
	var old: String = story.doings.tap
	if j.answer == "":
		story.hud.aim("My sister has opened our shop again. Answer her cup with mine.")
		_spot("secret","answer my sister",story.person("sister"),3.26)
		_spot("spoon","tap my cup",East.COUNTER+Vector3(-0.49,0.87,0),2.14)
		if await _at_table():
			return
		if old == "":
			await story.say([["sister","You tap the cup and I'll answer. Then I'll always know it's you."]])
		else:
			await story.say([["sister","Billo! Have you forgotten how to get in?"]])
		j.answer = await story.ask(Tea.REPLY)
		checkpoint()
	story.hud.aim("")
	await Tea.taps(story,j.answer)
	if old != "" and old != j.answer:
		await story.say([["sister","That's somebody else's knock. Ours goes like this."]])
		await Tea.taps(story,old)
		await story.say([["child","Can we keep both?"],["sister","Only if you never forget mine again."]])
	else:
		await story.wait(0.35)
		await Tea.taps(story,j.answer)
		await story.say([["sister","Even with my eyes shut."]])
	var d: RefCounted = story.doings
	if j.cuff!="":
		await story.say(Words.CUFF if j.cuff=="down" else Words.LOOSE)
		story.sounds.play("kara")
		await story.wait(0.64)
		await story.say(Words.AS_SMALL)
	if d.answer != "":
		if d.held_hand:
			await story.say([["sister","Your hand isn't cold today."],["child","I'm holding the cup."]])
		elif d.answer == "noise":
			await story.say([["sister","I know the difference, now. Between a noise and people."]])
		else:
			await story.say([["sister","I told my doll what you said that night. Even the bits you didn't know."]] if "doll" in d.carried else [["sister","I kept hold of your hand all that night."]])
	var who: String = d.tea[0] if not d.tea.is_empty() else ""
	if who == "grandfather" and not story.person("grandfather").visible:
		who = "away"
	await story.say(Words.MEMORY[who])
	_next("book")


func _write() -> void:
	story.hud.aim("Write in our shop book. My sister is keeping accounts.")
	_spot("book","open the red book",east.ledger,2.36,0.52)
	if east.bookmark!=null and not j.paper.lifted:
		story.hud.hint("My rubbing is on the left of the book. I can show it to my sister.",8.)
	elif _tin!=null and story.doings.pencil.is_empty():
		story.hud.hint("A corner of my card sticks out from under Masi's green tea tin.",8.0)
	elif "sewing" not in j.talked:
		story.hud.hint("Before I write, I can sew with Masi by the red shawl.",8.0)
	if await _at_table():
		return
	story.hud.drop_hint()
	await story.say(Words.BOOK if j.public_question else Words.BOOK.slice(0,3)+Words.BOOK_QUIET,true)
	var spread := Book.new()
	spread.customer = story.doings.tea[0] if not story.doings.tea.is_empty() else ""
	spread.rhythm = Tea.CODE.get(story.doings.tap, 0)
	spread.hem = j.hem
	spread.rubbing = j.paper.taken
	spread.silk = Dyer.INKS.get(j.silk,spread.silk)
	spread.inscribed.connect(_keep_entry)
	story.sounds.play("paper")
	story.hud.aim("")
	await story.ask(Words.LAST, spread)
	await story.say(Words.ANSWER[j.entry],true)
	if j.entry == "human":
		await story.say([["sister","You left out Kaur."],["child","I've written it up here. See? Both of them fit."]])


## Put the decision in the save at once, even if the eyes are still on
## the pencil. A name in this book is never sent to the public board.
func _keep_entry(value: String) -> void:
	j.entry = value
	_next("leave")
	story.sounds.play("paper" if value == "empty" else "pencil")


func _close() -> void:
	if story.ambience != null:
		story.ambience.master = 0.55
	story.hud.aim("Pour the first cup.")
	_spot("pour","pour tea for my sister",story.person("sister"),2.88,0.83)
	_spot("kettle","pick up the kettle",east.service.kettle,2.02,0.83)
	await _act()
	story.hud.aim("")
	story.player.can_move = false
	var tea := east.service
	var sister: Person = story.person("sister")
	tea.take(story.player.camera)
	sister.turn_to(tea.to_global(TeaService.OFFERED))
	sister.gaze = tea.glass
	var elapsed := 0.0
	var poured := false
	while elapsed < TeaService.DURATION:
		tea.show_pour(elapsed)
		if not poured and elapsed>=TeaService.FIRST_DROP:
			poured = true
			story.sounds.play("tea")
			story.hud.say("","( Tea pours into the brass cup. )",1.7)
		elapsed += await story.ticked
	tea.set_down()
	story.sounds.play("cup",tea.glass.global_position,-11.0)
	await story.wait(0.24)
	if _keeper != null:
		elapsed = 0.0
		while elapsed<1.28:
			_keeper.contact = clampf(elapsed/0.90,0.0,1.0)
			var lift := smoothstep(0.88,1.23,elapsed)
			tea.glass.position = TeaService.OFFERED+Vector3(0.013,0.052,-0.044)*lift
			_keeper.socket = _keeper.to_local(tea.glass.global_position)
			elapsed += await story.ticked
	sister.gaze = story.player
	await story.wait(0.35)
	await story.say(Words.SEND, false, _listen_at_the_counter)
	await Tea.taps(story,story.doings.tap if story.doings.tap!="" else j.answer,_tap_back)
	story.hud.lids.move_to(1.0,2.65)
	await story.wait(2.75)
	if _last_cup:
		story.player.camera.make_current()
		story.hud.beside_cup(false)
		_last_cup.queue_free()
		_last_cup = null
	story.player.can_look = false
	_next("done")


## Keep the pour in the player's hands. On Kiran's last line, return to
## the height of the little shopkeeper in July. The cup is full this time.
func _listen_at_the_counter(who: String, words: String, _duration: float) -> void:
	if who != "child" or words != Words.SEND.back()[1] or _last_cup:
		return
	story.player.can_look = false
	if story.ambience != null:
		story.ambience.master = 0.15
	story.hud.beside_cup(true)
	_last_cup = Camera3D.new()
	_last_cup.name = "AcrossTheCounter"
	_last_cup.fov = 34.0
	add_child(_last_cup)
	_last_cup.add_child(ShortLens.new(0.98))
	_frame_answer(0.0)
	_last_cup.make_current()


func _frame_answer(delta: float) -> void:
	_close_time += delta
	var lift := 0.5 if Settings.steady_view else smoothstep(0.0, 4.6, _close_time)
	_last_cup.global_position = East.ORIGIN + Vector3(5.41, 1.137, -27.96).lerp(Vector3(5.44, 1.138, -28.04), lift)
	_last_cup.look_at(East.ORIGIN + Vector3(5.529, 0.891 + lift * 0.027, -28.99))
	var sister: Person = story.person("sister")
	var meeting := 0.0 if _answered_at < 0.0 else smoothstep(0.18, 0.71, _close_time - _answered_at)
	sister.gaze = east.service.glass.global_position.lerp(_last_cup.global_position, meeting)


func _tap_back() -> void:
	if _last_cup and _answered_at < 0.0:
		_answered_at = _close_time
		story.person("sister").react(Vector3(0.44, 0.18, 0), 3.8, 0.42)
	if is_instance_valid(_keeper):
		_keeper.knocks = 1.0
