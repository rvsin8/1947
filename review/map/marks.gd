extends RefCounted
## The camera marks of the slice, used for every pair of pictures and every measurement.
## Name: [light, eyes, looks at, lens, needs the station, month of August]. The door of the yard stands open.

const VIEWS := {
	"01_yard": ["july", Vector3(1.0, 1.40, 1.8), Vector3(3.1, 0.95, 0.3), 62.0, false, false],
	"02_yard_north": ["july", Vector3(1.6, 1.40, 3.4), Vector3(-1.6, 2.3, -4.6), 62.0, false, false],
	"03_yard_door": ["first_sun", Vector3(2.4, 1.40, 1.1), Vector3(-4.7, 2.0, 2.0), 62.0, false, false],
	"04_threshold": ["first_sun", Vector3(-3.35, 1.35, 2.75), Vector3(-8.2, 2.35, 4.3), 62.0, false, false],
	"05_lane": ["july_lane", Vector3(-6.5, 1.30, 5.2), Vector3(-6.5, 1.75, -5.0), 62.0, false, false],
	"06_lane_low": ["july_lane", Vector3(-6.0, 0.80, -0.6), Vector3(-7.2, 2.6, -8.0), 62.0, false, false],
	"07_lane_back": ["departure", Vector3(-6.4, 1.30, -9.6), Vector3(-6.7, 2.0, 3.0), 62.0, false, false],
	"08_bend": ["july_lane", Vector3(-6.7, 1.30, -8.4), Vector3(-4.6, 2.5, -14.0), 62.0, false, false],
	"09_bazaar": ["july_lane", Vector3(-4.6, 1.30, -12.6), Vector3(4.0, 1.95, -12.1), 62.0, false, false],
	"10_shops": ["july_lane", Vector3(1.4, 1.30, -13.2), Vector3(-2.4, 1.45, -9.9), 62.0, false, false],
	"11_bazaar_back": ["july_late", Vector3(6.3, 1.30, -12.2), Vector3(-3.0, 2.1, -12.4), 62.0, false, false],
	"12_dyers": ["departure", Vector3(-1.4, 1.30, -21.4), Vector3(9.0, 1.9, -23.0), 62.0, false, false],
	"13_cart_road": ["departure", Vector3(27.6, 1.28, 7.0), Vector3(22.6, 3.0, 26.0), 62.0, true, false],
	"14_road": ["departure", Vector3(-8.9, 1.28, 23.4), Vector3(-8.2, 3.4, 40.0), 62.0, true, false],
	"15_forecourt": ["departure", Vector3(-3.6, 1.28, 31.4), Vector3(-10.4, 3.5, 40.0), 62.0, true, false],
	"16_last_night": ["august", Vector3(-6.5, 1.30, 5.2), Vector3(-6.5, 1.75, -5.0), 62.0, false, true],
	"17_roof": ["july_late", Vector3(-0.2, 4.75, -5.9), Vector3(2.6, 5.0, -14.5), 62.0, false, false],
	"18_over": ["july", Vector3(-4.0, 10.3, 16.0), Vector3(-5.6, 6.6, 0.0), 48.0, false, false],
}
