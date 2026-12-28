class_name EditorTool
extends RefCounted
## Base for editor tools. Points are in level coordinates and are not yet snapped.

var document: EditorDocument


func _init(p_document: EditorDocument) -> void:
	document = p_document


func press(_point: Vector2) -> void:
	pass


func drag(_point: Vector2) -> void:
	pass


func release(_point: Vector2) -> void:
	pass


## The line being drawn, as two points, or empty.
func preview() -> PackedVector2Array:
	return PackedVector2Array()


## The object that would be placed, or -1.
func ghost_kind() -> int:
	return -1
