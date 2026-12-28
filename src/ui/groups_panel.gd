class_name GroupsPanel
extends MenuPanel
## Chooses which level group to play, and creates, edits and deletes groups.

signal group_selected

var _groups: Array[LevelGroup] = []

@onready var _list: ItemList = %List
@onready var _message: Label = %Message
@onready var _edit: Button = %Edit
@onready var _delete: Button = %Delete
@onready var _editor: GroupEditorPanel = %GroupEditorPanel
@onready var _confirm: ConfirmPanel = %ConfirmPanel


func _ready() -> void:
	super()
	_list.item_selected.connect(_on_item_selected)
	_list.item_activated.connect(_select.unbind(1))
	_editor.saved.connect(_on_group_saved)
	_connect_button("%Select", _select)
	_connect_button("%New", _create)
	_connect_button("%Copy", _copy)
	_connect_button("%Edit", _open_editor)
	_connect_button("%Delete", _ask_to_delete)
	_connect_button("%Back", close)


func _opened() -> void:
	_refresh(Groups.selected().id)
	_list.grab_focus()


func _refresh(focused_id: String) -> void:
	_groups = Groups.library.all()
	_list.clear()
	var focused := 0
	for index in _groups.size():
		var group := _groups[index]
		var mark := "> " if group.id == Groups.selected().id else "  "
		_list.add_item("%s%s (%d)" % [mark, group.title, group.levels.size()])
		if group.id == focused_id:
			focused = index
	_list.select(focused)
	_list.ensure_current_is_visible()
	_on_item_selected(focused)


func _current() -> LevelGroup:
	return _groups[_list.get_selected_items()[0]]


func _on_item_selected(index: int) -> void:
	var group := _groups[index]
	_edit.disabled = group.is_default()
	_delete.disabled = group.is_default()
	_message.text = "TOP SCORE %06d" % Scores.table_for(group.id).top_score()


func _select() -> void:
	Groups.select(_current())
	close()
	group_selected.emit()


func _create() -> void:
	_editor.edit(Groups.library.create("NEW GROUP"))


func _copy() -> void:
	var source := _current()
	_editor.edit(Groups.library.create("MY %s" % source.title, source.levels))


func _open_editor() -> void:
	_editor.edit(_current())


func _on_group_saved(group: LevelGroup) -> void:
	_refresh(group.id)


func _ask_to_delete() -> void:
	var group := _current()
	_confirm.ask(
		"DELETE %s AND ITS TOP SCORES?\nTHE LEVELS ARE KEPT." % group.title,
		"DELETE",
		_delete_group.bind(group)
	)


func _delete_group(group: LevelGroup) -> void:
	var error := Groups.delete(group)
	_refresh(Groups.selected().id)
	if error != OK:
		_message.text = "COULD NOT DELETE: %s" % error_string(error)
	group_selected.emit()


func _connect_button(path: NodePath, action: Callable) -> void:
	var button: Button = get_node(path)
	button.pressed.connect(action)
