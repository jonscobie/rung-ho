class_name Surround
extends Control
## Covers everything on the screen that is outside the level.

const COLOR := Color(0.02, 0.022, 0.045)

var _level := Rect2()


func _ready() -> void:
	resized.connect(queue_redraw)


func cover_outside(level: Rect2) -> void:
	if level != _level:
		_level = level
		queue_redraw()


func _draw() -> void:
	var inside := _level.intersection(Rect2(Vector2.ZERO, size))
	draw_rect(Rect2(0, 0, inside.position.x, size.y), COLOR)
	draw_rect(Rect2(inside.end.x, 0, size.x - inside.end.x, size.y), COLOR)
	draw_rect(Rect2(inside.position.x, 0, inside.size.x, inside.position.y), COLOR)
	draw_rect(Rect2(inside.position.x, inside.end.y, inside.size.x, size.y - inside.end.y), COLOR)
