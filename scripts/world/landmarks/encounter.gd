extends Node3D
## Fictional pairs of neighbours at the approaches. Each visit has its own morning.
const Craft := preload("res://scripts/world/detail/craft.gd")
const Things := preload("res://scripts/world/detail/things.gd")
const Solid := preload("res://scripts/world/solid.gd")
const Person := preload("res://scripts/world/person.gd")
const Factory := preload("res://scripts/core/asset_factory.gd")
const TownClock := preload("res://scripts/world/town_clock.gd")
const POINTS := [
	[Vector3(-1.6, 0, 14), Vector3(4, 0, 9)],
	[Vector3(-1.6, 0, 148), Vector3(9, 0, 143)],
	[Vector3(-1.3, 0, 68), Vector3(10, 0, 68)]
]
const OPENING := [
	"“My brother left his shoes with me. Will you tell him I’m by the water pot?”",
	"“I’ve filled the pot. Could you ask the man by the gate to bring his cups?”",
	"“My sister went to look for our cart. Tell her I’ll wait here by the bridge.”"
]
const LATE := [
	"“I’ve been watching the road. Is that my brother over there, by the wall?”",
	"“There’s still cool water in the pot. Could you call the man with the cups?”",
	"“The carts have gone. My sister must be looking for me along the bank.”"
]
const REPLY := [
	"“I walked straight past her twice. Show me where she’s waiting.”",
	"“I thought he’d gone home. I’ll bring the cups.”",
	"“There’ll be another cart. Let’s go back to my sister.”"
]
const ENDING := [
	"He takes his shoes from his sister. She makes room for me beside her.",
	"The men pass the cups along. The first one is for me.",
	"The sisters make room for me beside their basket. We watch the ripples reach the bank."
]
const HINTS := [
	"Look to the right of the pavilion.",
	"Look to the right inside the east gate.",
	"Follow the bank to the right."
]
const FIGURES := [["aunt", "keeper"], ["lampman", "reader"], ["mother", "aunt"]]
enum { INTRO, FIND, WALK, TOGETHER, REST }
var phase := INTRO
var clock := TownClock.new()
var host: Person
var neighbour: Person
var index: int
var line := ""
var until := 0.0
var rested := false
var keepsake: Node3D


func _init(which: int) -> void:
	index = which
	clock.set_to(480)
	clock.going = true
	host = Person.new("Waiting", FIGURES[index][0])
	neighbour = Person.new("Returning", FIGURES[index][1])
	add_child(host)
	add_child(neighbour)
	host.stand(POINTS[index][0], 0)
	neighbour.stand(POINTS[index][1], -55)
	var jug := Factory.create("ghara")
	jug.position = host.position + Vector3.LEFT * 0.55
	add_child(jug)
	Solid.post(self, jug.position, 0.2, 0.43)
	var kit := Craft.new(1947 + index)
	match index:
		0:
			Things.shoes(kit)
			keepsake = kit.hang(self, "Shoes")
			keepsake.position = host.position + Vector3(-0.45, 0.03, 0.48)
		1:
			Things.plate(kit, 0.21)
			for p in [Vector2(-0.09, 0), Vector2(0.07, -0.08), Vector2(0.06, 0.08)]:
				kit.here = Craft.place(p.x, 0.02, p.y)
				Things.tumbler(kit)
			keepsake = kit.hang(neighbour, "Cups")
			keepsake.position = Vector3(0, 0.95, 0.38)
		2:
			Things.basket(kit, 0.32, 0.27)
			kit.here = Craft.place(0, 0.18, 0)
			Things.folded(kit, [Color("aa5d3d"), Color("384265"), Color("cfb796")])
			keepsake = kit.hang(self, "Basket")
			keepsake.position = host.position + Vector3(-1.2, 0.025, 0.16)
			Solid.post(self, keepsake.position, 0.3, 0.3)
	neighbour.arrived.connect(
		func() -> void:
			phase = TOGETHER
			host.turn_to(neighbour.global_position)
			neighbour.turn_to(host.global_position)
	)


func advance(delta: float) -> void:
	clock.advance(delta)
	if clock.minute >= until:
		line = ""


func prompt(at: Vector3) -> String:
	var target := neighbour if phase == FIND else host
	if phase == WALK or at.distance_to(target.global_position) > 2.5:
		return ""
	match phase:
		INTRO:
			return "E   Listen"
		FIND:
			return "E   Pass on the message"
		TOGETHER:
			return "E   Join them"
		REST:
			return "E   Stay for five minutes" if not rested else ""
	return ""


func use(at: Vector3) -> void:
	if prompt(at) == "":
		return
	match phase:
		INTRO:
			host.turn_to(at)
			line = OPENING[index] if clock.minute < 485 else LATE[index]
			phase = FIND
		FIND:
			line = REPLY[index]
			phase = WALK
			neighbour.walk([host.position + Vector3.RIGHT * 1.2])
		TOGETHER:
			line = ENDING[index]
			if index == 0:
				keepsake.position = neighbour.position + Vector3(0, 0.03, 0.42)
			elif index == 1:
				keepsake.reparent(self)
				keepsake.position = host.position + Vector3(0.57, 0.025, 0.4)
			phase = REST
		REST:
			clock.advance(5 * TownClock.PACE)
			rested = true
			line = "For five minutes there’s nowhere else I have to be."
	until = clock.minute + 0.8


func guidance(at: Vector3) -> String:
	if line != "":
		return line
	if phase == FIND:
		return HINTS[index]
	if phase == INTRO:
		return [
			"Someone is waiting beside the pot.",
			"Walk up the steps and through the gate to the water pot.",
			"Someone is waiting at the bridge."
		][index]
	if phase == TOGETHER and at.distance_to(host.global_position) > 2.5:
		return "They’re together by the water pot."
	return ""
