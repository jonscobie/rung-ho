class_name ScorePopup
extends Node2D
## Points that float up from where they were earned.

const RISE := Vector2(0, -14)
const SECONDS := 0.8

var points := 0

@onready var _label: Label = $Label


func _ready() -> void:
	_label.text = str(points)
	var tween := create_tween()
	tween.tween_property(self, "position", position + RISE, SECONDS)
	tween.tween_callback(queue_free)
