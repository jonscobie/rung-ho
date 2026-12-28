class_name SelectTool
extends EditorTool
## Selects and moves elements, and stretches the selected one by its end handles.

const WHOLE := -1

var _is_dragging := false
var _handle := WHOLE
var _press_point: Vector2
var _start_ends: Array[Vector2i] = []
var _start_position: Vector2i


func press(point: Vector2) -> void:
	_handle = _handle_at(point)
	if _handle == WHOLE:
		document.selected = EditorGeometry.pick(document.level, point)
	document.changed.emit()
	if document.selected == null:
		return
	_is_dragging = true
	_press_point = point
	_start_ends = EditorGeometry.ends(document.level, document.selected)
	if document.selected.type == ElementRef.Type.MARKER:
		_start_position = document.level.markers[document.selected.index].position
	document.begin_change()


func drag(point: Vector2) -> void:
	if not _is_dragging:
		return
	if document.selected.type == ElementRef.Type.MARKER:
		var target := Vector2(_start_position) + point - _press_point
		document.set_marker_position(document.selected, EditorGeometry.snap(target))
	elif _handle == WHOLE:
		_move_line(point)
	else:
		_stretch_line(point)


func release(point: Vector2) -> void:
	if not _is_dragging:
		return
	drag(point)
	_is_dragging = false
	document.end_change()


func _handle_at(point: Vector2) -> int:
	if document.selected == null:
		return WHOLE
	var ends := EditorGeometry.ends(document.level, document.selected)
	for index in ends.size():
		if point.distance_to(ends[index]) <= EditorGeometry.HANDLE_DISTANCE:
			return index
	return WHOLE


## Moves both ends equally, stopping at the edge so that the shape is kept.
func _move_line(point: Vector2) -> void:
	var offset := Vector2i(((point - _press_point) / LevelData.GRID).round()) * LevelData.GRID
	var low := _start_ends[0].min(_start_ends[1])
	var high := _start_ends[0].max(_start_ends[1])
	var limit := Vector2i(LevelData.SCREEN.x, EditorGeometry.BOTTOM)
	offset = offset.clamp(Vector2i(0, LevelData.TOP) - low, limit - high)
	document.set_ends(document.selected, _start_ends[0] + offset, _start_ends[1] + offset)


func _stretch_line(point: Vector2) -> void:
	var anchor := _start_ends[1 - _handle]
	var target := EditorGeometry.snap(point)
	if document.selected.type != ElementRef.Type.GIRDER:
		target.x = anchor.x
	document.set_ends(document.selected, anchor, target)
