extends Node3D
## Behind the counter she rolls up her sleeves. Reuse the authored head,
## neck, braid, salwar and feet. The joined hands of the walking pose
## give way to a fitted kameez and two arms which can reach independently.
## The imported mesh and every other instance are left intact.
const Craft := preload("res://scripts/world/detail/craft.gd")
const SKIN := Color(0.35,0.134,0.073)
const NAIL := Color(0.53,0.253,0.165)
const DYE := Color(0.66,0.87,1.14)
const BORDER := Color(0.022,0.116,0.109)
const THREAD := Color(0.76,0.56,0.29)
const UPPER := 0.189
const LOWER := 0.163
const APEX := Vector3(0,0.875,0.019)
const REST := Vector3(0.0,0.552,0.14)

var upper: Array[Node3D] = []
var fore: Array[Node3D] = []
var hands: Array[Node3D] = []
var socket := Vector3.ZERO
var elapsed := 0.0
var contact := 0.0
var knocks := 0.0
var peak_stretch := 0.0


func fit(original: Node3D) -> bool:
	var body := original.find_child("girl_up",true,false) as MeshInstance3D
	if body == null:
		for part: MeshInstance3D in original.find_children("*","MeshInstance3D",true,false):
			if part.mesh.get_surface_count() == 6:
				body = part
				break
	if body == null or not _open_hands(body):
		return false
	name = "AtTheCounter"
	original.add_child(self)
	_tunic()
	for i in 2:
		upper.append(_arm(true,i))
		fore.append(_arm(false,i))
		hands.append(_hand(i))
	_pose()
	return true


func _open_hands(body: MeshInstance3D) -> bool:
	var source := body.mesh
	var parts := ArrayMesh.new()
	var dressed: Array[Material] = []
	var cut := false
	var changed := false
	for i in source.get_surface_count():
		var mat := source.surface_get_material(i)
		if mat is BaseMaterial3D and mat.resource_name=="dots":
			changed = true
			continue
		var arrays := source.surface_get_arrays(i)
		if mat is BaseMaterial3D and mat.resource_name=="skin":
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var faces: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var kept := PackedInt32Array()
			for j in range(0,faces.size(),3):
				var h := verts[faces[j]].y
				if h>0.35 and h<0.81:
					cut = true
					continue
				kept.push_back(faces[j])
				kept.push_back(faces[j+1])
				kept.push_back(faces[j+2])
			arrays[Mesh.ARRAY_INDEX] = kept
		dressed.append(body.get_active_material(i))
		parts.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		parts.surface_set_material(dressed.size()-1,mat)
	if not (cut and changed):
		return false
	body.mesh = parts
	for i in dressed.size():
		body.set_surface_override_material(i,dressed[i])
	return true


## Sections are height, half-width, depth to front and depth to back,
## all in millimetres. The neck is narrower than the collar.
func _tunic() -> void:
	var k := Craft.new(7468)
	k.steady = true
	k.pole("palm",[Vector3(0,0.886,0.03),Vector3(0,0.925,0.029),Vector3(0,0.957,0.028)],
			[0.047,0.043,0.04],28,SKIN*0.85)
	var rows := []
	for section: Array in [[937,50,78,21],[930,60,85,25],[919,83,98,31],[901,119,112,45],
			[881,127,119,50],[852,122,122,59],[817,116,127,65],[789,109,121,62],
			[748,101,118,59],[683,101,115,64],[653,104,119,68],[641,110,123,70],
			[617,109,122,74],[570,133,143,85],[522,154,160,93],[412,160,172,102],
			[338,171,179,105],[329,172,181,105],[316,175,185,112]]:
		var loop := []
		var level: float = section[0]*0.001
		for n in 57:
			var a := TAU*(n/56.0+0.5)
			var tuck := 0.0033*cos(9.0*a+0.31)+0.002*sin(5.0*a+level*8.0)+0.0026*sin(14.0*a-3.7*level)
			var folds := (0.51+smoothstep(0.0,0.55,0.9-level))*tuck
			var x: float = sin(a)*(section[1]*0.001+folds)
			var y: float = level + folds*0.512
			var z: float = lerpf(-section[3],section[2],0.5+0.5*cos(a))*0.001+cos(a)*folds
			loop.append(Vector3(x,y,z))
		rows.append(loop)
	k.sheet("dotted",rows,DYE,0.002)
	for idx in [0,1,16,17]:
		k.wire("cloth",rows[idx],0.003 if idx%2 else 0.0019,BORDER if idx%2 else THREAD)
	var line := []
	for i in 9:
		line.append(rows[i][28]+Vector3.BACK*0.0035)
	k.wire("cloth",line,0.0058,BORDER)
	for i in [2,4,6,8]:
		k.lump("matt",line[i]+Vector3.BACK*0.004,Vector3(0.008,0.008,0.004),THREAD,10)
	k.hang(self,"Kameez")


func _arm(first: bool,id: int) -> Node3D:
	var k := Craft.new(314+id)
	k.steady = true
	var path := []
	var radii := []
	var sections := [[-0.045,0.008],[-0.036,0.033],[-0.021,0.046],[0,0.05],
				[0.046,0.043],[0.105,0.040],[0.139,0.041],[0.147,0.042],
				[0.156,0.037],[0.176,0.039],[0.189,0.040],[0.207,0.029],[0.222,0.012]]
	if not first:
		sections = [[-0.031,0.011],[-0.013,0.031],[0.012,0.04],[0.039,0.037],
				[0.057,0.039],[0.064,0.033],[0.073,0.037],[0.081,0.035],[0.095,0.037],[0.103,0.033],[0.105,0.026]]
	for r: Array in sections:
		path.append(Vector3.BACK*r[0])
		radii.append(r[1])
	k.pole("dotted",path,radii,22,DYE)
	if not first:
		k.pole("palm",[Vector3.BACK*0.081,Vector3.BACK*0.128,Vector3.BACK*0.165],
			[0.027,0.020,0.017],22,SKIN)
		k.ring("cloth",Vector3.BACK*0.101,Vector3.BACK,0.033,0.0036,BORDER)
		k.ring("cloth",Vector3.BACK*0.093,Vector3.BACK,0.0363,0.0014,THREAD)
		k.lump("palm",Vector3.BACK*LOWER,Vector3(0.036,0.036,0.035),SKIN,18)
	return k.hang(self,("Upper" if first else "Cuff")+str(id))


## Fingertips curl over the far side of the cup. With the thumb lying
## against the near side, the wrist can remain below the rim.
func _hand(id: int) -> Node3D:
	var k := Craft.new(78+id)
	k.steady = true
	var side := 2*id-1
	k.pole("palm",[Vector3.ZERO,Vector3(-0.003*side,0.004,0.026),Vector3(-0.009*side,0.006,0.049)],
			[0.016,0.017,0.013],14,SKIN)
	k.lump("palm",Vector3(-0.007*side,0.006,0.036),Vector3(0.025,0.051,0.049),SKIN,18)
	for i in 4:
		var y := 0.023-0.011*i
		var r := 0.0057-i*0.00032
		var end := 0.094-absf(1.2-i)*0.006
		var tip := Vector3((-0.037+0.002*i)*side,y-0.002,end)
		k.pole("palm",[Vector3(-0.007*side,y,0.035),Vector3(-0.006*side,y,0.054),
				Vector3(-0.010*side,y,0.069),Vector3(-0.020*side,y,0.081),tip,tip-Vector3(0.004*side,0,0)],
				[r*1.37,r*1.13,r,r,r,0.0026],12,SKIN)
		k.lump("palm",tip+Vector3(0.002*side,0,0.004),Vector3(0.007,0.006,0.0024),NAIL,10)
	k.pole("palm",[Vector3(-0.006*side,0.005,0.024),Vector3(-0.012*side,0.014,0.024),
			Vector3(-0.025*side,0.019,0.018),Vector3(-0.038*side,0.017,0.014)],
			[0.013,0.011,0.008,0.005],16,SKIN)
	return k.hang(self,"Fingers"+str(id))


func _between(node: Node3D,a: Vector3,b: Vector3,length: float) -> void:
	var direction := b-a
	var basis_here := Basis.looking_at(direction,Vector3.UP if absf(direction.normalized().y)<0.97 else Vector3.RIGHT,true)
	var stretch := direction.length()/length
	peak_stretch = maxf(peak_stretch,stretch)
	basis_here.z *= stretch
	node.transform = Transform3D(basis_here,a)


func _pose() -> void:
	for i in 2:
		var side := 2*i-1
		var shoulder := APEX+Vector3(side*0.111,0,0)
		var slow := sin(elapsed*1.51+i*1.37)
		var rest := REST+Vector3(side*0.061,0.050+0.018*side+0.0035*slow,0.055-side*0.013)
		var target := socket+Vector3(side*0.05,0.057,-0.051)
		var grip := smoothstep(0.0,0.87,contact) if i==0 else smoothstep(0.11,1.0,contact)
		var wrist := rest.lerp(target,grip)
		# Clear the timber before reaching across, never through it.
		wrist.y += sin(grip*PI)*0.118
		wrist.z -= sin(grip*PI)*0.032
		wrist.x += side*(sin(grip*PI)*0.045+(knocks*0.016 if i==0 else 0.0))
		var span := wrist-shoulder
		var toward := span.normalized()
		var pole := Vector3(side*0.79,-0.94,-0.66)
		var out := (pole-toward*pole.dot(toward)).normalized()
		var along := (UPPER*UPPER-LOWER*LOWER+span.length_squared())/(2.0*span.length())
		var elbow := shoulder+toward*along+out*sqrt(maxf(0.0,UPPER*UPPER-along*along))
		_between(upper[i],shoulder,elbow,UPPER)
		_between(fore[i],elbow,wrist,LOWER)
		hands[i].position = wrist
		hands[i].rotation = Vector3(lerpf(0.82+0.17*side,0.0,grip),side*lerpf(-0.92,0.0,grip),side*lerpf(0.41,0.0,grip))


func _process(delta: float) -> void:
	elapsed += delta
	knocks = maxf(0.0,knocks-delta*8.7)
	_pose()
