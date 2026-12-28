extends Node3D
## The right hand closes around a vertical wooden peg. The thumb is on
## the near side. The fingers curl back towards it on the far side.
const Craft := preload("res://scripts/world/detail/craft.gd")
const Offer := preload("res://scripts/world/detail/offer.gd")
const SKIN := Offer.SKIN
const WRIST := Vector3(.041,.003,.058)
var hand: Node3D
var arm: Node3D
var cuff: Node3D
var kara: Node3D


func _init() -> void:
	name = "GrindingHand"
	var palm := Craft.new(974)
	palm.steady = true
	palm.pole("palm",[WRIST+Vector3(.005,0,.016),WRIST,Vector3(.034,.002,.034),
			Vector3(.031,.002,.022),Vector3(.029,0,.012),Vector3(.028,0,-.002)],
			[.019,.020,.020,.019,.017,.011],20,SKIN)
	palm.lump("palm",Vector3(.029,0,.016),Vector3(.036,.059,.055),SKIN,20)
	for i in 4:
		_finger(palm,i)
	var thumb := [Vector3(.027,.006,.043),Vector3(.021,.011,.035),Vector3(.015,.014,.027),
			Vector3(.009,.022,.024),Vector3(-.002,.026,.024),Vector3(-.012,.025,.022),
			Vector3(-.016,.024,.020),Vector3(-.018,.023,.018)]
	palm.pole("palm",thumb,[.011,.014,.012,.010,.009,.008,.006,.003],18,SKIN)
	palm.set_at(Craft.place(-.011,.029,.0279,Vector3(-20,-25,0)),func() -> void:
		palm.lump("palm",Vector3.ZERO,Vector3(.011,.010,.0022),Offer.NAIL,14))
	hand = palm.hang(self,"Knuckles",0.,false)
	# The sleeve runs to just below the eye. Only its length varies.
	var k := Craft.new(509)
	k.steady = true
	k.pole("cloth",[Vector3.BACK*.025,Vector3.BACK*.11,Vector3.BACK*.28,
			Vector3.BACK*.4,Vector3.BACK*.7,Vector3.BACK],
			[.026,.032,.035,.039,.05,.057],20,Offer.INDIGO)
	arm = k.hang(self,"Elbow",0.,false)
	k = Craft.new(782)
	k.steady = true
	k.pole("palm",[Vector3(0,0,-.015),Vector3.ZERO,Vector3(0,0,.021),Vector3(0,0,.06)],
			[.019,.02,.020,.023],20,SKIN)
	k.ring("metal",Vector3(0,0,.012),Vector3.BACK,.0235,.00265,Color(.48,.48,.48),48,10)
	k.ring("metal",Vector3(0,0,.010),Vector3.BACK,.0251,.00056,Color(.81,.83,.85),48,8)
	kara = k.hang(self,"Wrist",0.,false)
	k = Craft.new(378)
	k.steady = true
	k.pole("cloth",[Vector3.ZERO,Vector3(0,0,.005),Vector3(0,0,.046),Vector3(0,0,.082)],
			[.028,.03,.034,.032],22,Offer.INDIGO)
	for i in 3:
		k.ring("cloth",Vector3(0,0,.005+.006*i),Vector3.BACK,.0298+.0006*i,
				.00133 if i==1 else .00083,Offer.ROSE if i==1 else Offer.YARN,26)
	cuff = k.hang(self,"Border",0.,false)
	visible = false


static func _finger(k: Craft, i: int) -> void:
	var y := .022-.0141*i
	var r := .0077-.00043*i
	var path := [Vector3(.028,y,.023),Vector3(.029,y+.001,.013)]
	var radii := [.010,.009]
	var arc := [3.83,4.1,3.92,3.33]
	for j in 14:
		var t := float(j)/13.
		var a: float = arc[i]*t
		var at := Vector3(.024*cos(a),y-.003*t,-.024*sin(a))
		path.append(at)
		radii.append(r*(1.+.041*cos(a*4.))*(1.-.71*smoothstep(.85,1.,t)))
	k.pole("palm",path,radii,14,SKIN)
	var p: Vector3 = path[-3]
	k.set_at(Craft.place(p.x-.0065,p.y,p.z,Vector3(-3,4,-2)),func() -> void:
		k.lump("palm",Vector3.ZERO,Vector3(.002,.008,.009),Offer.NAIL,12))


func reach(camera: Camera3D, peg: Vector3, weight: float, low: bool) -> void:
	visible = weight>.0001
	if not visible:
		return
	var elbow := camera.to_global(Vector3(.232,-.289,.024))
	var home := camera.to_global(Vector3(.226,-.262,-.09))
	var there := home.lerp(peg,weight)+Vector3.UP*(.107*sin(weight*PI))
	var far := elbow-peg
	var yaw := atan2(far.x,far.z)-.32
	hand.global_transform = Transform3D(Basis(Vector3.UP,yaw),there)
	var wrist := hand.to_global(WRIST)
	var axis := (elbow-wrist).normalized()
	var side := Vector3.UP.cross(axis).normalized()
	if side.is_zero_approx():
		side = Vector3.RIGHT
	var frame := Basis(side,axis.cross(side),axis)
	kara.global_transform = Transform3D(frame,wrist)
	cuff.global_transform = Transform3D(frame,wrist+axis*(.003 if low else .033))
	var length := maxf(wrist.distance_to(elbow),.16)
	arm.global_transform = Transform3D(Basis(side,frame.y,axis*length),wrist+axis*(.036 if low else .067))
