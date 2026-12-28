class_name LadderData
extends RefCounted
## A vertical ladder. A broken one has its middle section missing.

var x: int
var top: int
var bottom: int
var broken: bool


func _init(p_x: int, y1: int, y2: int, p_broken := false) -> void:
	x = p_x
	top = mini(y1, y2)
	bottom = maxi(y1, y2)
	broken = p_broken
