class_name Debris
extends Node2D
## Pieces of something smashed, which fly apart and fall away. For show only.

const PIECES := 9
const SECONDS := 0.7
const GRAVITY := 420.0

var colors: Array[Color] = [Color.WHITE]
var _positions := PackedVector2Array()
var _velocities := PackedVector2Array()
var _sizes := PackedVector2Array()
var _age := 0.0


func _ready() -> void:
	for _i in PIECES:
		_positions.append(Vector2(randf_range(-4, 4), randf_range(-10, -2)))
		_velocities.append(Vector2(randf_range(-95, 95), randf_range(-170, -50)))
		_sizes.append(Vector2(randi_range(2, 5), randi_range(1, 3)))


func _process(delta: float) -> void:
	_age += delta
	if _age >= SECONDS:
		queue_free()
		return
	for index in PIECES:
		_velocities[index] += Vector2(0, GRAVITY * delta)
		_positions[index] += _velocities[index] * delta
	queue_redraw()


func _draw() -> void:
	for index in PIECES:
		var color := colors[index % colors.size()]
		color.a = 1.0 - _age / SECONDS
		draw_rect(Rect2(_positions[index].round(), _sizes[index]), color)
