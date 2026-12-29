extends RefCounted
## Where everyone stands when a part of the story begins, and the ways they walk.
## A place is [figure, position, turn in degrees].

const LANE := -0.10

const FAMILY_AT_RADIO := {
	"grandfather": ["elder", Vector3(2.737, 0.0, -1.307), 55.0],
	"mother": ["mother", Vector3(3.98, 0.0, -1.72), -14.0],
	"father": ["father", Vector3(3.70, 0.0, 0.95), 150.0],
	"sister": ["girl", Vector3(3.0, 0.0, 0.30), 124.0],
}
const LANE_IN_JULY := {
	"keeper": ["keeper", Vector3(8.62, 0.10, -12.2), -90.0],
	"lampman": ["lampman", Vector3(6.62, LANE, -11.30), 118.0],
	"carter": ["carter", Vector3(-9.62, LANE, -2.05), 88.0],
	"reader": ["reader", Vector3(-8.62, LANE, -0.42), -148.0],
}


## True inside the family's walls, false out in the lanes.
static func at_home(p: Vector3) -> bool:
	return p.x > -4.62 and p.z > -5.0


## For each part: who is there. Anyone not named is away.
const CAST := {
	"radio": [FAMILY_AT_RADIO],
	"whisper": [FAMILY_AT_RADIO],
	"handkerchief": [FAMILY_AT_RADIO, {"mother": ["mother", Vector3(-3.80, 0.0, 3.05), 100.0]}],
	"errand_out": [FAMILY_AT_RADIO, LANE_IN_JULY, {"mother": ["mother", Vector3(-3.05, 0.0, 3.72), 180.0]}],
	"errand_back": [FAMILY_AT_RADIO, LANE_IN_JULY, {
		"mother": ["mother", Vector3(-0.62, 0.0, 0.42), 62.0],
		"father": ["father", Vector3(0.42, 0.0, 0.98), 242.0],
	}],
	"tell": [FAMILY_AT_RADIO, {
		"mother": ["mother", Vector3(-0.62, 0.0, 0.42), 62.0],
		"father": ["father", Vector3(0.42, 0.0, 0.98), 242.0],
	}],
	"bundle": [FAMILY_AT_RADIO, {
		"mother": ["mother", Vector3(-0.82, 0.0, -1.95), -84.0],
		"father": ["father", Vector3(1.05, 0.0, 3.30), 212.0],
	}],
	# The rest of the morning is up to them: household.gd.
	"train": [{
		"grandfather": ["elder", Vector3(2.737, 0.0, -1.307), 55.0],
		"mother": ["mother", Vector3(-0.82, 0.0, -1.95), -84.0],
		"father": ["father", Vector3(1.05, 0.0, 3.30), 212.0],
		"sister": ["girl_up", Vector3(0.2, 0.0, -1.2), -100.0],
		"neighbour": ["aunt", Vector3(-7.62, 0.0, 4.52), 92.0],
		"carter": ["carter", Vector3(-9.62, LANE, -2.05), 88.0],
		"reader": ["reader", Vector3(-8.62, LANE, -0.42), -148.0],
		"keeper": ["keeper", Vector3(8.62, 0.10, -12.2), -90.0],
		"lampman": ["lampman", Vector3(-6.5, LANE, 12.5), 0.0],
	}],
	"august": [{
		"grandfather": ["elder_up", Vector3(-1.05, 0.0, -0.62), 30.0],
		"mother": ["mother", Vector3(-0.85, 0.0, 0.92), 24.0],
		"father": ["father", Vector3(-0.90, 0.0, 2.62), 112.0],
		"sister": ["girl_up", Vector3(-0.32, 0.0, 0.42), 18.0],
	}],
	# As it was in July, around the same radio.
	"line": [FAMILY_AT_RADIO, {
		"neighbour": ["aunt", Vector3(-7.62, 0.0, 4.52), 92.0],
		"keeper": ["keeper", Vector3(8.62, 0.10, -12.2), -90.0],
		"lampman": ["lampman", Vector3(6.62, LANE, -11.30), 118.0],
	}],
}
## The same day for a family that has left the lane: they are still waiting by the carts.
const LINE_BY_CARTS: Array[Dictionary] = [{
	"father": ["father", Vector3(20.0, LANE, -17.9), -140.0],
	"mother": ["mother", Vector3(19.6, LANE, -19.2), -130.0],
	"sister": ["girl_up", Vector3(20.35, LANE, -19.55), -112.0],
	"grandfather": ["elder_up", Vector3(19.1, LANE, -18.0), -152.0],
	"carter": ["carter", Vector3(20.75, -0.12, -23.0), -62.0],
	"lampman": ["lampman", Vector3(19.3, LANE, -22.3), 116.0],
}]
## The lampman comes by for the card.
const LAMPMAN_COMES: Array = ["lampman", Vector3(-6.5, LANE, -2.2), 0.0]
const LAMPMAN_TO_DOOR: Array[Vector3] = [Vector3(-6.4, LANE, 2.4), Vector3(-5.52, -0.03, 3.0)]
const LANE_IN_AUGUST := {
	"neighbour": ["aunt", Vector3(-7.62, 0.0, 4.52), 92.0],
	"reader": ["reader", Vector3(-6.28, LANE, 4.66), -96.0],
	"lampman": ["lampman", Vector3(6.72, LANE, -11.90), 96.0],
}
## 10 August: who is in the lane while the child says goodbye.
const LANE_ON_SUNDAY := {
	"carter": ["carter", Vector3(-9.62, LANE, -2.05), 88.0],
	"reader": ["reader", Vector3(-8.62, LANE, -0.42), -148.0],
	"neighbour": ["aunt", Vector3(-7.62, 0.0, 4.52), 92.0],
}
## Mother and Grandfather, once the child is out of the way.
const HE_STAYS := {
	"mother": ["mother", Vector3(-0.62, 0.0, 0.42), 62.0],
	"grandfather": ["elder_up", Vector3(0.42, 0.0, 0.98), 242.0],
}
## Where the things are that the family could carry: position and turn.
const THINGS := {
	"key": [Vector3(4.44, 1.38, 1.62), -90.0],
	"seeds": [Vector3(2.14, 0.475, -1.02), 20.0],
	"pot": [Vector3(1.32, 0.02, -3.98), 0.0],
	"blanket": [Vector3(2.90, 0.475, -2.06), 62.0],
	"papers": [Vector3(-1.45, 0.812, -4.08), 8.0],
	"doll": [Vector3(2.52, 0.02, 0.55), 118.0],
}
## The cloth lies on the bare bed; each thing in it has its place.
const CLOTH := Vector3(-2.28, 0.475, -1.60)
const IN_CLOTH: Array[Vector3] = [Vector3(-0.30, 0.018, 0.02), Vector3(0.02, 0.018, -0.12), Vector3(0.28, 0.018, 0.08)]
## Mother and Father move closer together to talk while the child is out: the way, then what each faces.
const MARCH := {
	"father": [[Vector3(0.55, 0, 1.65), Vector3(0.95, 0, 0.1), Vector3(0.10, 0, -1.95)], Vector3(0.95, 1.4, -0.65)],
	"mother": [[Vector3(0.95, 0, -0.65)], Vector3(0.10, 1.4, -1.95)],
}
const LAMPMAN_AT_GATE: Array = ["lampman", Vector3(-0.42, LANE, -13.30), -20.0]

## Where the child stands: position, yaw, pitch.
const CHILD := {
	"radio": [Vector3(1.0, 0.0, 1.8), -54.5, -11.0],
	"whisper": [Vector3(1.0, 0.0, 1.0), 60.0, 0.0],
	"handkerchief": [Vector3(0.35, 0.0, 2.15), 102.0, 0.0],
	"errand_out": [Vector3(-3.3, 0.0, 2.95), 90.0, 0.0],
	"errand_back": [Vector3(6.3, LANE, -12.2), 90.0, 0.0],
	"tell": [Vector3(-0.75, 0.0, 1.62), -60.0, -4.0],
	"bundle": [Vector3(0.55, 0.0, 1.25), 47.0, -6.0],
	"train": [Vector3(-1.02, 0.0, 0.84), -90.0, 0.0],
	"august": [Vector3(1.95, 0.0, 1.95), 84.0, -2.0],
	"line": [Vector3(1.0, 0.0, 1.8), -54.5, 0.0],
}
const CHILD_BY_CARTS: Array = [Vector3(17.7, LANE, -20.7), -125.0, 0.0]

const MOTHER_TO_DOOR: Array[Vector3] = [Vector3(3.55, 0, -0.55), Vector3(2.25, 0, 0.75), Vector3(2.0, 0, 2.95), Vector3(-1.2, 0, 3.35), Vector3(-3.80, 0, 3.05)]
const NEIGHBOUR_HOME: Array[Vector3] = [Vector3(-6.3, LANE, 3.5), Vector3(-7.75, 0.0, 4.4), Vector3(-9.3, 0.02, 4.4)]
const LAMPMAN_LEAVES: Array[Vector3] = [Vector3(5.2, LANE, -12.3), Vector3(1.0, LANE, -12.6), Vector3(-5.6, LANE, -12.0), Vector3(-6.6, LANE, -9.0), Vector3(-6.5, LANE, 3.0), Vector3(-6.5, LANE, 8.2)]

## The family crosses to the neighbour's room: the way, then each one's seat or place in it.
const TO_NEIGHBOUR: Array[Vector3] = [Vector3(-1.5, 0, 3.2), Vector3(-3.6, 0, 3.05), Vector3(-5.2, 0, 3.05), Vector3(-6.6, LANE, 3.9), Vector3(-7.8, 0.0, 4.4), Vector3(-9.0, 0.02, 4.4)]
const IN_ROOM := {
	"mother": Vector3(-10.75, 0.02, 4.95),
	"sister": Vector3(-10.35, 0.02, 4.30),
	"grandfather": Vector3(-11.05, 0.02, 4.45),
	"father": Vector3(-9.15, 0.02, 5.50),
}
## Once the door is shut again and everyone has sat down.
const SITTING_IN_ROOM := {
	"grandfather": ["elder", Vector3(-11.20, 0.02, 5.683), 180.0],
	"mother": ["mother", Vector3(-10.20, 0.02, 5.72), 168.0],
	# Leave a reach between the girls, clear of the way back to the door.
	"sister": ["girl", Vector3(-10.355, 0.02, 3.275), -113.0],
	"father": ["father", Vector3(-9.10, 0.02, 5.62), 160.0],
	"neighbour": ["aunt", Vector3(-8.78, 0.02, 3.52), -38.0],
}
const BUNDLE_IN_ROOM := Vector3(-9.52, 0.02, 5.36)
const NEIGHBOUR_OPENS: Array = ["aunt", Vector3(-9.15, 0.02, 4.95), 98.0]
const NEIGHBOUR_BY_LAMP: Array[Vector3] = [Vector3(-9.6, 0.02, 4.1), Vector3(-8.86, 0.02, 3.42)]
const CHILD_SEAT_IN_ROOM := Vector3(-11.05, 0.02, 2.98)

## The way behind the lamp: through the dyers' gate, along the hanging cloth, out to the carts.
const BEHIND_THE_LAMP: Array[Vector3] = [
	Vector3(0.4, 0, 1.6), Vector3(-1.5, 0, 3.2), Vector3(-3.6, 0, 3.05), Vector3(-5.2, 0, 3.05), Vector3(-6.55, LANE, 2.6), Vector3(-6.55, LANE, -9.4), Vector3(-5.6, LANE, -12.1), Vector3(-2.6, LANE, -12.4),
	Vector3(-1.78, LANE, -13.4), Vector3(-1.78, LANE, -15.2), Vector3(-1.25, LANE, -16.4), Vector3(-2.35, LANE, -18.6),
	Vector3(-2.1, LANE, -20.9), Vector3(-0.4, LANE, -22.7), Vector3(2.4, LANE, -22.3), Vector3(5.3, LANE, -23.0),
	Vector3(8.6, LANE, -23.1), Vector3(12.0, LANE, -22.6), Vector3(15.6, LANE, -21.6), Vector3(18.6, LANE, -20.0),
]
const AT_CARTS := {
	"father": [Vector3(20.3, LANE, -18.4), 70.0],
	"mother": [Vector3(19.6, LANE, -19.2), 80.0],
	"sister": [Vector3(20.1, LANE, -19.4), 78.0],
	"grandfather": [Vector3(19.3, LANE, -18.0), 75.0],
}
## From this corner on they go round the child, on the side that leaves more room.
const BEFORE_CARTS := Vector3(12.0, LANE, -22.6)
const ROUND_THE_CHILD: Array[Array] = [
	[Vector3(16.9, LANE, -21.0), Vector3(17.3, LANE, -19.6)],
	[Vector3(16.6, LANE, -22.4), Vector3(18.4, LANE, -21.2)],
]
const LAMPMAN_ASIDE := Vector3(19.3, LANE, -21.6)
const LAMPMAN_GOES_BACK: Array[Vector3] = [Vector3(17.2, LANE, -23.6), Vector3(12.0, LANE, -22.6), Vector3(8.6, LANE, -23.1), Vector3(5.3, LANE, -23.0), Vector3(2.4, LANE, -22.3)]
## People already waiting by the carts for first light.
const WAITING_AT_CARTS := {
	"carter": ["carter", Vector3(21.55, -0.12, -23.6), -30.0],
	"reader": ["reader", Vector3(22.4, LANE, -17.0), -120.0],
}

## Sitting it out at home: the child sits on the ground by Grandfather's bed.
const CHILD_SEAT_AT_HOME := Vector3(2.05, 0.0, -0.35)
const SITTING_STILL := {
	"grandfather": ["elder", Vector3(2.737, 0.0, -1.307), 55.0],
	"mother": ["mother", Vector3(3.55, 0.0, -0.35), -100.0],
	"sister": ["girl", Vector3(1.465, 0.0, 0.135), 130.0],
}
## Somebody who knocks: behind the neighbour's door, then inside, beside it.
const READER_KNOCKS: Array = ["reader", Vector3(-7.45, 0.0, 4.40), -90.0]
const READER_INSIDE: Array = ["reader", Vector3(-8.72, 0.02, 4.78), -104.0]
## Beside the door, out of the child's way to it.
const FATHER_BY_DOOR := Vector3(-2.55, 0.0, 3.86)
const GRANDFATHERS_PLACE := Vector3(2.4, 0.55, -1.1)
