class_name HighScoresPanel
extends MenuPanel
## Shows one top ten at a time: each level group, and its easy mode if that has been played.

var _boards: Array[String] = []
var _titles := PackedStringArray()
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
	_boards.clear()
	_titles.clear()
	for group in Groups.library.all():
		_boards.append(group.id)
		_titles.append(group.title)
		var easy := Scores.board(group.id, true)
		if Settings.easy_mode or Scores.table_for(easy).top_score() > 0:
			_boards.append(easy)
			_titles.append("%s (EASY)" % group.title)
	_shown = maxi(0, _boards.find(Scores.board(Groups.selected().id, Settings.easy_mode)))
	_previous.visible = _boards.size() > 1
	_next.visible = _boards.size() > 1
	_show_group(0)
	_back.grab_focus()


func _show_group(offset: int) -> void:
	_shown = posmod(_shown + offset, _boards.size())
	_name.text = _titles[_shown]
	var lines := PackedStringArray()
	var minutes_ahead: int = Time.get_time_zone_from_system()["bias"]
	var entries := Scores.table_for(_boards[_shown]).entries()
	for rank in entries.size():
		var entry := entries[rank]
		(
			lines
			. append(
				(
					"%2d.  %-3s  %07d  LEVEL %-3d  %-17s"
					% [
						rank + 1,
						entry.initials,
						entry.score,
						entry.level,
						entry.time_text(minutes_ahead),
					]
				)
			)
		)
	_rows.text = "\n".join(lines) if not lines.is_empty() else "NO SCORES YET"
