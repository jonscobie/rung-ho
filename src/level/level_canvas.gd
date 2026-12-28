class_name LevelCanvas
extends Node2D
## Draws the girders and ladders of a level. Used by both the game and the editor.

const COLUMN := 4
const RUNG_HEIGHT := 4.0
const RAIL_COLOR := Color(0.36, 0.4, 0.5, 0.5)
const RAIL_INSET := 2.0

var level: LevelData:
	set(value):
		level = value
		queue_redraw()

@onready var _girder_texture: Texture2D = Assets.strip(&"girder").texture
@onready var _ladder_texture: Texture2D = Assets.strip(&"ladder").texture


func _draw() -> void:
	if level == null:
		return
	for lift in level.lifts:
		_draw_rails(lift)
	for ladder in LevelGeometry.new(level).ladders:
		_draw_ladder(ladder)
	for girder in level.girders:
		_draw_girder(girder)


## Slopes are drawn as narrow columns at whole pixels, which gives them a stepped look.
func _draw_girder(girder: GirderData) -> void:
	var height := _girder_texture.get_height()
	for x in range(girder.start.x, girder.end.x, COLUMN):
		var width := mini(COLUMN, girder.end.x - x)
		var y := roundf(girder.surface_y(x + width / 2.0))
		var source := Rect2(x % _girder_texture.get_width(), 0, width, height)
		draw_texture_rect_region(_girder_texture, Rect2(x, y, width, height), source)


## Shows where a lift travels. The moving platform itself is an actor.
func _draw_rails(lift: LiftData) -> void:
	for x: float in [lift.left() + RAIL_INSET, lift.right() - RAIL_INSET]:
		draw_line(Vector2(x, lift.top), Vector2(x, lift.bottom), RAIL_COLOR, 1.0)


func _draw_ladder(ladder: LadderSpan) -> void:
	var size := _ladder_texture.get_size()
	var left := ladder.x - size.x / 2.0
	var y := ladder.bottom
	while y > ladder.top:
		var height := minf(RUNG_HEIGHT, y - ladder.top)
		y -= height
		if ladder.has_rungs_at(y + height / 2.0):
			var source := Rect2(0, size.y - height, size.x, height)
			draw_texture_rect_region(
				_ladder_texture, Rect2(left, roundf(y), size.x, height), source
			)
