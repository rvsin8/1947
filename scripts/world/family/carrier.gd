extends "res://scripts/world/arms.gd"
## The two parents in the lighter picture. The cloth, hands and load all take
## the same step in folk.gdshader and person.gd. Fit the arms in the standing
## pose first, before the sway of the walk or the shift to let Kiran past.
const PerformancePose := preload("res://scripts/world/family/performance.gd")

var _father: bool
var _bearing := -1.0
var _last: Node3D
var _grip := Vector3.ZERO
var _targets: Array[Quaternion] = []


func _init(father: bool) -> void:
	_father = father
	if father:
		# The first two marks on each arm are shared with folk.gdshader.
		left = Arm.new(Vector3(-.177,1.396,.062), Vector3(-.175,1.139,.155), Vector3(.173,1.185,.220))
		right = Arm.new(Vector3(.166,1.379,.060), Vector3(.172,1.112,.130), Vector3(-.162,1.138,.171))
	else:
		for_printer(true)


## Return true only when the uniforms need updating, including the last
## step back to the resting pose. A restored save can start mid-journey.
func lift(carried: Dictionary, size: float, delta: float) -> bool:
	var folded := carried.has("folded_blanket") and not carried.has("bundle")
	var thing: Node3D = carried.get("folded_blanket" if folded else "bundle")
	var want := 0.0 if thing == null else 1.0
	var changed: bool = thing != null and (thing != _last or _grip != thing.get_meta("grip"))
	if _bearing == want and not changed:
		return false
	_bearing = want if _bearing < 0.0 else move_toward(_bearing, want, delta / 0.46)
	if changed:
		_last = thing
		_grip = thing.get_meta("grip")
		if folded:
			_blanket(size)
		else:
			var made: Array = thing.get_meta("made_of", ["bundle", {}])
			_bundle(size, made[1].get("size", .19))
		_targets = [left.upper, left.lower, right.upper, right.lower]
	if _targets.is_empty():
		return false
	if _bearing == 0.0:
		_last = null
		_targets.clear()
		for arm in [left, right]:
			arm.upper = Quaternion.IDENTITY
			arm.lower = Quaternion.IDENTITY
		return true
	var amount := smoothstep(0.0, 1.0, _bearing)
	left.upper = Quaternion.IDENTITY.slerp(_targets[0], amount)
	left.lower = Quaternion.IDENTITY.slerp(_targets[1], amount)
	right.upper = Quaternion.IDENTITY.slerp(_targets[2], amount)
	right.lower = Quaternion.IDENTITY.slerp(_targets[3], amount)
	return true


## A continuous signal even after the elbow rotations have stopped changing.
func shawl() -> float:
	return 0.0 if _father else maxf(_bearing, 0.0)


func _cup(arm: Arm, at: Vector3, pole: Vector3, roll: float) -> void:
	arm.pole = pole
	arm.reach(at)
	arm.lower = Quaternion((arm.hand - arm.elbow).normalized(), roll) * arm.lower


func _blanket(size: float) -> void:
	_cup(left, (_grip + Vector3(-.153,-.042,.108)) / size, Vector3(-.69,-.96,1.35), -.676)
	_cup(right, (_grip + Vector3(.214,-.033,.081)) / size, Vector3(1.25,-.96,-.03), -2.07)


func _bundle(size: float, radius: float) -> void:
	if _father:
		# Catch the left side just above the fold. The other hand goes underneath.
		var wide := smoothstep(.16, .19, radius)
		var high := Vector3(-.120,.156,.074).lerp(Vector3(-.159,.178,.067), wide)
		_cup(left, (_grip + high) / size, Vector3(-1.36 - .30 * wide,-.96,.34 + .13 * wide), -.136)
		_cup(right, (_grip + Vector3(.077 - .018 * wide,.048 - .027 * wide,.133 - .010 * wide)) / size,
				Vector3(1.21 + .18 * wide,-.96,.19 + .48 * wide), -.945 - .72 * wide)
	else:
		var wide := smoothstep(.15, .16, radius)
		var at := _grip + PerformancePose.CRADLE_OFFSET
		var turn := Basis(Vector3.BACK, PerformancePose.CRADLE_ROLL)
		var high := Vector3(-.123,.067,.164).lerp(Vector3(-.113,.060,.181), wide)
		var low := Vector3(.115,.045,.085).lerp(Vector3(.107,.039,.1), wide)
		_cup(left, (at + turn * high) / size, Vector3(-.58,-.96,-.60), .69 + .26 * wide)
		_cup(right, (at + turn * low) / size, Vector3(1.06 + .02 * wide,-.96,-.11 - .02 * wide), -1.40 - .04 * wide)
