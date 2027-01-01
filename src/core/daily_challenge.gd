class_name DailyChallenge
extends RefCounted
## Chooses the day's level and barrel pattern. Everyone gets the same ones on the same date.

const SECONDS_PER_DAY := 86400

## Days since 1 January 1970, by the player's own calendar.
var day: int
## Repeats the same barrels on every attempt and every computer.
var random_seed: int
var _pick: int


func _init(p_day: int) -> void:
	day = p_day
	var random := RandomNumberGenerator.new()
	random.seed = day
	random_seed = random.randi()
	_pick = random.randi()


static func today() -> DailyChallenge:
	var midnight := Time.get_unix_time_from_datetime_string(Time.get_date_string_from_system())
	@warning_ignore("integer_division")
	return DailyChallenge.new(midnight / SECONDS_PER_DAY)


func level_index(level_count: int) -> int:
	return _pick % level_count
