class_name EditorSurface
extends Control
## The drawing area: shows the level and passes mouse input to the active tool.

const GRID_COLOR := Color(1, 1, 1, 0.07)
const SELECT_COLOR := Color(1, 0.82, 0.25)
const ISSUE_COLOR := Color(1, 0.3, 0.3)
const GHOST_COLOR := Color(1, 1, 1, 0.5)
const HANDLE_SIZE := Vector2(5, 5)

var document: EditorDocument:
	set = set_document
var tool: EditorTool
var issues: Array[LevelIssue] = []

var _mouse := Vector2.ZERO

@onready var _canvas := LevelCanvas.new()


func _ready() -> void:
	_canvas.show_behind_parent = true
	add_child(_canvas)


func set_document(value: EditorDocument) -> void:
	if document != null:
		document.changed.disconnect(refresh)
	document = value
	document.changed.connect(refresh)
	refresh()


func refresh() -> void:
	_canvas.level = document.level
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		_mouse = motion.position
		if motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
			tool.drag(motion.position)
		queue_redraw()
		return
	var button := event as InputEventMouseButton
	if button == null or button.button_index != MOUSE_BUTTON_LEFT:
		return
	if button.pressed:
		grab_focus()
		tool.press(button.position)
	else:
		tool.release(button.position)
	queue_redraw()


func _draw() -> void:
	_draw_grid()
	var geometry := LevelGeometry.new(document.level)
	for lift in document.level.lifts:
		draw_texture(Assets.strip(&"lift").texture, Vector2(lift.left(), lift.bottom))
	for marker in document.level.markers:
		_draw_marker(geometry, marker, Color.WHITE)
	_draw_ghost(geometry)
	_draw_selection(geometry)
	for issue in issues:
		if issue.has_position():
			draw_arc(issue.position, 9.0, 0.0, TAU, 20, ISSUE_COLOR, 1.0)
	var line := tool.preview()
	if line.size() == 2:
		draw_line(line[0], line[1], SELECT_COLOR, 2.0)


func _draw_grid() -> void:
	const STEP := LevelData.GRID * 2
	for x in range(0, LevelData.SCREEN.x + 1, STEP):
		draw_line(Vector2(x, LevelData.TOP), Vector2(x, EditorGeometry.BOTTOM), GRID_COLOR)
	for y in range(LevelData.TOP, EditorGeometry.BOTTOM + 1, STEP):
		draw_line(Vector2(0, y), Vector2(LevelData.SCREEN.x, y), GRID_COLOR)


func _draw_marker(geometry: LevelGeometry, marker: MarkerData, color: Color) -> void:
	var rect := EditorGeometry.marker_rect(geometry, marker)
	var texture := Assets.strip(EditorGeometry.MARKER_STRIPS[marker.kind]).texture
	draw_texture_rect_region(texture, rect, Rect2(Vector2.ZERO, rect.size), color)


func _draw_ghost(geometry: LevelGeometry) -> void:
	if tool.ghost_kind() < 0 or _mouse.y < LevelData.TOP:
		return
	var kind := tool.ghost_kind() as MarkerData.Kind
	_draw_marker(geometry, MarkerData.new(kind, EditorGeometry.snap(_mouse)), GHOST_COLOR)


func _draw_selection(geometry: LevelGeometry) -> void:
	var element := document.selected
	if element == null:
		return
	if element.type == ElementRef.Type.MARKER:
		var marker := document.level.markers[element.index]
		draw_rect(EditorGeometry.marker_rect(geometry, marker).grow(1), SELECT_COLOR, false)
		return
	var ends := EditorGeometry.ends(document.level, element)
	draw_line(ends[0], ends[1], SELECT_COLOR, 1.0)
	for end in ends:
		draw_rect(Rect2(Vector2(end) - HANDLE_SIZE / 2.0, HANDLE_SIZE), SELECT_COLOR)
