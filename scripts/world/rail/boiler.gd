extends RefCounted
## A passenger engine built in the proportions of the Indian 4-6-0.
## X increases towards the front buffer beam. All heights are from
## rail level. Subassemblies share materials for the whole engine.
const Craft := preload("res://scripts/world/detail/craft.gd")
const Rail := preload("station_shapes.gd")
const Motion := preload("steam_motion.gd")
const Drive := preload("drive_side.gd")
const HEIGHT := 4.1148
const STACK := Vector3(-1.84,HEIGHT,0)
const WHISTLE := Vector3(-7.98,3.864,-.43)
const DRAIN := Vector3(-2.01,.564,-1.37)
const BOILER := 2.54
const CAB := -9.625
const TANK := -14.878
const WIDTH := 1.4478
const INK := Color(.018,.025,.024)
const IRON := Color(.055,.048,.044)
const SOOT := Color(.033,.031,.032)
const CHERRY := Color(.308,.037,.022)
const GREEN := Color(.024,.065,.05)
const GILT := Color(.632,.46,.217)
const LEAD := Color(.202,.169,.136)
const COPPER := Color(.459,.206,.067)
const TRIM := Color(.458,.356,.216)
const POLISHED := Color(.497,.469,.428)
const RUBBER := Color(.021,.017,.018)

var k := Craft.new(181)
var fine := Craft.new(477)
var _coarse := false


func make(parent: Node3D) -> void:
	k.steady = true
	fine.steady = true
	_coarse = k.coarse
	_frame()
	_barrel()
	_face()
	_top()
	_cab()
	_tender()
	for s: float in [1.,-1.]:
		_board(s)
		_pipes(s)
		_cylinder(s)
		_mark(parent,s)
	k.hang(parent,"Locomotive")
	fine.hang(parent,"Fittings",49.,false)


func _frame() -> void:
	k.box("enamel",Vector3(-5.409,1.265,0),Vector3(10.717,.474,1.208),INK)
	k.box("enamel",Vector3(-2.145,.813,0),Vector3(3.892,.199,1.01),IRON)
	k.box("metal",Vector3(-11.032,1.011,0),Vector3(1.138,.239,.702),IRON)
	k.box("enamel",Vector3(-.06,1.074,0),Vector3(.154,.431,2.81),CHERRY)
	k.box("enamel",Vector3(-.432,1.32,0),Vector3(.872,.068,2.664),INK)
	k.box("metal",Vector3(-.21,.438,0),Vector3(.087,.087,2.25),IRON)
	for s: float in [-1.,1.]:
		var z := .966*s
		k.turned("metal",Craft.place(.0,1.074,z,Vector3(0,0,-90)),
			[[.184,.0],[.184,.063],[.12,.068],[.094,.221],[.063,.227],[.063,.33],
			[.119,.354],[.211,.38],[.218,.403],[.174,.42],[.0,.428]],24,LEAD)
		for j in 6:
			var a := TAU*j/6.
			var v := Vector3(.061,1.074+.146*sin(a),z+.146*cos(a))
			fine.rod("metal",v,v+Vector3.RIGHT*.03,.021,POLISHED,6)
		for i in 11:
			var y := 1.238 if i%2 else .904
			fine.lump("enamel",Vector3(.014,y,s*(.156+.114*i)),Vector3(.027,.048,.048),CHERRY*1.74,7)
		k.wire("metal",[Vector3(-.247,.974,.77*s),Vector3(-.286,.591,.818*s),
			Vector3(-.318,.207,.897*s),Vector3(-.211,.097,.897*s)],.035,IRON,8)
		var hose := [Vector3(.03,1.116,.337*s),Vector3(.138,1.141,.298*s),
			Vector3(.23,.992,.332*s),Vector3(.234,.696,.416*s),
			Vector3(.16,.54,.506*s),Vector3(.051,.545,.596*s),Vector3(.019,.797,.63*s)]
		k.wire("matt",hose,.038,RUBBER,9)
		fine.rod("brassware",hose[0],hose[1],.056,COPPER)
		fine.rod("metal",hose[5],hose[6],.045,LEAD)
		k.box("enamel",Vector3(-.352,1.354,s*.79),Vector3(.662,.063,.64),IRON)
		for x: float in Motion.BOGIE:
			k.box("enamel",Vector3(x,.605,s*.564),Vector3(.36,.411,.175),INK)
		k.rod("metal",Vector3(-.52,.566,.56*s),Vector3(-3.794,.566,.56*s),.071,LEAD)
	# A curved pilot with the bars landing on both rails of its frame.
	for i in range(-6,7):
		var z := i*.195
		var toe := Vector3(.367-.278*absf(z),.153,z*.91)
		k.rod("enamel",Vector3(-.014,.86,z),toe,.026,INK)
		if absi(i)==6:
			k.rod("enamel",toe,Vector3(.367,.153,0),.033,INK)
	k.box("metal",Vector3(.036,1.077,0),Vector3(.211,.287,.265),IRON)
	k.wire("metal",[Vector3(.069,1.099,0),Vector3(.247,1.09,0),
		Vector3(.262,1.223,0),Vector3(.214,1.26,0)],.049,LEAD,8)
	fine.ring("metal",Vector3(.199,1.,0),Vector3.BACK,.126,.024,POLISHED,26)
	k.rod("metal",Vector3(.218,.875,0),Vector3(.115,.667,0),.043,LEAD,8)


func _barrel() -> void:
	var steps := 32 if _coarse else 54
	var turn := Vector3(0,0,-90)
	k.turned("enamel",Craft.place(.0,BOILER,.0,turn),
		[[.0,-8.482],[.863,-8.482],[.866,-7.459],[.849,-2.697],[.0,-2.697]],steps,INK)
	k.turned("enamel",Craft.place(.0,BOILER,.0,turn),
		[[.832,-2.795],[.909,-2.746],[.92,-2.626],[.92,-.965],[.898,-.87],[.0,-.87]],steps,SOOT)
	for x: float in [-7.674,-6.487,-5.306,-3.972,-2.991]:
		var r := .852-(x+3.)*.003
		k.turned("enamel",Craft.place(x,BOILER,.0,turn),
			[[r-.02,-.034],[r+.016,-.034],[r+.016,.035],[r-.02,.035]],steps,INK*2.14)
		fine.ring("metal",Vector3(x-.027,BOILER,0),Vector3.RIGHT,r+.016,.005,TRIM,60)
	for x: float in [-2.648,-1.012]:
		k.ring("metal",Vector3(x,BOILER,.0),Vector3.RIGHT,.92,.015,IRON*1.63,60,6)
		for i in (22 if _coarse else 36):
			var a := TAU*i/(22. if _coarse else 36.)
			fine.lump("enamel",Vector3(x+.048,BOILER+.919*sin(a),.919*cos(a)),Vector3(.04,.035,.035),IRON*1.56,6)
	# Squared shoulders of the firebox and the saddle below the smokebox.
	k.box("enamel",Vector3(-7.844,2.729,0),Vector3(1.628,1.406,1.786),INK,Vector3.ZERO,.21)
	k.box("enamel",Vector3(-7.808,1.803,0),Vector3(1.653,1.342,1.344),IRON,Vector3.ZERO,.094)
	k.box("enamel",Vector3(-1.858,1.604,.0),Vector3(1.84,.587,1.273),SOOT,Vector3.ZERO,.078)
	for s: float in [-1.,1.]:
		for x: float in [-1.124,-2.542]:
			k.rod("enamel",Vector3(x,1.453,s*.83),Vector3(x,2.153,s*.732),.073,IRON,8)


func _face() -> void:
	var turn := Vector3(0,0,-90)
	k.turned("enamel",Craft.place(-.906,BOILER,0,turn),[[.904,.0],[.868,.086],
		[.753,.097],[.727,.119],[.707,.148],[.518,.218],[.19,.252],[.0,.255]],42,SOOT*1.21)
	k.ring("metal",Vector3(-.802,BOILER,.0),Vector3.RIGHT,.741,.019,LEAD,58)
	k.ring("enamel",Vector3(-.818,BOILER,.0),Vector3.RIGHT,.818,.02,IRON,58)
	for i in 14:
		var a := TAU*(i+.5)/14.
		var radial := Vector3(.0,sin(a),cos(a))
		var v := Vector3(-.788,BOILER,0)+radial*.815
		k.rod("metal",v,v+Vector3.RIGHT*.053,.032,LEAD,8)
		fine.rod("metal",v+Vector3.RIGHT*.053,v+Vector3.RIGHT*.076,.024,POLISHED,6)
		k.rod("enamel",v,v-radial*.104+Vector3.RIGHT*.032,.024,SOOT)
	for y: float in [BOILER-.194,BOILER+.194]:
		k.box("enamel",Vector3(-.687,y,.399),Vector3(.087,.058,.755),INK*1.45,Vector3(.0,-6.3,.0))
		k.rod("metal",Vector3(-.712,y-.104,.766),Vector3(-.712,y+.104,.766),.043,LEAD,10)
		for z: float in [.139,.278,.414,.675]:
			fine.lump("metal",Vector3(-.624-z*.109,y,z),Vector3(.036,.043,.043),LEAD,7)
	k.turned("metal",Craft.place(-.67,BOILER,0,turn),
		[[.118,0],[.118,.045],[.051,.07],[.04,.196],[.0,.203]],16,LEAD)
	for a: float in [1.32,2.841]:
		var v := Vector3(-.522,BOILER,0)
		var tip := v+Vector3(.0,.364*cos(a),.364*sin(a))
		k.rod("metal",v,tip,.021,POLISHED,10)
		k.lump("metal",tip,Vector3(.057,.059,.059),LEAD,10)
	# The door is free to swing below the lamp bracket.
	k.box("enamel",Vector3(-.868,3.405,.0),Vector3(.651,.055,.496),IRON)
	k.turned("enamel",Craft.place(-1.14,3.673,0,turn),
		[[.0,.0],[.137,.02],[.243,.188],[.247,.516],[.213,.547],[.0,.547]],24,INK)
	k.turned("dull_glass",Craft.place(-.6,3.673,0,turn),[[.213,.0],[.194,.031],[.0,.069]],24)
	k.ring("brassware",Vector3(-.593,3.673,0),Vector3.RIGHT,.219,.021,GILT,36,7)
	fine.wire("metal",[Vector3(-.908,3.777,.197),Vector3(-.908,3.926,.137),
		Vector3(-.908,3.958,-.115),Vector3(-.908,3.766,-.205)],.011,LEAD)


func _top() -> void:
	k.turned("enamel",Craft.place(STACK.x,3.314,0),[[.48,.0],[.449,.107],[.322,.174],
		[.264,.238],[.243,.635],[.312,.699],[.328,.721],[.328,.775],[.252,.8008],
		[.213,.78],[.207,.169],[.0,.168]],32,SOOT)
	fine.ring("enamel",Vector3(STACK.x,4.01,0),Vector3.UP,.309,.012,IRON*1.49,42)
	k.turned("enamel",Craft.place(-4.76,3.259,0),[[.537,.0],[.449,.153],[.397,.22],
		[.397,.431],[.363,.533],[.292,.609],[.13,.68],[.0,.683]],32,INK)
	k.ring("brassware",Vector3(-4.76,3.464,0),Vector3.UP,.406,.019,TRIM,40)
	k.turned("enamel",Craft.place(-6.183,3.281,0),[[.346,.0],[.329,.089],[.309,.116],
		[.293,.311],[.31,.336],[.307,.371],[.0,.377]],25,INK*1.35)
	for z: float in [-.116,.116]:
		k.turned("brassware",Craft.place(-7.446,3.38,z),[[.109,.0],[.112,.097],[.07,.104],
			[.062,.219],[.085,.271],[.063,.318],[.03,.367],[.0,.367]],14,GILT)
	k.box("metal",Vector3(-7.446,3.717,.0),Vector3(.1,.03,.4),IRON)
	k.turned("brassware",Craft.place(WHISTLE.x,WHISTLE.y-.499,WHISTLE.z),
		[[.068,.0],[.057,.09],[.028,.099],[.028,.201],[.052,.218],[.036,.26],
		[.058,.27],[.058,.45],[.039,.489],[.0,.499]],14)
	fine.wire("metal",[WHISTLE-Vector3.UP*.29,Vector3(-8.067,3.884,-.43),
		Vector3(-8.946,3.597,-.43)],.009,LEAD,6)


func _board(s: float) -> void:
	var out := (WIDTH-.318)*s
	k.box("enamel",Vector3(-4.615,1.691,out),Vector3(7.902,.066,.627),INK)
	k.box("enamel",Vector3(-4.615,1.64,s*(WIDTH-.029)),Vector3(7.904,.134,.042),IRON)
	k.box("enamel",Vector3(-4.615,1.677,s*(WIDTH-.005)),Vector3(7.904,.027,.009),CHERRY)
	k.box("metal",Vector3(-1.034,1.501,out),Vector3(.657,.046,.507),IRON)
	for j in 19:
		var v := Vector3(-.811-.417*j,1.612,s*(WIDTH-.009))
		fine.lump("metal",v,Vector3(.039,.036,.026),LEAD,6)
	# The plate over each driving wheel remains above the largest
	# radius of the tyre, with an opening on the outboard side.
	for x: float in Motion.AXLES:
		var rows := [[],[]]
		var half := (asin((1.696-Motion.DRIVER)/(Motion.DRIVER+.082)))
		for i in 17:
			var a := lerpf(half,PI-half,i/16.)
			var dx := x+(Motion.DRIVER+.082)*cos(a)
			var y := Motion.DRIVER+(Motion.DRIVER+.082)*sin(a)
			rows[0].append(Vector3(dx,y,.758*s))
			rows[1].append(Vector3(dx,y,1.077*s))
		k.sheet("enamel",rows,INK*1.19,.033)
		k.wire("metal",rows[1],.022,TRIM,6)
	for x: float in [-3.142,-4.179,-5.157,-6.173,-7.182,-8.33]:
		k.box("metal",Vector3(x,1.563,1.153*s),Vector3(.062,.189,.532),IRON)
		k.rod("metal",Vector3(x,1.696,s*.869),Vector3(x,1.917,s*.669),.027,LEAD,7)


func _pipes(s: float) -> void:
	# As the smokebox is larger than the boiler the rail steps out
	# at the first band. Its last support is on the front plate.
	var path := [Vector3(-8.67,2.781,.994*s),Vector3(-2.861,2.781,.994*s),
		Vector3(-2.628,2.781,1.057*s),Vector3(-1.104,2.781,1.057*s),
		Vector3(-.94,2.763,1.023*s),Vector3(-.888,2.738,.831*s)]
	k.wire("metal",path,.021,POLISHED,9)
	for x: float in [-8.192,-7.096,-6.167,-5.23,-4.033,-2.932,-2.431,-1.811,-1.193]:
		var end := Vector3(x,2.781,(.994 if x< -2.82 else 1.057)*s)
		fine.rod("enamel",Vector3(x,2.747,s*.735),end,.019,IRON)
		fine.lump("brassware",end,Vector3(.064,.071,.067),TRIM,9)
	# The feed pipe and the narrower pipe from the sand box.
	k.wire("metal",[Vector3(-8.637,2.033,s*1.087),Vector3(-7.226,2.033,s*1.051),
		Vector3(-6.686,2.312,.94*s),Vector3(-4.563,2.312,.944*s),
		Vector3(-4.431,2.442,.966*s),Vector3(-4.431,2.568,.78*s)],.046,COPPER,9)
	for x: float in [-6.496,-6.328,-4.649]:
		fine.rod("brassware",Vector3(x-.022,2.312,.944*s),Vector3(x+.022,2.312,.944*s),.071,TRIM,9)
	k.wire("metal",[Vector3(-6.145,3.516,.184*s),Vector3(-6.136,3.41,.448*s),
		Vector3(-6.106,3.116,.727*s),Vector3(-6.03,2.766,.914*s),
		Vector3(-5.93,1.766,.934*s),Vector3(-5.948,1.533,.917*s)],.027,LEAD,7)
	k.wire("enamel",[Vector3(-2.064,2.236,.779*s),Vector3(-2.178,2.117,1.005*s),
		Vector3(-2.264,1.918,1.139*s),Vector3(-2.264,1.41,1.1*s)],.124,SOOT*1.262,13)
	k.ring("metal",Vector3(-2.264,1.862,1.139*s),Vector3.UP,.124,.018,LEAD,18)
	for x: float in [-5.132,-7.19,-9.475]:
		k.rod("metal",Vector3(x+.939,.779,.714*s),Vector3(x+.869,.248,.788*s),.014,LEAD,6)
		fine.box("enamel",Vector3(x+.817,.451,.916*s),Vector3(.097,.301,.092),IRON,Vector3(.0,.0,-29.))


func _cylinder(s: float) -> void:
	var z := s*Drive.PISTON
	var h := Motion.DRIVER
	var turn := Vector3(.0,.0,-90.)
	var t := Craft.place(0,h,z,turn)
	k.turned("enamel",t,[[.0,-2.916],[.125,-2.916],[.148,-2.858],[.281,-2.858],
		[.294,-2.783],[.285,-2.756],[.285,-1.866],[.3,-1.841],[.3,-1.799],
		[.271,-1.777],[.257,-1.728],[.186,-1.713],[.0,-1.713]],27,INK*1.352)
	k.turned("metal",t,[[.081,-3.047],[.096,-3.047],[.105,-2.953],
		[.172,-2.939],[.179,-2.889],[.133,-2.84]],16,LEAD)
	for x: float in [-2.829,-2.739,-1.936,-1.772]:
		k.ring("metal",Vector3(x,h,z),Vector3.RIGHT,.286,.016,LEAD,26,6)
	for i in (8 if _coarse else 14):
		var a := i*TAU/(8 if _coarse else 14)
		var at := Vector3(-1.773,h+.239*cos(a),z+.239*sin(a))
		fine.rod("metal",at,at+Vector3.RIGHT*.072,.026,POLISHED,6)
	k.box("enamel",Vector3(-2.342,1.319,z),Vector3(1.06,.522,.365),SOOT,Vector3.ZERO,.042)
	k.turned("enamel",Craft.place(.0,Motion.VALVE,1.27*s,turn),[[.0,-3.017],[.071,-3.017],
		[.112,-2.903],[.153,-2.875],[.153,-1.876],[.125,-1.822],[.0,-1.808]],20,INK*1.6)
	k.rod("metal",Vector3(-3.112,Motion.VALVE,Drive.SPINDLE*s),
		Vector3(-2.872,Motion.VALVE,Drive.SPINDLE*s),.055,LEAD,13)
	k.rod("brassware",Vector3(-1.988,.681,z),Vector3(-1.988,.539,z),.031,TRIM,9)
	k.wire("metal",[Vector3(-1.988,.556,z),Vector3(-2.,.551,1.277*s),
		Vector3(-2.071,.497,1.356*s)],.022,LEAD)
	# A slide bar above and below the crosshead. Mount the pivot
	# of the expansion link behind its slot, free of the crank.
	for n: float in [-1.,1.]:
		k.box("metal",Vector3(-3.617,h+.175*n,z),Vector3(1.548,.046,.146),POLISHED)
		k.box("enamel",Vector3(-3.617,h+.218*n,z),Vector3(1.583,.043,.142),IRON)
	k.box("metal",Vector3(-4.339,1.113,s*1.019),Vector3(.094,.933,.079),IRON)
	for y: float in [h+.178,h-.178]:
		k.box("metal",Vector3(-4.344,y,z),Vector3(.134,.094,.268),LEAD)
	k.box("enamel",Vector3(Motion.PIVOT.x,1.491,s*1.221),Vector3(.149,.394,.101),IRON)
	k.rod("metal",Vector3(Motion.PIVOT.x,Motion.PIVOT.y,s*1.18),
		Vector3(Motion.PIVOT.x,Motion.PIVOT.y,s*1.342),.059,LEAD,12)


func _cab() -> void:
	k.box("enamel",Vector3(CAB,1.64,0),Vector3(2.371,.142,2.764),INK)
	k.set_at(Craft.place(CAB,.0,.0),func() -> void:
		Rail.curved_roof(k,2.709,WIDTH,3.729,.319,INK*1.27))
	for s: float in [-1.,1.]:
		var z := 1.347*s
		k.box("enamel",Vector3(-8.684,2.681,z),Vector3(.42,2.063,.061),GREEN)
		k.box("enamel",Vector3(-9.39,2.086,z),Vector3(1.773,.769,.062),GREEN)
		k.box("enamel",Vector3(CAB,3.571,z),Vector3(2.364,.312,.072),GREEN)
		k.box("enamel",Vector3(-8.532,2.729,s*.602),Vector3(.072,2.046,1.211),INK)
		k.box("enamel",Vector3(-8.54,3.703,s*1.224),Vector3(.069,.13,.276),INK)
		k.box("metal",Vector3(CAB,3.731,WIDTH*s),Vector3(2.674,.052,.039),LEAD)
		k.box("timber",Vector3(-9.532,2.454,z),Vector3(1.623,.047,.176),Color(.553,.367,.204))
		# A double line round the painted panel and a cut-out
		# rounded down to the sill at the front of the cab.
		_outline(-10.193,-8.581,1.826,2.341,s*1.381)
		k.wire("enamel",[Vector3(-8.945,2.465,z),Vector3(-8.914,2.709,z),
			Vector3(-8.914,3.182,z),Vector3(-8.959,3.296,z),
			Vector3(-9.057,3.369,z),Vector3(-9.289,3.389,z),
			Vector3(-10.757,3.389,z)],.049,INK,8)
		for x: float in [-10.745,-10.307]:
			k.rod("brassware",Vector3(x,1.671,z),Vector3(x,3.534,z),.022,TRIM,10)
			k.box("enamel",Vector3(x,.981,z-.146*s),Vector3(.06,1.361,.08),IRON)
			for y: float in [.43,.86,1.331]:
				fine.rod("metal",Vector3(x,y,z-.176*s),Vector3(x,y,z+.027*s),.032,LEAD,8)
		for y: float in [.389,.819,1.29]:
			k.box("enamel",Vector3(-10.523,y,z-.078*s),Vector3(.51,.048,.305),SOOT)
			k.box("metal",Vector3(-10.523,y,s*(WIDTH-.024)),Vector3(.501,.039,.018),LEAD)
		fine.wire("brassware",[Vector3(-8.703,1.771,s*.669),Vector3(-8.843,1.954,s*.743),
			Vector3(-8.875,2.571,s*.76),Vector3(-8.688,2.80,s*.78)],.024,TRIM)
	# Backhead, fire door, regulator and gauge glasses.
	k.box("enamel",Vector3(-8.653,2.398,0),Vector3(.34,1.533,1.688),IRON,Vector3.ZERO,.108)
	k.turned("embers",Craft.place(-8.833,2.054,0,Vector3(0,0,90)),[[.0,.0],[.216,.0],[.0,.024]],20)
	k.ring("metal",Vector3(-8.847,2.054,0),Vector3.RIGHT,.231,.049,SOOT,26)
	for s: float in [-1.,1.]:
		k.box("enamel",Vector3(-8.88,2.058,s*.234),Vector3(.043,.427,.326),SOOT,Vector3.ZERO,.02)
		k.wire("metal",[Vector3(-8.833,2.394,s*.61),Vector3(-9.04,2.517,s*.499),
			Vector3(-9.146,2.586,s*.353)],.024,POLISHED,8)
		k.rod("metal",Vector3(-8.922,2.289,.597*s),Vector3(-8.922,2.793,.597*s),.022,LEAD)
		fine.ring("metal",Vector3(-8.953,2.582,.606*s),Vector3.RIGHT,.115,.016,CHERRY,23)
	for z: float in [-.363,.0,.363]:
		var y := 2.918-absf(z)*.325
		k.turned("brassware",Craft.place(-8.789,y,z,Vector3(0,0,90)),
			[[.0,.0],[.117,.0],[.127,.109],[.118,.135],[.0,.14]],20,TRIM)
		fine.rod("matt",Vector3(-8.923,y,z),Vector3(-8.94,y,z),.103,Color(.733,.637,.457),18)
		fine.rod("matt",Vector3(-8.946,y,z),Vector3(-8.946,y+.067,z-.043),.008,SOOT)


func _outline(a: float, b: float, low: float, high: float, z: float) -> void:
	for n in 2:
		var d := .028*n
		var r := .052
		var line := [Vector3(a+r+d,low+d,z),Vector3(b-r-d,low+d,z),Vector3(b-d,low+r+d,z),
			Vector3(b-d,high-r-d,z),Vector3(b-r-d,high-d,z),Vector3(a+r+d,high-d,z),
			Vector3(a+d,high-r-d,z),Vector3(a+d,low+r+d,z),Vector3(a+r+d,low+d,z)]
		fine.wire("enamel",line,.009 if n==0 else .005,GILT if n==0 else CHERRY)


func _tender() -> void:
	k.box("enamel",Vector3(-14.703,1.17,0),Vector3(6.324,.184,2.532),INK)
	k.box("enamel",Vector3(TANK,2.079,0),Vector3(5.748,1.71,2.678),GREEN,Vector3.ZERO,.072)
	k.box("enamel",Vector3(-17.828,1.019,0),Vector3(.14,.413,2.694),CHERRY)
	k.box("enamel",Vector3(-11.611,1.531,0),Vector3(1.777,.092,2.45),IRON)
	k.box("enamel",Vector3(-11.868,1.815,0),Vector3(.691,.613,1.424),SOOT)
	for s: float in [-1.,1.]:
		k.box("metal",Vector3(TANK,.936,1.117*s),Vector3(5.886,.314,.101),IRON)
		k.box("enamel",Vector3(TANK,2.992,1.301*s),Vector3(5.71,.316,.068),INK)
		k.box("enamel",Vector3(-14.238,3.257,1.23*s),Vector3(4.222,.223,.051),INK)
		k.box("enamel",Vector3(TANK,2.819,1.361*s),Vector3(5.726,.06,.047),IRON)
		_outline(-17.561,-12.216,1.415,2.671,1.343*s)
		k.rod("metal",Vector3(-17.86,1.019,s*.62),Vector3(-18.282,1.019,s*.62),.076,LEAD,10)
		k.rod("metal",Vector3(-18.257,1.019,s*.62),Vector3(-18.314,1.019,s*.62),.202,LEAD,16)
		for x: float in [-11.854,-11.371]:
			k.rod("metal",Vector3(x,.348,s*1.234),Vector3(x,1.579,s*1.234),.034,IRON)
			for y: float in [.456,.915,1.38]:
				fine.box("metal",Vector3(x,y,1.291*s),Vector3(.105,.137,.057),LEAD)
		for y: float in [.426,.885,1.35]:
			k.box("metal",Vector3(-11.611,y,1.248*s),Vector3(.528,.069,.308),IRON)
		for x: float in Motion.TENDER:
			k.box("enamel",Vector3(x,.661,1.088*s),Vector3(.424,.452,.189),INK)
			k.box("metal",Vector3(x,.559,1.215*s),Vector3(.28,.231,.086),LEAD)
			for j in 4:
				var half := .531-j*.061
				var y := .951-.029*j
				var z := 1.213*s
				fine.wire("metal",[Vector3(x-half,y+.064,z),Vector3(x,y,z),Vector3(x+half,y+.064,z)],.017,LEAD)
			for d: float in [-.54,.54]:
				k.rod("metal",Vector3(x+d,.913,1.21*s),Vector3(x+d,1.122,1.21*s),.033,LEAD)
		for i in (12 if _coarse else 24):
			var x := lerpf(-17.586,-12.16,i/(11. if _coarse else 23.))
			for y: float in [1.325,2.736,3.074]:
				var z := 1.34 if y<3. else 1.336
				fine.lump("enamel",Vector3(x,y,s*z),Vector3(.033,.034,.031),INK*2.3,6)
	k.box("enamel",Vector3(-17.704,2.985,.0),Vector3(.067,.327,2.652),INK)
	k.box("enamel",Vector3(-16.335,3.119,.0),Vector3(.064,.475,2.528),IRON)
	k.turned("enamel",Craft.place(-17.057,2.888,.0),[[.332,.0],[.33,.221],[.361,.227],[.327,.283],[.0,.293]],19,IRON)
	k.lump("heap",Vector3(-14.214,2.939,.0),Vector3(4.42,1.332,2.49),SOOT,17,.115)
	for i in (37 if _coarse else 89):
		var x := k.rng.randf_range(-1.89,1.87)
		var z := k.rng.randf_range(-.981,.981)
		var h := sqrt(maxf(.0,1.-pow(x/2.21,2.)-pow(z/1.245,2.)))
		var chunk := Vector3(x-14.214,2.976+h*.653,z)
		var angle := Vector3(k.rng.randf()*90.,k.rng.randf()*90.,k.rng.randf()*90.)
		fine.box("matt",chunk,Vector3(1.,.823,.916)*k.rng.randf_range(.113,.294),SOOT*k.vary(.52),angle,.026)


func _mark(parent: Node3D, side: float) -> void:
	var signboard := Rail.letters("N W R",.455,GILT,false)
	signboard.position = Vector3(TANK,2.036,1.361*side)
	signboard.rotation.y = PI if side<.0 else .0
	parent.add_child(signboard)
