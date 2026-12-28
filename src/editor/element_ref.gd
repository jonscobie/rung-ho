class_name ElementRef
extends RefCounted
## Points at one element of a level by its type and list position.

enum Type { GIRDER, LADDER, LIFT, MARKER }

var type: Type
var index: int


func _init(p_type: Type, p_index: int) -> void:
	type = p_type
	index = p_index
