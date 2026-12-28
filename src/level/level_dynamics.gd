class_name LevelDynamics
extends RefCounted
## Advances the parts of a level that change during play, and keeps its geometry in step.

## A crumbling girder has disappeared or returned.
signal girder_changed(index: int, is_solid: bool)

## A moving ladder's cycle: extended, sliding down, retracted, sliding up.
const EXTENDED_SECONDS := 3.0
const SLIDE_SECONDS := 1.0
const RETRACTED_SECONDS := 1.5
const CYCLE_SECONDS := EXTENDED_SECONDS + SLIDE_SECONDS + RETRACTED_SECONDS + SLIDE_SECONDS

var _geometry: LevelGeometry
var _crumbles: Dictionary[int, CrumbleState] = {}
var _time := 0.0


func _init(geometry: LevelGeometry) -> void:
	_geometry = geometry
	for index in geometry.girders.size():
		if geometry.girders[index].is_crumbling():
			_crumbles[index] = CrumbleState.new()


## How far a moving ladder has slid down at a time in its cycle: 0 extended, 1 retracted.
static func retraction_at(time: float) -> float:
	var t := fposmod(time, CYCLE_SECONDS) - EXTENDED_SECONDS
	if t <= 0.0:
		return 0.0
	if t < SLIDE_SECONDS:
		return t / SLIDE_SECONDS
	t -= SLIDE_SECONDS + RETRACTED_SECONDS
	return 1.0 if t <= 0.0 else 1.0 - t / SLIDE_SECONDS


func step(delta: float) -> void:
	_time += delta
	for ladder in _geometry.ladders:
		if ladder.moving:
			ladder.retraction = retraction_at(_time)
	for index in _crumbles:
		var state := _crumbles[index]
		var was_solid := state.phase != CrumbleState.Phase.GONE
		state.tick(delta)
		var is_solid := state.phase != CrumbleState.Phase.GONE
		if is_solid != was_solid:
			_geometry.set_solid(index, is_solid)
			girder_changed.emit(index, is_solid)


## Tells the level that the player is standing at a point.
func stand_at(feet: Vector2) -> void:
	var index := _geometry.nearest_surface(feet, 3.0)
	if _crumbles.has(index):
		_crumbles[index].step_on()


func is_shaking(index: int) -> bool:
	return _crumbles.has(index) and _crumbles[index].phase == CrumbleState.Phase.SHAKING


## True if anything needs redrawing every frame.
func is_animated() -> bool:
	return (
		not _crumbles.is_empty()
		or _geometry.ladders.any(func(ladder: LadderSpan) -> bool: return ladder.moving)
		or _geometry.girders.any(
			func(girder: GirderData) -> bool: return girder.belt_velocity() != 0.0
		)
	)
