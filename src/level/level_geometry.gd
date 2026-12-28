class_name LevelGeometry
extends RefCounted
## Answers spatial questions about a level's girders and ladders.
## Shared by hazards, ladder rules and the validator, without using the physics engine.

const NONE := -1
## How far a ladder end may be from a girder surface and still attach to it.
const ATTACH_DISTANCE := 8.0

var girders: Array[GirderData]
var ladders: Array[LadderSpan] = []
var lifts: Array[LiftData]
## Crumbling girders that are currently missing.
var _missing: Dictionary[int, bool] = {}


func _init(level: LevelData) -> void:
	girders = level.girders
	lifts = level.lifts
	for ladder in level.ladders:
		ladders.append(_resolve(ladder))


func is_solid(index: int) -> bool:
	return not _missing.has(index)


func set_solid(index: int, value: bool) -> void:
	if value:
		_missing.erase(index)
	else:
		_missing[index] = true


## The first girder crossed when falling at x from one height to another, or NONE.
func landing(x: float, from_y: float, to_y: float) -> int:
	var best := NONE
	var best_y := INF
	for index in girders.size():
		var girder := girders[index]
		if not is_solid(index) or not girder.contains_x(x):
			continue
		var y := girder.surface_y(x)
		if y >= from_y and y <= to_y and y < best_y:
			best = index
			best_y = y
	return best


## The girder whose surface is closest to a point, within a vertical distance, or NONE.
func nearest_surface(point: Vector2, distance: float) -> int:
	var best := NONE
	var best_distance := distance
	for index in girders.size():
		if not is_solid(index) or not girders[index].contains_x(point.x):
			continue
		var gap := absf(girders[index].surface_y(point.x) - point.y)
		if gap <= best_distance:
			best = index
			best_distance = gap
	return best


func _resolve(ladder: LadderData) -> LadderSpan:
	var span := LadderSpan.new()
	span.x = ladder.x
	span.broken = ladder.broken
	span.moving = ladder.moving
	span.top = ladder.top
	span.bottom = ladder.bottom
	span.upper = nearest_surface(Vector2(ladder.x, ladder.top), ATTACH_DISTANCE)
	span.lower = nearest_surface(Vector2(ladder.x, ladder.bottom), ATTACH_DISTANCE)
	if span.upper != NONE:
		span.top = girders[span.upper].surface_y(span.x)
	if span.lower != NONE:
		span.bottom = girders[span.lower].surface_y(span.x)
	return span
