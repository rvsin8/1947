extends RefCounted
## Small settlements by the line. A view from above the carriage sill needs
## the roof line as much as it needs doors and chajjas on the street.
const Craft := preload("res://scripts/world/detail/craft.gd")
const Fields := preload("res://scripts/world/detail/fields.gd")
const Fronts := preload("res://scripts/world/detail/fronts.gd")
const Road := preload("res://scripts/story/passage_time.gd")
const Things := preload("res://scripts/world/detail/things.gd")
const Factory := preload("res://scripts/core/asset_factory.gd")
const Crowd := preload("res://scripts/world/rail/crowd.gd")

const LIME := Color(1.32,1.40,1.51)
const JUTE := Color(0.74,0.61,0.43)
const RED := Color(0.45,0.079,0.035)
const BLUE := Color(0.025,0.095,0.18)
const DARK := Color(0.027,0.021,0.023)
const HAMLETS := [
	Vector3(70,0,-39),Vector3(142,0,91),Vector3(199,0,-12),
	Vector3(265,0,-14),Vector3(300,0,91),Vector3(356,0,-8)]


static func village(parent: Node3D, place: int) -> void:
	var start: Vector3 = HAMLETS[place]
	var k := Craft.new(2384 + place*5)
	k.coarse = true
	var side := -1.0 if start.z>70 else 1.0
	var level := Road.grade(start.x) if side<0 else 0.0
	# One end has a return wall. A narrow lane slips between houses.
	var houses: Array[Transform3D] = []
	for i in 8:
		var x: float = start.x + (i%4 - 1.5)*7.88 + (1.45 if i%4>1 else -1.45)
		var z := start.z + k.rng.randf_range(-2.0,2.0) - 9.0*floori(i/4.0)*side
		var angle := -90.0 * side if i==0 and place%2 else (0.0 if side>0 else 180.0)
		var width := k.rng.randf_range(5.8,7.86)
		var high := i==6 or (i==0 and place%2==0)
		var height := k.rng.randf_range(3.26,3.82) + (2.85 if high else 0.0)
		var at := Craft.place(x,level,z,Vector3(0,angle,0))
		var tone := [LIME,Color(0.97,0.86,0.64),Color(1.12,0.94,0.67),Color(0.85,0.68,0.5)]
		k.set_at(at, func() -> void:
			_house(k, width, height, tone[(i+place)%4], i+place))
		if i in [1,3,6]:
			houses.append(Craft.place(x-3.62,level,z+4.2*side,Vector3(0,i*47+place*10,0),k.rng.randf_range(0.77,1.12)))
	# Low boundary around a walled courtyard, gates at different heights.
	for j: int in [-1,1]:
		var mid := start + Vector3(10.5*j,level,side*7.0)
		k.box("wall",mid+Vector3.UP*0.71,Vector3(17.4,2.12,0.46),LIME)
		k.box("brickwork",mid+Vector3.UP*1.83,Vector3(17.53,0.183,0.51))
		for post in 5:
			k.box("wall",mid+Vector3((post-2)*4.32,0.84,0),Vector3(0.61,2.46,0.74),LIME)
		for i in 2:
			var p := mid+Vector3(i*3.4-3,0.01,side*3.4)
			k.turned("cane",Craft.place(p.x,p.y-0.32,p.z),[[1.05,0.0],[1.6,0.56],[1.42,1.87],[0.44,2.82],[0.03,3.0]],11,Color(0.52,0.36,0.17))
			k.ring("reed",p+Vector3.UP*1.4,Vector3.UP,1.455,0.066,JUTE,12,3)
	var gateway := start + Vector3(0,level,side*6.88)
	for j: int in [-1,1]:
		k.box("painted", gateway+Vector3(j*0.9,1.26,0),Vector3(1.76,2.85,0.15),Fronts.GREEN)
	k.box("brickwork",gateway + Vector3.UP*2.94,Vector3(4.86,0.66,0.77))
	k.box("stone",gateway + Vector3.UP*3.33,Vector3(5.1,0.16,0.96))
	k.hang(parent,"Village",148,false)
	var cluster := Factory.create_grove({"seed":481,"habit":"tall","tall":9.6,"spread":3.06,
		"clumps":20,"sprays":25,"spray_size":1.21,"hue":Color(0.55,0.83,0.95)},houses)
	parent.add_child(cluster)


static func _house(k: Craft, width: float, h: float, tone: Color, index: int) -> void:
	var paint: Color = [Fronts.BLUE,Fronts.OXBLOOD,Fronts.TEAL,Fronts.GREEN,Fronts.BARE][index%5]
	k.box("wall",Vector3(0,h*0.5-0.26,0),Vector3(width,h+0.52,6.7),tone)
	k.box("brickwork",Vector3(0,h,0),Vector3(width+0.16,0.29,6.85))
	k.box("wall",Vector3(0,h+0.43,0),Vector3(width,0.66,6.7),tone*1.09)
	k.box("stone",Vector3(0,h+0.79,0),Vector3(width+0.17,0.126,6.86))
	for x: float in [-1.62,1.62]:
		var door := x<0 and index%2==0
		var y := 1.24 if door else 1.79
		var high := 2.54 if door else 1.46
		k.box("wall",Vector3(x,y,3.407),Vector3(1.78,high+0.4,0.17),LIME)
		k.box("matt",Vector3(x,y,3.53),Vector3(1.38,high,0.17),DARK)
		k.box("painted",Vector3(x-0.345,y,3.65),Vector3(0.72,high,0.14),paint)
		k.box("stone",Vector3(x,2.71,3.8),Vector3(1.94,0.158,0.95),JUTE)
		if h>5.0:
			k.box("matt",Vector3(x,h-1.66,3.41),Vector3(1.11,1.66,0.18),DARK)
			k.box("timber",Vector3(x,h-0.66,3.66),Vector3(1.88,0.157,0.88))
		k.box("matt",Vector3(signf(x)*width*0.5,2.26,-1.41),Vector3(0.16,0.7,0.94),DARK)
	if index%3==0:
		k.box("wall",Vector3(1.04,h+1.28,-0.96),Vector3(2.79,2.42,3.26),LIME)
		k.box("stone",Vector3(1.04,h+2.52,-0.96),Vector3(3.23,0.22,3.77))
		k.box("painted",Vector3(0.79,h+1.52,0.70),Vector3(1.21,1.95,0.18),paint)
	elif index%3==1:
		for x in [-2,2]:
			k.rod("timber",Vector3(x,h,1),Vector3(x,h+2.51,1),0.074)
		k.slack("cane",Vector3(-2,h+2.45,1),Vector3(2,h+2.45,1),0.14,0.025)
		for a in 3:
			k.box("cloth",Vector3(-1.34+a*1.26,h+1.72,1),Vector3(0.97,1.32,0.034),[BLUE,RED,LIME][a],Vector3(6,-2,2))


const Growth := preload("res://scripts/world/detail/growth.gd")
const Tuft := Growth.Tuft


## One length of brick steps gives way to silt, reeds and loose earth.
## The banks can be seen from the train and under the bridge parapet.
static func waterside(parent: Node3D) -> void:
	var k := Craft.new(9164)
	var rng := k.rng
	var bed := Growth.Bed.new()
	for side: int in [-1,1]:
		for i in 680:
			var z := rng.randf_range(-54.0,114.0)
			if z>36.2 and z<42.7 or z>51.2 and z<63.2 or side>0 and z>23.42 and z<30.54:
				continue
			var off := rng.randf_range(6.13,7.71)
			if i%4==0:
				off = rng.randf_range(7.61,12.96)
			var x := 238.0+side*off
			var place := Vector2(x,z)
			var pos := Vector3(x,Fields.soil(place)[0]-0.065,z)
			var tall := rng.randf_range(0.35,1.18)*(0.83+sin(z*0.71)*0.31+cos(z*0.39)*0.16)
			var kind: int = [Tuft.FRESH,Tuft.BROAD,Tuft.MIXED,Tuft.SEEDING,Tuft.WOODY][i%5]
			if off>7.6 and i%8==0:
				kind = Tuft.SCRUB
				tall *= 1.42
			bed.plant(pos,kind,tall,tall*rng.randf_range(0.74,1.24),Color(0.64,0.91,0.88),rng.randf()*TAU)
			if i%5==0 and z>4.0 and z<70.0:
				k.lump("stone",pos,Vector3(0.22,0.26,0.38),k.vary(0.29,JUTE),7,0.19)
		# Thin saplings and thorn past the place where people wash.
		var trees: Array[Transform3D] = []
		for j in 11:
			var z := rng.randf_range(-66,11) if j<7 else rng.randf_range(69,110)
			trees.append(Craft.place(238+side*rng.randf_range(8.8,15.0),-0.16,z,Vector3(0,j*47,0),rng.randf_range(0.49,1.05)))
		parent.add_child(Factory.create_grove({"seed":611,"tall":8.1,"spread":2.47,"habit":"tall",
			"clumps":16,"sprays":34,"spray_size":1.02,"hue":Color(0.55,0.91,1.11)},trees))
	bed.lay(parent,"Rushes",Growth._cards(3),rng,118.0)
	for j in 8:
		var step := Vector3(245.57-j*0.34,-0.14-0.148*j,27.5)
		k.box("brickwork",step,Vector3(0.38,0.48,4.42))
		k.box("stone",step+Vector3.UP*0.23,Vector3(0.393,0.087,4.46))
	k.box("stone",Vector3(244.33,-0.45,26.98),Vector3(0.77,0.43,0.89),Color(0.69,0.73,0.79),Vector3(0,0,8))
	k.set_at(Craft.place(245.82,0.08,28.56),func() -> void: Things.bucket(k))
	k.set_at(Craft.place(245.67,0.106,27.33),func() -> void: Things.folded(k,[RED,JUTE,BLUE]))
	k.set_at(Craft.place(246.47,0.04,29.15),func() -> void: Things.shoes(k))
	k.set_at(Craft.place(246.79,0.04,26.47),func() -> void: Things.basket(k,0.4,0.28))
	var clothes := Factory.create("cloth_line",{"long":6.1,"high":2.22,"slack":0.25,
		"cloths":[["indigo",0.86,1.1,1.45],["madder",2.0,0.89,1.24],["quilt",3.8,1.86,1.51],["turmeric",5.42,0.62,0.83]]})
	clothes.position = Vector3(249.33,0,26.84)
	clothes.rotation_degrees.y = 64
	parent.add_child(clothes)
	for s: int in [-1,1]:
		var foot := clothes.transform*Vector3(s*3.05,0,0)
		k.rod("reed",foot-Vector3.UP*0.25,foot+Vector3.UP*2.45,0.059)
	# The next crossing disappears into the light.
	k.box("brickwork",Vector3(238,-0.18,-39.82),Vector3(21,1.26,3.63))
	for j in 3:
		k.box("brickwork",Vector3(231.7+6.3*j,-1.24,-39.82),Vector3(1.7,3.2,4.09))
	k.hang(parent,"WashingSteps",131.0)
	Crowd.gather(parent,"Washers",[
		["girl",Vector3(244.86,-0.18,27.2),-61,Color(0.1,-0.01,0.12)],
		["mother",Vector3(246.52,0.035,27.81),-119,Color(-0.09,-0.22,-0.17)]],63,false)


static func verges(parent: Node3D, x0: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 887+int(x0)
	var bed := Growth.Bed.new()
	for i in 370:
		var x := x0+rng.randf()*58.3
		var side := 1.0 if i%2 else -1.0
		if absf(x-238)<8.4 or absf(x-195)<17.8 or absf(x-290)<20.5 or x>385.0:
			continue
		var z := Fields.lane(x)+side*rng.randf_range(2.72,4.72)
		if z>=50.8:
			continue
		var height: float = Fields.soil(Vector2(x,z))[0]
		var pos := Vector3(x,height-0.035,z)
		var kind: int = [Tuft.FRESH,Tuft.DRY,Tuft.MIXED,Tuft.BROAD,Tuft.SEEDING][i%5]
		var tall := rng.randf_range(0.19,0.63) * (0.87 + 0.29*sin(x*1.8))
		bed.plant(pos,kind,tall,tall*1.52,Color(0.89,0.89,0.78),rng.randf()*TAU,0.51)
	if not bed.rows.is_empty():
		bed.lay(parent,"Verge",Growth._cards(2),rng,64.0)
