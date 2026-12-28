extends Node3D
## Two little tins, a matchstick in each, one length of cotton. All
## points measured at the closed ends, where the string passes through.
const Offer := preload("res://scripts/world/detail/offer.gd")
const Person := preload("res://scripts/world/person.gd")
const Craft := preload("res://scripts/world/detail/craft.gd")
const Player := preload("res://scripts/world/player.gd")
const Settings := preload("res://scripts/core/settings.gd")
const SILL := Vector3(2.134,4.137,-10.059)
const WINDOW := Vector3(3.087,4.097,-14.347)
const RAIL := Vector3(3.076,4.713,-14.02)
const OFF := Vector3(.563,0,-.070)
const LENGTH := 5.08
const THREAD := Color(.681,.356,.077)
const TIN := Color(.55,.51,.40)
const EDGE := Color(.72,.66,.56)
const RED := Color(.483,.062,.036)
const CREAM := Color(.815,.693,.472)
const BLUE := Color(.025,.125,.17)
const SEGMENTS := 36
const DEPTH := .108
var noor: Person
var near_tin: Node3D
var far_tin: Node3D
var hand: Offer
var _upper: Node3D
var _lower: Node3D
var cord: MultiMesh
var tension := .0
## Negative while the telephone is in ordinary use.
var lowered := -1.
var span := .0
var relaxed_span := .0
var _turns: Array[Node3D] = []
var sag := .0
var support := 0.
var end_a := Vector3.ZERO
var end_b := Vector3.ZERO
var _bend := Vector3.ZERO
var _pulse := 0.
var _frame := 0.


func build() -> void:
	name = "AStringAcrossTheLane"
	noor = Person.new("Noor","girl_up")
	add_child(noor)
	noor.stand(WINDOW,-10.)
	_inside()
	near_tin = _tin(false)
	noor.set_meta("earpiece",near_tin)
	for i in 6:
		var turn := Craft.new(i)
		turn.steady = true
		turn.ring("matt",Vector3.UP*(.008+.0029*i),Vector3.UP,.035,.00175,THREAD,28,5)
		var loop := turn.hang(near_tin,"Thread",.0,false)
		loop.visible = false
		_turns.append(loop)
	far_tin = _tin(true)
	_make_cord()
	balcony(.0,.0)
	put_back()


# Behind the pierced shutters a faded length of fine cloth, gathered
# near one side of the opening. The porch beyond it stays in shade.
func _inside() -> void:
	var k := Craft.new(208)
	var green := Color(.058,.102,.062)
	k.here = Transform3D(Basis.IDENTITY,WINDOW+Vector3(.568,0,-.267))
	for x in [-.68,.68]:
		k.box("painted",Vector3(x,.722,.011),Vector3(.21,1.44,.052),green)
		k.rod("painted",Vector3(x,.02,.06),Vector3(x,1.487,.06),.024,green*1.16)
	for edge: float in [-1.,1.]:
		var rows := []
		for i in 25:
			var v := i/24.
			var row := []
			for j in 33:
				var u := j/32.
				var w := .60-.27*sin(PI*v*.91)
				var fold := .027*sin(45.*u+1.4*v)+.009*sin(73.*u-1.3*v)
				row.append(Vector3(edge*(.722-u*w),1.475-v*1.464+.019*sin(13.*u)*v,.089+fold))
			rows.append(row)
		if edge<.0:
			rows.reverse()
		k.sheet("cloth",rows,Color(.367,.135,.079),.004)
		for j in [2,5,31]:
			var border := []
			for row in rows:
				border.append(row[j]+Vector3.BACK*.006)
			k.wire("matt",border,.0046,Color(.578,.329,.177))
	k.rod("timber",Vector3(-.79,1.48,.128),Vector3(.79,1.48,.128),.013)
	k.hang(self,"TwoCurtains",21.)


func _tin(other: bool) -> Node3D:
	var k := Craft.new(229)
	k.steady = true
	var label := RED if other else BLUE
	k.turned("metal",Transform3D.IDENTITY,[[0.,0.],[.032,0.],[.033,.001],[.034,.004],
		[.034,.103],[.035,.106],[.034,.108],[.0325,.108],[.0329,.103],[.032,.005],[.032,.003],[.0,.003]],36,TIN)
	for y: float in [.003,.014,.095,.1065]:
		k.ring("metal",Vector3.UP*y,Vector3.UP,.034,.0018 if y in [.003,.1065] else .0009,EDGE,40,7)
	# A scrap of an old wrapper, the gum loose at one corner.
	for strip in [[.023,.083,label],[.025,.027,CREAM],[.079,.081,CREAM],[.05,.058,CREAM]]:
		var rows := []
		for h: float in [strip[0],strip[1]]:
			var row := []
			for i in 38:
				var a := i*(TAU-.13)/37.+.40
				var r := .03448+(.0003 if strip[2]==CREAM else 0.)+.0031*smoothstep(34.,37.,float(i))*smoothstep(.041,.083,h)
				row.append(Vector3(cos(a)*r,h+.0013*sin(a+4.),sin(a)*r))
			rows.append(row)
		k.sheet("matt",rows,Color(strip[2]),.00012)
	for i in 12:
		var a := i*TAU/12.-.28
		var axis := Vector3(cos(a),0,sin(a))
		k.rod("matt",axis*.0345+Vector3.UP*.054,axis*.0357+Vector3.UP*.054,.0034,label,4)
	# Under the knot the wood is still black where the match went out.
	k.rod("timber",Vector3(-.015,.005,.003),Vector3(.014,.005,-.003),.00135,CREAM,6)
	k.lump("matt",Vector3(.014,.005,-.003),Vector3(.0027,.0019,.0019),Color(.055,.026,.018),7)
	k.ring("matt",Vector3(0,.005,0),Vector3.RIGHT,.003,.00196,THREAD,16,6)
	k.rod("matt",Vector3(.0,.004,.0),Vector3(.0,-.004,.0),.0022,THREAD)
	k.wire("matt",[Vector3(0,.006,0),Vector3(-.005,.008,-.006),Vector3(-.003,.007,-.014)],.0011,THREAD)
	return k.hang(self,"NoorsTin" if other else "KiransTin",26.,false)


func _make_cord() -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = .0027
	mesh.bottom_radius = .0030
	mesh.height = 1.
	mesh.radial_segments = 5
	mesh.rings = 0
	mesh.cap_bottom = false
	mesh.cap_top = false
	var cotton := StandardMaterial3D.new()
	cotton.albedo_color = Color("be833e")
	cotton.roughness = .96
	mesh.material = cotton
	cord = MultiMesh.new()
	cord.transform_format = MultiMesh.TRANSFORM_3D
	cord.mesh = mesh
	cord.instance_count = SEGMENTS
	var instance := MultiMeshInstance3D.new()
	instance.name = "Cotton"
	instance.multimesh = cord
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.visibility_range_end = 30.
	add_child(instance)


static func _face(way: Vector3) -> Basis:
	return Basis.looking_at(way.normalized(),Vector3.UP)*Basis(Vector3.RIGHT,PI*.5)


func balcony(lift: float, leaving: float) -> void:
	# Behind the middle shutter when she has gone in to eat.
	noor.position = WINDOW+OFF*smoothstep(.37,.945,leaving)
	noor.rotation.y = deg_to_rad(-10.+smoothstep(.45,.96,leaving)*88.)
	if noor.visible!=(leaving<.99):
		noor.be(leaving<.99)
	var set_down := smoothstep(.0,.26,leaving)
	var center := Vector3(.006,.731,.238).lerp(Vector3(-.009,.938,.222),lift)
	var in_hand := noor.to_global(center)+noor.global_basis.z*.053
	end_b = in_hand.lerp(RAIL,set_down)
	var way := (SILL-end_b).normalized()
	way.y *= .33
	far_tin.transform = Transform3D(_face(way),end_b)
	var grip := noor.to_local(far_tin.to_global(Vector3.UP*.053))
	noor.take_tin(grip,1.-smoothstep(.24,.52,leaving))


func put_back() -> void:
	for turn in _turns:
		turn.visible = false
	if is_instance_valid(hand):
		hand.visible = false
		_upper.visible = false
		_lower.visible = false
	end_a = SILL
	var way := end_b-SILL
	way.y = -.016
	near_tin.transform = Transform3D(_face(way),SILL)
	_connect(LENGTH)


## The closed end points into the line. A tilt of the head must not
## turn the tin through the cord. Turning away moves it out of view.
func lift(child: Player, amount: float, take_in: float, dt: float) -> void:
	if not is_instance_valid(hand):
		hand = Offer.new(true,true)
		_upper = Offer.sleeve(self,true)
		_lower = Offer.sleeve(self,false)
		near_tin.add_child(hand)
		hand.rotation.y = -.38
	hand.visible = amount>.12
	_upper.visible = hand.visible
	_lower.visible = hand.visible
	var camera := child.camera
	var look := camera.global_basis
	var toward := (end_b-camera.global_position).normalized()
	var basis := Basis.looking_at(toward,Vector3.UP)
	var across := minf(1.,.79*camera.get_viewport().get_visible_rect().size.aspect())
	var steady := Settings.steady_view
	var move := .0 if steady else minf(1.,child.pace/2.4)
	var breathe := .0 if steady else .0017*sin(_frame*3.6)+.006*sin(_frame*12.)*move
	var fov := tan(deg_to_rad(camera.fov*.5))/tan(deg_to_rad(31.))
	var palm := Vector3(.125*across,-.079*fov+breathe,-.381)
	var aim := (look.slerp(basis,.72)).orthonormalized()
	var reach := camera.global_position+aim*palm
	if lowered>=.0:
		# Keep a constant slope independent of head motion. The rim stays
		# above the coping even at the lowest position.
		reach = camera.global_position+basis*Vector3(.106,0,-.268)
		reach.y = lerpf(4.715,4.321,smoothstep(.0,1.,lowered))
	var idle := end_b-SILL
	idle.y = -.016
	var grasp := _face(end_b-reach)*Basis(Vector3.FORWARD,-.28)*Basis(Vector3.RIGHT,-.17)
	var rise := smoothstep(0.,1.,amount)
	end_a = SILL.lerp(reach,rise)
	end_a.y += .115*sin(rise*PI)
	# Out of slack, the arm extends before the thread can stretch.
	relaxed_span = end_a.distance_to(end_b)
	var available := clampf(LENGTH-take_in,minf(LENGTH,relaxed_span-.023),LENGTH)
	if lowered>=.0:
		available = minf(LENGTH,relaxed_span)
	end_a = end_b+(end_a-end_b).limit_length(available)
	for i in _turns.size():
		_turns[i].visible = LENGTH-available>(i+.5)*TAU*.035
	near_tin.transform = Transform3D(_face(idle).slerp(grasp,rise),end_a)
	var body := Basis(Vector3.UP,child.yaw)
	var shoulder := child.eyes()+body*Vector3(.164,-.203,.071)
	hand.fit_arm(_upper,_lower,shoulder,body*Vector3(.59,-1.,.17))
	_frame += dt
	_connect(available)


func tap() -> void:
	_pulse = .37


func ringing(dt: float) -> bool:
	if _pulse<=.0:
		return false
	_pulse = maxf(.0,_pulse-dt)
	return true


## The edge of the roof can support the slack in the cotton. Find
## the drop which uses the available length of thread by bisection.
func _connect(available: float) -> void:
	span = end_a.distance_to(end_b)
	tension = smoothstep(available-.15,available-.02,span)
	var fraction := clampf((-10.119-end_a.z)/(end_b.z-end_a.z),.0,.8)
	var touch := end_a.lerp(end_b,fraction)
	var drop := _drop(end_a,end_b,available)
	support = .0
	sag = drop
	if touch.y-drop*4.*fraction*(1.-fraction)<4.101 and fraction>.0:
		support = fraction
		_bend = Vector3(touch.x,4.101,touch.z)
		sag = _drop(_bend,end_b,available-_bend.distance_to(end_a))
	var a := end_a
	for i in SEGMENTS:
		var b := point((i+1.)/SEGMENTS)
		var d := b-a
		var side := d.cross(Vector3.UP).normalized()
		var up := side.cross(d).normalized()
		cord.set_instance_transform(i,Transform3D(Basis(side,d*1.022,up),(a+b)*.5))
		a = b


func point(t: float) -> Vector3:
	if support>0. and t<support:
		return end_a.lerp(_bend,t/support)
	var along := (t-support)/(1.-support)
	var p := (_bend if support>0. else end_a).lerp(end_b,along)
	p.y -= sag*4.*along*(1.-along)
	if _pulse>0. and not Settings.steady_view:
		p.x += sin(PI*along)*.025*(_pulse/.37)*sin(42.*along-65.*_pulse)
	return p


static func _drop(a: Vector3, b: Vector3, length: float) -> float:
	if length <= a.distance_to(b):
		return .0
	var lo := 0.
	var hi := length*.5
	var span2 := Vector2(a.x,a.z).distance_squared_to(Vector2(b.x,b.z))
	for j in 13:
		var mid := .5*(lo+hi)
		var metres := 0.
		for i in 20:
			var slope := b.y-a.y-4.*mid*(1.-(i+.5)/10.)
			metres += sqrt(span2+slope*slope)/20.
		if metres>length:
			hi = mid
		else:
			lo = mid
	return (lo+hi)*.5
