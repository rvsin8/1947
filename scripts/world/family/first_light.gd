extends Node3D
## Reflected light only. The lamp in the courtyard really does stay out.
## These lights stay in the rooms as Kiran looks round them.

var _sky: SpotLight3D
var _floor: OmniLight3D


func _init(lamp: bool) -> void:
	_floor = OmniLight3D.new()
	add_child(_floor)
	if lamp:
		name = "LightOffTheRug"
		_floor.position = Vector3(-10.53, 0.87, 3.16)
		_floor.light_color = Color(1.0, 0.73, 0.53)
		_floor.light_energy = 0.26
		_floor.omni_range = 2.29
		return
	name = "EyesInTheDark"
	# A little colour comes back from the clay in front of the bed.
	_floor.position = Vector3(1.89, 1.24, -0.85)
	_floor.light_color = Color(1.0, 0.68, 0.49)
	_floor.omni_range = 2.62
	_floor.light_energy = 0.32
	_sky = _from_the_court(Vector3(1.14, 3.23, 0.98), Vector3(3.07, 0.82, -0.64), 36.0)
	_sky.light_color = Color(0.55, 0.73, 1.0)
	_sky.light_energy = 1.72


func _from_the_court(from: Vector3, to: Vector3, angle: float) -> SpotLight3D:
	var light := SpotLight3D.new()
	light.position = from
	light.basis = Basis.looking_at(to - from)
	light.spot_angle = angle
	light.spot_range = 5.9
	light.spot_attenuation = 0.84
	add_child(light)
	return light


## The family is under the eaves, in shadow even after sunrise. Keep the
## cool light until the golden reflection from the opposite wall arrives.
func dawn() -> void:
	var gold := _from_the_court(Vector3(2.0, 2.50, 2.27), Vector3(3.34, 1.03, -0.46), 29.0)
	gold.light_color = Color(1.0, 0.75, 0.47)
	gold.light_energy = 0.0
	var day := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	day.tween_property(_sky, "light_energy", 2.54, 15.0)
	day.tween_property(_sky, "light_color", Color(0.91, 0.94, 1.0), 17.0)
	day.tween_property(_floor, "light_energy", 0.49, 17.0)
	day.tween_property(gold, "light_energy", 2.35, 14.0).set_delay(4.0)
