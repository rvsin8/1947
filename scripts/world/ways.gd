extends RefCounted
## The ways through the quarter as a net of points, from the courtyard to the platform. Whoever wants
## to be somewhere asks for the way and walks it; nobody needs the child for that.

const LANE := -0.10
const STREET := -0.12
const PLATFORM := 0.78

const POINTS := {
	# At home, and out of the door.
	"court": Vector3(0.45, 0.0, 1.75), "court_south": Vector3(0.15, 0.0, 3.05), "court_north": Vector3(-0.55, 0.0, -2.45), "court_east": Vector3(2.75, 0.0, 0.55),
	"door_in": Vector3(-3.95, 0.0, 3.02), "door_out": Vector3(-5.45, -0.05, 3.0),
	# The lane, both its stretches, and what lies along it.
	"lane_south": Vector3(-6.5, LANE, 8.5), "lane_door": Vector3(-6.45, LANE, 3.0), "neighbour": Vector3(-7.25, LANE, 4.35), "lane_shelter": Vector3(-6.5, LANE, -0.7),
	"shelter": Vector3(-8.35, LANE, -0.72), "shelter_north": Vector3(-7.78, LANE, -2.35), "lane_north": Vector3(-6.55, LANE, -8.8), "bend": Vector3(-5.9, LANE, -11.6), "bend_east": Vector3(-3.0, LANE, -12.4),
	"dyers": Vector3(-1.8, LANE, -12.35), "lane_middle": Vector3(3.0, LANE, -12.2), "shop": Vector3(6.35, LANE, -12.15),
	# The dyers' lane, and the open ground with the carts.
	"dyers_gate": Vector3(-1.78, LANE, -14.9), "dyers_corner": Vector3(-1.8, LANE, -20.5), "dyers_east": Vector3(-0.2, LANE, -22.6), "dyers_long": Vector3(8.0, LANE, -22.75), "dyers_end": Vector3(16.6, LANE, -21.9),
	"carts": Vector3(19.7, LANE, -17.4), "carts_south": Vector3(20.5, LANE, -12.7), "carts_out": Vector3(24.3, LANE, -10.1),
	# The cart road down to the railway.
	"cart_road": Vector3(26.9, STREET, -8.2), "cart_road_wall": Vector3(27.1, STREET, 5.0), "cart_road_field": Vector3(27.0, STREET, 19.0), "cart_road_end": Vector3(27.0, STREET, 34.5),
	"ramp": Vector3(29.6, STREET, 45.4), "ramp_foot": Vector3(29.2, STREET, 48.8), "ramp_top": Vector3(21.9, PLATFORM, 48.8),
	# Out of the south gate: a small square, and two alleys to the station road.
	"gate": Vector3(-6.55, LANE, 10.7), "square": Vector3(-7.6, STREET, 11.9), "alley": Vector3(-9.3, STREET, 13.4), "alley_end": Vector3(-9.3, STREET, 19.9),
	"square_east": Vector3(1.6, STREET, 11.75), "east_alley": Vector3(2.35, STREET, 13.5), "east_alley_end": Vector3(2.35, STREET, 20.7), "road_corner": Vector3(-4.3, STREET, 21.6),
	"east_road": Vector3(6.9, STREET, 22.2), "east_road_end": Vector3(7.6, STREET, 32.5),
	"road": Vector3(-8.9, STREET, 23.4), "road_end": Vector3(-8.2, STREET, 32.8), "forecourt": Vector3(-8.0, STREET, 36.9), "forecourt_east": Vector3(12.0, STREET, 36.0),
	# Up the steps, through the hall, and along the platform.
	"steps": Vector3(-8.0, STREET, 37.75), "entrance": Vector3(-8.0, PLATFORM, 40.1), "hall": Vector3(-8.4, PLATFORM, 43.6), "platform": Vector3(-8.6, PLATFORM, 48.0),
	"platform_middle": Vector3(-13.2, PLATFORM, 49.4), "platform_west": Vector3(-22.0, PLATFORM, 48.4), "platform_far": Vector3(-33.0, PLATFORM, 48.6), "platform_east": Vector3(2.4, PLATFORM, 48.6), "platform_engine": Vector3(12.8, PLATFORM, 48.8),
	"our_door": Vector3(-13.18, PLATFORM, 51.9), "next_door": Vector3(-21.98, PLATFORM, 51.9), "other_door": Vector3(-27.32, PLATFORM, 51.9), "engine": Vector3(13.6, PLATFORM, 51.6),
}
const LINKS: Array = [
	["court", "court_south"], ["court", "court_north"], ["court", "court_east"], ["court_south", "door_in"], ["door_in", "door_out"], ["door_out", "lane_door"],
	["lane_south", "lane_door"], ["lane_door", "neighbour"], ["lane_door", "lane_shelter"], ["lane_shelter", "shelter"], ["lane_shelter", "shelter_north"], ["lane_shelter", "lane_north"], ["lane_north", "bend"], ["bend", "bend_east"],
	["bend_east", "dyers"], ["dyers", "lane_middle"], ["lane_middle", "shop"], ["dyers", "dyers_gate"], ["dyers_gate", "dyers_corner"], ["dyers_corner", "dyers_east"], ["dyers_east", "dyers_long"], ["dyers_long", "dyers_end"],
	["dyers_end", "carts"], ["carts", "carts_south"], ["carts_south", "carts_out"], ["carts_out", "cart_road"], ["cart_road", "cart_road_wall"], ["cart_road_wall", "cart_road_field"], ["cart_road_field", "cart_road_end"],
	["cart_road_end", "ramp"], ["ramp", "ramp_foot"], ["ramp_foot", "ramp_top"], ["cart_road_end", "forecourt_east"], ["forecourt_east", "forecourt"], ["forecourt_east", "east_road_end"],
	["lane_south", "gate"], ["gate", "square"], ["square", "alley"], ["alley", "alley_end"], ["alley_end", "road"], ["road", "road_end"], ["road_end", "forecourt"],
	["square", "square_east"], ["square_east", "east_alley"], ["east_alley", "east_alley_end"], ["east_alley_end", "road_corner"], ["road_corner", "road"], ["east_alley_end", "east_road"], ["east_road", "east_road_end"], ["east_road_end", "forecourt"],
	["forecourt", "steps"], ["steps", "entrance"], ["entrance", "hall"], ["hall", "platform"], ["platform", "platform_middle"], ["platform_middle", "platform_west"], ["platform_west", "platform_far"], ["platform", "platform_east"], ["platform_east", "platform_engine"],
	["platform_engine", "ramp_top"], ["platform_middle", "our_door"], ["platform_west", "next_door"], ["platform_west", "other_door"], ["platform_far", "other_door"], ["platform_engine", "engine"],
]

var _net := AStar3D.new()
var _ids: Dictionary = {}


func _init() -> void:
	for name: String in POINTS:
		_ids[name] = _ids.size()
		_net.add_point(_ids[name], POINTS[name])
	for link: Array in LINKS:
		_net.connect_points(_ids[link[0]], _ids[link[1]])


static func at(name: String) -> Vector3:
	return POINTS[name]


## The nearest named point.
func near(place: Vector3) -> String:
	return _ids.find_key(_net.get_closest_point(place))


## The way from one place to another: along the net, and straight at both ends. Whoever already stands
## between two points does not go back to the first.
func way(from: Vector3, to: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var a := _net.get_closest_point(from)
	var b := _net.get_closest_point(to)
	var points := _net.get_point_path(a, b)
	for p in points:
		out.append(p)
	if out.size() > 1:
		var on := Geometry3D.get_closest_point_to_segment(from, out[0], out[1])
		if on.distance_to(from) < 1.6 and on.distance_to(out[0]) > 0.05:
			out.remove_at(0)
		var off := Geometry3D.get_closest_point_to_segment(to, out[-2] if out.size() > 1 else out[0], out[-1])
		if out.size() > 1 and off.distance_to(to) < 1.6 and off.distance_to(out[-1]) > 0.05:
			out[-1] = off
	if out.is_empty() or out[-1].distance_to(to) > 0.05:
		out.append(to)
	return out


static func length(from: Vector3, points: Array[Vector3]) -> float:
	var sum := 0.0
	var at_point := from
	for p in points:
		sum += at_point.distance_to(p)
		at_point = p
	return sum
