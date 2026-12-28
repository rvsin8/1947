extends RefCounted
## Time here is the number of seconds since both sisters reached the
## same stretch of street. All positions can be reconstructed on arrival,
## even if the player saw neither meeting nor the exchange of burdens.
const Person := preload("res://scripts/world/person.gd")
const Shawl := preload("res://scripts/world/detail/evening_shawl.gd")
const OFFER := 7.84
const CARRY := 9.29
const DONE := 13.92
const FOLDED := Vector3(-.042,1.013,.346)
const BUNDLE := Vector3(-.061,1.078,.311)
const UNDER := Vector3(-.068,-.019,.018)
const CENTRE := Vector3(.0,.059,-.134)
const MEET := Vector3(-.034,1.144,.539)
const AT_HAND := Vector3(-.121,1.226,.391)
const PIN := Vector3(-.142,1.246,.401)
const TUCK := Vector3(.14,1.096,.318)
const TRADE := Vector3(-.175,1.139,.608)
const LIGHTER := Vector3(-.104,1.076,.349)
var devki: Person
var bimla: Person
var fabric: Shawl
var fold: Node3D
var parcel: Node3D
var _last := -INF


func _init(older: Person, younger: Person) -> void:
	devki = older
	bimla = younger
	fabric = Shawl.new()
	fold = Node3D.new()
	fold.name = "ThatAwfulShawl"
	fold.add_child(fabric)
	devki.carry_piece("cover",fold,FOLDED)
	parcel = bimla.carry("bundle",BUNDLE,{"size":.134,"cloth":"khes"})


func _pass(at: float) -> void:
	if at>=OFFER and devki.held("cover")!=null:
		bimla.carry_piece("cover",devki.hand_over("cover"),MEET)
	elif at<OFFER and bimla.held("cover")!=null:
		devki.carry_piece("cover",bimla.hand_over("cover"),FOLDED)
	if at>=CARRY and bimla.held("bundle")!=null:
		devki.carry_piece("bundle",bimla.hand_over("bundle"),TRADE)
	elif at<CARRY and devki.held("bundle")!=null:
		bimla.carry_piece("bundle",devki.hand_over("bundle"),BUNDLE)


## A pinch at the middle of the fold, a lift, a small outward flick.
## The palm stays on the edge for a moment after the end falls behind.
static func _pin(t: float) -> Vector3:
	var at := PIN.lerp(Vector3(-.193,1.368,.51),smoothstep(OFFER,8.93,t))
	at = at.lerp(Vector3(-.263,1.59,.384),smoothstep(8.87,9.8,t))
	at = at.lerp(Vector3(-.238,1.618,.176),smoothstep(9.68,10.37,t))
	at = at.lerp(Shawl.SHOULDER+Vector3(-.014,.039,.009),smoothstep(10.3,10.98,t))
	return at.lerp(Shawl.SHOULDER,smoothstep(10.98,11.83,t))


func pose(seconds: float) -> void:
	var at := clampf(seconds,2.5,DONE)
	if at==_last:
		return
	_last = at
	_pass(at)
	var tuck := smoothstep(3.1,5.27,at)
	var offer := smoothstep(5.32,OFFER,at)
	var open := smoothstep(OFFER,8.9,at)
	var over := smoothstep(8.15,CARRY,at)
	var pin := _pin(at)
	fabric.position = CENTRE*(1.-open)
	fabric.show_at(at)
	var lift := sin(PI*offer)
	# Keep both wrists and the fold on the same sheet of cloth. Use
	# the two real transforms so the action works on a bend in the street.
	var meeting := pin-fabric.position
	var receive := devki.to_local(bimla.to_global(meeting))
	if at<OFFER:
		var from := Basis.from_euler(Vector3(8.,4.,-6.)*PI/180.)*Basis(Vector3.UP,PI)
		var to := devki.global_basis.inverse()*bimla.global_basis
		fold.basis = from.slerp(to,offer)
		devki.move_grip("cover",FOLDED.lerp(receive,offer)+Vector3(0.,.063*lift,0.))
	else:
		fold.basis = Basis.IDENTITY
		bimla.move_grip("cover",meeting)
	# She tucks her parcel into the other elbow before lifting the shawl.
	# Devki takes the weight while the far end is still in the air.
	var close := BUNDLE.lerp(TUCK,tuck)+Vector3.UP*(.028*sin(tuck*PI))
	if at<CARRY:
		var there := bimla.to_local(devki.to_global(TRADE))
		bimla.move_grip("bundle",close.lerp(there,over))
	else:
		var back := smoothstep(CARRY,11.19,at)
		var held := TRADE.lerp(LIGHTER,back)+Vector3.UP*(.04*sin(PI*back))
		devki.move_grip("bundle",held)
	# The giver's palm comes out from under the folded end and turns up
	# to take the knot. Each arm solves the bend from its own shoulder.
	var let_go := smoothstep(7.66,8.5,at)
	var left := FOLDED+UNDER
	if at<OFFER:
		left = fold.position+UNDER
	else:
		left = devki.to_local(bimla.to_global(PIN-CENTRE))+UNDER
	left = left.lerp(Vector3(-.142,1.084,.453),let_go)
	var hold := TRADE if at<CARRY else parcel.position
	left = left.lerp(hold+Vector3(-.013,-.004,.008),smoothstep(8.44,CARRY,at))
	devki.handle_block(devki.to_global(left),1.)
	var clasp := close+Vector3(-.009,.004,.034)
	var reach := smoothstep(5.27,7.75,at)
	var right := clasp.lerp(AT_HAND,reach)
	right += Vector3(-.165,-.059,.104)*sin(PI*reach)
	right = right.lerp(pin+Vector3(.024,-.029,.041),smoothstep(7.75,8.3,at))
	right = right.lerp(Vector3(-.178,1.404,.211),smoothstep(10.47,11.37,at))
	right = right.lerp(Vector3(-.103,1.216,.378),smoothstep(11.48,DONE,at))
	var raised := smoothstep(8.1,9.63,at)*(1.-smoothstep(11.52,DONE,at))
	bimla.handle_block(bimla.to_global(right),1.,raised)
	var weight := smoothstep(2.7,4.38,at)*(1.-smoothstep(9.46,11.83,at))
	var palm := close.lerp(bimla.to_local(devki.to_global(TRADE)),over)
	palm += Vector3(.028,-.004,-.009)
	palm = palm.lerp(Vector3(.188,1.11,.355),smoothstep(CARRY,10.08,at))
	bimla.support(bimla.to_global(palm),weight)


func looking(seconds: float) -> void:
	if seconds>4.1 and seconds<7.02:
		bimla.gaze = fabric
	if seconds>5.24 and seconds<7.77:
		devki.gaze = fabric
	elif seconds>8. and seconds<10.32:
		devki.gaze = parcel
	if seconds>11.72 and seconds<13.18:
		bimla.gaze = bimla.to_global(Vector3(-.143,1.236,.327))
