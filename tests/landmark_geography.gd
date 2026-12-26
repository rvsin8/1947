extends SceneTree
## Independent geography check. Longitude first, matching the intro map.
const DERA := Vector2(74 + 18 / 60.0 + 42.5 / 3600.0, 31 + 35 / 60.0 + 23.3 / 3600.0)
const BADSHAHI := Vector2(74.30944, 31.58806)
const DURGIANA := Vector2(74.86, 31.64) # City-scale estimate only.

func _initialize() -> void:
	var nearby := offset_metres(DERA)
	var distant := offset_metres(DURGIANA)
	print("From Badshahi, east/south metres (approximate): ", nearby, " / ", distant)
	if nearby.x < 180 or nearby.x > 260 or nearby.y > -150 or nearby.y < -230:
		quit(1)
	elif distant.length() < 50000 or distant.length() > 56000 or distant.x < 0:
		quit(1)
	else:
		quit(0)

func offset_metres(point: Vector2) -> Vector2:
	var degrees := point - BADSHAHI
	return degrees * Vector2(111195 * cos(deg_to_rad(BADSHAHI.y)), -111195)
