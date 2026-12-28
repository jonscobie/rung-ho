class_name LevelIssue
extends RefCounted
## A problem found in a level, with where to highlight it.

const NOWHERE := Vector2i(-1, -1)

var message: String
var position: Vector2i


func _init(p_message: String, p_position := NOWHERE) -> void:
	message = p_message
	position = p_position


func has_position() -> bool:
	return position != NOWHERE
