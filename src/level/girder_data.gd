class_name GirderData
extends RefCounted
## A walkable line. The start is always the left end.

enum Surface { NORMAL, BELT_LEFT, BELT_RIGHT, CRUMBLING }

## Names used in level files. Order matches Surface.
const SURFACE_NAMES: Array[String] = ["normal", "belt_left", "belt_right", "crumbling"]
const BELT_SPEED := 28.0

var start: Vector2i
var end: Vector2i
var surface: Surface


func _init(from: Vector2i, to: Vector2i, p_surface := Surface.NORMAL) -> void:
	start = from if from.x <= to.x else to
	end = to if from.x <= to.x else from
	surface = p_surface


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


## Horizontal speed at which a belt carries things. Zero for other surfaces.
func belt_velocity() -> float:
	match surface:
		Surface.BELT_LEFT:
			return -BELT_SPEED
		Surface.BELT_RIGHT:
			return BELT_SPEED
	return 0.0


func is_crumbling() -> bool:
	return surface == Surface.CRUMBLING
