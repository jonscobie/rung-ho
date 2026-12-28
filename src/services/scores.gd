extends Node
## Autoload. The persistent high score table.

const PATH := "user://highscores.json"

var table := HighScoreTable.new()
var _store := HighScoreStore.new(PATH)


func _ready() -> void:
	table = _store.load_table()


## Adds a score and saves. Returns its rank from 0, or -1 if it did not qualify.
func submit(initials: String, score: int, level: int) -> int:
	var rank := table.insert(HighScoreEntry.new(initials, score, level))
	if rank >= 0:
		var error := _store.save_table(table)
		if error != OK:
			push_warning("Could not save high scores: %s" % error_string(error))
	return rank
