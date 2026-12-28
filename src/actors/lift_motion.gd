class_name LiftMotion
extends RefCounted
## Height of a lift over time: from the bottom to the top and back, pausing at each end.

const SPEED := 36.0
const PAUSE_SECONDS := 1.0

var y: float

var _top: float
var _bottom: float
var _is_rising := true
var _pause_left := PAUSE_SECONDS


func _init(lift: LiftData) -> void:
	_top = lift.top
	_bottom = lift.bottom
	y = _bottom


func step(delta: float) -> void:
	if _pause_left > 0.0:
		_pause_left -= delta
		return
	var target := _top if _is_rising else _bottom
	y = move_toward(y, target, SPEED * delta)
	if y == target:
		_is_rising = not _is_rising
		_pause_left = PAUSE_SECONDS
