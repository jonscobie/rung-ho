class_name LevelPicker
extends MenuPanel
## Lists level files and reports the one chosen.

signal level_chosen(level: LevelData, path: String)

## True in the editor, which also offers the built-in levels as new copies.
@export var for_editing := false

var library := LevelLibrary.new()

@onready var _list: ItemList = %List
@onready var _message: Label = %Message


func _ready() -> void:
	super()
	_list.item_activated.connect(_choose)
	_list.item_clicked.connect(_on_item_clicked)
	var folder: Button = %Folder
	folder.pressed.connect(_open_folder)
	var back: Button = %Back
	back.pressed.connect(close)


func _opened() -> void:
	_message.text = "CLICK A LEVEL, OR PRESS ENTER"
	_list.clear()
	for path in library.user_paths():
		_add_row(path, "")
	if for_editing:
		for path in library.built_in_paths():
			_add_row(path, "COPY OF ")
	if _list.item_count == 0:
		_message.text = "NO CUSTOM LEVELS YET"
		var back: Button = %Back
		back.grab_focus()
	else:
		_list.select(0)
		_list.grab_focus()


func _add_row(path: String, prefix: String) -> void:
	var result := library.load_level(path)
	var text := prefix + result.level.title if result.is_ok() else path.get_file()
	var index := _list.add_item(text if result.is_ok() else "%s (UNREADABLE)" % text)
	_list.set_item_metadata(index, path)


func _choose(index: int) -> void:
	var path: String = _list.get_item_metadata(index)
	# Unfinished levels can be opened for editing, but not played.
	var result := library.load_level(path) if for_editing else library.load_playable(path)
	if not result.is_ok():
		_message.text = result.error
		return
	close()
	var is_built_in := path.begins_with(LevelLibrary.BUILT_IN_DIRECTORY)
	level_chosen.emit(result.level, "" if is_built_in else path)


func _on_item_clicked(index: int, _at: Vector2, button: int) -> void:
	if button == MOUSE_BUTTON_LEFT:
		_choose(index)


func _open_folder() -> void:
	if library.ensure_user_directory() == OK:
		OS.shell_open(ProjectSettings.globalize_path(library.user_directory()))
