class_name LevelEditor
extends Control
## The level editor screen: connects the toolbar, tools, dialogs and document.

const ICON_SIZE := 18
## Hint and icon for each tool that draws a line, in toolbar order.
const LINE_TOOLS: Dictionary[LineTool.Shape, Array] = {
	LineTool.Shape.GIRDER: ["Girder: drag", &"girder"],
	LineTool.Shape.BELT: ["Conveyor belt: drag in the direction it runs", &"belt"],
	LineTool.Shape.CRUMBLING: ["Crumbling girder: drag", &"crumbling"],
	LineTool.Shape.LADDER: ["Ladder: drag", &"icon_ladder"],
	LineTool.Shape.BROKEN_LADDER: ["Broken ladder: drag", &"icon_broken"],
	LineTool.Shape.MOVING_LADDER: ["Moving ladder: drag", &"icon_moving"],
	LineTool.Shape.LIFT: ["Lift: drag its travel", &"lift"],
}

var document := EditorDocument.new()
var library := LevelLibrary.new()

var _tool_group := ButtonGroup.new()
var _issues: Array[LevelIssue] = []

@onready var _surface: EditorSurface = %Surface
@onready var _tools: HBoxContainer = %Tools
@onready var _undo: Button = %Undo
@onready var _redo: Button = %Redo
@onready var _status: Label = %Status
@onready var _picker: LevelPicker = %LevelPicker
@onready var _details: DetailsPanel = %DetailsPanel
@onready var _confirm: ConfirmPanel = %ConfirmPanel


func _ready() -> void:
	_picker.library = library
	_picker.level_chosen.connect(_on_level_chosen)
	_connect_button("%Undo", _undo_change)
	_connect_button("%Redo", _redo_change)
	_connect_button("%New", _new_level)
	_connect_button("%Open", _open_level)
	_connect_button("%Save", save)
	_connect_button("%Details", _open_details)
	_connect_button("%Test", playtest)
	_connect_button("%Exit", _exit)
	_use_document(document)


## Shortcuts are handled here so that text fields and dialogs take priority.
func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or _is_dialog_open():
		return
	match key.get_keycode_with_modifiers():
		KEY_MASK_CTRL | KEY_Z:
			_undo_change()
		KEY_MASK_CTRL | KEY_Y, KEY_MASK_CTRL | KEY_MASK_SHIFT | KEY_Z:
			_redo_change()
		KEY_MASK_CTRL | KEY_S:
			save()
		KEY_F5:
			playtest()
		KEY_DELETE, KEY_BACKSPACE:
			if document.selected != null:
				document.remove(document.selected)
		KEY_ESCAPE:
			_exit()
		_:
			return
	get_viewport().set_input_as_handled()


func save() -> void:
	if not document.path.is_empty():
		_save_to(document.path)
		return
	var path := library.path_for_title(document.level.title)
	if FileAccess.file_exists(path):
		_confirm.ask(
			"%s ALREADY EXISTS.\nREPLACE IT?" % path.get_file(), "REPLACE", _save_to.bind(path)
		)
	else:
		_save_to(path)


func playtest() -> void:
	if not _issues.is_empty():
		_show_issues()
		return
	var level := LevelSerializer.copy(document.level)
	SceneRouter.play_level(level, SceneRouter.show_editor.bind(document))


func _use_document(value: EditorDocument) -> void:
	if document.changed.is_connected(_refresh):
		document.changed.disconnect(_refresh)
	document = value
	document.changed.connect(_refresh)
	_details.document = document
	_build_tools()
	_surface.document = document
	_refresh()


func _build_tools() -> void:
	for child in _tools.get_children():
		child.queue_free()
	_add_tool("Select, move and stretch", &"icon_select", SelectTool.new(document))
	for shape: LineTool.Shape in LINE_TOOLS:
		var row: Array = LINE_TOOLS[shape]
		var line_hint: String = row[0]
		var icon: StringName = row[1]
		_add_tool(line_hint, icon, LineTool.new(document, shape))
	for kind: MarkerData.Kind in MarkerData.Kind.values():
		var hint := MarkerData.NAMES[kind].capitalize()
		_add_tool(hint, EditorGeometry.MARKER_STRIPS[kind], MarkerTool.new(document, kind))
	_add_tool("Delete: click", &"icon_erase", EraseTool.new(document))


func _add_tool(hint: String, icon: StringName, tool: EditorTool) -> void:
	var button := Button.new()
	button.tooltip_text = hint
	button.toggle_mode = true
	button.button_group = _tool_group
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(ICON_SIZE + 2, ICON_SIZE)
	button.icon = _first_frame(icon)
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.pressed.connect(_select_tool.bind(tool))
	_tools.add_child(button)
	if tool is SelectTool:
		button.button_pressed = true
		_select_tool(tool)


func _first_frame(strip_name: StringName) -> Texture2D:
	var strip := Assets.strip(strip_name)
	var frame := AtlasTexture.new()
	frame.atlas = strip.texture
	frame.region = Rect2(
		0, 0, strip.texture.get_width() / float(strip.frame_count), strip.texture.get_height()
	)
	return frame


func _select_tool(tool: EditorTool) -> void:
	_surface.tool = tool
	_surface.queue_redraw()


func _refresh() -> void:
	_issues = LevelValidator.validate(document.level)
	_surface.issues = _issues
	_surface.queue_redraw()
	_undo.disabled = not document.can_undo()
	_redo.disabled = not document.can_redo()
	var state := " *" if document.is_modified() else ""
	var problem := "READY TO PLAY" if _issues.is_empty() else _issues[0].message
	_status.modulate = Color.WHITE
	_status.text = "%s%s   %s" % [document.level.title, state, problem]


func _show_issues() -> void:
	_status.text = "FIX FIRST: %s" % _issues[0].message
	_status.modulate = EditorSurface.ISSUE_COLOR


func _undo_change() -> void:
	document.undo()


func _redo_change() -> void:
	document.redo()


func _save_to(path: String) -> void:
	var error := library.save_level(document.level, path)
	if error != OK:
		_status.text = "COULD NOT SAVE: %s" % error_string(error)
		_status.modulate = EditorSurface.ISSUE_COLOR
		return
	document.mark_saved(path)
	_status.text = "SAVED AS %s" % path.get_file()


func _new_level() -> void:
	_if_changes_can_be_lost(func() -> void: _use_document(EditorDocument.new()))


func _open_level() -> void:
	_if_changes_can_be_lost(_picker.open)


func _open_details() -> void:
	_details.open()


func _exit() -> void:
	_if_changes_can_be_lost(SceneRouter.show_title)


func _if_changes_can_be_lost(action: Callable) -> void:
	if document.is_modified():
		_confirm.ask("DISCARD UNSAVED CHANGES?", "DISCARD", action)
	else:
		action.call()


func _on_level_chosen(level: LevelData, path: String) -> void:
	_use_document(EditorDocument.new(level, path))


func _is_dialog_open() -> bool:
	return _picker.visible or _details.visible or _confirm.visible


func _connect_button(path: NodePath, action: Callable) -> void:
	var button: Button = get_node(path)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
