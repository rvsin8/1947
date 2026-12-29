extends RefCounted
## A station annex imagined for the eastern end of the Amritsar platform.
## Three fanlights repeat the rhythm of the two street arches. High sills
## and shutters distinguish these windows from the gates Kiran can take.
const Craft := preload("res://scripts/world/detail/craft.gd")
const Fronts := preload("res://scripts/world/detail/fronts.gd")
const Rail := preload("res://scripts/world/rail/station_shapes.gd")

const SHADE := Color(0.019,0.020,0.027)
const WASH := Color(0.79,0.65,0.42)
const RED := Color(0.50,0.114,0.066)
const OIL := Color(0.043,0.088,0.091)


## Work in the wall's plane, after the old skyline's random stream is done.
## Keep the lower courses within the existing boundary at x = 15.75 m.
static func finish(k: Craft, top: float) -> void:
	k.set_at(Craft.place(15.89,0,0,Vector3(0,-90,0)),func() -> void:
		var lights := [[-3.26,0.82,2.16,0.98,0.78],[0,0.82,2.16,0.98,0.78],[3.26,0.82,2.16,0.98,0.78]]
		Rail.arcade(k,-5.17,5.19,0.0,3.21,0.128,lights,"brickwork",false)
		k.box("painted",Vector3(0,0.40,0.02),Vector3(10.38,0.85,0.082),Fronts.TEAL)
		k.box("parapet",Vector3(0,0.844,0.044),Vector3(10.44,0.092,0.104))
		for i in 3:
			_window(k,lights[i][0],i)
		for x: float in [-4.94,-1.63,1.63,4.94]:
			k.box("wall",Vector3(x,1.6,0.038),Vector3(0.32,3.2,0.13),WASH)
			k.box("parapet",Vector3(x,0.41,0.055),Vector3(0.43,0.84,0.139))
			k.box("parapet",Vector3(x,2.96,0.19),Vector3(0.37,0.14,0.38))
			k.box("parapet",Vector3(x,3.08,0.24),Vector3(0.46,0.12,0.57))
			k.rod("matt",Vector3(x,2.51,0.05),Vector3(x,3.14,0.55),0.043,OIL)
		# The underside of the projecting chajja is in shade even on the
		# small picture, where the player's shadow map ends well before it.
		k.box("matt",Vector3(0,3.128,0.29),Vector3(10.54,0.08,0.77),Fronts.BARE)
		k.box("parapet",Vector3(0,3.21,0.27),Vector3(10.66,0.11,0.85))
		k.box("brickwork",Vector3(0,top-0.22,0),Vector3(10.43,0.39,0.19))
		k.box("parapet",Vector3(0,top+0.06,0.045),Vector3(10.61,0.16,0.39))
		for x: float in [-4.95,-1.63,1.63,4.95]:
			k.box("brickwork",Vector3(x,top+0.235,-0.30),Vector3(0.426,0.405,0.75))
			k.box("parapet",Vector3(x,top+0.45,-0.30),Vector3(0.54,0.12,0.88))
	)


static func _window(k: Craft, x: float, index: int) -> void:
	# Iron spokes set into the transom. A narrow reflection on the upper
	# rim separates the fan from the dim room behind it.
	k.box("matt",Vector3(x,1.96,-0.072),Vector3(1.78,2.08,0.048),SHADE)
	k.box("parapet",Vector3(x,0.956,0.022),Vector3(2.17,0.113,0.198))
	for side: float in [-1,1]:
		k.box("matt",Vector3(x+side*0.89,1.58,0.012),Vector3(0.145,1.15,0.052),WASH)
		k.box("parapet",Vector3(x+side*0.907,2.16,0.01),Vector3(0.345,0.11,0.14))
	for n in 15:
		var a := PI*(n+0.5)/15.0
		var p := Vector3(x+0.902*cos(a),2.16+0.875*sin(a),0.021)
		k.box("matt",p,Vector3(0.176 if n!=7 else 0.23,0.19,0.066),WASH if n%3==1 else RED,Vector3(0,0,rad_to_deg(a)))
		if n%2==1:
			k.rod("matt",Vector3(x,2.15,-0.006),Vector3(x+0.817*cos(a),2.16+0.78*sin(a),-0.006),0.017,WASH)
	k.box("painted",Vector3(x,2.135,-0.005),Vector3(1.66,0.108,0.10),Fronts.BARE)
	var tint := Fronts.TEAL.lerp(Fronts.BLUE,0.41*index)
	for side: float in [-1,1]:
		var leaf := x + side*0.398
		for s: float in [-1,1]:
			k.box("painted",Vector3(leaf+s*0.341,1.55,0.008),Vector3(0.089,1.11,0.081),tint)
		for n in 8:
			var turn := 46.0 if index==1 or (index==0 and side<0) else 18.0
			if index==2 and n==4 and side==1:
				turn = 6.0
			k.box("painted",Vector3(leaf,1.069+0.133*n,0.003),Vector3(0.622,0.122,0.032),tint,Vector3(turn,0,0))
