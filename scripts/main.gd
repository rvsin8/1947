extends Node
## Minimal bootstrap: runs the intro, then hands over to gameplay (Phase 2, not built yet).

const IntroDirector := preload("res://scripts/intro/intro_director.gd")

var _intro: IntroDirector


func _ready() -> void:
	_intro = IntroDirector.new()
	_intro.name = "IntroDirector"
	_intro.finished.connect(_on_intro_finished)
	add_child(_intro)
	_intro.start()


func _on_intro_finished() -> void:
	# Phase 2 will replace this with the playable world.
	print("[Main] Intro finished; control handed to player (Phase 2 pending).")
