extends RefCounted
## Two rigid links from the shoulder to the pinch between thumb and
## forefinger. The bend plane follows the elbow, away from the ribs.
## Work in the unscaled figure's frame as the walking pose is applied last.

class Arm:
	var shoulder: Vector3
	var joint: Vector3
	var grip: Vector3
	var pole: Vector3
	var upper: Quaternion
	var lower: Quaternion
	var elbow: Vector3
	var hand: Vector3
	var a: float
	var b: float

	func _init(start: Vector3, hinge: Vector3, end: Vector3) -> void:
		shoulder = start
		joint = hinge
		grip = end
		pole = Vector3(signf(hinge.x)*.36,-.72,-.83)
		a = start.distance_to(hinge)
		b = hinge.distance_to(end)

	func reach(aim: Vector3) -> void:
		var way := aim-shoulder
		var d := clampf(way.length(), absf(a-b)+.006,a+b-.003)
		var along := way.normalized() if way.length_squared()>.000001 else Vector3.DOWN
		var out := pole.slide(along)
		if out.length_squared()<.0001:
			out = Vector3.RIGHT.slide(along)
		hand = shoulder + along*d
		var edge := (a*a-b*b+d*d)/(2*d)
		elbow = shoulder + along*edge + out.normalized()*sqrt(maxf(a*a-edge*edge,0))
		upper = Quaternion((joint-shoulder).normalized(),(elbow-shoulder).normalized())
		lower = Quaternion((grip-joint).normalized(),(hand-elbow).normalized())


const LEFT := [Vector3(-.184,1.352,.049),Vector3(-.253,1.118,.106),Vector3(-.195,1.158,.412)]
const RIGHT := [Vector3(.168,1.352,.058),Vector3(.234,1.119,.120),Vector3(.187,1.177,.389)]
var left := Arm.new(LEFT[0],LEFT[1],LEFT[2])
var right := Arm.new(RIGHT[0],RIGHT[1],RIGHT[2])
const REST_POLE := Vector3(-.85,-1.,-.63)
const RAISED_POLE := Vector3(-.34,-1.,1.08)
var _held := false
var _free_for := 4.0
var _l: Vector3
var _r: Vector3


## Her hands are clasped at rest, each already past the opposite cuff.
## These pivots are shared with folk.gdshader (crossed_arms).
func for_child() -> void:
	left = Arm.new(Vector3(-.114,.899,.019),Vector3(-.106,.714,.070),Vector3(.022,.557,.141))
	right = Arm.new(Vector3(.115,.898,.024),Vector3(.108,.716,.078),Vector3(-.017,.561,.138))
	left.pole = Vector3(-.56,-1.,-.28)
	right.pole = Vector3(.56,-1.,-.28)


## The negative X hand takes the block. At rest it crosses the
## midline high on the shawl. Pivots are shared with folk.gdshader.
func for_printer(tall: bool) -> void:
	if tall:
		left = Arm.new(Vector3(-.169,1.293,.048),Vector3(-.209,1.049,.094),Vector3(.03,1.156,.23))
		right = Arm.new(Vector3(.169,1.296,.055),Vector3(.162,1.037,.111),Vector3(-.089,.961,.171))
		right.pole = Vector3(.78,-1.,-.6)
	else:
		left = Arm.new(Vector3(-.167,1.236,.101),Vector3(-.213,.976,.135),Vector3(.03,1.06,.253))
	left.pole = REST_POLE
	right.upper = Quaternion.IDENTITY
	right.lower = Quaternion.IDENTITY


func print_at(at: Vector3, reach: float, lift := .0) -> void:
	# A lifted hand brings the elbow forward under the cloth.
	left.pole = REST_POLE.lerp(RAISED_POLE,lift)
	left.reach(at)
	if reach<1.:
		left.upper = Quaternion.IDENTITY.slerp(left.upper,reach)
		left.lower = Quaternion.IDENTITY.slerp(left.lower,reach)


func support(at: Vector3, weight: float) -> void:
	right.reach(at)
	right.upper = Quaternion.IDENTITY.slerp(right.upper,weight)
	right.lower = Quaternion.IDENTITY.slerp(right.lower,weight)


func clasp(at: Vector3, lift: float) -> void:
	left.reach(left.grip.lerp(at+Vector3(-.035,-.006,.008),lift))
	right.reach(right.grip.lerp(at+Vector3(.033,.005,-.003),lift))


func pose(page: Node3D, size: float, dt: float, stride: float, walking: float) -> void:
	if page!=null:
		var bottom: Vector3 = page.get_meta("grip")
		_l = (bottom + page.basis*Vector3(-.195,.142,.045))/size
		_r = (bottom + page.basis*Vector3(.190,.165,.042))/size
		_held = true
		_free_for = 0.0
		left.reach(_l)
		right.reach(_r)
	else:
		if _held:
			_held = false
			_free_for = 0.0
		_free_for += dt
		var swing := .075*walking*sin(stride-.43)
		left.reach(_l.lerp(Vector3(-.26,.827+.046*walking,.164+swing),smoothstep(.0,.93,_free_for)))
		right.reach(_r.lerp(Vector3(.245,.846+.038*walking,.167-swing),smoothstep(.1,1.09,_free_for)))


func apply(part: MeshInstance3D) -> void:
	part.set_instance_shader_parameter(&"arm_l",Vector4(left.upper.x,left.upper.y,left.upper.z,left.upper.w))
	part.set_instance_shader_parameter(&"arm_r",Vector4(right.upper.x,right.upper.y,right.upper.z,right.upper.w))
	part.set_instance_shader_parameter(&"wrist_l",Vector4(left.lower.x,left.lower.y,left.lower.z,left.lower.w))
	part.set_instance_shader_parameter(&"wrist_r",Vector4(right.lower.x,right.lower.y,right.lower.z,right.lower.w))
