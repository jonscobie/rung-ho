class_name LevelCanvas
extends Node2D
## Draws the girders and ladders of a level. Used by both the game and the editor.

const COLUMN := 4
const RUNG_HEIGHT := 4.0
const RAIL_COLOR := Color(0.36, 0.4, 0.5, 0.5)
const RAIL_INSET := 2.0
const SURFACE_STRIPS: Dictionary[GirderData.Surface, StringName] = {
	GirderData.Surface.NORMAL: &"girder",
	GirderData.Surface.BELT_LEFT: &"belt_left",
	GirderData.Surface.BELT_RIGHT: &"belt",
	GirderData.Surface.CRUMBLING: &"crumbling",
}

var level: LevelData:
	set(value):
		level = value
		_geometry = LevelGeometry.new(level)
		queue_redraw()

var _geometry: LevelGeometry
var _dynamics: LevelDynamics
var _time := 0.0


## Follows a level in play, instead of drawing it at rest.
func animate(geometry: LevelGeometry, dynamics: LevelDynamics) -> void:
	_geometry = geometry
	_dynamics = dynamics


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func _process(delta: float) -> void:
	if _dynamics != null and _dynamics.is_animated():
		_time += delta
		queue_redraw()


func _draw() -> void:
	if level == null:
		return
	for lift in level.lifts:
		_draw_rails(lift)
	for ladder in _geometry.ladders:
		_draw_ladder(ladder)
	for index in level.girders.size():
		if _geometry.is_solid(index):
			_draw_girder(level.girders[index], _shake(index))


func _shake(index: int) -> float:
	if _dynamics == null or not _dynamics.is_shaking(index):
		return 0.0
	return 1.0 if fmod(_time, 0.1) < 0.05 else 0.0


## Slopes are drawn as narrow columns at whole pixels, which gives them a stepped look.
func _draw_girder(girder: GirderData, drop: float) -> void:
	var texture := Assets.strip(SURFACE_STRIPS[girder.surface]).texture
	var height := texture.get_height()
	# The texture repeats, so belts scroll by moving the source sideways.
	var shift := roundi(_time * girder.belt_velocity())
	for x in range(girder.start.x, girder.end.x, COLUMN):
		var width := mini(COLUMN, girder.end.x - x)
		var y := roundf(girder.surface_y(x + width / 2.0)) + drop
		draw_texture_rect_region(
			texture, Rect2(x, y, width, height), Rect2(x - shift, 0, width, height)
		)


## Shows where a lift travels. The moving platform itself is an actor.
func _draw_rails(lift: LiftData) -> void:
	for x: float in [lift.left() + RAIL_INSET, lift.right() - RAIL_INSET]:
		draw_line(Vector2(x, lift.top), Vector2(x, lift.bottom), RAIL_COLOR, 1.0)


func _draw_ladder(ladder: LadderSpan) -> void:
	var texture := Assets.strip(&"ladder_moving" if ladder.moving else &"ladder").texture
	var size := texture.get_size()
	var left := ladder.x - size.x / 2.0
	var y := ladder.bottom
	while y > ladder.top:
		var height := minf(RUNG_HEIGHT, y - ladder.top)
		y -= height
		if ladder.has_rungs_at(y + height / 2.0):
			var source := Rect2(0, size.y - height, size.x, height)
			draw_texture_rect_region(texture, Rect2(left, roundf(y), size.x, height), source)
