class_name GirderData
extends RefCounted
## A walkable line. The start is always the left end.

var start: Vector2i
var end: Vector2i


func _init(from: Vector2i, to: Vector2i) -> void:
	start = from if from.x <= to.x else to
	end = to if from.x <= to.x else from


func contains_x(x: float) -> bool:
	return x >= start.x and x <= end.x


## Height of the walking surface. Only meaningful where contains_x() is true.
func surface_y(x: float) -> float:
	if start.x == end.x:
		return start.y
	return remap(x, start.x, end.x, start.y, end.y)


## Positive when the girder drops towards the right.
func slope() -> float:
	if start.x == end.x:
		return 0.0
	return float(end.y - start.y) / float(end.x - start.x)


## Direction a barrel rolls: -1 left, 1 right, 0 when level.
func downhill() -> int:
	return signi(end.y - start.y)


func length() -> int:
	return end.x - start.x
