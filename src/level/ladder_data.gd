class_name LadderData
extends RefCounted
## A vertical ladder. A broken one has its middle section missing.
## The upper half of a moving one slides down and back up at intervals.

var x: int
var top: int
var bottom: int
var broken: bool
var moving: bool


func _init(p_x: int, y1: int, y2: int, p_broken := false, p_moving := false) -> void:
	x = p_x
	top = mini(y1, y2)
	bottom = maxi(y1, y2)
	broken = p_broken
	moving = p_moving
