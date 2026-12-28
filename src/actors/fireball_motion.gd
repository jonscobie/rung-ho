class_name FireballMotion
extends RefCounted
## Wanders along girders and up or down intact ladders.

const SPEED := 34.0
const CLIMB_SPEED := 26.0
const LADDER_CHANCE := 0.4
const TURN_SECONDS := Vector2(0.8, 2.6)
const EDGE_MARGIN := 6.0

var position: Vector2
var direction := 1

var _geometry: LevelGeometry
var _random: RandomNumberGenerator
var _girder: int
var _ladder: LadderSpan
var _target_girder := LevelGeometry.NONE
var _turn_in: float


func _init(
	geometry: LevelGeometry, random: RandomNumberGenerator, girder: int, start_x: float
) -> void:
	_geometry = geometry
	_random = random
	_girder = girder
	position = Vector2(start_x, geometry.girders[girder].surface_y(start_x))
	_schedule_turn()


func step(delta: float) -> void:
	if _ladder != null:
		_climb(delta)
	else:
		_walk(delta)


func is_climbing() -> bool:
	return _ladder != null


func _walk(delta: float) -> void:
	_turn_in -= delta
	if _turn_in <= 0.0:
		direction = 1 if _random.randf() < 0.5 else -1
		_schedule_turn()
	var girder := _geometry.girders[_girder]
	var low := maxf(girder.start.x, 0.0) + EDGE_MARGIN
	var high := minf(girder.end.x, LevelData.SCREEN.x) - EDGE_MARGIN
	var from_x := position.x
	var to_x := from_x + (direction * SPEED + girder.belt_velocity()) * delta
	if to_x < low:
		direction = 1
	elif to_x > high:
		direction = -1
	to_x = clampf(to_x, minf(low, high), maxf(low, high))
	for ladder in _geometry.ladders:
		if (
			ladder.broken
			or not ladder.reaches_top()
			or not ladder.connects()
			or not _girder in [ladder.upper, ladder.lower]
		):
			continue
		var is_crossed := (ladder.x - from_x) * (ladder.x - to_x) <= 0.0 and ladder.x != from_x
		if is_crossed and _random.randf() < LADDER_CHANCE:
			_ladder = ladder
			_target_girder = ladder.lower if _girder == ladder.upper else ladder.upper
			position = Vector2(ladder.x, girder.surface_y(ladder.x))
			return
	position = Vector2(to_x, girder.surface_y(to_x))


func _climb(delta: float) -> void:
	var target_y := _geometry.girders[_target_girder].surface_y(_ladder.x)
	position.y = move_toward(position.y, target_y, CLIMB_SPEED * delta)
	if is_equal_approx(position.y, target_y):
		_girder = _target_girder
		_ladder = null


func _schedule_turn() -> void:
	_turn_in = _random.randf_range(TURN_SECONDS.x, TURN_SECONDS.y)
