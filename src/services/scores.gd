extends Node
## Autoload. The persistent high scores: two tables for each level group, as easy
## games have their own.

const DEFAULT_PATH := "user://highscores.json"
const GROUP_DIRECTORY := "user://scores"
const EASY_PREFIX := "easy/"

var _tables: Dictionary[String, HighScoreTable] = {}


## The name of a group's table. Easy games have a separate one.
func board(group_id: String, is_easy: bool) -> String:
	return EASY_PREFIX + group_id if is_easy else group_id


func table_for(group_id: String) -> HighScoreTable:
	if not _tables.has(group_id):
		_tables[group_id] = _store(group_id).load_table()
	return _tables[group_id]


## Adds a score and saves. Returns its rank from 0, or -1 if it did not qualify.
func submit(group_id: String, initials: String, score: int, level: int) -> int:
	var table := table_for(group_id)
	var now := int(Time.get_unix_time_from_system())
	var rank := table.insert(HighScoreEntry.new(initials, score, level, now))
	if rank >= 0:
		var error := _store(group_id).save_table(table)
		if error != OK:
			push_warning("Could not save high scores: %s" % error_string(error))
	return rank


## Permanently deletes a group's scores.
func forget(group_id: String) -> void:
	_tables.erase(group_id)
	if FileAccess.file_exists(_path(group_id)):
		DirAccess.remove_absolute(_path(group_id))


func _store(group_id: String) -> HighScoreStore:
	return HighScoreStore.new(_path(group_id))


func _path(group_id: String) -> String:
	if group_id == LevelGroup.DEFAULT_ID:
		return DEFAULT_PATH
	return GROUP_DIRECTORY.path_join(group_id + ".json")
