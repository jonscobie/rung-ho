class_name HighScoresPanel
extends MenuPanel
## Shows the top ten.

@onready var _rows: Label = %Table
@onready var _back: Button = %Back


func _ready() -> void:
	super()
	_back.pressed.connect(close)


func _opened() -> void:
	var lines := PackedStringArray()
	var entries := Scores.table.entries()
	for rank in entries.size():
		var entry := entries[rank]
		lines.append(
			"%2d.  %-3s  %07d  LEVEL %d" % [rank + 1, entry.initials, entry.score, entry.level]
		)
	_rows.text = "\n".join(lines) if not lines.is_empty() else "NO SCORES YET"
	_back.grab_focus()
