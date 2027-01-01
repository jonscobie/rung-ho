extends GutTest

const LEVEL := "builtin/01_boiler_yard.json"


func test_stars_add_up_and_only_new_ones_are_reported() -> void:
	var progress := ProgressData.new()
	assert_eq(progress.earn(LEVEL, 1), 1)
	assert_eq(progress.earn(LEVEL, 1 | 4), 4)
	assert_eq(progress.stars(LEVEL), 5)


func test_reaching_a_level_keeps_its_stars() -> void:
	var progress := ProgressData.new()
	assert_false(progress.is_reached(LEVEL))
	assert_true(progress.reach(LEVEL))
	progress.earn(LEVEL, 2)
	assert_false(progress.reach(LEVEL))
	assert_eq(progress.stars(LEVEL), 2)


func test_daily_best_belongs_to_one_day() -> void:
	var progress := ProgressData.new()
	assert_true(progress.submit_daily(100, 500))
	assert_false(progress.submit_daily(100, 400))
	assert_eq(progress.daily_best(100), 500)
	assert_eq(progress.daily_best(101), 0)
	assert_true(progress.submit_daily(101, 50))


func test_round_trip_through_json() -> void:
	var progress := ProgressData.new()
	progress.earn(LEVEL, 3)
	progress.submit_daily(20000, 1234)
	var loaded := ProgressData.from_variant(
		JSON.parse_string(JSON.stringify(progress.to_variant()))
	)
	assert_eq(loaded.stars(LEVEL), 3)
	assert_eq(loaded.daily_best(20000), 1234)


func test_rejects_invalid_data(
	text: String = use_parameters(
		[
			"[]",
			"{}",
			'{"levels": [], "daily": {"day": 1, "best": 1}}',
			'{"levels": {"a": "x"}, "daily": {"day": 1, "best": 1}}',
			'{"levels": {}, "daily": {"day": "x", "best": 1}}',
		]
	)
) -> void:
	assert_null(ProgressData.from_variant(JSON.parse_string(text)))


func test_unknown_stars_are_dropped() -> void:
	var data := {"levels": {LEVEL: 255}, "daily": {"day": 0, "best": 0}}
	assert_eq(ProgressData.from_variant(data).stars(LEVEL), ProgressData.ALL_STARS)


func test_daily_challenge_is_the_same_all_day_and_varies_between_days() -> void:
	var levels: Dictionary[int, bool] = {}
	for day in range(20000, 20060):
		var first := DailyChallenge.new(day)
		var second := DailyChallenge.new(day)
		assert_eq(first.random_seed, second.random_seed)
		assert_eq(first.level_index(10), second.level_index(10))
		levels[first.level_index(10)] = true
	assert_gt(levels.size(), 7)


func test_hints_go_away_once_learned() -> void:
	var guide := HintGuide.new()
	var none := HammerState.Phase.NONE
	assert_eq(guide.update(Player.State.GROUND, none, false), HintGuide.Hint.CLIMB)
	assert_eq(guide.update(Player.State.GROUND, none, true), HintGuide.Hint.JUMP)
	guide.update(Player.State.AIR, none, true)
	assert_eq(guide.update(Player.State.GROUND, none, true), HintGuide.Hint.CLIMB)
	guide.update(Player.State.CLIMB, none, false)
	assert_eq(guide.update(Player.State.GROUND, none, false), HintGuide.Hint.NONE)
	var carried := HammerState.Phase.CARRIED
	assert_eq(guide.update(Player.State.GROUND, carried, false), HintGuide.Hint.HAMMER)
	guide.update(Player.State.HAMMER, HammerState.Phase.ACTIVE, false)
	assert_eq(guide.update(Player.State.GROUND, carried, false), HintGuide.Hint.NONE)
