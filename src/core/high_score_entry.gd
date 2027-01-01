class_name HighScoreEntry
extends RefCounted
## One row of the high score table.

const MONTHS: Array[String] = [
	"JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"
]
## The end of the year 9999, the last that fits the table.
const LATEST := 253402300799.0

var initials: String
var score: int
var level: int
## When the score was set, in seconds since 1970 (UTC). 0 if it is not known.
var time: int


func _init(p_initials: String, p_score: int, p_level: int, p_time := 0) -> void:
	initials = HighScoreTable.sanitize_initials(p_initials)
	score = p_score
	level = p_level
	time = p_time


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
	return HighScoreEntry.new(
		text, JsonRead.to_int(row["score"]), JsonRead.to_int(row["level"]), _read_time(row)
	)


func to_variant() -> Dictionary:
	return {"initials": initials, "score": score, "level": level, "time": time}


## The date and time on a clock that is some minutes ahead of UTC, such as " 1 JAN 2027 17:05".
func time_text(minutes_ahead: int) -> String:
	if time == 0:
		return "-"
	var at := Time.get_datetime_dict_from_unix_time(time + minutes_ahead * 60)
	var month: int = at["month"]
	return (
		"%2d %s %d %02d:%02d" % [at["day"], MONTHS[month - 1], at["year"], at["hour"], at["minute"]]
	)


## Scores saved before times were recorded have none, and a bad one is not worth losing a score.
static func _read_time(row: Dictionary) -> int:
	var value: Variant = row.get("time", 0)
	if not JsonRead.is_number(value):
		return 0
	var seconds := JsonRead.to_float(value)
	return int(seconds) if seconds > 0.0 and seconds <= LATEST else 0
