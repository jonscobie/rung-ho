extends GutTest


func _messages(level: LevelData) -> String:
	var lines := PackedStringArray()
	for issue in LevelValidator.validate(level):
		lines.append(issue.message)
	return "\n".join(lines)


func test_valid_level_has_no_issues() -> void:
	assert_eq(_messages(TestLevels.two_floors()), "")


func test_player_and_goal_are_required_once() -> void:
	var level := TestLevels.two_floors()
	level.markers.clear()
	assert_string_contains(_messages(level), "Add a player")
	assert_string_contains(_messages(level), "Add a goal")
	level = TestLevels.two_floors()
	TestLevels.add_marker(level, MarkerData.Kind.PLAYER, 300, 344)
	assert_string_contains(_messages(level), "Only one player")


func test_floating_ladder_is_reported_at_the_loose_end() -> void:
	var level := TestLevels.two_floors()
	level.ladders.append(LadderData.new(300, 200, 288))
	var issues := LevelValidator.validate(level)
	assert_eq(issues.size(), 1)
	assert_eq(issues[0].position, Vector2i(300, 200))


func test_unreachable_goal_without_a_usable_ladder() -> void:
	var level := TestLevels.two_floors()
	level.ladders[0].broken = true
	assert_string_contains(_messages(level), "cannot be reached")


func test_unsupported_object() -> void:
	var level := TestLevels.two_floors()
	TestLevels.add_marker(level, MarkerData.Kind.BOSS, 300, 100)
	assert_string_contains(_messages(level), "Boss needs a girder below")


func test_steep_and_short_girders() -> void:
	var level := TestLevels.two_floors()
	level.girders.append(GirderData.new(Vector2i(0, 100), Vector2i(40, 60)))
	level.girders.append(GirderData.new(Vector2i(0, 100), Vector2i(8, 100)))
	assert_string_contains(_messages(level), "too steep")
	assert_string_contains(_messages(level), "too short")


func test_small_gaps_can_be_jumped_and_wide_ones_cannot(
	gap: Array = use_parameters([[24, true], [80, false]])
) -> void:
	var width: int = gap[0]
	var is_playable: bool = gap[1]
	var level := LevelData.new()
	level.girders.append(GirderData.new(Vector2i(0, 200), Vector2i(200, 200)))
	level.girders.append(GirderData.new(Vector2i(200 + width, 200), Vector2i(400, 200)))
	TestLevels.add_marker(level, MarkerData.Kind.PLAYER, 40, 200)
	TestLevels.add_marker(level, MarkerData.Kind.GOAL, 360, 200)
	assert_eq(LevelValidator.validate(level).is_empty(), is_playable)


func test_empty_level_does_not_crash() -> void:
	assert_ne(_messages(LevelData.new()), "")


func test_lift_makes_a_goal_reachable() -> void:
	var level := TestLevels.two_floors()
	level.ladders.clear()
	assert_string_contains(_messages(level), "cannot be reached")
	level.lifts.append(LiftData.new(592, 288, 344))
	assert_eq(_messages(level), "")


func test_lift_problems_are_reported() -> void:
	var level := TestLevels.two_floors()
	level.lifts.append(LiftData.new(300, 200, 344))
	assert_string_contains(_messages(level), "Girder blocks a lift")
	level.lifts = [LiftData.new(8, 288, 344)]
	assert_string_contains(_messages(level), "too close to the edge")
