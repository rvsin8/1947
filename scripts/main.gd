extends Node
## Minimal bootstrap: shows the cover, runs the intro, then hands over to gameplay (Phase 2, not
## built yet).

const CoverScreen := preload("res://scripts/intro/cover_screen.gd")
const IntroDirector := preload("res://scripts/intro/intro_director.gd")

var _cover_layer: CanvasLayer
var _intro: IntroDirector


func _ready() -> void:
	_cover_layer = CanvasLayer.new()
	_cover_layer.name = "CoverLayer"
	_cover_layer.layer = 10
	add_child(_cover_layer)
	var cover := CoverScreen.new()
	cover.name = "Cover"
	cover.begun.connect(_on_cover_begun)
	_cover_layer.add_child(cover)

	# Built now, while the cover is still black, so that the intro starts without a pause.
	_intro = IntroDirector.new()
	_intro.name = "IntroDirector"
	_intro.finished.connect(_on_intro_finished)
	add_child(_intro)
	_intro.prepare()


func _on_cover_begun() -> void:
	_cover_layer.queue_free()
	_intro.start()


func _on_intro_finished() -> void:
	# Phase 2 will replace this with the playable world.
	print("[Main] Intro finished; control handed to player (Phase 2 pending).")
