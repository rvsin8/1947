extends Node3D
## A conjectural town edge. Keep the measured length and width of
## the water clear. The small buildings sit beyond the walk.
const Craft := preload("res://scripts/world/detail/craft.gd")
const Rail := preload("res://scripts/world/rail/station_shapes.gd")
const Factory := preload("res://scripts/core/asset_factory.gd")
const Things := preload("res://scripts/world/detail/things.gd")
const Crowd := preload("res://scripts/world/rail/crowd.gd")
const CLAY := [Color(.728,.477,.283),Color(.925,.793,.593),Color(.825,.622,.451),Color(.696,.434,.268)]
const PALE := Color(.889,.83,.647)
const DARK := Color(.11,.071,.045)
const OXIDE := Color(.547,.184,.087)


func build(w: float, length: float) -> void:
	name = "AroundTheTank"
	var edges := Craft.new(358)
	edges.coarse = true
	edges.steady = true
	var towers: Array[Transform3D] = []
	for i in 4:
		var frame := Transform3D(Basis(Vector3.UP,PI*.5*i),Vector3.ZERO)
		var extent := w*.5 if i%2==0 else length*.5
		var bank := length*.5 if i%2==0 else w*.5
		edges.here = frame
		for n in 4:
			edges.box("stone",Vector3(0.,-.148*n,-bank+.122+n*.254),
				Vector3(extent*2.,.141,.285),PALE*.85)
		edges.box("wall",Vector3(0.,-1.416,-bank-26.),Vector3(extent*2.+69.,2.77,37.1),CLAY[1])
		var count := ceili((2.*extent+16.)/9.7)
		var size := (extent*2.+16.)/count
		for j in count:
			var x := (j-count*.5+.5)*size
			if i==2 and absf(x-21.)<17.8:
				continue
			var tall := edges.rng.randf_range(3.06,6.113)
			var where := Vector3(x,.0,-bank-8.55-edges.rng.randf_range(.19,2.1))
			var at := frame.translated_local(where)
			edges.here = at
			if (j+3*i)%7==2:
				_veranda(edges,size)
			else:
				_house(edges,size,tall)
			if (j+2*i)%3==1:
				towers.append(frame*Craft.place(x,.0,where.z+.76,Vector3(.0,j*31,.0),edges.rng.randf_range(.82,1.19)))
			edges.here = frame.translated_local(Vector3(x+size*.333,.0,-bank-21.49))
			var high := tall + edges.rng.randf_range(1.312,5.846)
			edges.box("wall",Vector3(.0,high*.5,.0),Vector3(size+.14,high,11.3),CLAY[j%4])
			edges.box("parapet",Vector3(.0,high,.0),Vector3(size+.368,.16,11.51),PALE)
			if j%4==1:
				edges.box("wall",Vector3(2.,high+1.3,.0),Vector3(4.53,2.6,4.2),PALE)
				edges.box("parapet",Vector3(2.,high+2.63,.0),Vector3(4.89,.16,4.47))
	edges.hang(self,"Roofline")
	add_child(Factory.create_grove({"seed":4035,"tall":11.68,"spread":3.9},towers))
	_visitors(length*.5)


static func _house(k: Craft, size: float, high: float) -> void:
	var tint: Color = CLAY[k.rng.randi_range(0,3)]
	k.box("wall",Vector3(.0,.5*high,-4.),Vector3(size+.082,high,8.),tint)
	k.box("parapet",Vector3(.0,high,-3.7),Vector3(size+.32,.264,8.02),PALE)
	k.box("band",Vector3(.0,high-.525,.069),Vector3(size,.165,.27),tint)
	for j in 4:
		var x := size*(j-1.5)*.236
		var door := k.rng.randf()<.29
		var y := 1.19 if door else 1.829
		var height := 2.379 if door else 1.47
		k.box("painted",Vector3(x,y,.029),Vector3(1.318,height,.09),DARK*(1. if door else .34))
		k.box("beam",Vector3(x,y+height*.5,.098),Vector3(1.66,.127,.31),CLAY[0])
		if not door:
			for t in 3:
				k.box("beam",Vector3(x+(t-1)*.344,y,.115),Vector3(.049,height,.068),tint)


static func _veranda(k: Craft, size: float) -> void:
	var pattern := []
	for i in [-1,0,1]:
		pattern.append([i*size*.306,1.07,2.38,.0,1.01])
	k.box("matt",Vector3(.0,1.834,-2.71),Vector3(size+.11,3.66,.14),DARK)
	k.box("stone",Vector3(.0,3.911,-2.471),Vector3(size+.276,.282,5.83),PALE)
	k.box("band",Vector3(.0,4.348,-.061),Vector3(size+.12,.671,.264),OXIDE)
	Rail.arcade(k,-size*.5,size*.5,.0,3.81,.376,pattern,"stone",true)


func _visitors(bank: float) -> void:
	var k := Craft.new(627)
	k.steady = true
	var people := []
	# Friends waiting on the outer bank, clear of the crossing.
	var groups := [Vector3(-11.68,.0,bank+2.143),Vector3(6.23,.0,bank+6.155),
		Vector3(-37.86,.0,bank+4.31),Vector3(17.22,.0,bank+1.65),Vector3(-52.7,.0,bank+2.17)]
	var size := [3,2,5,2,3]
	for i in groups.size():
		var group: Vector3 = groups[i]
		for j: int in size[i]:
			var yaw := 1.813*j+.71*i
			var at := group+Vector3(.726*sin(yaw),.0,.746*cos(yaw))
			var dye := Color(k.rng.randf_range(-.12,.13),k.rng.randf_range(-.187,.041),k.rng.randf_range(-.11,.128))
			people.append([["aunt","mother","reader","elder_up","girl_up"][(i+j)%5],at,rad_to_deg(yaw)+180.,dye])
		k.here = Transform3D(Basis.IDENTITY,group)
		Things.pot(k,.837,"clay" if i%2 else "brassware",false)
		k.set_at(Craft.place(.272,.0,.03,Vector3(.0,3.1*i,.0)),func() -> void:
			Things.folded(k,[CLAY[i%4],OXIDE,PALE],Vector2(.263,.231)))
	k.hang(self,"OnTheBank",114.)
	Crowd.gather(self,"ByTheWater",people,108.)
