class_name HammerState
extends RefCounted
## Hammer life cycle: none -> carried -> active -> none.

signal changed(phase: Phase)

enum Phase { NONE, CARRIED, ACTIVE }

const SWING_SECONDS := 0.2

var phase := Phase.NONE
var time_left := 0.0
var _duration: float


func _init(duration: float) -> void:
	_duration = duration


## Returns false when a hammer is already held, so the pickup can stay in the level.
func pick_up() -> bool:
	if phase != Phase.NONE:
		return false
	_set_phase(Phase.CARRIED)
	return true


func activate() -> bool:
	if phase != Phase.CARRIED:
		return false
	time_left = _duration
	_set_phase(Phase.ACTIVE)
	return true


func tick(delta: float) -> void:
	if phase != Phase.ACTIVE:
		return
	time_left = maxf(0.0, time_left - delta)
	if time_left <= 0.0:
		_set_phase(Phase.NONE)


func is_active() -> bool:
	return phase == Phase.ACTIVE


## Alternates while active: true when the head is down in front of the player.
func is_swung_down() -> bool:
	return is_active() and int((_duration - time_left) / SWING_SECONDS) % 2 == 1


func _set_phase(value: Phase) -> void:
	phase = value
	changed.emit(phase)
