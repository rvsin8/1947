extends Node3D
## The palms slide from one space between rungs to the next. Each
## arm has a free elbow. Mirror the bare hand, never the child's kara.
const Craft := preload("res://scripts/world/detail/craft.gd")
const Offer := preload("res://scripts/world/detail/offer.gd")
const RAIL := 4.50
const SLANT := -17.5
const LEFT := -1.0
const RIGHT := 1.0
const LENGTH := .247
const ROOT := Vector3(-.15,0.,-3.10)
var palms: Array[Offer] = []
var uppers: Array[Node3D] = []
var lowers: Array[Node3D] = []


func _init() -> void:
	name = "OnTheLadder"
	for i in 2:
		var hand := Offer.new(i==1,true)
		add_child(hand)
		palms.append(hand)
		hand.visible = true
		uppers.append(_sleeve(true))
		lowers.append(_sleeve(false))
	visible = false


func _sleeve(upper: bool) -> Node3D:
	var k := Craft.new(527)
	k.steady = true
	var line := []
	for t: float in [-.083,-.052,0.,.22,.47,.49,.53,.8,.97,1.02,1.07]:
		line.append(Vector3.UP*t)
	var radii := [.029,.041,.047,.048,.045,.052,.049,.052,.053,.041,.023] if upper else [.019,.032,.039,.041,.039,.041,.043,.041,.047,.04,.03]
	k.pole("cloth",line,radii,18,Offer.INDIGO)
	return k.hang(self,"Indigo",.0,false)


static func _join(part: Node3D, a: Vector3, b: Vector3) -> void:
	var axis := b-a
	var wide := axis.cross(Vector3.RIGHT).normalized()
	if wide.length_squared()<.5:
		wide = Vector3.FORWARD
	part.transform = Transform3D(Basis(wide,axis,wide.cross(axis).normalized()),a)


func reach(feet: Vector3, step: float, on: float) -> void:
	visible = on>.06 and step<11.8
	if not visible:
		return
	var lean := Basis(Vector3.RIGHT,deg_to_rad(SLANT))
	for i in 2:
		var side := LEFT if i==0 else RIGHT
		# For half of each cycle the fingers stay quite still. During the
		# other half the hand lifts off the wood to clear the crosspiece.
		var phase := (step+3.44-i)*.5
		var move := smoothstep(.24,.76,phase-floorf(phase))
		var reach_to := minf(4.24,.11+.34*(2.*(floorf(phase)+move)+i))
		var gap := sin(move*PI)*.052
		var palm := palms[i]
		var end := 1.-smoothstep(9.3,11.85,step)
		var hold := on*end
		var x := .23-.030*minf(.5,reach_to/RAIL)-.050*maxf(.0,reach_to/RAIL-.5)
		var rail := ROOT+lean*Vector3(side*x,reach_to,.015*sin(PI*reach_to/RAIL))
		var wrist := rail+Vector3(side*gap*.45,0,gap)
		var down := feet+Vector3(.23*side,.75,-.18)
		var basis := lean*Basis(Vector3.UP,side*(-.45-.28*gap))
		if side==LEFT:
			basis = basis*Basis.from_scale(Vector3(-1,1,1))
		palm.transform = Transform3D(basis,down.lerp(wrist,hold)-basis.y*.044)
		# The hinge bends out and down. The forearm goes a little way
		# inside the embroidered cuff, covering its cut even at full reach.
		var cuff := palm.transform*(Offer.WRIST+Offer.AXIS.normalized()*.048)
		var shoulder := feet+Vector3(side*.155,1.194,.057)
		var line := cuff-shoulder
		var pole := Vector3(.52*side,-1.,.18).slide(line.normalized()).normalized()
		var elbow := shoulder.lerp(cuff,.52)+pole*sqrt(maxf(.001,LENGTH*LENGTH-line.length_squared()*.25))
		_join(lowers[i],cuff,elbow)
		_join(uppers[i],elbow,shoulder)
