class_name HighScoreStore
extends RefCounted
## Loads and saves the high score table as JSON.

const FORMAT := 1

var _path: String


func _init(path: String) -> void:
	_path = path


## Always returns a usable table. A corrupt file is backed up, not overwritten.
func load_table() -> HighScoreTable:
	if not FileAccess.file_exists(_path):
		return HighScoreTable.new()
	var table := _parse(FileAccess.get_file_as_string(_path))
	if table == null:
		AtomicFile.back_up(_path)
		return HighScoreTable.new()
	return table


func save_table(table: HighScoreTable) -> Error:
	var document := {"format": FORMAT, "scores": table.to_variant()}
	return AtomicFile.write_text(_path, JSON.stringify(document, "  "))


func _parse(text: String) -> HighScoreTable:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return null
	var document: Dictionary = json.data
	return HighScoreTable.from_variant(document.get("scores"))
