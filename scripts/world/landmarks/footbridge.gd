extends Node3D
## Fictional connection in the east chapter. The street and the platform
## share one coordinate frame. At the top the train runs below the child.
const Bazaar := preload("res://scripts/world/detail/bazaar.gd")
const Door := preload("res://scripts/world/detail/salma_door.gd")
const Mandir := preload("amritsar.gd")
const Craft := preload("res://scripts/world/detail/craft.gd")
const Fronts := preload("res://scripts/world/detail/fronts.gd")
const Solid := preload("res://scripts/world/solid.gd")
const Things := preload("res://scripts/world/detail/things.gd")
const Ground := preload("res://scripts/world/detail/ground.gd")
const Rail := preload("res://scripts/world/rail/station_shapes.gd")
const STEPS := 32
const RISE := 5.12
const RUN := 10.08
const HALF := 1.28
const WIDTH := 2.*HALF
const FLIGHT := Vector3(17.2,0.,8.)
const CROSS := FLIGHT.x+RUN+HALF
const NEAR := FLIGHT.z-HALF
const FAR := 25.48
const FOOT := FAR+RUN
const STREET := 57.0
const MARKET := Vector3(CROSS+Mandir.HALF,.0,FOOT+4.31+5.87+4.591*.5-.723)
const POST := Vector3(MARKET.x-Door.HERE.z,.0,MARKET.z+Door.HERE.x)
const TEMPLE := Vector3(CROSS+Mandir.MOUTH,0.,STREET+Mandir.BANK+58.)
const SIDES := [-1.,1.]
const PLATE := Color(.339,.422,.416)
const SPOT := Color(.74,.532,.231)
const CREAM := Color(.836,.719,.534)
const OXIDE := Color(.477,.292,.213)
const CROSSING := [Vector2(14.64,7.19),Vector2(16.82,8.),Vector2(CROSS,8.),
	Vector2(CROSS,FOOT+.94),Vector2(CROSS,STREET+1.)]
var arriving_by_rail := false
var temple: Mandir
var door := Door.new()
var _built := false


static func to_footbridge(p: Vector3) -> Vector3:
	return TEMPLE+Vector3(-p.x,p.y,-p.z)


static func at_tank(p: Vector3) -> Vector3:
	var d := p-TEMPLE
	return Vector3(-d.x,d.y,-d.z)


static func above(p: Vector2) -> float:
	if p.y<=FLIGHT.z+HALF+.14 and p.x<=CROSS-HALF:
		return RISE*clampf((p.x-FLIGHT.x)/RUN,.0,1.)
	return RISE*(1.-clampf((p.y-FAR)/RUN,.0,1.))


## Only the actual stairs, walk, bank and crossing are resumable.
## A coordinate in the water or behind a house cannot be a checkpoint.
static func contains(p: Vector2) -> bool:
	if p.x>=15.28 and p.x<=FLIGHT.x and p.y>5.22 and p.y<11.38:
		return true
	if p.x>=FLIGHT.x and p.x<=CROSS+HALF and absf(p.y-FLIGHT.z)<HALF:
		return true
	if absf(p.x-CROSS)<HALF and p.y>NEAR and p.y<=FOOT:
		return true
	if p.y>=FOOT and p.y<=STREET+50.06 and absf(p.x-CROSS)<Mandir.HALF:
		return true
	var q := at_tank(Vector3(p.x,.0,p.y))
	var x := absf(q.x)
	var z := absf(q.z)
	if x>Mandir.WIDTH*.5+8. or z>Mandir.BANK+8.:
		return false
	if x>=Mandir.WIDTH*.5 or z>=Mandir.BANK:
		return true
	if x<3. and q.z>=14.77:
		return true
	if maxf(x,z)>14.8 or maxf(x,z)<=3.7:
		return false
	# Test a single quadrant of the four identical elevations. The screens
	# stand behind the two outside arches. The inner four are open.
	var outer := maxf(x,z)
	var inner := minf(x,z)
	if outer>=8.6 and outer<=9. and (inner>=5.4 or absf(inner-snappedf(inner,2.88))<=.36):
		return false
	if Vector2(outer-4.5,minf(inner,absf(inner-4.5))).length_squared()<.16:
		return false
	return true


static func ground_at(p: Vector2) -> float:
	if p.y<FOOT and p.x>=FLIGHT.x and contains(p):
		return above(p)
	return 0.


func build() -> void:
	name = "AcrossTheTracks"
	var k := Craft.new(3571)
	k.steady = true
	_landing(k)
	_stairs(k,FLIGHT,Vector3.RIGHT)
	_stairs(k,Vector3(CROSS,0.,FOOT),Vector3.FORWARD)
	_span(k)
	_pillars(k)
	k.hang(self,"OverTheTrain",112.)
	_street()


func approach(at: Vector3) -> void:
	if _built or at.z<2.8 or (at.x<12. and at.z<FOOT):
		return
	_built = true
	temple = Mandir.new()
	temple.from_bridge = true
	temple.evening = arriving_by_rail
	temple.rotation.y = PI
	temple.position = TEMPLE
	add_child(temple)
	var road := Node3D.new()
	road.name = "EveningMarket"
	road.position.x = CROSS
	add_child(road)
	Bazaar.build(road)


func _landing(k: Craft) -> void:
	# Fill the break in the platform wall up to the first tread.
	k.box("brickwork",Vector3(21.1,-.715,8.25),Vector3(7.6,1.275,7.02))
	k.box("stone",Vector3(21.1,-.064,8.25),Vector3(7.6,.107,6.52),CREAM)
	Solid.box(self,Vector3(18.6,-.211,8.32),Vector3(4.42,.42,6.47))
	for dims in [Vector2(5.88,1.696),Vector2(10.449,2.35)]:
		var at := Vector3(17.52,.474,dims.x)
		var size := Vector3(.74,.948,dims.y)
		k.box("brickwork",at,size)
		k.box("stone",at+Vector3.UP*.51,size*Vector3(1.13,.089,1.04))
		Solid.box(self,at,size)
		for z in SIDES:
			k.box("stone",at+Vector3(.0,.38,z*(dims.y*.5-.19)),Vector3(.369,.68,.364))
	# A wall beneath the ascending stair stops short of the train.
	k.box("brickwork",Vector3(21.71,.137,8.),Vector3(6.,.4,2.45))
	k.box("brickwork",Vector3(25.79,-.46,8.),Vector3(3.57,1.58,2.45))


func _stairs(k: Craft, foot: Vector3, way: Vector3) -> void:
	var lead := way*RUN+Vector3.UP*RISE
	var side := way.cross(Vector3.UP)
	var size := Vector3(RUN/STEPS,.064,WIDTH)
	if way.z!=.0:
		size = Vector3(size.z,size.y,size.x)
	var basis := Basis.looking_at(lead.normalized(),Vector3.UP)
	var ramp := Solid.box(self,Vector3.ZERO,Vector3(WIDTH,.34,lead.length()))
	ramp.transform = Transform3D(basis,foot+lead*.5-basis.y*.17)
	for j in STEPS:
		var mid := foot+lead*((j+.5)/STEPS)
		k.box("timber",mid+Vector3.UP*.011,size,Color(.903,.842,.715))
		k.box("rust",mid-way*.139+Vector3.UP*.044,
			Vector3(.023,.011,WIDTH) if way.x>0 else Vector3(WIDTH,.011,.023),SPOT)
		if j%4==0:
			k.rod("rust",mid-side*1.348-Vector3.UP*.093,mid+side*1.348-Vector3.UP*.093,.068,PLATE,6)
	for d: float in SIDES:
		var bottom := foot+side*d*(HALF-.052)
		var top := bottom+lead
		k.rod("rust",bottom-Vector3.UP*.117,top-Vector3.UP*.117,.152,PLATE,8)
		var fence := Solid.box(self,Vector3.ZERO,Vector3(.107,2.52,lead.length()+.34),.0,Solid.Layer.EDGE)
		fence.transform = Transform3D(basis,bottom+lead*.5+Vector3.UP*.65)
		for h: float in [.266,.528,1.03]:
			var offset := Vector3.UP*h
			k.rod("timber" if h>1. else "iron",bottom+offset,top+offset,.043 if h>1. else .019)
		for j in 17:
			var post := bottom+lead*(j/16.)
			k.rod("iron",post,post+Vector3.UP*1.035,.026)
			if j%4==0:
				k.ring("rust",post+Vector3.UP*.862,Vector3.UP,.035,.009,SPOT,10)
				if j>0 and j<16:
					var ground := Vector3(post.x,-1.243,post.z)
					k.rod("rust",ground,post,.098,PLATE,8)


func _span(k: Craft) -> void:
	var mid := Vector3(CROSS,RISE,(NEAR+FAR)*.5)
	Solid.box(self,mid-Vector3.UP*.128,Vector3(WIDTH,.256,FAR-NEAR))
	var count := 62
	var wide := (FAR-NEAR)/count
	for j in count:
		k.box("timber",Vector3(CROSS,RISE-.035,NEAR+(j+.5)*wide),Vector3(WIDTH,.07,wide-.004),
			Color(.97,.89,.765)*k.rng.randf_range(.88,1.))
	k.box("iron",mid-Vector3.UP*.19,Vector3(WIDTH+.06,.248,FAR-NEAR))
	var bays := 9
	var long := (FAR-NEAR)/bays
	for d: float in SIDES:
		var x: float = CROSS+d*(HALF-.05)
		var start := NEAR if d>0. else NEAR+WIDTH
		Solid.box(self,Vector3(x,RISE+.45,(FAR+start)*.5),Vector3(.115,2.14,FAR-start),0.,Solid.Layer.EDGE)
		for h in [-.386,-.122,1.041]:
			k.box("rust",Vector3(x,RISE+h,(FAR+start)*.5),Vector3(.125,.102,FAR-start),PLATE)
		for j in bays:
			var low := NEAR+j*long
			if low<start-.01:
				low = start
			var high := NEAR+(j+1)*long
			if high<=low+.01:
				continue
			for diag: float in SIDES:
				var a := Vector3(x,RISE+.504+.506*diag,low)
				var b := Vector3(x,RISE+.504-.506*diag,high)
				k.rod("rust",a,b,.041,PLATE,4)
			for n in 4:
				var post := Vector3(x,RISE,lerpf(low,high,n*.25))
				k.rod("iron",post,post+Vector3.UP*1.054,.019)
			k.box("rust",Vector3(x,RISE+.38,low),Vector3(.122,1.407,.097),PLATE)
			k.rod("rust",Vector3(x-.081,RISE+.51,(low+high)*.5),Vector3(x+.081,RISE+.51,(low+high)*.5),.053,SPOT,8)
	Solid.box(self,Vector3(CROSS,RISE+.45,NEAR),Vector3(WIDTH,2.14,.139),.0,Solid.Layer.EDGE)
	for h in [.163,.566,1.027]:
		k.rod("rust",Vector3(CROSS-HALF,RISE+h,NEAR),Vector3(CROSS+HALF,RISE+h,NEAR),.044,PLATE)
	for i in 6:
		var p := Vector3(CROSS-HALF+WIDTH*(i/5.),RISE,NEAR)
		k.rod("rust",p,p+Vector3.UP*1.049,.029,PLATE)


func _pillars(k: Craft) -> void:
	for z in [8.21,10.72,24.336]:
		for d: float in SIDES:
			var x: float = CROSS+d*(HALF-.131)
			var base := Vector3(x,-1.33,z)
			k.box("brickwork",base+Vector3.UP*.66,Vector3(.895,1.32,1.12))
			k.box("stone",base+Vector3.UP*1.35,Vector3(.96,.14,1.24))
			k.turned("rust",Craft.place(x,.09,z),[[.28,0],[.29,.16],[.218,.24],[.131,.43],[.112,4.17],
				[.157,4.256],[.162,4.34],[.23,4.47],[.24,4.56]],14,PLATE)
			k.rod("iron",Vector3(x,3.17,z),Vector3(CROSS+d*.09,RISE-.43,z),.097)
			k.rod("iron",Vector3(x,3.79,z),Vector3(x,RISE-.46,z+1.14),.084)
		k.box("rust",Vector3(CROSS,RISE-.431,z),Vector3(WIDTH+.32,.268,.437),PLATE)


func _street() -> void:
	var k := Craft.new(461)
	k.steady = true
	var length := STREET-FOOT
	var mid := Vector3(CROSS,0.,FOOT+length*.5)
	var width := Mandir.HALF*2.
	Solid.box(self,mid-Vector3.UP*.25,Vector3(width+.22,.5,length+.11))
	k.box("brickwork",mid-Vector3.UP*.77,Vector3(width,1.39,length+.02))
	var path := func(p: Vector2) -> Array:
		var under := 1.-smoothstep(.73,2.41,absf(p.x-CROSS-.61*sin(p.y*.41)))
		var n := .004*cos(p.x*.73)*sin(p.y*.33)
		return [-.009+n,Color(.053+.11*(1.-under),under,.27*(1.-under),1.)]
	Ground.stretch(self,"FromTheSteps",Rect2(CROSS-width*.5-.12,FOOT-.125,width+.24,length+.135),.366,path)
	for d: float in SIDES:
		# Stone parapets frame the lower landing on the other bank.
		var w := Mandir.HALF-HALF
		var where := Vector3(CROSS+d*(w*.5+HALF),.534,FOOT)
		k.box("wall",where,Vector3(w,1.08,.32))
		k.box("parapet",where+Vector3.UP*.546,Vector3(w+.092,.111,.405))
		Solid.box(self,where,Vector3(w,1.22,.347))
		var paint := [Fronts.BLUE,Fronts.GREEN,Fronts.OCHRE,Fronts.TEAL]
		var sizes := [4.31,5.87,4.591,length-14.771]
		var z := FOOT
		for j in sizes.size():
			var wide: float = sizes[j]
			var high := 4.437+1.243*sin(j*4.735+d)
			var x: float = CROSS+d*(Mandir.HALF+4.)
			var center := Vector3(x,high*.5,z+wide*.5)
			k.box("wall",center,Vector3(8.,high,wide+.008),CREAM)
			k.box("parapet",center+Vector3.UP*(high*.5),Vector3(8.47,.182,wide+.137))
			Solid.masonry(self,center,Vector3(8.,high,wide))
			k.here = Craft.place(CROSS+Mandir.HALF*d,0.,center.z,Vector3(0.,-90.*d,0.))
			var shade: Color = Fronts.BLUE if d>0. and j==2 else paint[(j+int(d)+4)%4]
			for m in 5:
				k.box("timber",Vector3((m-2)*wide/5.,high-.38,.107),Vector3(.137,.16,.638))
			k.set_at(Craft.place(1.139,1.754,.04),func() -> void:
				Fronts._window(k,Vector2(1.293,1.19),shade,"screen",[19.,36.]))
			for r in SIDES:
				k.box("painted",Vector3(-.723+.368*r,1.109,.053),Vector3(.725,2.16,.095),shade)
				k.box("beam",Vector3(-.723+.766*r,1.17,.089),Vector3(.106,2.275,.162))
				k.ring("iron",Vector3(-.723+.129*r,1.124,.138),Vector3.BACK,.066,.013)
			k.box("beam",Vector3(-.723,2.296,.095),Vector3(1.85,.136,.265))
			k.box("stone",Vector3(-.72,.063,.22),Vector3(1.649,.132,.486))
			k.here = Transform3D.IDENTITY
			z += wide
	k.set_at(Craft.place(CROSS-4.43,.0,40.8,Vector3(0.,91.,.0)),func() -> void: Rail.stall(k))
	Solid.box(self,Vector3(CROSS-4.43,.56,40.8),Vector3(1.5,1.147,2.9))
	k.set_at(Craft.place(CROSS-4.37,.817,40.236),func() -> void: Things.pot(k,1.16,"brassware",false))
	k.set_at(Craft.place(CROSS+5.279,.0,52.439,Vector3(.0,89.,.0)),func() -> void: Things.bicycle(k))
	Solid.box(self,Vector3(CROSS+5.279,.453,52.439),Vector3(.628,.932,1.8))
	k.hang(self,"LowerMarket",119.)
	door.position = MARKET
	door.rotation.y = -PI*.5
	add_child(door)
	door.build()
