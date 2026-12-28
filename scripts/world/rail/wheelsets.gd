extends RefCounted
## One mesh per wheel pattern, instanced at all the centres.
## Both wheels and their crankpins share a single rigid axle.
const Craft := preload("res://scripts/world/detail/craft.gd")
const Rail := preload("station_shapes.gd")
const Motion := preload("steam_motion.gd")
const TYRE := Color(.355,.327,.292)
const STEEL := Color(.58,.549,.51)
const IRON := Color(.107,.088,.071)
const PAINT := Color(.156,.031,.023)
const COACH := .42
const PIN := 1.064

var radius: float
var centres := PackedFloat32Array()
var meshes: Array[MultiMesh] = []
var positions: Array[Transform3D] = []


func build(parent: Node3D, title: String, r: float, axles: Array, coupled := false, disc := false) -> void:
	radius = r
	centres = PackedFloat32Array(axles)
	positions.resize(centres.size())
	var k := Craft.new(839)
	k.steady = true
	k.stiff = true
	k.rod("metal",Vector3(0,0,-.85),Vector3(0,0,.85),.093 if coupled else .069,IRON,10)
	for side: float in [-1.,1.]:
		_tyre(k,side,coupled,disc)
		if coupled:
			_crank(k,side)
	var made := k.meshes()
	for kind: String in made:
		var axle := MultiMeshInstance3D.new()
		axle.name = title+kind.capitalize()
		axle.material_override = Craft.Looks.of(kind+"!")
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.mesh = made[kind]
		m.instance_count = centres.size()
		axle.multimesh = m
		axle.add_to_group(Craft.SMALL)
		if k.coarse:
			axle.layers = Craft.Settings.TRIFLES
		parent.add_child(axle)
		meshes.append(m)
	roll(.0)


func roll(distance: float) -> void:
	# Reduce in double precision before handing an angle to Basis.
	var basis := Basis(Vector3.BACK,fmod(-distance/radius,TAU))
	for i in centres.size():
		var pose := Transform3D(basis,Vector3(centres[i],radius,0))
		positions[i] = pose
		for m in meshes:
			m.set_instance_transform(i,pose)


func _tyre(k: Craft, side: float, coupled: bool, disc: bool) -> void:
	var z := side*Rail.CENTRE
	var at := Vector3(0,0,z)
	var t := Craft.place(0,0,z,Vector3(side*90.,0,0))
	var steps := (36 if k.coarse else 64) if coupled else (22 if k.coarse else 36)
	var r := radius
	# The flange runs just inside the rail. A thin, burnished band
	# on each tyre, then a dark lip where the wheel centre is shrunk in.
	k.turned("metal",t,[[r-.071,-.061],[r+.018,-.065],[r+.03,-.057],
		[r+.028,-.048],[r+.008,-.040],[r,-.032],[r,.049],
		[r-.008,.064],[r-.042,.064],[r-.051,.055],[r-.071,.055],
		[r-.071,-.061]],steps,TYRE)
	var enamel := PAINT if coupled else IRON*.74
	if disc:
		k.turned("metal",t,[[.0,-.082],[.103,-.052],[r-.068,-.037],
			[r-.068,.032],[.127,.02],[.101,.069],[.0,.07]],steps,IRON)
		# An oil trace turns with the wheel, behind the axlebox.
		k.box("metal",Vector3(.241,.0,z+side*.034),Vector3(.166,.021,.017),IRON*.45,Vector3.ZERO,.0)
		return
	k.turned("gloss",t,[[r-.11,-.038],[r-.065,-.043],[r-.065,.056],[r-.091,.058],
		[r-.11,.022],[r-.11,-.038]],steps,enamel)
	var count := 18 if coupled else 12
	for i in count:
		var ray := Vector3(cos(TAU*i/count),sin(TAU*i/count),0)
		var size := .033 if coupled else .024
		k.pole("gloss",[at+ray*.109,at+ray*.189,at+ray*(r-.144),at+ray*(r-.083)],
			[size*1.55,size,size*.84,size*1.45],6,enamel)
	var hub := .172 if coupled else .109
	k.turned("gloss",t,[[.0,-.091],[hub,-.084],[hub,.062],[hub*.853,.088],[.0,.088]],16,enamel)
	k.turned("metal",t,[[hub*.702,.086],[hub*.746,.091],[hub*.702,.10],[.0,.101]],16,IRON*1.4)
	k.turned("metal",t,[[hub*.39,.10],[hub*.35,.112],[.0,.114]],8,TYRE)


func _crank(k: Craft, side: float) -> void:
	var theta := .0 if side>.0 else PI*.5
	var crank := Vector3(cos(theta),sin(theta),0)*Motion.CRANK
	var hub := Vector3(0,0,side*Rail.CENTRE)
	k.rod("gloss",hub,hub+crank,.116,PAINT,12)
	var origin := hub+crank
	k.rod("gloss",origin-Vector3.BACK*.073,origin+Vector3.BACK*.073,.153,PAINT,18)
	k.rod("metal",origin,Vector3(origin.x,origin.y,PIN*side),.084,STEEL,14)
	# The casting sits across the spokes opposite the crank.
	var rows := [[],[]]
	for i in 17:
		var angle := (i-8)*.093
		var out := -Vector3(cos(theta+angle),sin(theta+angle),0)
		var z := Vector3(0,0,.053*side)
		rows[0].append(hub+out*(radius-.099)+z)
		rows[1].append(hub+out*((radius-.319)/cos(angle))+z)
	k.sheet("gloss",rows,PAINT*.71,.111)
