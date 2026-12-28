class_name Surround
extends Control
## Covers everything outside the 640x360 level when the screen is wider or taller than that.

const COLOR := Color(0.02, 0.022, 0.045)


func _ready() -> void:
	resized.connect(queue_redraw)


## Where the top left of a centred level goes on a screen of this size.
static func level_origin(screen: Vector2) -> Vector2:
	return ((screen - Vector2(LevelData.SCREEN)) / 2.0).floor()


func _draw() -> void:
	var level := Rect2(level_origin(size), LevelData.SCREEN)
	draw_rect(Rect2(0, 0, level.position.x, size.y), COLOR)
	draw_rect(Rect2(level.end.x, 0, size.x - level.end.x, size.y), COLOR)
	draw_rect(Rect2(level.position.x, 0, level.size.x, level.position.y), COLOR)
	draw_rect(Rect2(level.position.x, level.end.y, level.size.x, size.y - level.end.y), COLOR)
