extends Node
## A little game with no score. She can miss it entirely. A squeak in
## Lahore belongs to the spindle. In October it comes from the tea shop.
const HandMill := preload("res://scripts/world/detail/hand_mill.gd")
const Spot := preload("res://scripts/story/spot.gd")
const BED := [
	["sister","There! You woke him up."],
	["child","Who was asleep?"],
	["sister","The mouse under the mill."],
	["child","He only squeaks in one place."],
	["sister","That's where his bed is."],
]
const HOME := [["sister","He can mind the house till we get back."]]
const AGAIN := [["sister","Once more, Billo."]]
const LOOK := [
	["child","I saw your mouth move."],
	["sister","You were supposed to watch the stone."],
]
const TAKE := .24
const DRIVE := 1.72
const HOLD := TAKE + DRIVE
const CATCH := .39
const BRAKE := .24
var story: Node
var wheel: HandMill
var spot: Spot
var _last := .0
var _speed := .0
var _contact := .0
var _october := false


func offer(s: Node, mill: HandMill) -> void:
	story = s
	wheel = mill
	name = "Grinding"
	s.add_child(self)
	_october = s.beat=="crossing"
	spot = s.add_spot("mill","turn the hand mill",wheel,_around)
	spot.reaching(.93).holding(HOLD).only(_available)
	spot.low = true
	s.ticked.connect(_tick)


func _available() -> bool:
	return story.beat!="train" or story.morning.how==""


## A hand takes the peg at rest, accelerates the runner, then brings it
## back to the same place. Short pushes leave it wherever it coasts to.
static func travel(time: float) -> float:
	var u := clampf((time-TAKE)/DRIVE,0.,1.)
	const EDGE := .18
	if u<EDGE:
		return u*u/(2.*EDGE*(1.-EDGE))
	if u>1.-EDGE:
		return 1.-(1.-u)*(1.-u)/(2.*EDGE*(1.-EDGE))
	return (u-EDGE*.5)/(1.-EDGE)


func _tick(dt: float) -> void:
	if not is_instance_valid(wheel):
		queue_free()
		return
	var here: bool = spot in story.spots
	if here and story._held_on==spot and _available():
		var t: float = story._held
		var now := travel(t)
		var step := maxf(.0,now-_last)
		_last = now
		_speed = step/dt
		_contact = minf(1.,_contact+dt/TAKE)
		_turn(step)
	else:
		_last = .0
		_contact = maxf(.0,_contact-dt/BRAKE)
		if _speed>.0:
			var less := maxf(.0,_speed-dt*3.5)
			_turn(dt*(_speed+less)*.5,here)
			_speed = less
	wheel.grip(story.player.camera,smoothstep(.0,1.,_contact),_october and story.journey.cuff=="down")
	if not here and _contact<=.0 and _speed<=.0:
		queue_free()


func _turn(by: float, heard := true) -> void:
	if by<=0.:
		return
	var before := wheel.turns
	wheel.advance(by)
	if not heard:
		return
	var to := wheel.turns
	if floori(before*8.-.05)!=floori(to*8.-.05):
		var raw := sin(TAU*to)
		story.sounds.play("mill_push" if raw>.0 else "mill_pull",wheel.eyes(),-6.+2.*raw,11.)
	if floori(before-CATCH)==floori(to-CATCH):
		return
	var words := "( A squeak from the mill. )"
	if not _october:
		story.sounds.play("mill_squeak",wheel.eyes(),-5.,11.)
	elif story.doings.mill in ["again","together"]:
		var sister: Node3D = story.person("sister")
		sister.gaze = wheel
		sister.speak_pose("ee",.42,true)
		story.sounds.play("little_squeak",sister.eyes(),-2.,19.)
		words = "( A squeak from the table. )"
	else:
		words = "( Stone grinding on stone. )"
	# Do not talk over a call from the lane or a conversation
	# chosen while the runner was coming to rest.
	if not story.speaking and (story.beat!="train" or story.morning._aloud_left<=.0):
		story.hud.say("",words,1.28)


func _around() -> void:
	_turn(1.-_last)
	_last = .0
	_speed = .0
	var d: RefCounted = story.doings
	var girl: Node3D = story.person("sister")
	match story.beat:
		"radio":
			if d.mill=="":
				girl.gaze = wheel
				await story.say(BED)
				d.mill = "mouse"
				girl.gaze = story.player
				story.look_ahead()
				story._keep()
		"train":
			if d.mill=="mouse" and story.morning.home.near("sister",5.6):
				d.mill = "home"
				await story.say(HOME)
				story.look_ahead()
				story.morning.checkpoint()
		"crossing":
			if d.mill in ["mouse","home"]:
				girl.gaze = wheel
				await story.say(AGAIN)
				d.mill = "again"
				story.crossing.checkpoint()
			elif d.mill=="again":
				girl.gaze = story.player
				await story.say(LOOK)
				d.mill = "together"
				story.crossing.checkpoint()
			girl.gaze = story.player
