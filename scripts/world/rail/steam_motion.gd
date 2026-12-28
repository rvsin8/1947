extends RefCounted
## One side of a two-cylinder engine. Everything is measured from
## the front beam, with +X towards the smokebox and Y above the rail.
## Calculate the joints from distance even after a save or clock jump.
## The proportions refer to the 1907 Indian broad-gauge 4-6-0 (plate 5).
## Link lengths and cutoff are our staging of an outside valve gear.

const DRIVER := .9398
const STROKE := .6604
const CRANK := STROKE*.5
const LEAD := .5461
const TRAILING := .5334
const BOGIE := [-1.17,-3.3036]
const AXLES := [-5.1324,-7.1898,-9.4758]
const TENDER := [-12.9302,-15.0638,-16.8926]
const MIDDLE := Vector2(-7.1898,DRIVER)
const MAIN := 3.38
const PIVOT := Vector2(-4.864,1.314)
const ECCENTRIC := .147
const REACH := .378
const RETURN := 2.326
const RADIUS := 1.564
const DROPPER := .242
const UNION := .563
const LEVER := .813
const LAP := .081
const VALVE := 1.421
const FORWARD := .49

var phase := .0
var offset := Vector2.ZERO
var pin := Vector2.ZERO
var crosshead := Vector2.ZERO
var eccentric := Vector2.ZERO
var rocker := Vector2.ZERO
var die := Vector2.ZERO
var drop := Vector2.ZERO
var toe := Vector2.ZERO
var top := Vector2.ZERO
var valve := Vector2.ZERO


func _init(side: float = 1.) -> void:
	phase = PI*.5 if side<.0 else .0


## Intersection of two circles, with a fixed choice of which way
## the joint bends. Both link lengths stay constant as they swing.
static func _joint(a: Vector2, b: Vector2, ra: float, rb: float, turn: float) -> Vector2:
	var chord := b-a
	var span := chord.length()
	var x := (ra*ra-rb*rb+span*span)/(2.*span)
	var y := turn*sqrt(maxf(.0,ra*ra-x*x))
	return a+(chord*x+Vector2(-chord.y,chord.x)*y)/span


func solve(distance: float) -> void:
	var radial := Vector2.from_angle(phase-fmod(distance/DRIVER,TAU))
	offset = radial*CRANK
	pin = MIDDLE+offset
	crosshead = Vector2(pin.x+sqrt(MAIN*MAIN-offset.y*offset.y),DRIVER)
	eccentric = MIDDLE+Vector2(-radial.y,radial.x)*ECCENTRIC
	rocker = _joint(PIVOT,eccentric,REACH,RETURN,1.)
	die = PIVOT.lerp(rocker,FORWARD)
	drop = crosshead-Vector2(0,DROPPER)
	# The valve spindle slides horizontally. The top of the
	# combination lever rises a little as the rod swings.
	var y := VALVE+LAP
	for i in 4:
		top = Vector2(die.x+sqrt(RADIUS*RADIUS-(y-die.y)*(y-die.y)),y)
		toe = _joint(drop,top,UNION,LEVER,-1.)
		valve = top.lerp(toe,LAP/LEVER)
		y += VALVE-valve.y
