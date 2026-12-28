class_name BarrelMotion
extends RefCounted
## Moves a barrel along girders and down ladders. Independent of the physics engine,
## so a given random seed always produces the same path.

enum Mode { FALL, ROLL, LADDER }

const GRAVITY := 500.0
const LADDER_SPEED := 70.0
const FALL_DRIFT := 0.5
const WALL_MARGIN := 6.0
## Height difference a barrel rolls over when passing between girders.
const STEP := 4.0
const EXIT_MARGIN := 12.0

var position: Vector2
var mode := Mode.FALL
var direction: int

var _geometry: LevelGeometry
var _random: RandomNumberGenerator
var _tuning: LevelTuning
var _fall_speed := 0.0
var _girder := LevelGeometry.NONE
var _ladder: LadderSpan
var _has_rolled := false


func _init(
	geometry: LevelGeometry,
	random: RandomNumberGenerator,
	tuning: LevelTuning,
	start: Vector2,
	start_direction: int
) -> void:
	_geometry = geometry
	_random = random
	_tuning = tuning
	position = start
	direction = start_direction


func step(delta: float) -> void:
	match mode:
		Mode.FALL:
			_fall(delta)
		Mode.ROLL:
			_roll(delta)
		Mode.LADDER:
			_descend(delta)


## True once the barrel has left the screen for good.
func is_gone() -> bool:
	var width := float(LevelData.SCREEN.x)
	return (
		position.x < -EXIT_MARGIN
		or position.x > width + EXIT_MARGIN
		or position.y > LevelData.SCREEN.y + EXIT_MARGIN
	)


func _fall(delta: float) -> void:
	_fall_speed += GRAVITY * delta
	var from_y := position.y
	position.x = clampf(
		position.x + direction * _tuning.barrel_speed * FALL_DRIFT * delta,
		WALL_MARGIN,
		LevelData.SCREEN.x - WALL_MARGIN
	)
	position.y += _fall_speed * delta
	var landed_on := _geometry.landing(position.x, from_y, position.y)
	if landed_on != LevelGeometry.NONE:
		_start_rolling(landed_on)


func _roll(delta: float) -> void:
	if not _geometry.is_solid(_girder):
		_fall_speed = 0.0
		mode = Mode.FALL
		return
	var belt := _geometry.girders[_girder].belt_velocity()
	var from_x := position.x
	var to_x := from_x + (direction * _tuning.barrel_speed + belt) * delta
	for ladder in _geometry.ladders:
		if ladder.upper != _girder or ladder.lower == LadderSpan.NONE or not ladder.reaches_top():
			continue
		var is_crossed := (
			(ladder.x - from_x) * direction > 0.0 and (to_x - ladder.x) * direction >= 0.0
		)
		if is_crossed and _random.randf() < _tuning.ladder_chance:
			_ladder = ladder
			position = Vector2(ladder.x, ladder.top)
			mode = Mode.LADDER
			return
	position.x = to_x
	if not _geometry.girders[_girder].contains_x(to_x):
		var next := _geometry.nearest_surface(position, STEP)
		if next == LevelGeometry.NONE:
			_leave_girder(to_x)
			return
		_girder = next
	position.y = _geometry.girders[_girder].surface_y(to_x)


## Barrels fall from an open end, but roll out of sight at the edge of the screen.
func _leave_girder(x: float) -> void:
	if x > 0.0 and x < LevelData.SCREEN.x:
		_fall_speed = 0.0
		mode = Mode.FALL


func _descend(delta: float) -> void:
	position.y += LADDER_SPEED * delta
	if position.y >= _ladder.bottom:
		_start_rolling(_ladder.lower)


func _start_rolling(girder: int) -> void:
	_girder = girder
	_fall_speed = 0.0
	mode = Mode.ROLL
	position.y = _geometry.girders[girder].surface_y(position.x)
	var downhill := _geometry.girders[girder].downhill()
	if downhill != 0:
		direction = downhill
	elif _geometry.girders[girder].belt_velocity() != 0.0:
		direction = signi(roundi(_geometry.girders[girder].belt_velocity()))
	elif _has_rolled:
		direction = -direction
	_has_rolled = true
