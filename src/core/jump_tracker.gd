class_name JumpTracker
extends RefCounted
## Counts the distinct hazards that pass beneath the player during one jump.

const HALF_WIDTH := 8.0
const MAX_DROP := 36.0

var _cleared: Dictionary[int, bool] = {}


func observe(player_feet: Vector2, hazard_id: int, hazard_position: Vector2) -> void:
	var offset := hazard_position - player_feet
	if absf(offset.x) <= HALF_WIDTH and offset.y > 0.0 and offset.y <= MAX_DROP:
		_cleared[hazard_id] = true


## Ends the jump and returns how many hazards were cleared.
func finish() -> int:
	var count := _cleared.size()
	_cleared.clear()
	return count
