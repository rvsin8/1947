extends MeshInstance3D
## Folded lengthwise. Devki has folded each loose end back on itself
## twice more. Bimla catches the centre fold and tosses one end over
## her shoulder. The embroidered face and every tassel travel with it.
const Craft := preload("res://scripts/world/detail/craft.gd")
const Looks := preload("res://scripts/world/detail/looks.gd")
const WOOL := Color(.78,.175,.033)
const GOLD := Color(.858,.572,.157)
const ROWS := 60
const ACROSS := 16
const POSES := ["Open","Fall","Swing","Catch","Settle"]
const AT := [7.84,8.77,9.55,10.27,10.98,11.86]
const SHOULDER := Vector3(-.208,1.482,.060)
const OPEN := 1
const FALL := 2
const SWING := 3
const CATCH := 4
const SETTLE := 5
var _last := -1.


func _init() -> void:
	name = "ForTheEvening"
	var made := ArrayMesh.new()
	made.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var closed := _cut(0)
	var poses: Array[Array] = []
	for i in POSES.size():
		made.add_blend_shape(POSES[i])
		poses.append(_cut(i+1))
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,closed,poses)
	made.surface_set_material(0,Looks.of("phulkari!"))
	mesh = made
	custom_aabb = AABB(Vector3(-.46,-.97,-.79),Vector3(.92,1.31,1.62))


## The number of stitches and the coordinates of each stitch are the
## same in all six poses. Only the geometry, normals and tangents move.
func _cut(pose: int) -> Array:
	var k := Craft.new(183)
	var rows := []
	for i in ROWS+1:
		var line := []
		for j in ACROSS+1:
			line.append(point(pose,j*2./ACROSS-1.,i*2./ROWS-1.))
		rows.append(line)
	k.sheet("wool",rows,WOOL,.0026)
	for end: float in [-1.,1.]:
		for j in 15:
			var u := (j-7.)/7.44
			var base := point(pose,u,end)
			var fall := Vector3(.012*sin(j*3.),-.065+.017*cos(j),.008*end)
			if pose==0:
				fall = Vector3(.008*sin(j),-.047+.016*cos(j),.046+.014*end)
			elif pose==OPEN:
				fall.z += .048
			elif pose==SWING:
				fall.z -= .044
			var a := base+fall*.43+Vector3(.002,-.002,.007)
			var b := base+fall*.76
			k.pole("wool",[base,a,b,base+fall],[.0036,.003,.0078,.0041],6,GOLD if j%3==1 else WOOL)
	var bag := k._bag("wool")
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = bag.points
	data[Mesh.ARRAY_NORMAL] = bag.normals
	data[Mesh.ARRAY_TANGENT] = bag.tangents
	if pose==0:
		var width := ACROSS+1
		for i in 2*(ROWS+1)*width:
			var row := (i/width)%(ROWS+1)
			bag.uvs[i] = Vector2(.377*(i%width)/ACROSS,1.618*row/ROWS)
		data[Mesh.ARRAY_COLOR] = bag.colors
		data[Mesh.ARRAY_TEX_UV] = bag.uvs
		data[Mesh.ARRAY_INDEX] = bag.indices
	return data


## The origin is the pinch at the centre of the fold. Negative v is
## the end that will be cast behind her. Distances are in metres.
static func point(pose: int, u: float, v: float) -> Vector3:
	var d := absf(v)
	var side := signf(v)
	var wave := .008*sin(14.*u+1.8*v)+.005*cos(8.*u-3.*v)
	var height := .043*u*u
	var edge := smoothstep(.03,.98,d)
	if pose==0:
		var rise := smoothstep(.0,.055,d)+2.*smoothstep(.291,.373,d)+2.*smoothstep(.616,.707,d)
		var along := .266*(1.-absf(fposmod(d*3.,2.)-1.))
		return Vector3(u*(.186+.002*sin(v*3.)),-side*.011*rise+wave*.45-height*.32,along+.007*cos(4.*u-6.*v))
	if pose==OPEN:
		var bend := .148*sin(PI*d)+.1*sin(3.*PI*d)
		return Vector3(u*(.132+.051*edge),-.558*d-.058*sin(3.*PI*d)-height,
				bend+side*.055*smoothstep(0.,.2,d)+wave)
	if pose==FALL:
		return Vector3(u*(.102+.075*edge)-.02*d,-.771*d-height,
				(.076+.035*sin(d*8.))*smoothstep(.0,.65,d)+wave+side*(.029+.018*edge)*smoothstep(0.,.14,d))
	if pose==SWING:
		# The free end trails the wrist as it goes over her shoulder.
		var travel := .87*d+.13*smoothstep(0.,.4,d)
		var z := .211*sin(travel*1.9) if v>=0. else -.717*travel
		var y := -.743*d if v>=0. else -.199*d+.064*sin(d*PI)
		return Vector3(u*(.097+.06*edge)-.072*d,y-height+.039*u,z+wave)
	# Follow the shoulder, then the outside of the dupatta. Let the
	# far edge settle later. The loose end should clear the elbow.
	var rounding := smoothstep(.0,.37,d)
	var shoulders := .068*u-.022*u*u
	var drop := .738*pow(d,1.35)
	var width := .094+.034*edge
	var x := u*width-.049*edge
	var y := shoulders*(1.-.78*rounding)-drop-.014*edge*sin(4.*u+v)
	var z := .0
	if v>=.0:
		z = .192*rounding+.121*d + .021*u + wave
	else:
		z = -.196*rounding-.073*d - .022*u + wave
	if pose==CATCH:
		z -= .213*edge if v<0. else -.064*edge
		x -= .042*edge
		y += .047*edge
	return Vector3(x,y,z)


func show_at(seconds: float) -> void:
	var at := clampf(seconds,AT.front(),AT.back())
	if at==_last:
		return
	_last = at
	for i in POSES.size():
		var t := smoothstep(AT[i],AT[i+1],at)
		if i+2<AT.size():
			t -= smoothstep(AT[i+1],AT[i+2],at)
		set_blend_shape_value(i,t)
