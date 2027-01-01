extends Node
## Autoload. The player's saved progress: levels reached, stars and the daily best.

const PATH := "user://progress.json"

var data := ProgressData.new()


func _ready() -> void:
	load_from(PATH)


## A corrupt file is backed up, not overwritten.
func load_from(path: String) -> void:
	data = ProgressData.new()
	if not FileAccess.file_exists(path):
		return
	var json := JSON.new()
	var loaded: ProgressData = null
	if json.parse(FileAccess.get_file_as_string(path)) == OK:
		loaded = ProgressData.from_variant(json.data)
	if loaded == null:
		AtomicFile.back_up(path)
	else:
		data = loaded


func save(path := PATH) -> Error:
	var error := AtomicFile.write_text(path, JSON.stringify(data.to_variant(), "  ") + "\n")
	if error != OK:
		push_warning("Could not save progress: %s" % error_string(error))
	return error


func reach(reference: String) -> void:
	if data.reach(reference):
		save()


## Returns only the stars that are new.
func earn(reference: String, stars: int) -> int:
	var gained := data.earn(reference, stars)
	if gained != 0:
		save()
	return gained


func submit_daily(day: int, score: int) -> void:
	if data.submit_daily(day, score):
		save()


## Whether a game may start at a level: the first always, and any the player has reached.
## Top scores from before progress was saved also show how far they got.
func is_open(group_id: String, levels: Array[LevelData], index: int) -> bool:
	if index == 0 or data.is_reached(levels[index].reference):
		return true
	for entry in Scores.table_for(group_id).entries():
		if entry.level > index:
			return true
	return false
