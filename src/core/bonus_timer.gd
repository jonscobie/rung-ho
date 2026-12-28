class_name BonusTimer
extends RefCounted
## The time bonus: counts down in steps, and the player is out of time at zero.

signal changed(value: int)
signal expired

const STEP := 100
const SECONDS_PER_STEP := 1.6

var value: int
var _elapsed := 0.0


func _init(start_value: int) -> void:
	value = start_value


func tick(delta: float) -> void:
	if value <= 0:
		return
	_elapsed += delta
	while _elapsed >= SECONDS_PER_STEP and value > 0:
		_elapsed -= SECONDS_PER_STEP
		value = maxi(0, value - STEP)
		changed.emit(value)
		if value == 0:
			expired.emit()
