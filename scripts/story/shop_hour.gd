extends RefCounted
## Friday, 25 July. A paper makes its fifth visit, the lampman
## sets off, and a shutter comes down at half past six.
const Print := preload("res://scripts/ui/small_type.gd")
const Lane := preload("res://scripts/world/lane.gd")
const Places := preload("res://scripts/story/places.gd")
const Person := preload("res://scripts/world/person.gd")
const Clock := preload("res://scripts/world/town_clock.gd")
const Roof := preload("res://scripts/story/roof.gd")
const SIX := 18 * 60
const FOLD := 20 * Clock.PACE
const SLIP := FOLD + 7.0
const TURN := SLIP + 1.9
const WALK := 25 * Clock.PACE
const SHUT := 30 * Clock.PACE
const SAVE_EVERY := 6.0
const READERS_WAY: Array[Vector3] = [
	Vector3(-7.34,-.10,-.54), Vector3(-6.91,-.10,1.42),
	Vector3(-6.91,-.10,3.56), Vector3(-7.39,-.10,4.23), Vector3(-7.77,.02,4.57),
]
const BACK: Array[Vector3] = [
	Vector3(-7.39,-.10,4.23), Vector3(-6.89,-.10,3.56), Vector3(-6.91,-.10,1.42),
	Vector3(-7.34,-.10,-.54), Vector3(-8.62,-.10,-.42),
]
const ROUTES := [
	["reader", FOLD, READERS_WAY, 1.13, -90.0],
	["reader", TURN, BACK, 1.18, -148.0],
	["lampman", WALK, Places.LAMPMAN_LEAVES, 1.47, 0.0],
]

var roof := Roof.new()
var elapsed := 0.0
var sale := ""
var live := false
var child: Array = []
var held_at := ""
var _page: Print
var heard := {}
var _saved := 0.0
var _return_for := 0.0
var _last_light := -1.0
var _last_plate := -1
var _paths := {}
var _just_left := false


func minute() -> int:
	return SIX + floori(elapsed / Clock.PACE)


func paper_is_out() -> bool:
	return elapsed < FOLD


func lamp_at_counter() -> bool:
	return elapsed < WALK


func closed() -> bool:
	return elapsed >= SHUT and sale == ""


func time_on_clock() -> String:
	return "6:%02d PM" % (minute()-SIX)


static func _number(v: Variant) -> bool:
	return (v is float or v is int) and is_finite(v)


static func valid_spot(at: Variant) -> bool:
	if not at is Array or at.size()!=6 or not at.slice(0,5).all(_number):
		return false
	if absf(at[3])>=3600. or absf(at[4])>90.:
		return false
	var here := Vector3(at[0],at[1],at[2])
	return Roof.Terrace.upstairs(here) or (absf(here.y)<.65 and absf(here.x)<=12. and here.z>=-14.16 and here.z<=9.75)


func read(data: Variant) -> void:
	if not data is Dictionary:
		return
	elapsed = clampf(data.get("elapsed"), 0.0, SHUT) if _number(data.get("elapsed")) else 0.0
	if data.get("sale") in ["serve","change","leave"]:
		sale = data.sale
	if data.get("held_at") in ["door","shelter"] and sale=="":
		held_at = data.held_at
	var at: Variant = data.get("child")
	if valid_spot(at):
		child = at.duplicate()
	if sale=="" and held_at=="":
		roof.read(data.get("roof"))
		if not roof.climbing:
			roof.line.read(data.get("line"))
	if data.get("talks") is Dictionary:
		heard = data.talks.duplicate(true)
	_saved = elapsed


func record(s: Node) -> Dictionary:
	if live:
		child = s.player.snapshot()
		heard.clear()
		for talk in s.talks:
			heard[talk.title] = talk.snapshot()
		_saved = elapsed
	return {"elapsed":elapsed, "sale":sale, "held_at":held_at, "child":child.duplicate(), "talks":heard.duplicate(true), "roof":roof.record(),"line":roof.line.record()}


func begin(s: Node) -> void:
	live = true
	if not child.is_empty() and not _just_left:
		s.player.return_to(child)
	var continued := _just_left
	_just_left = false
	if s.beat=="errand_back":
		sale = ""
		if s.doings.errand in ["","shut","empty","borrowed"]:
			elapsed = SHUT
	for talk in s.talks:
		if heard.has(talk.title):
			talk.take_up(heard[talk.title])
	_show_day(s)
	if not paper_is_out():
		s.stop_talk("shelter")

	if not lamp_at_counter() or sale!="":
		s.stop_talk("shop")
	var lane: Lane = s.stage.lane
	lane.shutter.visible = closed()
	s.person("keeper").be(not closed())
	lane.light(lane.shop_lamp, not closed() and elapsed>=22.0*Clock.PACE)
	if not continued:
		_on_the_road(s,-0.01)
	_fifth_house(s)
	if sale=="":
		roof.begin(s)
		var marks: Node = s.stage.heights
		s.add_spot("measure","look at our heights",marks.HERE,marks.look.bind(s)).reaching(1.38)
		if paper_is_out():
			s.add_spot("print","read past his thumb",s.person("reader"),_open.bind(s,"shelter")).reaching(1.83).only(
				func() -> bool: return paper_is_out() and not s.player.crouching)
		s.add_spot("print_door","look at the folded paper",lane.folded_paper.global_position+Vector3.UP*.17,_open.bind(s,"door")).reaching(1.88).only(
			func() -> bool: return elapsed>TURN and lane.folded_paper.visible and not s.player.crouching and not s._borrowing)
		if held_at!="":
			_open(s, held_at)


func _show_day(s: Node) -> void:
	if elapsed-_last_light >= 0.42:
		var progress := smoothstep(0,SHUT,elapsed)
		s.stage.season.between("july_lane","july_late",progress)
		if s.ambience!=null:
			var distance: float = s.stage.radio_pos.distance_to(s.player.eyes())
			s.ambience.radio = .23 * (1.0-progress) * (1.0-smoothstep(1.0,9.0,distance))
			s.ambience.courtyard = (1.0-progress) * (1.0-smoothstep(3.0,13.0,distance))
			s.ambience.crickets = .24*progress
			s.ambience.birds = .31*(1.0-progress)
		_last_light = elapsed
	var bell := floori((minute()-SIX)/10.0)
	if _last_plate!=bell:
		s.hud.plate("LAHORE   ·   25 JULY 1947, "+time_on_clock())
		_last_plate = bell


## Walking a partial route after a reload consumes only the portion
## already travelled. None of the sounds are played again on Continue.
func _on_the_road(s: Node, before: float) -> void:
	for run in ROUTES:
		var when: float = run[1]
		if when>elapsed:
			continue
		var p: Person = s.person(run[0])
		if before<when:
			p.gaze = null
			_paths[when] = run[2].duplicate()
		if not _paths.has(when):
			continue
		var remaining: Array[Vector3] = _paths[when]
		var dt := elapsed-maxf(when,before)
		p.go_along(remaining,dt*float(run[3]),dt)
		p.give_way(s.player.global_position,dt)
		if remaining.is_empty():
			_paths.erase(when)
			p.give_way(Vector3(100,0,100),1.0)
			p.halt()
			p.turn_to(p.position+Vector3(sin(deg_to_rad(run[4])),0,cos(deg_to_rad(run[4]))))


func _fifth_house(s: Node) -> void:
	var paper: Node3D = s.stage.lane.folded_paper
	var reader: Person = s.person("reader")
	if elapsed >= SLIP:
		paper.visible = true
		reader.put_down("newspaper")
		return
	paper.visible = false
	var page := reader.held("newspaper")
	if page==null:
		return
	# First fold, then tuck the bottom edge behind the door rail.
	var fold := smoothstep(FOLD,FOLD+1.1,elapsed)
	var tuck := smoothstep(SLIP-.71,SLIP-.08,elapsed)
	var down := smoothstep(SLIP-.29,SLIP,elapsed)
	var at := Vector3(0,1.02,.37).lerp(Vector3(-.018,1.01,.32),fold)
	at = at.lerp(reader.to_local(paper.global_position),tuck)
	at.y += .14*(tuck-down)
	page.set_meta("grip",at)
	page.scale = Vector3.ONE.lerp(paper.scale,fold)
	page.rotation_degrees = Vector3(24.0-15.0*fold-9.0*tuck,0.0,4.5*tuck)


func advance(s: Node, dt: float) -> void:
	if not live:
		return
	roof.advance(s,dt)
	if s.beat=="errand_back" and elapsed>=SHUT:
		_return_for += dt
		if _return_for >= SAVE_EVERY:
			s._keep()
			_return_for = 0.0
		return
	if s.beat not in ["errand_out","errand_back"] or elapsed>=SHUT:
		return
	var before := elapsed
	elapsed = minf(SHUT,elapsed+dt)
	_show_day(s)
	var important := false
	if before < FOLD and elapsed >= FOLD:
		if is_instance_valid(_page):
			_page.gone = true
		s.drop_spot("print")
		s.stop_talk("shelter")
		s.sounds.play("paper",s.person("reader").position)
		important = true
	if before < SLIP and elapsed >= SLIP:
		s.sounds.play("paper",Lane.NEIGHBOUR_DOOR)
		important = true
	if before < 22*Clock.PACE and elapsed >= 22*Clock.PACE:
		s.stage.lane.light(s.stage.lane.shop_lamp,true)
	if before < WALK and elapsed >= WALK:
		s.stop_talk("shop")
		if sale=="" and s.beat=="errand_out":
			s.think("Five minutes. The keeper's lamp was already lit.")
		important = true
	_on_the_road(s,before)
	if elapsed>=FOLD and before<SLIP:
		_fifth_house(s)
	if closed():
		s.sounds.play("stroke",null,-4.0)
		s.sounds.play("shutter",Lane.COUNTER)
		s.stage.lane.shutter.visible = true
		s.stage.lane.light(s.stage.lane.shop_lamp,false)
		s.person("keeper").be(false)
		important = true
	if elapsed-_saved >= SAVE_EVERY or important:
		s._keep()


func finish(s: Node) -> void:
	record(s)
	_just_left = true
	live = false
	if s.beat=="errand_out":
		# The very same people are still in the street on the return walk.
		return
	if is_instance_valid(roof.line.toy):
		s.voices.erase("noor")
		roof.line.toy.queue_free()
	_saved = 0.0
	for run in ROUTES:
		if _paths.has(run[1]):
			var p: Person = s.person(run[0])
			p.halt()
			p.walk(_paths[run[1]],run[3])
	_paths.clear()


func _changed(sound: String, s: Node) -> void:
	if sound!="":
		s.sounds.play(sound,null,-6.)
	s.doings.fold = _page.fold
	s._keep()


func _open(s: Node, where: String) -> void:
	if _page!=null:
		return
	var was: String = s.doings.fold
	if was=="":
		s.doings.fold = "seen"
	held_at = where
	_page = Print.new()
	_page.fold = s.doings.fold
	_page.at_door = where=="door"
	_page.gone = not paper_is_out() and not _page.at_door
	_page.handled.connect(_changed.bind(s))
	s.sounds.play("paper",null,-7.0)
	s._keep()
	s.doings.fold = await s.ask([],_page)
	held_at = ""
	_page = null
	s._keep()
	s.sounds.play("paper",null,-9.0)
	if where=="shelter" and not paper_is_out():
		s.think("The paper was halfway down the lane." if elapsed<SLIP else "I could see it sticking out of her door.")
	elif was!=s.doings.fold and s.doings.fold in ["until","lahore"]:
		if where=="door":
			s.think("I put it back with my circle on the outside.")
		else:
			s.think("He lent me his pencil. It had been sharpened at both ends.")
	elif was in ["","seen"] and s.doings.fold=="read":
		s.think("Until. That word had been under his thumb.")
