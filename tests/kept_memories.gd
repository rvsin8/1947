extends "res://tests/run_tests.gd"
## Save and text checks only. Run from the imported project with
## godot --headless --script res://tests/kept_memories.gd

const Aftermath := preload("res://scripts/story/aftermath.gd")
const Doings := preload("res://scripts/story/doings.gd")
const Journey := preload("res://scripts/story/journey.gd")
const Text := preload("res://scripts/story/script_text.gd")


func _run() -> void:
	await process_frame
	_group = "packed_memories"
	var things := Text.THINGS.keys()
	same(Aftermath.IN_AMRITSAR.keys(), things, "a memory for every packable object")
	check(Aftermath.unpack(Doings.new()).is_empty(), "a later start invents no packing choices")
	var orders := {}
	for a in things:
		for b in things:
			for c in things:
				if a == b or b == c or c == a:
					continue
				var d := Doings.new()
				d.carried.assign([a, b, c])
				var saved := Doings.new()
				saved.from_save(JSON.parse_string(JSON.stringify(d.to_save())))
				var page := Aftermath.unpack(saved)
				same(page, [Aftermath.IN_AMRITSAR[a], Aftermath.IN_AMRITSAR[b],
					Aftermath.IN_AMRITSAR[c]], "opening the bundle in the original order")
				orders["\n".join(page)] = true
	same(orders.size(), 120, "six choices give 120 distinct ordered bundles")

	_group = "two_families"
	var j := Journey.new()
	j.route = "gate"
	j.step = "pass"
	j.entry = "empty"
	j.board = "blank"
	j.address = false
	j.advance(180.0)
	j.step = "done"
	j.message = "private"
	check("never told" in _account(j), "a message entrusted but never delivered")
	for witness: String in ["runner", "blue"]:
		j.talked.assign([witness])
		check("blue cloth" in _account(j), "the quilt message was relayed by " + witness)
	j.talked.clear()
	j.message = "refuse"
	var plain := _account(j)
	check("Sakina" in plain and "Devki" not in plain and "Bimla" not in plain,
		"the unknown fate belongs to the sisters from the quilt story")
	for sister: String in ["devki", "bimla"]:
		j.sent = sister
		j.found_bridge = 104.
		j.talked.assign(["bimla" if sister == "devki" else "devki"])
		var directed := _account(j)
		check(Text.NAMES[sister] in directed and "find each other" not in directed,
			"a direction alone cannot confirm a reunion")
		j.talked.append("by_the_bridge")
		var seen := _account(j)
		check("helped Devki and Bimla" in seen and "Sakina" in seen,
			"one reunion does not settle the other")
	j.sent = ""
	j.found_bridge = -1.
	j.talked.assign(["by_the_bridge"])
	check("Devki and Bimla found" in _account(j), "the sisters can meet on their own")
	j.road.offer = "private"
	j.road.scrap = "given"
	j.message = "corner"
	j.copied_address = true
	var late := _account(j)
	check("took the address" in late and "fourth" in late, "a copy and a handover both leave traces")
	_report()


func _account(j: Journey) -> String:
	var restored := Journey.new()
	check(restored.from_save(JSON.parse_string(JSON.stringify(j.to_save()))), "the journey reloads")
	same(Aftermath.east(restored), Aftermath.east(j), "a reload preserves the memory")
	return Aftermath.east(restored).text
