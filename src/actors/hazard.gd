class_name Hazard
extends Area2D
## Base for anything that kills the player on contact and that a hammer can destroy.

signal smashed(hazard: Hazard)


## True while touching it does not hurt the player.
func is_harmless() -> bool:
	return false


## Score for destroying it.
func points() -> int:
	return ScoreKeeper.SMASH_POINTS


func debris_colors() -> Array[Color]:
	return [Color("ffd23f"), Color("f08a24"), Color("d83a3a")]


func smash() -> void:
	if is_queued_for_deletion():
		return
	smashed.emit(self)
	queue_free()
