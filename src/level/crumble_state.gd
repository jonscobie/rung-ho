class_name CrumbleState
extends RefCounted
## A crumbling girder: solid until stepped on, then shaking, then gone, then back.

enum Phase { SOLID, SHAKING, GONE }

const SHAKE_SECONDS := 0.8
const GONE_SECONDS := 3.5

var phase := Phase.SOLID
var _time_left := 0.0


func step_on() -> void:
	if phase == Phase.SOLID:
		phase = Phase.SHAKING
		_time_left = SHAKE_SECONDS


func tick(delta: float) -> void:
	if phase == Phase.SOLID:
		return
	_time_left -= delta
	if _time_left > 0.0:
		return
	if phase == Phase.SHAKING:
		phase = Phase.GONE
		_time_left = GONE_SECONDS
	else:
		phase = Phase.SOLID
