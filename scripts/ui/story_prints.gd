extends "res://scripts/ui/sketch.gd"
## Monotypes on the left of the notes, in the inks the two printers use.
## The same plate is struck at the same angle each time the page opens.
const Lettering := preload("res://scripts/core/lettering.gd")
const BLUE := Color("285268")
const TEAL := Color("276663")
const SIENNA := Color("a1432e")
const HONEY := Color("d8984f")
const FIBRE := Color("f1dfbc")


func print_on(index: int, size: Vector2, base: float) -> void:
	var left := size.x*.307
	var scale := minf((left-40.)/310.,(base-117.)/370.)
	var center := Vector2(left*.5+4.,size.y*.401)
	var axes := Transform2D(.0,Vector2(scale,scale),.0,center)
	line(left,36.,left,base-28.,1.48,Color(OXIDE,.52))
	line(37.,base,size.x-37.,base,1.36,Color(LEAD,.5))
	for y in [64.,size.y*.81]:
		var x := left*.5+4.
		line(x-62.,y,x-14.,y,1.3,Color(OXIDE,.72))
		line(x+14.,y,x+62.,y,1.3,Color(OXIDE,.72))
		for s in [-1.,1.]:
			line(x-6.,y,x,y+6.*s,2.,OXIDE)
			line(x+6.,y,x,y+6.*s,2.,OXIDE)
	page.draw_set_transform_matrix(axes)
	match index:
		0: _tea()
		1: _news()
		2: _wireless()
		3: _clock()
		4: _shutter()
		5: _bundle()
		6: _key()
		7: _measure()
	page.draw_set_transform_matrix(Transform2D.IDENTITY)


func _ink(dots: PackedVector2Array, wash: Color, edge := LEAD, size := 2.0) -> void:
	page.draw_colored_polygon(dots,wash)
	dots.append(dots[0])
	stroke(dots,size,edge)


func _cut(x: float,y: float,w: float,h: float,c: Color,edge := LEAD) -> void:
	_ink([Vector2(x,y),Vector2(x+w,y),Vector2(x+w,y+h),Vector2(x,y+h)],c,edge)


func _oval(c: Vector2, w: float, h: float, pigment: Color, edge := LEAD, weight := 2.0) -> void:
	var contour := PackedVector2Array()
	for i in 52:
		var theta := TAU*i/52.
		contour.append(c+Vector2(w*cos(theta),h*sin(theta)))
	_ink(contour,pigment,edge,weight)


func _shadow(x: float,y: float,w: float) -> void:
	for i in 21:
		var z := (i-10.)*.1
		var r := w*sqrt(1.-z*z)
		var l := x-z*27.
		line(l-r,y+z*16.,l+r,y+z*16.,1.33,Color(LEAD,.28))


func _tea() -> void:
	_shadow(6.,107.,107.)
	# Brass inside the rim. The level sits a little below it.
	_ink([Vector2(-84.,-46.),Vector2(82.,-46.),Vector2(57.,100.),Vector2(28.,108.),
		Vector2(-32.,106.),Vector2(-60.,100.)],HONEY)
	_ink([Vector2(-83.,-34.),Vector2(-41.,-15.),Vector2(-26.,105.),Vector2(-59.,97.)],SHADE,Color(LEAD,.6))
	_ink([Vector2(44.,-24.),Vector2(65.,-32.),Vector2(41.,99.),Vector2(29.,104.)],FIBRE,Color(HONEY,.7))
	for k in 9:
		line(-76.+k*3.,-34.,-56.+k*2.7,96.,1.42,Color(LEAD,.59))
	for h: float in [-17.,-12.,14.,69.,81.,94.]:
		arc(-1.,h,78.-(h+17.)*.17,14.,2.,LEAD,.0,PI)
	_oval(Vector2(-1.,-45.),84.,27.,FIBRE)
	_oval(Vector2(-1.,-44.),76.,22.,SHADE)
	_oval(Vector2(-1.,-38.),72.,15.,SIENNA,OXIDE)
	arc(-9.,-37.,56.,10.,2.,FIBRE,.46,1.3)
	line(19.,-40.,84.,-137.,9.,LEAD)
	line(21.,-44.,84.,-138.,3.,FIBRE)
	_oval(Vector2(84.,-138.),6.,7.,HONEY)
	for i in 24:
		var a := i/23.
		var x := -28.+sin(a*6.4)*12.
		line(x,-82.-a*63.,x+4.,-85.-a*63.,2.,Color(TEAL,.45*(1.-a)))


func _news() -> void:
	_shadow(-4.,119.,123.)
	_ink([Vector2(-138.,-72.),Vector2(40.,-123.),Vector2(98.,86.),Vector2(-73.,135.)],BLUE)
	for i in 22:
		var x := -119.+2.48*i
		var y := -57.+8.05*i
		line(x,y,x+83.,y-24.,1.48,Color(FIBRE,.66))
	_ink([Vector2(-54.,-136.),Vector2(133.,-105.),Vector2(91.,126.),Vector2(-100.,88.)],FIBRE)
	for i in 3:
		line(-40.,-119.+i*4.,113.,-93.+i*4.,1.5,SIENNA)
	# Tiny columns stay in the realm of texture. No borrowed masthead.
	for i in 5:
		var x := -43.+29.128*i
		var y := -97.+4.8*i
		line(x,y,x-3.,y+19.,4.5,LEAD)
		line(x+8.,y+2.,x+5.,y+21.,8.,LEAD)
		line(x+21.,y+4.,x+18.,y+22.,3.,LEAD)
	line(-54.,-68.,102.,-40.,2.,LEAD)
	_ink([Vector2(-56.,-56.),Vector2(27.,-41.),Vector2(13.,27.),Vector2(-68.,11.)],TEAL)
	for i in 7:
		line(-56.+i*10.,-2.+i*2.,-46.+i*9.,-22.+i*1.9,1.3,HONEY)
	arc(-12.,-29.,11.,10.,1.37,FIBRE)
	for i in 3:
		for j in 21:
			if i<2 and j<12:
				continue
			var x := -54.+52.*i-1.256*j
			var y := -56.+9.1*i+6.42*j
			var span := pen.randf_range(26.,45.)
			line(x,y,x+span,y+span*.176,1.96,Color(LEAD,.72))
	_ink([Vector2(-74.,128.),Vector2(103.,-46.),Vector2(110.,-37.),Vector2(-65.,139.),Vector2(-92.,152.)],SIENNA)
	line(-67.,130.,104.,-39.,1.7,HONEY)
	line(-78.,134.,-69.,140.,5.4,FIBRE)
	line(-84.,144.,-92.,151.,3.88,LEAD)


func _wireless() -> void:
	_shadow(1.,97.,128.)
	_ink([Vector2(-137.,-84.),Vector2(-113.,-102.),Vector2(118.,-109.),Vector2(137.,-91.),
		Vector2(136.,75.),Vector2(-135.,82.)],SHADE)
	_cut(-136.,-87.,270.,177.,SIENNA)
	_cut(-124.,-75.,247.,153.,HONEY)
	_cut(-116.,-66.,231.,86.,BLUE)
	for y in 22:
		line(-113.,y*3.7-63.,111.,y*3.7-63.,1.43,Color(FIBRE,.43))
	for x in 45:
		line(-112.+x*5.056,-64.,-112.+x*5.056,18.,1.13,Color(HONEY,.38))
	for x in 3:
		_cut(x*62.-67.,-72.,8.,96.,SIENNA)
	_cut(-66.,32.,132.,37.,BLUE)
	for i in 27:
		var x := -59.+4.51*i
		line(x,38.,x,47.+float(i%5==0)*8.,1.5,FIBRE)
	line(19.,37.,19.,67.,3.6,HONEY)
	line(-58.,60.,56.,60.,1.24,HONEY)
	for s: float in [-1.,1.]:
		var x := s*92.
		_oval(Vector2(x,54.),17.,17.,LEAD)
		_oval(Vector2(x-2.,50.),16.,16.,SHADE)
		arc(x-2.,50.,10.,10.,1.4,FIBRE)
		line(x-3.,47.,x-7.,39.,3.,FIBRE)
		_cut(x-11.,91.,22.,8.,LEAD)
	for i in 6:
		line(-102.+i*4.,-104.,100.,-111.+i*2.7,.82,Color(FIBRE,.3))


func _clock() -> void:
	var centre := Vector2(0.,-14.)
	_oval(centre+Vector2(-5.,11.),125.,125.,SHADE)
	_oval(centre,125.,125.,TEAL)
	_oval(centre,113.,113.,FIBRE)
	arc(centre.x,centre.y,108.,108.,1.65,OXIDE)
	for i in 60:
		var major := i%5==0
		var ray := Vector2.UP.rotated(i*PI/30.)
		stroke([centre+ray*(87. if major else 99.),centre+ray*104.],4.37 if major else 1.64)
		if major:
			var at := centre+ray*68.+Vector2(-23.,9.)
			page.draw_string(Lettering.serif(640,0),at,str(i/5 if i else 12),HORIZONTAL_ALIGNMENT_CENTER,46.,27,LEAD)
	# At the beginning of the morning the whole hour is still ahead.
	stroke([centre+Vector2(0.,13.),centre,centre+Vector2.UP*84.],4.8,LEAD)
	stroke([centre,centre+Vector2.UP.rotated(7.*PI/6.)*51.],8.1,LEAD)
	_oval(centre,7.,7.,SIENNA)
	arc(1.,-11.,116.,116.,2.9,Color(HONEY,.5),3.8,5.2)
	for n in 13:
		arc(-5.,-11.+.44*n,123.,123.,1.3,Color(LEAD,.39),.64,2.49)


func _shutter() -> void:
	# A sliver of daylight below the louvres. This is a motif, not a carriage plan.
	_shadow(2.,124.,120.)
	_cut(-129.,-128.,258.,242.,TEAL)
	_cut(-114.,-115.,228.,214.,SHADE)
	_cut(-105.,-107.,210.,195.,LEAD)
	for i in 11:
		var y := -103.+14.5*i
		_cut(-101.,y,202.,12.,SIENNA)
		line(-99.,y+1.,98.,y+1.,1.8,HONEY)
		line(-81.,y+6.,pen.randf_range(6.,87.),y+6.,1.2,Color(HONEY,.43))
	_cut(-103.,56.,206.,15.,SIENNA)
	_cut(-26.,52.,52.,10.,HONEY)
	_cut(-101.,75.,202.,11.,FIBRE)
	for s: float in [-1.,1.]:
		for y: float in [-120.,92.]:
			_oval(Vector2(s*120.,y),4.,4.,HONEY)
	_cut(-135.,104.,270.,13.,HONEY)


func _bundle() -> void:
	_shadow(-2.,100.,122.)
	# Two ends of a checked cloth, pulled tight above the bundle.
	_ink([Vector2(-127.,62.),Vector2(-119.,-6.),Vector2(-85.,-42.),
			Vector2(7.,-76.),Vector2(111.,-23.),Vector2(135.,45.),
			Vector2(115.,87.),Vector2(-70.,103.)],SIENNA)
	for i in 7:
		var x := -85.+28.*i
		line(.41*x,-47.+absf(x)*.22,x,90.-x*.08,4.,HONEY)
		line(.41*x+5.,-47.+absf(x)*.22,x+5.,90.-x*.08,1.2,FIBRE)
	for i in 7:
		var y := 9.+11.*i
		line(-108.,y+8.,113.,y-8.,2.3,Color(FIBRE,.71))
	_ink([Vector2(-104.,-33.),Vector2(-9.,-65.),Vector2(34.,-42.),
			Vector2(-52.,30.),Vector2(-111.,-6.)],BLUE)
	for i in 7:
		line(-93.+8.*i,-26.+5.*i,-16.+6.*i,-54.+2.*i,1.4,Color(FIBRE,.64))
	_ink([Vector2(-8.,-55.),Vector2(-70.,-88.),Vector2(-74.,-133.),
			Vector2(-20.,-115.),Vector2(7.,-71.)],HONEY)
	_ink([Vector2(8.,-56.),Vector2(23.,-109.),Vector2(90.,-132.),
			Vector2(61.,-82.)],TEAL)
	line(6.,-61.,73.,-114.,2.4,FIBRE)
	line(-4.,-63.,-59.,-116.,2.4,SIENNA)
	_oval(Vector2(3.,-61.),27.,18.,SIENNA)
	arc(9.,-60.,17.,19.,3.,HONEY,1.79,4.58)


func _key() -> void:
	_shadow(-22.,126.,85.)
	# The string has worn to two ends of unequal length.
	var at := Vector2(47.,-83.)
	for k in 2:
		var ends := PackedVector2Array()
		for i in 41:
			var u := i/40.
			ends.append(Vector2(47.+(1.-u)*(-140.+k*58.),-125.-u*2.+sin(u*7.1)*14.+k*4.))
		stroke(ends,3.8,SIENNA)
		arc(47.-k*4.,-130.,8.,18.,2.3,SIENNA)
	var shaft := Vector2(-.54,.842)
	var side := shaft.orthogonal()
	_oval(at,48.,48.,HONEY)
	_oval(at,32.,32.,FIBRE)
	for i in 10:
		arc(at.x,at.y,34.+i,34.+i,.98,Color(SHADE,.63),-.6,.87)
	_shaft(at,shaft,side,37.,220.,10.,HONEY)
	_shaft(at,shaft,side,53.,73.,20.,SHADE)
	_shaft(at,shaft,side,81.,88.,17.,TEAL)
	_shaft(at,shaft,side,156.,165.,14.,TEAL)
	var tooth := at+shaft*184.
	var edge := PackedVector2Array()
	for q: Vector2 in [Vector2(-16.,9.), Vector2(23.,9.),Vector2(23.,48.),Vector2(13.,48.),
			Vector2(13.,31.),Vector2(3.,31.),Vector2(3.,42.),Vector2(-5.,42.),
			Vector2(-5.,27.),Vector2(-11.,27.),Vector2(-11.,49.),Vector2(-16.,49.)]:
		edge.append(tooth+q.x*shaft+q.y*side)
	_ink(edge,HONEY)
	stroke([at+shaft*89.-side*6.,at+shaft*147.-side*6.],3.45,FIBRE)


func _shaft(at: Vector2,d: Vector2,side: Vector2,a: float,b: float,w: float,c: Color) -> void:
	_ink([at+d*a-side*w,at+d*b-side*w,at+d*b+side*w,at+d*a+side*w],c)


func _measure() -> void:
	_shadow(-1.,135.,76.)
	_cut(-69.,-143.,124.,278.,SHADE)
	_cut(-56.,-142.,110.,278.,HONEY)
	_cut(54.,-140.,21.,275.,TEAL)
	for i in 14:
		var x := -48.+7.*i
		var wood := PackedVector2Array()
		for n in 28:
			wood.append(Vector2(x+2.*sin(n*.288+i*.64)+sin(n*1.2+i),-140.+10.*n))
		stroke(wood,1.37,Color(SHADE,.57))
	for i in 21:
		line(-56.,131.-13.*i,-48.+6.*float(i%5==0),131.-13.*i,1.63,LEAD)
	for i in 4:
		var h := [64.,3.,-45.,-86.][i] as float
		line(-21.,h,69.,h-8.,3.8,LEAD)
		line(-20.,h+3.,65.,h-6.,2.5,FIBRE)
		var mark := [1,2,3,2][i] as int
		for j in mark:
			line(3.+j*8.,h-24.,8.+j*8.,h-8.,3.2,SIENNA)
	var end := PackedVector2Array()
	for i in 62:
		var t := i/61.
		end.append(Vector2(95.-13.*sin(t*9.)+28.*sin(t*3.3),-107.+238.*t))
	stroke(end,4.4,BLUE)
	arc(96.,-106.,8.,6.,3.,BLUE)
	line(96.,-106.,50.,-93.,3.13,BLUE)
