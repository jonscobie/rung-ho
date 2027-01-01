extends GutTest


func _document() -> Dictionary:
	var json := JSON.new()
	json.parse(LevelSerializer.to_text(TestLevels.two_floors()))
	return json.data


func _error_for(document: Dictionary) -> String:
	return LevelSerializer.parse(JSON.stringify(document)).error


func test_round_trip_is_exact() -> void:
	var level := TestLevels.two_floors()
	level.ladders.append(LadderData.new(400, 288, 344, true))
	level.tuning.barrel_speed = 123.5
	var text := LevelSerializer.to_text(level)
	var result := LevelSerializer.parse(text)
	assert_true(result.is_ok(), result.error)
	assert_eq(LevelSerializer.to_text(result.level), text)
	assert_true(result.level.ladders[1].broken)


func test_barrel_types_are_kept_and_left_out_when_unused() -> void:
	var level := TestLevels.two_floors()
	assert_false(LevelSerializer.to_text(level).contains("steel_chance"))
	level.tuning.steel_chance = 0.25
	level.tuning.bouncy_chance = 0.5
	var copy := LevelSerializer.copy(level).tuning
	assert_eq(copy.steel_chance, 0.25)
	assert_eq(copy.bouncy_chance, 0.5)
	assert_eq(copy.burning_chance, 0.0)


func test_copy_is_independent() -> void:
	var level := TestLevels.two_floors()
	LevelSerializer.copy(level).girders[0].start.x = 99
	assert_eq(level.girders[0].start.x, 0)


func test_rejects_text_that_is_not_a_level(
	text: String = use_parameters(["", "{", "[]", "3", "{}", '{"format": 99}', '{"format": "1"}'])
) -> void:
	var result := LevelSerializer.parse(text)
	assert_false(result.is_ok())
	assert_ne(result.error, "")


func test_rejects_invalid_values(
	change: Array = use_parameters(
		[
			["girders", null],
			["girders", [[1, 2, 3]]],
			["girders", [[0, 0, "a", 0]]],
			["girders", [[0.5, 0, 10, 0]]],
			["girders", [[0, 0, 99999, 0]]],
			["girders", [[8, 0, 8, 40]]],
			["ladders", [{"x": 8, "top": 8}]],
			["ladders", [{"x": 8, "top": 8, "bottom": 8}]],
			["ladders", [{"x": 8, "top": 8, "bottom": 40, "broken": "yes"}]],
			["markers", [{"kind": "script", "x": 8, "y": 8}]],
			["markers", [{"kind": 3, "x": 8, "y": 8}]],
			["markers", [{"kind": "player", "x": -9, "y": 8}]],
			["tuning", []],
			["tuning", {"bonus": "lots"}],
		]
	)
) -> void:
	var document := _document()
	document[change[0]] = change[1]
	assert_ne(_error_for(document), "")


func test_rejects_too_many_objects() -> void:
	var document := _document()
	var rows: Array[Array] = []
	rows.resize(LevelSerializer.MAX_GIRDERS + 1)
	rows.fill([0, 0, 16, 0])
	document["girders"] = rows
	assert_ne(_error_for(document), "")


func test_tuning_is_clamped() -> void:
	var document := _document()
	document["tuning"] = {"barrel_interval": 0, "barrel_speed": 1e9}
	var tuning := LevelSerializer.parse(JSON.stringify(document)).level.tuning
	assert_eq(tuning.barrel_interval, LevelTuning.BARREL_INTERVAL_RANGE.x)
	assert_eq(tuning.barrel_speed, LevelTuning.BARREL_SPEED_RANGE.y)


func test_names_are_cleaned() -> void:
	assert_eq(LevelSerializer.clean_name("  A\nB\t ", "X"), "AB")
	assert_eq(LevelSerializer.clean_name("", "X"), "X")
	assert_eq(LevelSerializer.clean_name(5, "X"), "X")
	assert_eq(
		LevelSerializer.clean_name("A".repeat(500), "X").length(), LevelSerializer.MAX_NAME_LENGTH
	)


func test_file_names_are_safe() -> void:
	assert_eq(LevelLibrary.slug("../../Etc/Pass wd!"), "etc-pass-wd")
	assert_eq(LevelLibrary.slug("???"), "untitled")


func test_lifts_round_trip_and_are_optional() -> void:
	var level := TestLevels.two_floors()
	level.lifts.append(LiftData.new(592, 288, 344))
	var copy := LevelSerializer.copy(level)
	assert_eq(copy.lifts.size(), 1)
	assert_eq(copy.lifts[0].top, 288)
	var document := _document()
	document.erase("lifts")
	assert_eq(_error_for(document), "")
	document["lifts"] = [{"x": 8, "top": 40, "bottom": 40}]
	assert_ne(_error_for(document), "")
