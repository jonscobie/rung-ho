class_name MarkerTool
extends EditorTool
## Places an object with a click.

var _kind: MarkerData.Kind


func _init(p_document: EditorDocument, kind: MarkerData.Kind) -> void:
	super(p_document)
	_kind = kind


func press(point: Vector2) -> void:
	document.add_marker(_kind, EditorGeometry.snap(point))


func ghost_kind() -> int:
	return _kind
