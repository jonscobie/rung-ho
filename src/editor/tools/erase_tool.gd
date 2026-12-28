class_name EraseTool
extends EditorTool
## Removes whatever is clicked.


func press(point: Vector2) -> void:
	var element := EditorGeometry.pick(document.level, point)
	if element != null:
		document.remove(element)
