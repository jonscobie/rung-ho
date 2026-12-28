class_name HighScoreEntry
extends RefCounted
## One row of the high score table.

var initials: String
var score: int
var level: int


func _init(p_initials: String, p_score: int, p_level: int) -> void:
	initials = HighScoreTable.sanitize_initials(p_initials)
	score = p_score
	level = p_level


## Returns null if the data does not describe a valid entry.
static func from_variant(data: Variant) -> HighScoreEntry:
	if not data is Dictionary:
		return null
	var row: Dictionary = data
	if not (JsonRead.has_int(row, "score") and JsonRead.has_int(row, "level")):
		return null
	if not row.get("initials") is String:
		return null
	var text: String = row["initials"]
	return HighScoreEntry.new(text, JsonRead.to_int(row["score"]), JsonRead.to_int(row["level"]))


func to_variant() -> Dictionary:
	return {"initials": initials, "score": score, "level": level}
