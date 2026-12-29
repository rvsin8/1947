extends MultiMeshInstance3D
## On the cart road a few white birds rise from the first strip of rice.
## The last is late. The clock is the same one that brings the westbound
## cart, so a saved moment never releases the birds a second time.
const Kit := preload("res://scripts/core/mesh_kit.gd")
const Wings := preload("res://shaders/egret.gdshader")
# Stay in the scene until even a player following the birds has lost them
# beyond the far plane (184 m). The slowest flies 5.32 m/s north.
const FLIGHT := 37.0
const LAST_PASS := FLIGHT + 6.0
# Easting, distance along the field, first push, wing beat offset.
const BANK := [
	Vector4(42.4, -11.2, 4.03, 0.0),
	Vector4(44.1, -9.6, 4.22, 0.7),
	Vector4(41.5, -9.8, 4.53, 1.83),
	Vector4(45.9, -8.5, 4.72, 0.46),
	Vector4(43.3, -12.7, 5.91, 1.43),
]


func _init() -> void:
	name = "OverTheRice"
	var paper := ShaderMaterial.new()
	paper.shader = Wings
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	# The compatibility renderer reads the extra wing data as pigment
	# if the instance colour channel is absent.
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = _bird()
	multimesh.instance_count = BANK.size()
	for i in BANK.size():
		multimesh.set_instance_color(i, Color.WHITE)
	multimesh.visible_instance_count = 0
	material_override = paper
	extra_cull_margin = 0.62
	visible = false


static func _bird() -> ArrayMesh:
	# Local +Z is the bill. Short folded neck and trailing feet in flight.
	var k := Kit.new(83)
	k.stiff = true
	var white := Color(0.84,0.79,0.66)
	var blue := Color(0.49,0.53,0.54,0.5)
	var dark := Color(0.057,0.046,0.031)
	k.pole("silk", [Vector3(0,0,-0.229), Vector3(0,0,-0.093), Vector3(0,0.01,0.021),
			Vector3(0,0.007,0.126), Vector3(0,0.018,0.16)], [0.008,0.046,0.063,0.056,0.018], 8, white)
	k.pole("silk", [Vector3(0,0.011,0.13),Vector3(0,0.073,0.073),Vector3(0,0.098,0.118),
			Vector3(0,0.104,0.183),Vector3(0,0.098,0.215)], [0.038,0.031,0.025,0.032,0.018], 7, white)
	k.pole("silk", [Vector3(0,0.094,0.195),Vector3(0,0.076,0.298)], [0.012,0.001], 5, Color(0.95,0.45,0.036))
	for side: float in [-1.0, 1.0]:
		k.pole("silk", [Vector3(0.018*side,-0.013,-0.08),Vector3(0.029*side,-0.038,-0.256),
				Vector3(0.041*side,-0.044,-0.383)], [0.009,0.006,0.003], 4, dark)
		var rows := []
		for p: Vector4 in [Vector4(0.018,0.034,0.092,-0.136), Vector4(0.164,0.024,0.067,-0.169),
				Vector4(0.279,0.019,0.109,-0.146), Vector4(0.427,0.002,0.099,-0.117),
				Vector4(0.523,-0.017,0.053,-0.093), Vector4(0.569,-0.028,-0.007,-0.044)]:
			var span := side * p.x
			rows.append([Vector3(span,p.y,p.z), Vector3(span,p.y+0.018,0.48*(p.w+p.z)), Vector3(span,p.y-0.039,p.w)])
		k.sheet("silk",rows,Color(0.91,0.866,0.74,0.5))
		for f in 6:
			var rear := 0.082 - 0.029*f
			var reach := 0.58 - 0.006 * f
			k.sheet("silk",[
				[Vector3(0.423*side,0,rear),Vector3(0.421*side,0.002,rear-0.041)],
				[Vector3(reach*side,-0.035,rear-0.036),Vector3((reach+0.028)*side,-0.052,rear-0.049)]],
					blue.lerp(Color(0.95,0.89,0.74,0.5),0.51+f*0.058))
	return k.meshes().silk


func pass_over(time: float) -> void:
	if time >= LAST_PASS or time < BANK[0].z:
		visible = false
		return
	var count := 0
	for i in BANK.size():
		var mark: Vector4 = BANK[i]
		var t := time - mark.z
		if t < 0.0 or t > FLIGHT:
			continue
		# Push off with the legs, bank across the road and settle to a glide.
		var wing := t*(16.1 + 0.45*i) + 2.4*minf(1.0,t*1.2) + mark.w
		var flap := 1.0 - 0.82*smoothstep(1.75, 3.7, t)
		var up := sin(wing)
		var along := (t - 0.53 * (1.0 - exp(-t * 1.887)))
		var x := mark.x + along*(3.74+0.22*i)
		var z := mark.y - along*(5.63-0.076*i)
		var y := 0.35 + 7.05*(1.0-exp(-t*(0.32 + 0.018*i))) + 0.039*flap*up + 0.18*t
		var angle := atan2(3.74+0.22*i, -5.63+0.076*i)
		var heading := Vector3(-0.46*exp(-1.14*t), angle, -0.155*sin(1.57*t + mark.w))
		var pose := Transform3D(Basis.from_euler(heading),Vector3(x,y,z))
		var fore := 0.17 + (0.87*up+0.12)*flap
		var tip := -0.24 - 0.53*flap*cos(wing-0.28)
		multimesh.set_instance_transform(count,pose)
		multimesh.set_instance_custom_data(count,Color(fore,tip,0,0))
		count += 1
	multimesh.visible_instance_count = count
	visible = count > 0
