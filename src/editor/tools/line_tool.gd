class_name LineTool
extends EditorTool
## Draws a girder, ladder or lift by dragging from one end to the other.

enum Shape { GIRDER, LADDER, BROKEN_LADDER, LIFT }

var _shape: Shape
var _is_drawing := false
var _from: Vector2i
var _to: Vector2i


func _init(p_document: EditorDocument, shape: Shape) -> void:
	super(p_document)
	_shape = shape


func press(point: Vector2) -> void:
	_is_drawing = true
	_from = EditorGeometry.snap(point)
	_to = _from


func drag(point: Vector2) -> void:
	if not _is_drawing:
		return
	_to = EditorGeometry.snap(point)
	if _shape != Shape.GIRDER:
		_to.x = _from.x


func release(point: Vector2) -> void:
	if not _is_drawing:
		return
	drag(point)
	_is_drawing = false
	match _shape:
		Shape.GIRDER:
			document.add_girder(_from, _to)
		Shape.LIFT:
			document.add_lift(_from.x, _from.y, _to.y)
		_:
			document.add_ladder(_from.x, _from.y, _to.y, _shape == Shape.BROKEN_LADDER)


func preview() -> PackedVector2Array:
	return PackedVector2Array([_from, _to]) if _is_drawing else PackedVector2Array()
