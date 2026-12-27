extends RefCounted
## Kiran and her sister have a pencil between them. Stroke positions in
## the book are stable across visits, resolutions and pause.
const LEAD := Color("333d52")
const OXIDE := Color("9b3a2a")
const WASH := Color("516071")
const SHADE := Color("80614b")
var page: Control
var pen := RandomNumberGenerator.new()


func _init(sheet: Control, seed_value: int) -> void:
	page = sheet
	pen.seed = seed_value


## Two passes of a soft pencil, the second a little lighter. A broken line
## on a second pass leaves the paper showing through.
func stroke(vertices: PackedVector2Array, weight := 2.25, ink := LEAD) -> void:
	if vertices.size() < 2:
		return
	var out := PackedVector2Array()
	out.append(vertices[0])
	for i in range(1, vertices.size()):
		var segments := ceili(vertices[i-1].distance_to(vertices[i])/7.5)
		for k in segments:
			var p := vertices[i-1].lerp(vertices[i],(k+1.0)/segments)
			out.append(p + _shift(0.68))
	if out.size() < 2:
		return
	page.draw_polyline(out, Color(ink, ink.a*0.83), weight, true)
	for i in out.size():
		out[i] += _shift(1.64)
	page.draw_polyline(out, Color(ink, ink.a*0.37), weight*0.64, true)


func _shift(amount: float) -> Vector2:
	return Vector2(pen.randf_range(-amount,amount),pen.randf_range(-amount,amount))


func line(ax: float, ay: float, bx: float, by: float, width := 2.25, ink := LEAD) -> void:
	stroke([Vector2(ax,ay), Vector2(bx,by)],width,ink)


func arc(x: float, y: float, rx: float, ry: float, width := 2.0, ink := LEAD, start := 0.0, end := TAU) -> void:
	var out := PackedVector2Array()
	for i in 49:
		var theta := lerpf(start,end,i/48.0)
		out.append(Vector2(x+rx*cos(theta), y+ry*sin(theta)))
	stroke(out,width,ink)


func cups(n: int) -> void:
	for i in 3:
		var x := 38.0+i*85.0
		var y := 60.0-5.0*i
		stroke([Vector2(x-30,y),Vector2(x-21,y+73), Vector2(x+17,y+73),Vector2(x+31,y)],2.9)
		for j in 9:
			line(x-29+j*0.86,y+6,x-21+j*0.62,y+70,1.2,Color(SHADE,0.42))
		arc(x,y,30,6,2.4)
		for j in i+1:
			arc(x,y+8+5*j,29.2-0.6*j,6,1.34,OXIDE,0.07,3.13)
		arc(x-2,y+73,19,3,1.9,LEAD,0.03,3.1)
	for i in n:
		var x := 122+(i-(n-1)*0.5)*17
		line(x,32,x+(i-(n-1)*0.5)*9,11,3.4,OXIDE)


func bicycle() -> void:
	for x: int in [59,211]:
		for i in 12:
			line(x,112,x+43*cos(i*PI/6),112+42*sin(i*PI/6),1.2,Color(WASH,0.67))
		arc(x,112,44,43,3.6)
		arc(x,112,39,40,1.20)
		arc(x,112,49,48,1.99,LEAD,3.22,5.96)
		arc(x,112,3.5,3.3,2.4)
	stroke([Vector2(59,112),Vector2(103,49),Vector2(126,114),Vector2(59,112)],3.0)
	stroke([Vector2(103,49),Vector2(179,43),Vector2(125,113)],3.2)
	stroke([Vector2(211,112),Vector2(172,26),Vector2(191,13),Vector2(209,18)],3.0)
	stroke([Vector2(13,56),Vector2(85,56),Vector2(59,112)],2.4)
	line(37,56,59,113,2.2)
	line(104,50,99,30,3.2)
	line(86,29,118,29,7.0)
	arc(126,114,14,13,2.1,OXIDE)
	line(126,114,132,135)
	line(123,134,146,136,3.4)
	for i in 4:
		line(15+i*12,162+i*2,245-i*21,162+i*2,1.6,Color(SHADE,0.29))


func plait() -> void:
	# Braid. It ends abruptly above the bow. The mango is in payment.
	stroke([Vector2(19,16),Vector2(44,32),Vector2(66,17),Vector2(40,2)],2)
	for i in 8:
		var x := 45.0+i*13
		var y := 29.0+i*10.5
		var s := 1.0 if i%2==0 else -1.0
		for n in 5:
			var off := Vector2(0.81,-1.0)*(2.15*n-4.3)
			var side := Vector2(s*16.0,-s*19.0)
			var turn := Vector2(x,y)+off
			stroke([turn-Vector2(17,9),turn+side,turn+Vector2(13,9)],1.65)
	stroke([Vector2(144,109),Vector2(114,138),Vector2(118,161),Vector2(147,115),Vector2(182,99),Vector2(169,80),Vector2(144,109)],3.4,OXIDE)
	for i in 6:
		line(142.0+i*1.8,110,151+i*4,141.0+i*2,2.6)
	stroke([Vector2(229,49),Vector2(245,44),Vector2(264,59),Vector2(267,91),Vector2(257,127),Vector2(239,146),Vector2(207,155),Vector2(195,153),Vector2(205,128),Vector2(201,88),Vector2(209,63),Vector2(229,49)],2.7,OXIDE)
	stroke([Vector2(229,50),Vector2(212,31),Vector2(232,14)],3.0)
	stroke([Vector2(216,34),Vector2(246,23),Vector2(272,37),Vector2(240,38),Vector2(216,34)],2.7)
	for i in 5:
		line(209+i*2,88-i*3,215+i*3,130-i*6,1.7,Color(OXIDE,0.5))


func shoulders() -> void:
	# The two heads nearly touch the sky. His arms reach for her ankles.
	arc(130,32,21,22,2.7)
	stroke([Vector2(107,27),Vector2(127,10),Vector2(149,24),Vector2(163,15),Vector2(171,47)],3.6)
	line(108,26,103,54,4.4)
	line(127,54,125,69)
	stroke([Vector2(111,94),Vector2(118,64),Vector2(138,64),Vector2(153,98)],2.6,OXIDE)
	stroke([Vector2(118,64),Vector2(87,47),Vector2(72,24)],2.7)
	stroke([Vector2(138,64),Vector2(172,50),Vector2(192,24)],2.7)
	arc(122,28,1.8,2.4)
	arc(138,30,1.8,2.4)
	arc(130,36,7,6,1.8,LEAD,0.24,2.97)
	arc(133,119,26,25)
	arc(133,105,32,19,3.4)
	for i in 4:
		line(108+i*3,100-i*3,153+i*2,121-i*5)
	stroke([Vector2(111,120),Vector2(136,155),Vector2(154,122)],3)
	stroke([Vector2(102,177),Vector2(104,131),Vector2(85,165),Vector2(76,134)],3.6)
	stroke([Vector2(161,177),Vector2(160,132),Vector2(180,161),Vector2(192,129)],3.6)
	stroke([Vector2(110,92),Vector2(88,100),Vector2(78,137),Vector2(63,134)],3.3,OXIDE)
	stroke([Vector2(149,93),Vector2(176,103),Vector2(190,132),Vector2(202,127)],3.3,OXIDE)
	arc(122,125,2.1,2.0)
	arc(143,125,2.1,2.0)
	arc(133,133,9,3.5,2.4,LEAD,3.27,6.14)
	for i in 3:
		arc(25,32+i*11,20,9,1.8,Color(WASH,0.58),2.91,6.03)
		arc(237,56+i*11,17,8,1.8,Color(WASH,0.58),3.16,6.21)


func ring(centre: Vector2, radius: float, opacity := 0.30) -> void:
	for i in 7:
		var start := pen.randf_range(0,TAU)
		var r := radius+pen.randf_range(-2.5,1.9)
		var color := Color("995524",opacity*pen.randf_range(0.07,0.38))
		arc(centre.x,centre.y,r,r*0.94,pen.randf_range(0.7,4.7),color,start,start+pen.randf_range(2.2,6.12))
	for i in 9:
		var point := centre+Vector2.from_angle(pen.randf_range(0,TAU))*radius*pen.randf_range(0.87,1.24)
		page.draw_circle(point,pen.randf_range(0.78,2.21),Color("995524",opacity*0.45),true,-1.0,true)
