extends Node3D
## Distinct silhouettes on either side of the bridge. The arm belongs
## to the eastward line. On the other side the wire dwindles into haze.
const Fields := preload("res://scripts/world/detail/fields.gd")
const JourneyClock := preload("res://scripts/story/passage_time.gd")
const Craft := preload("res://scripts/world/detail/craft.gd")
const Rail := preload("res://scripts/world/rail/station_shapes.gd")
const Factory := preload("res://scripts/core/asset_factory.gd")
const PAINT := Color(.145,.242,.23)
const IRON := Color(.173,.21,.197)
const CLAY := Color(.774,.521,.283)
const WOOL := Color(.814,.704,.467)
const PITCH := Color(.086,.096,.072)
const LAMP := Color(.77,.469,.113)
const ANGLES := [-1.,1.]
var arm: Node3D


func build() -> void:
	var k := Craft.new(13167)
	k.coarse = true
	k.steady = true
	# Continue the ballast, with a throat of closely set houses
	# breaking up the edge of the world seen above the carriages.
	for d: float in ANGLES:
		k.box("earth",Vector3(d*184.,-1.66,14.9),Vector3(111.,.633,152.))
		# On the west the actual through track runs to the station.
		# A second, floating pair of rails would cross the canal.
		if d>0.:
			for z: float in [JourneyClock.PLATFORM,JourneyClock.SIDING]:
				for side: float in ANGLES:
					k.box("iron",Vector3(151.,-1.107,z+Rail.CENTRE*side),
						Vector3(130.,.079,Rail.HEAD))
		for x in [68.4,89.6,111.1,142.24]:
			var house := Craft.place(x*d,-1.334,28.14,Vector3(.0,.0,.0))
			k.set_at(house,func() -> void: _shed(k,14.7))
		_roofs(k,d)
		_wires(k,d)
		for n in 7:
			var x := 40.73+n*13.42
			var z := 7.445+.311*cos(n)
			var y := -1.334
			if d<0.:
				# This side opens on the cart road. Keep the whole
				# workshop behind the verge even where the path bends.
				z = Fields.lane(JourneyClock.CITY-x-6.7)-JourneyClock.CITY_Z-15.46
				y = -.18
			k.here = Craft.place(d*x,y,z)
			k.box("wall",Vector3(.0,1.91,-2.63),Vector3(12.38,3.82,5.26),Color(.945,.864,.763))
			for j in 4:
				k.box("painted",Vector3(j*3.27-4.81,1.33,.01),Vector3(2.37,2.66,.142),PAINT)
			k.box("iron",Vector3(0.,3.87,-2.37),Vector3(13.14,.184,6.62))
		k.here = Transform3D.IDENTITY
	# A high tank with a cast iron stand. The seat of the keeper
	# and the little stair are on the side away from the rails.
	k.set_at(Craft.place(53.5,-1.296,27.24),func() -> void: _water(k))
	k.set_at(Craft.place(-38.62,-1.296,23.92),func() -> void: _cabin(k))
	k.set_at(Craft.place(44.272,-1.2,11.408),func() -> void: Rail.signal_post(k))
	k.set_at(Craft.place(-53.482,-1.2,17.622,Vector3(.0,180.,.0)),func() -> void:
		Rail.signal_post(k)
		k.set_at(Craft.place(.0,5.55,-.14,Vector3(.0,90.,.0)),func() -> void: Rail.signal_arm(k)))
	k.here = Transform3D.IDENTITY
	k.hang(self,"BeyondTheSidings",212.)
	var signal_arm := Craft.new(17)
	Rail.signal_arm(signal_arm)
	arm = signal_arm.hang(self,"Eastbound",118.)
	arm.position = Vector3(44.272,4.35,11.268)
	arm.rotation.y = PI*.5
	var trees: Array[Transform3D] = []
	for d: float in ANGLES:
		for j in 23:
			var x := d*k.rng.randf_range(47.,128.)
			var z := k.rng.randf_range(31.34,48.81) if j%2 == 0 else k.rng.randf_range(-25.,-4.)
			trees.append(Craft.place(x,-1.29,z,Vector3(.0,j*28,.0),k.rng.randf_range(.61,1.32)))
	add_child(Factory.create_grove({"seed":789,"tall":9.47,"spread":3.28},trees))


func clear_line(seconds: float) -> void:
	if arm!=null:
		arm.rotation.z = -.858*(smoothstep(-6.06,-5.16,seconds)-smoothstep(25.7,26.864,seconds))


static func _roofs(k: Craft, d: float) -> void:
	for r in 2:
		for j in 15:
			# The skyline once crossed both running lines at right
			# angles. Follow them instead, receding behind the fields.
			var deep := j>=8
			var x := d*(57.14+(j%8)*15.68+float(r)*4.18+k.rng.randf_range(-.73,.73))
			var z := (63.8+16.2*r if deep else -71.4-16.8*r)+k.rng.randf_range(-2.3,2.3)
			var h := k.rng.randf_range(5.4,10.59)+2.14*r-3.2*smoothstep(86.,151.,absf(x))
			var angle := (180. if deep else 0.)+k.rng.randf_range(-5.,5.)
			k.here = Craft.place(x,-1.36,z,Vector3(0.,angle,0.))
			var hue := WOOL.lerp(CLAY,k.rng.randf())
			k.box("wall",Vector3(0,h*.5,0),Vector3(13.653,h,12.194),hue,Vector3.ZERO,0)
			k.box("parapet",Vector3(0,h,0),Vector3(14.11,.371,12.427),WOOL*.96)
			if j%3==1 or r==1:
				k.box("wall",Vector3(-.114,h+1.621,1.12),Vector3(4.662,3.243,4.332),hue)
				k.box("parapet",Vector3(-.114,h+3.321,1.12),Vector3(5.14,.283,4.71))
			if (j+r)%4==2:
				k.turned("brickwork",Craft.place(6.11,h-.31,-3.47),[[.901,.0],[.531,7.319],[.63,7.44],[.62,7.72]],12)
			for n in 4:
				var x_window := (n-1.5)*2.608
				k.box("matt",Vector3(x_window,h-1.629,6.104),Vector3(1.228,1.754,.033),PITCH)
				k.box("stone",Vector3(x_window,h-.699,6.316),Vector3(1.55,.148,.46),WOOL)
	k.here = Transform3D.IDENTITY


static func _wires(k: Craft, d: float) -> void:
	var last := Vector3.ZERO
	for j in 7:
		var top := Vector3(d*(21.58+20.3*j),4.45+.25*cos(j*2.33),25.592)
		if j==0 and d>0:
			continue
		k.rod("timber",top-Vector3.UP*5.79,top,.115)
		k.box("timber",top,Vector3(.151,.142,2.33))
		for n: float in [-.898,-.42,.42,.898]:
			var pin := Vector3(0.,.161,n)
			k.lump("matt",top+pin,Vector3(.116,.148,.116),WOOL,6)
			if last!=Vector3.ZERO:
				k.slack("matt",last+pin,top+pin,.68+n*.082,.018,PITCH,9)
		last = top


static func _shed(k: Craft, wide: float) -> void:
	k.box("brickwork",Vector3(.0,1.778,.0),Vector3(wide,3.556,7.93))
	for d: float in ANGLES:
		k.box("rust",Vector3(0,4.14,2.1*d),Vector3(wide+.613,.106,4.61),PITCH,Vector3(17.*d,.0,.0))
		k.box("painted",Vector3(0,1.48,4.02*d),Vector3(4.19,2.96,.181),PAINT)
		for j in 4:
			k.box("matt",Vector3(wide*.47*d,3.446,j*1.74-2.61),Vector3(.988,.823,.612),PITCH)


static func _water(k: Craft) -> void:
	for d: float in ANGLES:
		for n: float in ANGLES:
			var foot := Vector3(1.405*d,0.,1.405*n)
			k.box("stone",foot+Vector3.UP*.473,Vector3(.794,.946,.794))
			k.rod("rust",foot,foot+Vector3.UP*7.15,.18,IRON)
			for i in 2:
				var mid := foot+Vector3.UP*(.86+i*3.08)
				k.rod("rust",mid,mid+Vector3(-2.81*d,3.08,0),.047,IRON)
				k.rod("rust",mid,mid+Vector3(0,3.08,-2.81*n),.047,IRON)
				k.rod("rust",mid,mid+Vector3(-2.81*d,0.,0.),.064,IRON)
	k.box("timber",Vector3(.0,7.044,.0),Vector3(4.857,.256,4.857))
	k.turned("rust",Craft.place(0.,7.16,0.),[[2.337,.0],[2.263,.162],[2.263,3.054],[2.385,3.122],
		[2.385,3.213],[2.208,3.274],[.36,3.881],[.36,4.031],[0.,4.131]],32,PAINT)
	for y in [7.47,8.33,9.76,10.03]:
		k.ring("rust",Vector3(0.,y,0.),Vector3.UP,2.261,.057,IRON,32)
	k.wire("iron",[Vector3(2.668,.0,0.),Vector3(2.668,6.339,0.),Vector3(2.46,6.65,.0),Vector3(.0,6.65,0.)],.142)
	for d: float in ANGLES:
		k.rod("iron",Vector3(2.586,0.,.74+d*.237),Vector3(2.586,7.834,.74+d*.237),.032)
	for i in 24:
		k.rod("iron",Vector3(2.586,i*.316,.503),Vector3(2.586,i*.316,.977),.026)


static func _cabin(k: Craft) -> void:
	k.box("brickwork",Vector3(.0,1.77,.0),Vector3(5.83,3.54,3.981))
	k.box("timber",Vector3(.0,3.64,-.439),Vector3(6.472,.204,5.33))
	k.box("painted",Vector3(.0,4.17,.0),Vector3(5.84,.861,4.12),PAINT)
	k.box("matt",Vector3(.0,5.519,.0),Vector3(5.8,1.841,4.02),PITCH)
	for d: float in ANGLES:
		for i in 8:
			k.box("painted",Vector3((i-3.5)*.823,5.39,d*2.033),Vector3(.092,2.14,.085),WOOL)
		for j in 6:
			k.box("painted",Vector3(d*2.923,5.39,(j-2.5)*.798),Vector3(.092,2.12,.093),WOOL)
		k.box("rust",Vector3(0,6.84,1.247*d),Vector3(6.812,.14,2.729),Color(.48,.225,.117),Vector3(18.*d,.0,.0))
	for j in 9:
		k.rod("rust",Vector3(j*.741-2.919,3.67,-2.926),Vector3(j*.741-2.919,4.757,-2.926),.038)
	k.rod("iron",Vector3(-2.959,4.813,-2.926),Vector3(2.959,4.813,-2.926),.063)
