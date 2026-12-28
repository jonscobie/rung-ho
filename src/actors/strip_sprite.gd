class_name StripSprite
extends Sprite2D
## Shows a catalog animation. The origin is the bottom centre of the frame.

signal finished

@export var animation := &"":
	set = play
@export var looping := true

var _strip: StripAnimation
var _time := 0.0


func play(animation_name: StringName) -> void:
	if animation_name == animation and _strip != null:
		return
	animation = animation_name
	_time = 0.0
	if is_inside_tree():
		_load_strip()


func _ready() -> void:
	_load_strip()


func _process(delta: float) -> void:
	if _strip == null:
		return
	_time += delta
	if not looping and _time >= _strip.duration():
		frame = _strip.frame_count - 1
		set_process(false)
		finished.emit()
		return
	frame = _strip.frame_at(_time)


func _load_strip() -> void:
	if animation == &"":
		return
	_strip = Assets.strip(animation)
	frame = 0
	texture = _strip.texture
	hframes = _strip.frame_count
	centered = false
	var size := _strip.texture.get_size()
	offset = Vector2(-size.x / hframes / 2.0, -size.y)
	set_process(true)
