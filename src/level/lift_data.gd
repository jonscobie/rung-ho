class_name LiftData
extends RefCounted
## A platform that travels up and down between two heights. x is its centre.

const WIDTH := 32

var x: int
var top: int
var bottom: int


func _init(p_x: int, y1: int, y2: int) -> void:
	x = p_x
	top = mini(y1, y2)
	bottom = maxi(y1, y2)


func left() -> float:
	return x - WIDTH / 2.0


func right() -> float:
	return x + WIDTH / 2.0
