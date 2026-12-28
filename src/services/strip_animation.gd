class_name StripAnimation
extends Resource
## An animation stored as equal-width frames in one horizontal texture.

@export var texture: Texture2D
@export var frame_count := 1
@export var frames_per_second := 8.0


func duration() -> float:
	return frame_count / frames_per_second


func frame_at(time: float) -> int:
	return int(time * frames_per_second) % frame_count
