class_name HighScoresPanel
extends MenuPanel
## Shows the top ten of each level group, one group at a time.

var _groups: Array[LevelGroup] = []
var _shown := 0

@onready var _name: Label = %GroupName
@onready var _rows: Label = %Table
@onready var _previous: Button = %Previous
@onready var _next: Button = %Next
@onready var _back: Button = %Back


func _ready() -> void:
	super()
	_previous.pressed.connect(_show_group.bind(-1))
	_next.pressed.connect(_show_group.bind(1))
	_back.pressed.connect(close)
	if Device.is_phone:
		for button: Button in [_previous, _next]:
			button.custom_minimum_size.x = 48


func _opened() -> void:
	_groups = Groups.library.all()
	_shown = 0
	for index in _groups.size():
		if _groups[index].id == Groups.selected().id:
			_shown = index
	_previous.visible = _groups.size() > 1
	_next.visible = _groups.size() > 1
	_show_group(0)
	_back.grab_focus()


func _show_group(offset: int) -> void:
	_shown = posmod(_shown + offset, _groups.size())
	var group := _groups[_shown]
	_name.text = group.title
	var lines := PackedStringArray()
	var entries := Scores.table_for(group.id).entries()
	for rank in entries.size():
		var entry := entries[rank]
		lines.append(
			"%2d.  %-3s  %07d  LEVEL %d" % [rank + 1, entry.initials, entry.score, entry.level]
		)
	_rows.text = "\n".join(lines) if not lines.is_empty() else "NO SCORES YET"
