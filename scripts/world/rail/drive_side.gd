extends RefCounted
## The moving parts outboard of one row of drivers. Each link is
## drawn once at its true length with its pivot at the origin.
const Craft := preload("res://scripts/world/detail/craft.gd")
const Motion := preload("steam_motion.gd")
const Wheels := preload("wheelsets.gd")
const STEEL := Color(.514,.491,.454)
const WEAR := Color(.674,.646,.593)
const OIL := Color(.113,.077,.051)
const BRONZE := Color(.371,.201,.079)
const INSET := Color(.128,.118,.097)
const TIE := 1.052
const PISTON := 1.153
const RETURN := 1.272
const SPINDLE := 1.331
var side := 1.
var motion: Motion
var group: Node3D
var tie: Node3D
var rod: Node3D
var slide: Node3D
var crank: Node3D
var eccentric: Node3D
var link: Node3D
var radius: Node3D
var union: Node3D
var lever: Node3D
var stem: Node3D


func _kit() -> Craft:
	var k := Craft.new(182)
	k.steady = true
	k.stiff = true
	return k


func build(parent: Node3D, which: float) -> void:
	side = which
	motion = Motion.new(which)
	group = Node3D.new()
	group.name = "PlatformSide" if side<.0 else "FarSide"
	parent.add_child(group)
	tie = _coupling()
	rod = _rod("ConnectingRod",Motion.MAIN,.129,.078,1.,1.,88.)
	slide = _slide()
	var span := Vector2(Motion.CRANK,Motion.ECCENTRIC).length()
	crank = _rod("ReturnCrank",span,.082,.046,1.09,.61)
	eccentric = _rod("EccentricRod",Motion.RETURN,.061,.035,.75,.79)
	link = _expansion()
	radius = _rod("RadiusRod",Motion.RADIUS,.045,.032,.77,.72)
	union = _rod("UnionLink",Motion.UNION,.047,.034,.71,.81)
	lever = _rod("CombinationLever",Motion.LEVER,.041,.035,.88,.93)
	stem = _stem()
	move(.0)


func _locate(part: Node3D, pos: Vector2, z: float, angle := .0) -> void:
	part.transform = Transform3D(Basis(Vector3.BACK,angle),Vector3(pos.x,pos.y,z*side))


func move(distance: float) -> void:
	motion.solve(distance)
	var m := motion
	_locate(tie,m.pin,TIE)
	_locate(rod,m.pin,PISTON,m.pin.angle_to_point(m.crosshead))
	_locate(slide,m.crosshead,PISTON)
	_locate(crank,m.pin,1.23,m.pin.angle_to_point(m.eccentric))
	_locate(eccentric,m.eccentric,RETURN,m.eccentric.angle_to_point(m.rocker))
	_locate(link,Motion.PIVOT,1.314,Motion.PIVOT.angle_to_point(m.rocker))
	_locate(radius,m.die,1.348,m.die.angle_to_point(m.top))
	_locate(union,m.drop,1.293,m.drop.angle_to_point(m.toe))
	_locate(lever,m.top,1.385,m.top.angle_to_point(m.toe))
	_locate(stem,m.valve,SPINDLE)


func _boss(k: Craft, x: float, r: float, width: float, back := .0) -> void:
	var turn := Craft.place(x,0,0,Vector3(90.*side,0,0))
	k.turned("metal",turn,[[.0,-width],[r*.93,-width],[r,-width*.68],[r,width*.86],
		[r*.90,width],[r*.71,width],[r*.66,width+.004],[.0,width+.004]],14,STEEL)
	k.turned("metal",turn,[[r*.711,width+.002],[r*.689,width+.011],[.0,width+.011]],12,OIL)
	k.turned("metal",turn,[[r*.53,-width-back],[r*.53,width+.023],
		[r*.456,width+.029],[.0,width+.029]],6,WEAR)
	k.box("metal",Vector3(x,.0,side*(width+.03)),Vector3(r*.556,.005,.004),INSET,Vector3(0,0,x*32.),.0)


func _shaft(k: Craft, a: float, b: float, tall: float, deep: float) -> void:
	k.box("metal",Vector3((a+b)*.5,0,0),Vector3(b-a,tall,deep),STEEL,Vector3.ZERO,tall*.097)
	var run := b-a-2.85*tall
	if run<tall:
		return
	k.box("metal",Vector3((a+b)*.5,0,side*(deep*.5+.001)),Vector3(run,tall*.513,.005),INSET,Vector3.ZERO,.002)
	k.box("metal",Vector3((a+b)*.5,tall*.21,side*(deep*.5+.004)),Vector3(run-.025,.006,.0025),WEAR,Vector3.ZERO,.0)


func _oil_cup(k: Craft, x: float, h: float) -> void:
	k.turned("metal",Craft.place(x,h-.016,0),[[.022,.0],[.022,.027],
		[.028,.032],[.028,.044],[.0,.044]],8,BRONZE)


func _rod(title: String, span: float, h: float, depth: float, rear: float, front: float, far := 56.) -> Node3D:
	var k := _kit()
	_shaft(k,.0,span,h,depth)
	_boss(k,.0,h*rear,depth*.64,.031)
	_boss(k,span,h*front,depth*.57,.048)
	if span>2.:
		_oil_cup(k,.0,h*rear)
		_oil_cup(k,span,h*front)
		k.box("metal",Vector3(h,.0,0),Vector3(.058,h*1.5,depth*1.21),Wheels.TYRE)
	return k.hang(group,title,far)


func _coupling() -> Node3D:
	var k := _kit()
	var last: float = Motion.AXLES.back()-Motion.MIDDLE.x
	for i in [2,1,0]:
		var x: float = Motion.AXLES[i]-Motion.MIDDLE.x
		if i<2:
			_shaft(k,last,x,.101,.063)
		_boss(k,x,.123,.046,.052)
		_oil_cup(k,x,.116)
		last = x
	return k.hang(group,"CouplingRod",104.)


func _slide() -> Node3D:
	var k := _kit()
	# The polished rod disappears through the rear gland at every stroke.
	k.rod("metal",Vector3(.085,0,0),Vector3(1.358,0,0),.047,WEAR,16)
	k.box("metal",Vector3(.128,0,0),Vector3(.13,.23,.151),Wheels.TYRE)
	for y: float in [-.126,.126]:
		k.box("metal",Vector3(.051,y,.0),Vector3(.348,.047,.216),Wheels.TYRE)
		k.box("metal",Vector3(.051,y,side*.109),Vector3(.257,.023,.009),BRONZE)
	k.rod("metal",Vector3(.0,.0,side*.078),Vector3(.0,-Motion.DROPPER,side*.116),.039,Wheels.TYRE,8)
	k.rod("metal",Vector3(.0,-Motion.DROPPER,side*.108),Vector3(.0,-Motion.DROPPER,side*.162),.041,STEEL,10)
	_boss(k,.0,.089,.089)
	return k.hang(group,"Crosshead",71.)


func _expansion() -> Node3D:
	var k := _kit()
	for s: float in [-1.,1.]:
		k.wire("metal",[Vector3(-.223,.018+s*.039,.0),Vector3(-.071,s*.043,.0),
			Vector3(.124,.003+s*.043,.0),Vector3(.271,.013+s*.043,.0),
			Vector3(Motion.REACH,.0,.0)],.023,STEEL,6)
	_boss(k,.0,.071,.038,.064)
	_boss(k,Motion.REACH,.059,.032,.025)
	_boss(k,Motion.REACH*Motion.FORWARD,.047,.028)
	k.box("metal",Vector3(-.217,.018,0),Vector3(.053,.096,.053),INSET)
	return k.hang(group,"ExpansionLink",57.)


func _stem() -> Node3D:
	var k := _kit()
	k.rod("metal",Vector3.ZERO,Vector3(.726,0,0),.024,WEAR,12)
	_boss(k,.0,.043,.054)
	return k.hang(group,"ValveRod",53.)
