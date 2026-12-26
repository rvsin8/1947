extends RefCounted
## The third door, seen from inside. The sound belongs first to the
## kitchen game in July, then to somebody waiting in the lane.
const East := preload("res://scripts/world/east.gd")
const Watch := preload("res://scripts/story/homecoming.gd")
const Person := preload("res://scripts/world/person.gd")
const Country := preload("res://scripts/world/country.gd")
const Tea := preload("res://scripts/story/tea.gd")
const Journey := preload("res://scripts/story/journey.gd")
const AT := East.ORIGIN
const HINT := ["","( One tap )","( Two taps )","( Three taps )"]
const BACK := ["","( A single note outside )","( Two notes outside )","( Three notes outside )"]
const MEET := {"mother":"go to Mother","father":"go to Father","sister":"go to my sister"}
const REST := {
	"grandfather":["elder",Vector3(8.79,0.433,-25.62),-113.0],
	"mother":["mother",Vector3(4.02,0,-28.87),26.0],
	"sister":["girl_up",Vector3(5.25,0,-26.238),13.0],
}
var crossing: Node
var story: Node
var yard: East
var j: Journey
var w: Watch
var aunty: Person
var alone: bool
var count: int
var last_cue := ""
var running := false
var family: Array = []


func _init(home: Node) -> void:
	crossing = home
	story = crossing.story
	yard = crossing.east
	j = crossing.j
	w = j.watch
	alone = j.separates()
	count = Tea.CODE.get(story.doings.tap,2)
	family = ["father"] if alone else Watch.WHO
	aunty = crossing._aunt()


func prepare() -> void:
	story.stage.season.change("september")
	yard.reflect(j,true)
	yard.inner.by_lamplight(yard,story.stage.lane)
	aunty.be(true)
	for name: String in crossing.PUBLIC:
		story.voices[name].be(false)
	if yard.train!=null:
		yard.train.visible = false
	if story.ambience!=null:
		story.ambience.steam = 0.0
		story.ambience.crickets = 0.67
		story.ambience.birds = 0
		story.ambience.breeze = 0.32
		story.ambience.city_hum = 0.16
	for role: String in crossing.FAMILY:
		var p: Person = story.person(role)
		if role in family:
			var start := AT+w.where(role,alone)
			story._bring({role:[crossing.FAMILY[role][0],start,180.0]})
			p.shod(true)
			if role=="father":
				p.carry("bundle",Vector3(0.064,1.09,0.248),{"size":0.207,"cloth":"madder"})
		elif role in REST and (role!="grandfather" or role in crossing.WITH_US[j.route]):
			var spec: Array = REST[role]
			story._bring({role:[spec[0],AT+spec[1],spec[2]]})
			p.gaze = AT+Watch.LATCH
		else:
			p.be(false)
	aunty.shod(false)
	aunty.stand(w.masi(),38.0)
	aunty.gaze = AT+Watch.LATCH
	tick(0.0)


func _strike() -> void:
	if not w.knock():
		return
	story.sounds.play("knock",AT+Watch.LATCH)
	story.sounds.play("kara",AT+Watch.LATCH,-10.0)
	story.hud.say("",HINT[w.beats.size()],1.26)
	crossing.checkpoint()


func _welcome(role: String) -> void:
	if w.first!="":
		return
	w.first=role
	crossing.checkpoint()


func _at_home(p: Person,at: Vector3,delta: float,still: bool) -> void:
	if still and is_equal_approx(p.position.distance_squared_to(at),0.0):
		p.halt()
		p.give_way(story.player.global_position,delta)
		p.gaze = story.player
		p.turn_to(story.player.global_position)
		return
	Country.walk_to(p,at,delta)
	p.give_way(story.player.global_position,delta)


func _cue(before: float,at: float,amount: int,kind: String,caption: String) -> void:
	for i in amount:
		var moment := at+i*(0.19 if amount==3 else 0.34)
		if before<moment and w.seconds>=moment:
			story.sounds.play(kind,AT+Watch.LATCH+Vector3(0,0,0.65),2.8,17)
			if i==0:
				story.hud.say("",caption,2.37)


func _listen(before: float) -> void:
	if w.beats.is_empty():
		_cue(before,Watch.HEAR,2,"knock_low","( Two low knocks at the door )")
		_cue(before,Watch.REPEAT,2,"knock_low","( The same two knocks )")
	if w.beats.size()>0:
		_cue(before,w.answer_at()+0.12,1 if alone else count,"knock_low" if alone else "cup",
				"( A knock outside )" if alone else BACK[count])
	if before<w.unfasten()-0.73 and w.seconds>=w.unfasten()-0.73:
		story.sounds.play("bar",AT+Watch.LATCH,-4.5)
	if before<w.unfasten() and w.seconds>=w.unfasten():
		story.sounds.play("door",AT+Watch.LATCH,-2.0)
		story.hud.say("","( The door opens )",1.65)
		crossing.checkpoint()
	for role: String in family:
		var start := w.unfasten()+1.12+(0.0 if alone else float(Watch.ORDER[role]))
		for step in 7:
			var t := start+step*(0.37 if role=="sister" else 0.48)
			if before<t and t<=w.seconds:
				var pos := AT+w.where(role,alone)
				story.sounds.play("step_"+str(1+step%4),pos+Vector3.UP*0.05,-13.0 if role=="sister" else -8.0)


## Masi meets her sister at the door. Father counts heads, Mother
## checks that the little one has come inside, and only then do they
## look for Kiran. In the other reunion everyone has been watching for
## one man. Derive the blocking from the saved clock, even on arrival
## part of the way through a look.
func _turn(who: Person, to: Node3D, body := false) -> void:
	who.gaze = to
	if body:
		who.turn_to(to.global_position)


func _react(p: Person, time: float, delta: float, at: float, length: float, feeling: String) -> void:
	if time>=at and time<at+length and (delta==0.0 or time-delta<at):
		p.listen(feeling,at+length-time)


func _wait_in_the_yard(time: float, delta: float) -> void:
	var mother: Person = story.person("mother")
	var father: Person = story.person("father")
	var little: Person = story.person("sister")
	var old: Person = story.person("grandfather")
	if old.visible:
		_turn(old,father if time<7.8 or alone else little)
		_react(old,time,delta,5.8,4.1,"remember")
	if alone:
		_turn(mother,father,true)
		_turn(little,father if time<7.0 else story.player,true)
		if time>2.4:
			_turn(aunty,father,true)
		_react(little,time,delta,2.0,4.0,"welcome")
		_react(mother,time,delta,1.97,5.7,"ache")
		_react(father,time,delta,3.4,4.6,"confide")
		if 4.4<time and time<7.1:
			_turn(father,mother,true)
		return
	if time>2.38:
		_turn(aunty,mother,true)
	if time>4.5 and time<6.6:
		_turn(mother,little,true)
	elif time>=6.6 and time<9.12:
		_turn(mother,aunty,true)
	if time>6.6 and time<9.1:
		_turn(little,mother,true)
	if time>7.78 and time<10.40:
		_turn(father,little,true)
	if time>11.32 and story.player.global_position.distance_squared_to(mother.global_position)>3.6:
		var glance := fposmod(time-11.32,16.7)
		if glance<2.4:
			_turn(mother,little)
		elif glance>7.3 and glance<8.7:
			_turn(little,father)
	_react(aunty,time,delta,2.39,5.8,"welcome")
	_react(mother,time,delta,3.8,3.1,"ask")
	_react(mother,time,delta,7.23,6.35,"welcome")
	_react(little,time,delta,4.9,5.62,"confide")
	_react(little,time,delta,10.62,3.73,"ask" if w.beats.is_empty() else "welcome")
	_react(father,time,delta,7.79,4.83,"remember")


func _hearing(role: String, words: String, seconds: float) -> void:
	var mother: Person = story.person("mother")
	var father: Person = story.person("father")
	var little: Person = story.person("sister")
	var old: Person = story.person("grandfather")
	_turn(aunty,mother if role=="mother" else (story.player if role=="child" else story.person(role)))
	match words:
		"Where's your plait?":
			mother.listen("welcome",seconds)
		"The side by the wall. I kept thinking you'd push me over.":
			mother.listen("ache",seconds)
		"You said you would. Even in the dark.","I was waiting to hear it again.":
			little.listen("welcome",seconds)
			_turn(father,little)
		"Your hand's gone cold.":
			father.listen("remember",seconds)
		"And Grandfather?":
			father.listen("ache",seconds+1.7)
			father.gaze = father.eyes()+father.facing()*0.62+Vector3.DOWN*0.75
			mother.listen("confide",seconds)
			_turn(aunty,father)
		"Your father asks every cart that comes in.":
			_turn(mother,father)
			_turn(aunty,story.player)
			father.listen("ache",seconds)
			father.gaze = father.eyes()+father.facing()*0.62+Vector3.DOWN*0.75
		"Put them on my lap.":
			_turn(mother,old,true)
			_turn(old,mother)
			old.listen("welcome",seconds+1.4)


func tick(delta: float) -> void:
	if delta>0 and (not running or w.first!=""):
		return
	var before := w.seconds
	w.advance(delta)
	var opened := w.seconds-w.unfasten()
	yard.moonlit(j)
	_at_home(aunty,w.masi(),delta,opened>2.36)
	for role: String in family:
		var p: Person = story.person(role)
		var target := w.where(role,alone)
		if target==Watch.STOP[role]:
			if not p.position.is_equal_approx(AT+target):
				Country.walk_to(p,AT+target,delta)
			p.gaze = story.player
			p.turn_to(story.player.global_position)
			p.halt()
			p.give_way(story.player.global_position,delta)
		else:
			Country.walk_to(p,AT+target,delta)
			p.give_way(story.player.global_position,delta)
			p.gaze = AT+Watch.LATCH if opened<1.0 else story.player
	if w.first=="" and opened>0.0:
		_wait_in_the_yard(opened,delta)
	if delta>0:
		_listen(before)
	if before<w.unfasten()+Watch.INDOORS and w.inside():
		crossing.checkpoint()
	if w.first!="":
		return
	var aim: String
	if w.can_tap():
		aim = "Listen by the door. I can answer with the ring."
		if not w.beats.is_empty():
			aim = "Tap again or listen for a reply."
	elif opened<0:
		aim = "Masi is coming to the door."
	elif not w.inside():
		aim = "Someone is coming in."
	else:
		aim = "Go to Father." if alone else "Go to Mother, Father or my sister."
	if aim!=last_cue:
		last_cue = aim
		story.hud.aim(aim)


func play() -> void:
	running = true
	if w.first=="":
		story.add_spot("brass","tap the ring",AT+Watch.LATCH,_strike).reaching(1.99).only(func() -> bool: return w.can_tap())
		for role: String in family:
			story.add_spot("meet_"+role,MEET[role],story.person(role),_welcome.bind(role)).reaching(2.88).only(w.inside)
		await story.until(func() -> bool: return w.first!="")
	story.spots.clear()
	story.hud.aim("")
	story.player.can_move = false
	var focus: Person = story.person(w.first)
	focus.turn_to(story.player.global_position)
	focus.gaze = story.player
	story.sounds.play("cloth",focus.global_position,-3)
	await story.wait(0.61)
	await story.say(w.words(alone,count,j.board=="blank" and j.copied in ["","blank"],"grandfather" in crossing.WITH_US[j.route]),true,_hearing)
	await story.wait(1.17)
