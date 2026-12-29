extends Node3D
## A remembered stretch of Majha. The same field shelter, well, canal
## and orchard are visible from the railway and the road.
const Fields := preload("res://scripts/world/detail/fields.gd")
const Egrets := preload("res://scripts/world/detail/egrets.gd")
const Road := preload("res://scripts/story/passage_time.gd")
const Craft := preload("res://scripts/world/detail/craft.gd")
const Fronts := preload("res://scripts/world/detail/fronts.gd")
const Majha := preload("res://scripts/world/detail/majha.gd")
const Things := preload("res://scripts/world/detail/things.gd")
const Animals := preload("res://scripts/world/detail/animals.gd")
const Factory := preload("res://scripts/core/asset_factory.gd")
const Solid := preload("res://scripts/world/solid.gd")
const Rail := preload("res://scripts/world/rail/station_shapes.gd")
const Person := preload("res://scripts/world/person.gd")
const Train := preload("res://scripts/world/rail/train.gd")
const Crowd := preload("res://scripts/world/rail/crowd.gd")

const RUST := Color(0.53,0.091,0.034)
const PEEL := Color(0.76,0.47,0.094)
const INDIGO := Color(0.028,0.108,0.23)
const LEAF := Color(0.14,0.22,0.049)
const BONE := Color(0.83,0.72,0.49)
const RIVER := Color(0.09,0.28,0.25)
const BLACK := Color(0.037,0.028,0.019)
const WELL := Vector3(122,0,17)
const CART := Vector3(194,0,48.5)
const ORCHARD := Vector3(292,0,22.5)
const BRIDGE := Vector3(237.5,0,37.1)
const CROSSBAR := Vector3(361,0,39.5)
const PACE := 1.30
const JOURNEYS := [
	["reader",48.0,0.1],["mother",49.2,0.95],["girl_up",49.3,1.9],
	["keeper",108.2,0.9],["aunt",107.0,-0.4],["lampman",158.1,0.4],
	["elder_up",340.0,-1.55],["mother",338.1,-0.9],["girl_up",337.25,-1.7],
	["reader",392.0,-0.96],["father",393.35,-1.32]
]

var woman: Person
var cart: Node3D
var parcel: Node3D
var wheel: Node3D
var wheel_axle: Node3D
var water_bullock: Node3D
var arm: Node3D
var birds: Array[Node3D] = []
var _egrets: Egrets
var travellers: Array[Person] = []
var _animals := Animals.new()
var _wheels: Array[Node3D] = []
var _team: Array[MeshInstance3D] = []
var _rail := true
var ready_to_travel := false
var _last_update := 0.0


func prepare() -> void:
	name = "BetweenCities"
	for i in Fields.STRIPS.size()-1:
		Fields.field_strip(self,i)
		await get_tree().process_frame
	for make: Callable in [func() -> void: Fields.banks(self),func() -> void: Fields.rails(self,140.0),_bridge,_halt,_orchard,_well,_moulds,func() -> void: Fields.groves(self)]:
		make.call()
		await get_tree().process_frame
	for i in Majha.HAMLETS.size():
		Majha.village(self,i)
		Majha.verges(self,36+i*58.3)
		await get_tree().process_frame
	for first in range(36,396,36):
		Fields.crops(self,first,first+36)
		await get_tree().process_frame
	ready_to_travel = true


func welcome(rail: bool) -> void:
	_rail = rail
	_caravan()
	_others()


func construct(rail: bool, from_station: bool) -> void:
	name = "BetweenCities"
	_rail = rail
	Fields.ground(self)
	Fields.rails(self,140.0 if from_station else 22.0)
	_bridge()
	_halt()
	_orchard()
	_well()
	_moulds()
	for i in Majha.HAMLETS.size():
		Majha.village(self,i)
		Majha.verges(self,36+i*58.3)
	_caravan()
	Fields.groves(self)
	Fields.crops(self)
	_others()
	ready_to_travel = true


func _exit_tree() -> void:
	if is_instance_valid(_animals) and not _animals.is_inside_tree():
		_animals.free()


func _put(asset: String, pos: Vector3, angle: float, options := {}, parent: Node3D = self) -> Node3D:
	var item := Factory.create(asset,options)
	parent.add_child(item)
	item.position = pos
	item.rotation_degrees.y = angle
	return item


func _bridge() -> void:
	Majha.waterside(self)
	var k := Craft.new(7192)
	for z: float in [39.5,Road.Train.TRACK,Road.Train.SECOND_TRACK]:
		var rail := z > 50
		var w := 2.18 if rail else 2.92
		var y := -0.18 if rail else 0.0
		k.box("brickwork",Vector3(238,y-0.42,z),Vector3(16.6,0.8,2*w))
		k.box("stone",Vector3(238,y-0.1,z),Vector3(16.4,0.2,2*w+0.25))
		for x: float in [231.62,238.0,244.38]:
			k.box("brickwork",Vector3(x,-1.63,z),Vector3(1.36,2.5,2*w+0.73))
			k.box("stone",Vector3(x,-0.61,z),Vector3(1.68,0.34,2*w+0.91))
		for side: int in [-1,1]:
			var here := z+w*side
			if rail:
				k.box("rust",Vector3(238,0.07,here),Vector3(16.9,0.63,0.25))
				for i in 11:
					var corner := Vector3(230.0+i*1.6,0.34,here)
					k.rod("rust",corner,corner+Vector3(0,2.0,0),0.071)
					if i<10:
						k.rod("rust",corner,corner+Vector3(1.6,2.0,0),0.082)
						k.rod("rust",corner+Vector3(1.6,0,0),corner+Vector3(0,2.0,0),0.049)
				k.box("rust",Vector3(238,2.36,here),Vector3(16.6,0.19,0.19))
			else:
				k.box("brickwork",Vector3(238,0.24,here),Vector3(17.1,0.48,0.47))
				k.box("stone",Vector3(238,0.51,here),Vector3(17.2,0.085,0.51))
				Solid.box(self,Vector3(238,0.4,here),Vector3(17.11,0.88,0.54))
				for i in 7:
					var x := 230.0+i*(16.0/6)
					k.box("brickwork",Vector3(x,0.54,here),Vector3(0.46,0.75,0.49))
					k.box("stone",Vector3(x,0.9,here),Vector3(0.52,0.095,0.57))
					if i < 6:
						k.rod("iron",Vector3(x,0.795,here),Vector3(x+2.68,0.795,here),0.043)
	markings(k,230.2,36.1)
	markings(k,245.8,42.9)
	k.hang(self,"TwoBridges",149.0)
	var birds_here := [Vector3(230,0.98,36.58),Vector3(238,0.98,42.42),Vector3(244,2.5,52.28)]
	for at: Vector3 in birds_here:
		_animals._put(self,"pigeon",at,at.x*90.0,1.16)


static func markings(k: Craft,x: float,z: float) -> void:
	k.box("stone",Vector3(x,0.42,z),Vector3(0.41,0.84,0.29))
	for i in 3:
		k.box("matt",Vector3(x,0.165+i*0.24,z),Vector3(0.423,0.12,0.31),BLACK)
	k.box("stone",Vector3(x,0.86,z),Vector3(0.455,0.08,0.35))


func _halt() -> void:
	var k := Craft.new(1886)
	# The blue shelter roofs the water pots and a small platform.
	k.box("brickwork",Vector3(194,0.14,51.53),Vector3(23.4,0.39,2.74))
	k.box("stone",Vector3(194,0.345,51.53),Vector3(23.6,0.08,2.79))
	Solid.box(self,Vector3(194,0.28,51.47),Vector3(23.4,0.68,2.82))
	for x: int in [185,189,199,203]:
		for z: float in [49.5,52.35]:
			k.rod("timber",Vector3(x,0,z),Vector3(x,3.15,z),0.094,Color.WHITE,9)
			Solid.post(self,Vector3(x,0,z),0.11,3.0)
		k.rod("reed",Vector3(x,3.12,49),Vector3(x,3.12,52.74),0.075)
		k.box("painted",Vector3(x+1.76 if x%10==5 or x==199 else x-1.76,3.04,52.3),Vector3(4.12,0.135,0.16),Fronts.TEAL)
	for x in [187,201]:
		for i in 9:
			var t := i/9.0
			var shape: Array = []
			for a in 2:
				var row := []
				for n in 9:
					row.append(Vector3(x-2.15+(t+a/9.0)*4.3,3.16-0.288*sin(n*PI*0.125),49.0+n*0.468))
				shape.append(row)
			k.sheet("awning",shape,INDIGO if i%3 else BONE,0.022)
		k.set_at(Craft.place(x,0.39,51.35),func() -> void: Rail.bench(k,2.90))
	for i in 4:
		_put("ghara",Vector3(185.45+i*0.63,0.39,52.12),i*15.0,{"shape":"jar","scale":1.18})
	k.set_at(Craft.place(204.85,0.385,51.7),func() -> void: Things.basket(k,0.46,0.22))
	k.set_at(Craft.place(204.85,0.385,51.7),func() -> void: Things.heaped(k,0.44,0.19,0.078,40,PEEL))
	k.set_at(Craft.place(184.4,0,47.83),func() -> void: Things.bicycle(k))
	k.set_at(Craft.place(213,-0.05,51.6),func() -> void: Rail.signal_post(k))
	var flag := Craft.new(4)
	Rail.signal_arm(flag)
	arm = flag.hang(self,"SignalArm")
	arm.position = Vector3(213,5.5,51.46)
	arm.rotation_degrees.y = 90.0
	# White porcelain on indigo. The poles stutter past the windows.
	for i in 17:
		var x := 43.0 + i*21.7
		if absf(x-238.0)<8:
			continue
		var top := Vector3(x,5.18+Road.grade(x),50.86)
		k.rod("timber",top-Vector3.UP*5.4,top,0.093)
		k.box("timber",top,Vector3(0.12,0.16,2.33))
		for s: float in [-0.9,-0.52,0.52,0.9]:
			var insulator := top+Vector3(0,0.15,s)
			k.rod("matt",insulator,insulator+Vector3.UP*0.128,0.065,BONE)
			if i<16:
				var next := x+21.7
				if absf(next-238.0)<8:
					next += 21.7
				k.slack("iron",insulator+Vector3.UP*0.10,Vector3(next,5.43+Road.grade(next),50.86+s),0.44,0.011,BLACK,9)
		Solid.post(self,top-Vector3.UP*5.2,0.13,5.2)
	k.hang(self,"Wayside",128)
	_put("trunk",Vector3(192.23,0.392,51.3),16.0)
	_put("tree",Vector3(178.62,0,47.98),37,{"seed":33,"tall":9.26,"spread":4.0,"habit":"wide","clumps":24,"sprays":75,"spray_size":0.78,"hue":Color(0.49,0.90,1.2)})
	Solid.post(self,Vector3(178.62,0,47.98),0.33,3)



func _orchard() -> void:
	var k := Craft.new(442)
	for i in 2:
		for j in 5:
			var at := Vector3(277.0+j*7.0,0,13.2+i*6.3)
			_put("tree",at,j*30+i*76,{"seed":j*2+i+21,"tall":6.3,"spread":3.5,"habit":"wide","clumps":24,"sprays":56,"spray_size":0.87,"hue":Color(0.43,0.79,1.3)})
			Solid.post(self,at,0.34,2.9)
			for n in 6:
				k.lump("matt",at+Vector3(k.rng.randf_range(-1.7,1.7),0.058,k.rng.randf_range(-1.7,1.7)),Vector3(0.096,0.077,0.082),LEAF.lerp(PEEL,k.rng.randf()),7,0.1)
	for i in 6:
		var a := Vector3(289.6+i%3*0.79,0,22.6+floori(i/3.0)*0.87)
		k.set_at(Craft.place(a.x,0,a.z,Vector3(0,i*23,0)),func() -> void:
			Things.basket(k,0.34,0.28)
			Things.heaped(k,0.32,0.286,0.066,25,LEAF.lerp(PEEL,0.4+i*0.095),"matt",1.28))
	Solid.box(self,Vector3(290.34,0.27,23),Vector3(2.34,0.54,1.60))
	k.set_at(Craft.place(293.46,0,23.21),func() -> void: Things.shoes(k))
	k.set_at(Craft.place(294.0,0.04,22.65),func() -> void: Things.folded(k,[RUST,BONE,RIVER,PEEL]))
	k.hang(self,"FruitToTake",60.0)
	_animals._put(self,"goat",Vector3(286.34,0,23.1),-76,0.92)
	_animals._put(self,"dog",Vector3(295.92,0,21.61),-60,1.04)


func _well() -> void:
	# A Persian wheel with an endless chain of pots and a horizontal drive.
	var yoke := Craft.new(623)
	var k := Craft.new(866)
	var r := 1.52
	var centre := WELL+Vector3(0,0.79,0)
	k.box("brickwork",WELL+Vector3(0,0.24,0),Vector3(4.34,0.49,1.49))
	k.box("matt",WELL+Vector3(0,0.496,0),Vector3(3.79,0.017,0.97),BLACK)
	k.box("stone",WELL+Vector3(0,0.545,0),Vector3(4.53,0.113,1.56))
	k.box("brickwork",WELL+Vector3(3.4,0.21,2.28),Vector3(0.91,0.42,6.67))
	k.box("matt",WELL+Vector3(3.4,0.426,2.28),Vector3(0.55,0.012,6.67),RIVER)
	for z: float in [-0.55,0.55]:
		k.box("timber",WELL+Vector3(0,0.68,z),Vector3(0.44,0.66,0.23))
	k.rod("timber",centre-Vector3.BACK*4.56,centre+Vector3.BACK*0.75,0.149)
	for s: float in [-1,1]:
		yoke.ring("timber",Vector3.BACK*s*0.19,Vector3.BACK,r,0.056,Color.WHITE,36,7)
		yoke.ring("iron",Vector3.BACK*s*0.24,Vector3.BACK,r-0.09,0.024)
	for i in 24:
		var angle := TAU*i/24
		var ray := Vector3(cos(angle),sin(angle),0)
		var at := ray*r
		if i%2 == 0:
			yoke.rod("timber",Vector3.ZERO,at,0.045)
		yoke.rod("reed",at-Vector3.BACK*0.22,at+Vector3.BACK*0.22,0.025)
		yoke.set_at(Craft.place(at.x,at.y,0,Vector3(0,0,i*15-45),1.19),func() -> void: Things.pot(yoke,0.88,"clay",false))
		var pos := ray*0.61-Vector3.BACK*3.32
		yoke.rod("timber",pos,pos+ray*0.14,0.052)
	yoke.ring("timber",Vector3.FORWARD*3.32,Vector3.BACK,0.615,0.094)
	wheel = yoke.hang(self,"Pots",74)
	wheel.position = centre
	var drive := Craft.new(100)
	drive.rod("timber",Vector3.ZERO,Vector3.UP*1.73,0.154)
	drive.ring("timber",Vector3.UP*1.45,Vector3.UP,0.98,0.095)
	for i in 36:
		var spoke := Vector3(sin(i*PI/18),0,cos(i*PI/18))
		if i%3==0:
			drive.rod("timber",Vector3.UP*1.45,Vector3.UP*1.45+spoke,0.06)
		drive.rod("timber",Vector3.UP*1.33+spoke,Vector3.UP*1.54+spoke,0.047)
	drive.rod("timber",Vector3.UP*1.7,Vector3(0,1.36,-3.33),0.066)
	wheel_axle = drive.hang(self,"OxDrive",75)
	wheel_axle.position = WELL+Vector3(1,0,-3.32)
	water_bullock = _animals._put(wheel_axle,"bullock_standing",Vector3(0.4,0,-3.27),180,1.04)
	k.hang(self,"WellHead",95)
	Solid.box(self,WELL+Vector3(0.41,0.69,-3.43),Vector3(7.88,1.4,8.5))
	Solid.box(self,WELL+Vector3(3.4,0.21,2.28),Vector3(0.92,0.42,6.7))
	_put("ghara",WELL+Vector3(2.44,0,0.82),12.0,{"shape":"round","scale":1.16})



func _moulds() -> void:
	# Bricks drying in the last field before the city. A child has drawn
	# squares in the dust to use as a shop counter.
	var k := Craft.new(1948)
	for j in 6:
		for i in 3:
			var x := 338.0+j*5.53
			var at := Vector3(x,0.71,Fields.lane(x)-8.0-i*2.54)
			k.box("brickwork",at,Vector3(4.24,1.44,1.92))
			for q in 9:
				k.box("brickwork",at+Vector3(-1.8+q*0.46,0.73,-0.24),Vector3(0.34,0.21,1.25))
			Solid.box(self,at,Vector3(4.28,1.49,1.96))
	for j in 5:
		var offset := Vector3(358+j,0.04,39.0)
		k.box("brickwork",offset,Vector3(0.89,0.106,0.46))
		var upright := 0.13+j*0.063
		k.lump("cane",offset+Vector3.UP*upright,Vector3(0.14,upright,0.14),BONE,9,0.1)
	for i in 4:
		var x := 357.0+i*0.356
		k.rod("matt",Vector3(x,0.019,39.54),Vector3(x,0.019,40.55),0.016,BONE)
		k.rod("matt",Vector3(357.0,0.021,39.54+i*0.34),Vector3(358.07,0.021,39.54+i*0.34),0.016,BONE)
	k.set_at(Craft.place(357.17,0.021,40.07),func() -> void: Things.clay_bullock(k))
	k.hang(self,"DryingBricks",110)

func _caravan() -> void:
	var k := Craft.new(1949)
	cart = Node3D.new()
	cart.name = "GoingWest"
	add_child(cart)
	cart.position = CART
	# The shafts point west. The load is tied behind the axle.
	k.box("timber",Vector3(0,0.85,0),Vector3(2.92,0.18,1.59))
	k.rod("iron",Vector3(0,0.68,-1.1),Vector3(0,0.68,1.1),0.105)
	for side in [-1,1]:
		var w := Craft.new(213)
		Rail.wheel(w,Vector3.ZERO,0.68,true,Color(0.118,0.072,0.038))
		var wheel_cart := w.hang(cart,"CartWheel",85)
		wheel_cart.position = Vector3(0,0.68,side*0.97)
		_wheels.append(wheel_cart)
		for i in 6:
			var x := -1.29+0.514*i
			k.rod("timber",Vector3(x,0.92,0.75*side),Vector3(x,1.40,0.81*side),0.043)
		k.rod("reed",Vector3(-1.33,1.38,0.80*side),Vector3(1.33,1.38,0.80*side),0.05)
		k.rod("timber",Vector3(1.49,0.73,0.36*side),Vector3(-3.82,1.38,0.14*side),0.069)
		var bull := _animals._put(cart,"bullock_standing",Vector3(-3.13,0,side*0.67),180.0,1.04)
		_team.append(bull)
		k.slack("cane",Vector3(-1.24,1.63,0.24),Vector3(-3.98,1.16,side*0.69),0.26,0.018)
	k.rod("timber",Vector3(-3.57,1.35,-1.16),Vector3(-3.57,1.35,1.16),0.073)
	_put("trunk",Vector3(0.71,0.934,0.12),-6.0,{},cart)
	_put("bundle",Vector3(0.76,1.59,0.13),-15.0,{"size":0.31,"cloth":"indigo"},cart)
	_put("bundle",Vector3(0.02,1.22,-0.25),12.0,{"size":0.28,"cloth":"turmeric"},cart)
	_put("bedroll",Vector3(-0.41,0.942,0.22),3.0,{},cart)
	k.hang(cart,"CartBed",112.0)
	Crowd.gather(cart,"Sitting",[["carter",Vector3(-1.12,0.94,0.18),-87.0,Color(0.02,-0.08,-0.05)]],68.0,false)
	woman = Person.new("Naseem","aunt")
	add_child(woman)
	woman.stand(Vector3(194.0,0.387,52.08) if _rail else CART+Vector3(0.49,0,-1.7),0 if _rail else -167)
	woman.be(true)
	parcel = scrap(woman)
	parcel.position = Vector3(0.018,1.068,0.324)
	parcel.rotation_degrees = Vector3(80,4,-24)


static func scrap(parent: Node3D) -> Node3D:
	var cloth := Craft.new(213)
	cloth.steady = true
	cloth.box("matt",Vector3.ZERO,Vector3(0.26,0.012,0.18),INDIGO)
	for side in [-1,1]:
		for j in 2:
			cloth.box("matt",Vector3(0,0.0068,side*(0.078-0.009*j)),Vector3(0.257,0.003,0.004),PEEL if j==0 else BONE)
	for i in 5:
		var x := (i-2)*0.049
		for s in [-1,1]:
			for t in [-1,1]:
				cloth.box("matt",Vector3(x+s*0.009,0.006,t*0.014),Vector3(0.013,0.004,0.025),PEEL if s==t else RUST,Vector3(0,s*t*44,0),0)
	return cloth.hang(parent,"TheMissingCorner",24.0,false)



func _others() -> void:
	if not _rail:
		_egrets = Egrets.new()
		add_child(_egrets)
	for i in JOURNEYS.size():
		var p := Person.new("Traveller",JOURNEYS[i][0])
		add_child(p)
		p.be(true)
		if i in [0,4,7,10]:
			p.carry("bundle",Vector3(0,1.09,0.31),{"cloth":["khes","madder","indigo","turmeric"][i%4],"size":0.19})
		travellers.append(p)
	var hour := [
		["girl_up",Vector3(192.15,0.39,52.05),72,Color(0.01,-0.04,-0.05)],
		["keeper",Vector3(190.96,0.39,51.56),51,Color(0.11,-0.02,-0.04)],
		["reader",Vector3(187.94,0,48.60),-33,Color(0,-0.09,0.07)],
		["mother",Vector3(198.07,0.39,51.08),-82,Color(0.04,0.02,-0.06)],
		["carter",Vector3(202.36,0.39,52.01),-25,Color(0.04,-0.18,-0.12)],
		["elder_up",Vector3(205.41,0.39,52.28),-47,Color(-0.14,-0.19,-0.14)],
		["father",Vector3(291.8,0,22.21),31,Color(-0.17,-0.03,0.03)],
		["girl_up",Vector3(358.8,0,40.02),-69,Color(0.2,0.04,-0.04)],
		["girl",Vector3(356.8,0,39.24),33,Color(-0.08,-0.03,0.09)]]
	Crowd.gather(self,"WaitingWest",hour,83.0)
	for i in 7:
		var bird := _animals._put(self,"kite",Vector3(146+i,10,36),0,1.07)
		bird.set_instance_shader_parameter("flap",0.22)
		birds.append(bird)


static func walk_to(p: Person, at: Vector3, delta: float) -> void:
	if at.distance_squared_to(p.position) > 1.0 or delta <= 0.0:
		p.position = at
		p.go_along([],0.0,0.0)
		return
	p.go_along([at],p.position.distance_to(at),delta)


func move(time: float, delta: float, eye: Vector3) -> void:
	if _egrets and (_egrets.visible or time < Egrets.LAST_PASS):
		_egrets.pass_over(time)
	wheel.rotation.z = -time*0.512
	wheel_axle.rotation.y = time*0.342
	water_bullock.set_instance_shader_parameter("gait",Vector2(time*4.25,1))
	arm.rotation.z = -0.87*smoothstep(Road.LEAVE_HALT-4.0,Road.LEAVE_HALT-1.0,time)
	for i in birds.size():
		var a := time*(0.102+i*0.004)+i*0.72
		birds[i].position = Vector3(126+32*i+19.0*sin(a),11.5+1.21*i+3.9*cos(a*0.8),41+14*cos(a))
		birds[i].rotation = Vector3(-0.14,a,0.1*sin(a))
	if delta>0 and time-_last_update<0.042 and absf(eye.x-194)>13.0:
		return
	var lapse := minf(time-_last_update,0.22) if delta>0 else 0.0
	_last_update = time
	for i in travellers.size():
		var p := travellers[i]
		var speed := (1.39 if i<6 else -1.41)
		var x: float = JOURNEYS[i][1]+speed*time
		var near := absf(eye.x-x)<67 and x>32 and x<401
		p.be(near)
		if near:
			walk_to(p,Fields.path(x,JOURNEYS[i][2]),lapse)
	var leaves := Road.CART_LEAVES if not _rail else Road.LEAVE_HALT+1.0
	var elapsed := maxf(0.0,time-leaves)
	var travel := maxf(elapsed-4.1,0)
	var moved := maxf(travel-minf(1.35,travel*0.5),0)*1.34
	var here := 194.0-moved
	cart.visible = here>34.0
	woman.visible = cart.visible
	if not cart.visible:
		woman.be(false)
		return
	cart.position = Fields.path(here,lerpf(4.0,1.53,smoothstep(0,8,moved)))
	cart.rotation.y = -atan(Fields.lane(here+1.0)-Fields.lane(here))
	for axle in _wheels:
		axle.rotation.z = moved/0.68
	for ox in _team:
		ox.set_instance_shader_parameter("gait",Vector2(moved*3.86,minf(1.0,travel)))
	if elapsed>0.0:
		var west := cart.global_transform*Vector3(1.04,0,-1.54)
		var from := Vector3(194,0.39,52.08) if _rail else CART+Vector3(0.49,0,-1.7)
		walk_to(woman,from.lerp(west,clampf(elapsed/4.1,0,1)),lapse)
		woman.gaze = null
