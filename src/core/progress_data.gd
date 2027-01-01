class_name ProgressData
extends RefCounted
## Which levels the player has reached, the stars earned on each, and the best daily score.
## Levels are identified by the same references that groups use.

enum Star { FINISHED = 1, UNHURT = 2, COLLECTED = 4 }

const FORMAT := 1
const ALL_STARS := Star.FINISHED | Star.UNHURT | Star.COLLECTED
const MAX_LEVELS := 5000

var _stars: Dictionary[String, int] = {}
var _daily_day := 0
var _daily_best := 0


func is_reached(reference: String) -> bool:
	return _stars.has(reference)


func stars(reference: String) -> int:
	return _stars.get(reference, 0)


## Records that a level has been played. Returns true if that is new.
func reach(reference: String) -> bool:
	if _stars.has(reference):
		return false
	_stars[reference] = 0
	return true


## Adds stars to a level. Returns only those that it did not have before.
func earn(reference: String, earned: int) -> int:
	var before := stars(reference)
	_stars[reference] = before | earned
	return earned & ~before


func daily_best(day: int) -> int:
	return _daily_best if day == _daily_day else 0


## Returns true if the score is the best so far that day.
func submit_daily(day: int, score: int) -> bool:
	if score <= daily_best(day):
		return false
	_daily_day = day
	_daily_best = score
	return true


func to_variant() -> Dictionary:
	return {
		"format": FORMAT,
		"levels": _stars.duplicate(),
		"daily": {"day": _daily_day, "best": _daily_best},
	}


## Builds progress from decoded JSON. Returns null if the data is not valid.
static func from_variant(data: Variant) -> ProgressData:
	if not data is Dictionary:
		return null
	var document: Dictionary = data
	if not document.get("levels") is Dictionary or not document.get("daily") is Dictionary:
		return null
	var progress := ProgressData.new()
	var levels: Dictionary = document["levels"]
	if levels.size() > MAX_LEVELS:
		return null
	for reference: Variant in levels:
		if not (reference is String and JsonRead.is_int(levels[reference])):
			return null
		progress.earn(str(reference), JsonRead.to_int(levels[reference]) & ALL_STARS)
	var daily: Dictionary = document["daily"]
	if not (JsonRead.has_int(daily, "day") and JsonRead.has_int(daily, "best")):
		return null
	progress.submit_daily(JsonRead.to_int(daily["day"]), JsonRead.to_int(daily["best"]))
	return progress
