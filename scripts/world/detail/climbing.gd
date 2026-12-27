extends Node3D
## The palms slide from one space between rungs to the next. Each
## arm has a free elbow. Mirror the bare hand, never the child's kara.
const Offer := preload("res://scripts/world/detail/offer.gd")
const RAIL := 4.50
const SLANT := -17.5
const LEFT := -1.0
const RIGHT := 1.0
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
		uppers.append(Offer.sleeve(self,true))
		lowers.append(Offer.sleeve(self,false))
	visible = false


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
		var shoulder := feet+Vector3(side*.155,1.194,.057)
		palm.fit_arm(uppers[i],lowers[i],shoulder,Vector3(.52*side,-1.,.18))
