class_name Hazard
extends Area2D
## Base for anything that kills the player on contact and that a hammer can destroy.

signal smashed(hazard: Hazard)


func smash() -> void:
	if is_queued_for_deletion():
		return
	smashed.emit(self)
	queue_free()
