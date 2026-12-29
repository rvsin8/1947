extends "res://scripts/core/mesh_kit.gd"
## Two cuttings trained over the roof. From the child's height one is seen
## over the radio. The one across the yard is mostly seen in its shadow.
## The stems, leaves, bracts and earthenware share one opaque surface.

const Breeze: Shader = preload("res://shaders/terrace_vine.gdshader")
const BARK := Color(.15, .069, .029)
const BRICK := Color(.45, .133, .056)
const BRANCH := Color(.105, .126, .033)
const GREEN := [Color(.092,.184,.049), Color(.145,.238,.062), Color(.23,.302,.074), Color(.054,.123,.048)]
const PINK := [Color(.73,.034,.08), Color(.95,.088,.114), Color(.84,.058,.15), Color(.98,.212,.14)]
const LEAF := "vine"


func plant(stage: Node3D) -> ShaderMaterial:
	stiff = true
	# Clay and visibly forked stems. Keep the open space above the sets,
	# the rungs and the places along the parapet where children can stand.
	_pot(Vector3(4.05, 3.35, -4.94))
	var elbow := Vector3(4.22,4.16,-4.25)
	pole(LEAF, [Vector3(4.05,3.59,-4.94),Vector3(4.13,4.25,-4.71),elbow], [.043,.035,.028], 6, BARK)
	_arm(elbow, Vector3(4.12,4.17,-2.16), Vector3(4.15,3.54,0.22), 19)
	_arm(elbow, Vector3(3.81,4.31,-3.68), Vector3(3.92,2.41,-3.31), 11)
	_arm(elbow, Vector3(4.01,3.98,-3.05), Vector3(4.09,1.92,-3.79), 10)
	_arm(Vector3(4.15,3.54,.22),Vector3(4.03,3.53,-.16), Vector3(4.21,2.35,.22), 9)
	_arm(Vector3(4.15,3.54,.22),Vector3(4.21,4.15,-.26), Vector3(4.27,2.99,-1.09), 8)
	_arm(elbow, Vector3(3.37,4.25,-4.44), Vector3(2.21,3.71,-4.40), 6)
	# A second cutting reaches above the southern parapet, between
	# the afternoon sun and the plaster. Leave a gap in the middle.
	_pot(Vector3(-2.79,3.05,5.47))
	var fork := Vector3(-2.91,4.52,4.82)
	pole(LEAF,[Vector3(-2.79,3.26,5.47),Vector3(-2.67,3.92,5.03),fork], [.054,.039,.025], 7, BARK)
	# A cane props up the heavier side. Two thin bindings catch the sun.
	pole(LEAF,[Vector3(-2.8,3.26,5.48),Vector3(-2.85,4.61,4.80),Vector3(-2.93,5.72,4.34)], [.027,.024,.018],6,Color(.39,.233,.092))
	for height: float in [4.44, 4.57]:
		turned(LEAF, Transform3D(Basis.IDENTITY,Vector3(-2.85,height,4.85)), [[.112,0.0],[.115,.034]],8,BRICK)
	_arm(fork,Vector3(-3.87,4.48,4.43),Vector3(-4.34,3.03,4.05),8)
	_arm(fork,Vector3(-3.35,5.39,4.89),Vector3(-3.33,4.92,4.17),7)
	_arm(fork,Vector3(-3.12,5.03,5.31),Vector3(-3.84,5.68,5.32),6)
	_arm(fork,Vector3(-2.12,4.97,4.95),Vector3(-.68,5.11,4.56),12)
	_arm(fork,Vector3(-3.15,6.12,4.65),Vector3(-4.03,5.75,3.98),9)
	_arm(fork,Vector3(-2.33,4.31,4.35),Vector3(-1.58,3.1,4.17),6)
	var cuttings := MeshInstance3D.new()
	cuttings.name = "AtTheParapets"
	cuttings.mesh = meshes()[LEAF]
	cuttings.extra_cull_margin = 0.12
	cuttings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	var paint := ShaderMaterial.new()
	paint.shader = Breeze
	cuttings.material_override = paint
	stage.add_child(cuttings)
	return paint


func _pot(foot: Vector3) -> void:
	turned(LEAF, Transform3D(Basis.IDENTITY,foot),
			[[.12,0.0],[.16,.025],[.195,.215],[.215,.242],[.22,.29],[.205,.305],[.18,.296],[.16,.245],[0.0,.242]], 14, BRICK)
	turned(LEAF, Transform3D(Basis.IDENTITY,foot),[[.186,.159],[.197,.182]],14,Color(.64,.37,.19))


func _arm(from: Vector3, bend: Vector3, tip: Vector3, count: int) -> void:
	var line := [from]
	var radii := [.027]
	var prev := from
	for j in range(1,count+1):
		var t := float(j)/count
		var point := from.bezier_interpolate(bend.lerp(from,.20),bend,tip,t)
		point += Vector3(rng.randf_range(-.07,.07),rng.randf_range(-.064,.064),rng.randf_range(-.06,.06))
		if j==count:
			point = tip
		line.append(point)
		radii.append(lerpf(.026,.005,t))
		var along := (point-prev).normalized()
		var turn := float(j)*2.40
		var spur := Vector3(cos(turn),rng.randf_range(-.86,.72),sin(turn)) + along*.52
		var end := point+spur.normalized()*rng.randf_range(.23,.54)
		_spray(point,end, j==count or rng.randf()<.42)
		prev = point
	pole(LEAF,line,radii,5,BARK)


func _spray(base: Vector3, tip: Vector3, flowering: bool) -> void:
	var arch := base.lerp(tip,.55) + Vector3.UP*.058
	pole(LEAF,[base,arch,tip],[.009,.006,.003],4,BRANCH)
	for i in 9:
		var t := float(i+1)/9.0
		var start := base.lerp(arch,t*2.0) if t < .5 else arch.lerp(tip,t*2.0-1.0)
		var a := i*2.4 + tip.x*3.7
		var length := rng.randf_range(.126,.235)
		var leaf := Vector3(cos(a),rng.randf_range(-.83,.11),sin(a)).normalized()*length
		_fold(start, leaf, GREEN[rng.randi_range(0,3)], .39)
	if not flowering:
		return
	for i in 6:
		var angle := i*2.40
		var flank := Vector3(cos(angle),rng.randf_range(-.65,.65),sin(angle))
		var heart := tip + flank * rng.randf_range(.02,.117)
		pole(LEAF,[tip,heart],[.005,.002],3,BRANCH)
		for k in 3:
			var a := angle + TAU*k/3.0
			var petal := Vector3(cos(a),rng.randf_range(-.59,.86),sin(a)) + flank*.4
			_fold(heart,petal.normalized()*rng.randf_range(.077,.12),PINK[rng.randi_range(0,3)],.49)
		_fold(heart,flank*.047+Vector3.UP*.023,Color(1.0,.81,.46),.21)


## Each half catches the light at its own angle. The colour rises from the
## darker stem, with a thin sunlit band on the turned edge.
func _fold(start: Vector3, reach: Vector3, tint: Color, breadth: float) -> void:
	var side := reach.cross(Vector3.UP).normalized().rotated(reach.normalized(), rng.randf_range(-1.37,1.37))
	var edge := side*reach.length()*breadth
	var ridge := start+reach*.44 + Vector3.UP*reach.length()*.14
	var end := start + reach
	for s: float in [-1.0,1.0]:
		var outer: Vector3 = start + reach*.39+edge*s
		var heel: Vector3 = start + reach*.18+edge*.65*s
		var bag := _bag(LEAF)
		var begin := bag.points.size()
		var up := (end-heel).cross(outer-heel).normalized()
		if up.y<0.0:
			up = -up
		for point: Vector3 in [start,heel,outer,end,ridge]:
			bag.points.append(point)
			bag.normals.append(up)
			bag.tangents.append_array([side.x,side.y,side.z,1.0])
			bag.uvs.append(Vector2.ZERO)
		var tone := tint * (1.0 + .12*s)
		for k: float in [.56,.78,1.04,1.34,.84]:
			bag.colors.append(Color(tone.r*k,tone.g*k,tone.b*k))
		for index in [0,1,4,1,2,4,2,3,4]:
			bag.indices.append(begin + index)
