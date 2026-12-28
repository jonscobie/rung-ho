extends GutTest

const EDITOR := preload("res://src/editor/level_editor.tscn")
const DIRECTORY := "user://test_levels"

var _editor: LevelEditor


func before_each() -> void:
	LevelLibrary.new(DIRECTORY).ensure_user_directory()
	for file_name in DirAccess.get_files_at(DIRECTORY):
		DirAccess.remove_absolute(DIRECTORY.path_join(file_name))
	_open(EditorDocument.new())


func after_each() -> void:
	var current := get_tree().current_scene
	if current is GameScreen or current is LevelEditor:
		get_tree().current_scene = null
		current.free()
	Sfx.stop_music()


func _open(document: EditorDocument) -> void:
	_editor = EDITOR.instantiate()
	_editor.document = document
	_editor.library = LevelLibrary.new(DIRECTORY)
	add_child_autofree(_editor)


func _surface() -> EditorSurface:
	return _editor.get_node("%Surface")


func _choose_tool(index: int) -> void:
	var tools := _editor.get_node("%Tools").get_children().filter(
		func(node: Node) -> bool: return not node.is_queued_for_deletion()
	)
	var button: Button = tools[index]
	button.pressed.emit()


func _mouse_drag(from: Vector2, to: Vector2) -> void:
	for step: Array in [[from, true], [to, false]]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = step[0]
		event.pressed = step[1]
		_surface()._gui_input(event)


func _status() -> String:
	var label: Label = _editor.get_node("%Status")
	return label.text


func test_a_level_can_be_built_saved_and_reopened() -> void:
	_choose_tool(1)
	_mouse_drag(Vector2(0, 344), Vector2(640, 344))
	_mouse_drag(Vector2(80, 288), Vector2(560, 288))
	assert_string_contains(_status(), "Add a player")
	_choose_tool(5)
	_mouse_drag(Vector2(100, 340), Vector2(100, 340))
	_choose_tool(6)
	_mouse_drag(Vector2(480, 288), Vector2(480, 288))
	assert_string_contains(_status(), "cannot be reached")
	_choose_tool(2)
	_mouse_drag(Vector2(200, 288), Vector2(200, 344))
	assert_string_contains(_status(), "READY TO PLAY")
	_editor.save()
	assert_false(_editor.document.is_modified())
	var library := LevelLibrary.new(DIRECTORY)
	assert_eq(library.user_paths().size(), 1)
	var result := library.load_level(library.user_paths()[0])
	assert_eq(
		LevelSerializer.to_text(result.level), LevelSerializer.to_text(_editor.document.level)
	)


func test_saving_over_another_level_asks_first() -> void:
	_editor.save()
	var path := _editor.document.path
	var original := FileAccess.get_file_as_string(path)
	_open(EditorDocument.new(TestLevels.two_floors()))
	_editor.document.level.title = "UNTITLED"
	_editor.save()
	var confirm: ConfirmPanel = _editor.get_node("%ConfirmPanel")
	assert_true(confirm.visible)
	assert_eq(FileAccess.get_file_as_string(path), original)
	confirm.get_node("%Yes").emit_signal("pressed")
	assert_ne(FileAccess.get_file_as_string(path), original)


func test_invalid_level_cannot_be_played() -> void:
	_editor.playtest()
	await wait_physics_frames(5)
	assert_false(get_tree().current_scene is GameScreen)
	assert_string_contains(_status(), "FIX FIRST")


func test_playtest_returns_to_the_same_document() -> void:
	var document := EditorDocument.new(TestLevels.two_floors())
	_open(document)
	document.add_girder(Vector2i(0, 200), Vector2i(80, 200))
	_editor.playtest()
	await wait_physics_frames(5)
	var game := get_tree().current_scene as GameScreen
	assert_not_null(game)
	game._exit()
	await wait_physics_frames(5)
	var editor := get_tree().current_scene as LevelEditor
	assert_not_null(editor)
	assert_same(editor.document, document)
	assert_true(editor.document.can_undo())


func test_built_in_levels_open_as_copies() -> void:
	var picker: LevelPicker = _editor.get_node("%LevelPicker")
	picker.open()
	watch_signals(picker)
	picker._choose(0)
	assert_signal_emitted(picker, "level_chosen")
	assert_eq(_editor.document.path, "", "Saving must not target the built-in file")
