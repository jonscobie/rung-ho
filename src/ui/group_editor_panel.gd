class_name GroupEditorPanel
extends MenuPanel
## Edits a group's title and the levels in it. Nothing changes until it is saved.

signal saved(group: LevelGroup)

## Leaves room for the larger buttons.
const PHONE_LIST_HEIGHT := 118

var _group: LevelGroup
var _references := PackedStringArray()

@onready var _title: LineEdit = %GroupTitle
@onready var _available: ItemList = %Available
@onready var _chosen: ItemList = %Chosen
@onready var _message: Label = %Message


func _ready() -> void:
	super()
	_title.max_length = LevelSerializer.MAX_NAME_LENGTH
	if Device.is_phone:
		for list: ItemList in [_available, _chosen]:
			list.custom_minimum_size.y = PHONE_LIST_HEIGHT
	_available.item_activated.connect(_add.unbind(1))
	_chosen.item_activated.connect(_remove.unbind(1))
	_connect_button("%Add", _add)
	_connect_button("%Remove", _remove)
	_connect_button("%Up", _move.bind(-1))
	_connect_button("%Down", _move.bind(1))
	_connect_button("%Save", _save)
	_connect_button("%Back", close)


func edit(group: LevelGroup) -> void:
	_group = LevelGroup.new(group.id, group.title, group.levels.duplicate())
	open()


func _opened() -> void:
	_title.text = _group.title
	_message.text = (
		"%s A LEVEL TO ADD OR REMOVE IT" % ("DOUBLE-TAP" if Device.is_phone else "DOUBLE-CLICK")
	)
	_references.clear()
	_available.clear()
	var library := Groups.library.level_library
	for path in library.user_paths() + library.built_in_paths():
		var reference := library.reference_for(path)
		_references.append(reference)
		_available.add_item(_describe(reference))
	if _available.item_count > 0:
		_available.select(0)
	_refresh_chosen(0)
	_title.grab_focus()
	_title.select_all()


func _describe(reference: String) -> String:
	var library := Groups.library.level_library
	var path := library.path_for(reference)
	if not FileAccess.file_exists(path):
		return "%s (MISSING)" % reference.get_file().get_basename()
	var result := library.load_level(path)
	if not result.is_ok():
		return "%s (UNREADABLE)" % reference.get_file().get_basename()
	if not library.load_playable(path).is_ok():
		return "%s (UNFINISHED)" % result.level.title
	return result.level.title


func _refresh_chosen(selected: int) -> void:
	_chosen.clear()
	for index in _group.levels.size():
		_chosen.add_item("%d. %s" % [index + 1, _describe(_group.levels[index])])
	if _chosen.item_count > 0:
		_chosen.select(clampi(selected, 0, _chosen.item_count - 1))
		_chosen.ensure_current_is_visible()


## The selected row, or -1.
func _row(list: ItemList) -> int:
	var rows := list.get_selected_items()
	return rows[0] if not rows.is_empty() else -1


func _add() -> void:
	var row := _row(_available)
	if row < 0:
		return
	if _group.add(_references[row]):
		_refresh_chosen(_group.levels.size() - 1)
	else:
		_message.text = "A GROUP CAN HOLD %d LEVELS" % LevelGroup.MAX_LEVELS


func _remove() -> void:
	var row := _row(_chosen)
	if row >= 0:
		_group.remove(row)
		_refresh_chosen(row)


func _move(offset: int) -> void:
	var row := _row(_chosen)
	if row >= 0:
		_refresh_chosen(_group.move(row, offset))


func _save() -> void:
	if Groups.library.playable_levels(_group).is_empty():
		_message.text = "ADD AT LEAST ONE FINISHED LEVEL"
		return
	_group.title = LevelSerializer.clean_name(_title.text, "UNTITLED")
	var error := Groups.library.save(_group)
	if error != OK:
		_message.text = "COULD NOT SAVE: %s" % error_string(error)
		return
	close()
	saved.emit(_group)


func _connect_button(path: NodePath, action: Callable) -> void:
	var button: Button = get_node(path)
	button.pressed.connect(action)
