class_name BossBody
extends Hazard
## The boss is fatal to touch, but too tough for a hammer.

## Set during the showdown, when touching him is the way to win.
var is_exposed := false


func is_harmless() -> bool:
	return is_exposed


func smash() -> void:
	pass
