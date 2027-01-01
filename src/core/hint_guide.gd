class_name HintGuide
extends RefCounted
## Decides which hint a new player needs. Each one goes away once they have done it.

enum Hint { NONE, CLIMB, JUMP, HAMMER }

var _has_climbed := false
var _has_jumped := false
var _has_swung := false


func update(state: Player.State, hammer: HammerState.Phase, is_barrel_close: bool) -> Hint:
	if state == Player.State.CLIMB:
		_has_climbed = true
	elif state == Player.State.AIR and is_barrel_close:
		_has_jumped = true
	elif state == Player.State.HAMMER:
		_has_swung = true
	if state == Player.State.DYING:
		return Hint.NONE
	if is_barrel_close and not _has_jumped and hammer != HammerState.Phase.ACTIVE:
		return Hint.JUMP
	if hammer == HammerState.Phase.CARRIED and not _has_swung:
		return Hint.HAMMER
	return Hint.NONE if _has_climbed else Hint.CLIMB
