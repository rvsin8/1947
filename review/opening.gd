extends "res://scripts/main.gd"
## Private review entry. The campaign supplies every scene, save and decision.
## When Mother has tied the bundle, offer the usual pause and Continue controls.

var _packing_seen := false

func _ready() -> void:
	SaveGame.path = "user://opening-review.json"
	super()

func _new_story() -> void:
	_packing_seen = false
	super()

func _process(delta: float) -> void:
	super(delta)
	if at != PLAY or pause != null or story.beat != "bundle":
		return
	# "done" belongs to the open cloth. A restored later chapter should
	# never be interrupted simply because its courtyard door is already open.
	if not _packing_seen:
		_packing_seen = story.spots.any(func(spot: RefCounted) -> bool: return spot.id == "done")
	elif stage.lane.home_door.openness > 0.98 and not story.speaking:
		if not story.spots.any(func(spot: RefCounted) -> bool: return spot.id == "bye_neighbour"):
			return
		_packing_seen = false
		_pause()
		pause.heading.text = "The bundle is tied"
