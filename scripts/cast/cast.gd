extends RefCounted
## Gives a Person of the game one of the new figures, from outside. See docs/cast/HANDOFF.md.

const Figure := preload("res://scripts/cast/figure.gd")


## Safe to call for anyone: people without a new figure keep the one they have.
static func attach(person: Node3D) -> Figure:
	for child in person.get_children():
		if child is Figure:
			return child
	var figure := Figure.new()
	figure.person = person
	person.add_child(figure)
	return figure


static func detach(person: Node3D) -> void:
	for child in person.get_children():
		if child is Figure:
			(child as Figure).give_back()
			child.queue_free()
