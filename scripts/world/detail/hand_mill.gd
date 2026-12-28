extends Node3D
## The bed sits still. The runner takes the handle, the scatter of wheat
## and a fine crack in the stone past the same point on every revolution.
const Craft := preload("res://scripts/world/detail/craft.gd")
const Things := preload("res://scripts/world/detail/things.gd")
const Hand := preload("res://scripts/world/detail/mill_hand.gd")
const Solid := preload("res://scripts/world/solid.gd")
const HANDLE := Vector3(.157,.301,.03)
const LAHORE := Vector3(4.05,.05,1.62)
const AMRITSAR := Vector3(3.24,.009,-28.31)
var runner: Node3D
var feed: Node3D
var flour: Node3D
var hand: Hand
var turns := .0
var meal := .0


func _init(at: Vector3, yaw: float, seed_value: int) -> void:
	name = "Chakki"
	position = at
	rotation_degrees.y = yaw
	var bed := Craft.new(seed_value)
	var stone := Craft.new(seed_value+1)
	stone.steady = true
	Things.quern(bed,stone)
	bed.hang(self,"Understone",18.)
	# Worn socket, rounded end-grain and a crack leading off from the eye.
	stone.ring("timber",Vector3(.155,.228,.03),Vector3.UP,.0195,.0034,Color(.44,.36,.23))
	stone.turned("timber",Craft.place(.158,.356,.03),[[.016,0],[.016,.004],[.014,.007],[.01,.008],[0,.009]],16,Color(1.31,1.13,.93))
	stone.wire("stone",[Vector3(-.048,.233,.015),Vector3(-.073,.232,.033),
			Vector3(-.107,.231,.047),Vector3(-.111,.231,.062),Vector3(-.143,.229,.086)],
			.00084,Color(.135,.124,.117))
	for i in 31:
		var a := stone.rng.randf()*TAU
		var r := stone.rng.randf_range(.041,.116)
		var y := .233-.039*(r-.047)-.014*sin(a)*r+.0087*cos(a)*r
		_kernel(stone,Vector3(r*cos(a),y,r*sin(a)))
	runner = stone.hang(self,"Runner",18.)
	var k := Craft.new(seed_value+6)
	k.steady = true
	k.lump("heap",Vector3(0,.214,0),Vector3(.064,.031,.064),Color(.53,.322,.112))
	for i in 55:
		var a := k.rng.randf()*TAU
		var r := sqrt(k.rng.randf())*.031
		_kernel(k,Vector3(r*cos(a),.234-.27*r,r*sin(a)))
	feed = k.hang(runner,"Wheat",6.)
	k = Craft.new(seed_value+9)
	k.steady = true
	Things.meal(k)
	flour = k.hang(self,"Meal",6.)
	Solid.post(self,Vector3.DOWN*at.y,.30,.31,Solid.Layer.EDGE)


static func _kernel(k: Craft, at: Vector3) -> void:
	var c := Color(.51,.285,.079)*k.rng.randf_range(.77,1.24)
	k.set_at(Craft.place(at.x,at.y,at.z,Vector3(0,k.rng.randf()*360.,0)),func() -> void:
		k.lump("heap",Vector3.ZERO,Vector3(.0076,.0037,.0042),c,7)
		k.rod("heap",Vector3(-.002,.0017,0),Vector3(.002,.0017,0),.00027,c*.43,4))


func eyes() -> Vector3:
	return to_global(Vector3(0,.278,0))


func advance(by: float) -> void:
	turns += by
	runner.rotation.y = -TAU*fposmod(turns,1.)
	meal = minf(1.,meal+by*.38)
	flour.position.y = .031*meal
	feed.position.y = -.017*meal


func grip(camera: Camera3D, weight: float, covered: bool) -> void:
	if not hand and weight>.0001:
		hand = Hand.new()
		add_child(hand)
	if hand:
		hand.reach(camera, runner.to_global(HANDLE),weight,covered)
