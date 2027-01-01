extends GutTest


func test_levels_loop_while_the_number_keeps_rising() -> void:
	var session := GameSession.new(3)
	for _i in 4:
		session.complete_level(0)
	assert_eq(session.level_index(), 1)
	assert_eq(session.loop(), 1)
	assert_eq(session.level_number(), 5)


func test_time_bonus_is_added_to_score() -> void:
	var session := GameSession.new(1)
	session.complete_level(4200)
	assert_eq(session.score.score, 4200)


func test_game_over_is_reported_once() -> void:
	var session := GameSession.new(1)
	watch_signals(session)
	for _i in GameSession.STARTING_LIVES + 2:
		session.lose_life()
	assert_eq(session.lives, 0)
	assert_signal_emit_count(session, "game_over", 1)


func test_extra_life_is_granted() -> void:
	var session := GameSession.new(1)
	session.score.add(ScoreKeeper.EXTRA_LIFE_EVERY)
	assert_eq(session.lives, GameSession.STARTING_LIVES + 1)


func test_first_loop_leaves_tuning_unchanged() -> void:
	var base := LevelTuning.new()
	var tuning := DifficultyCurve.apply(base, 0)
	assert_eq(tuning.barrel_interval, base.barrel_interval)
	assert_eq(tuning.barrel_speed, base.barrel_speed)
	assert_eq(tuning.ladder_chance, base.ladder_chance)


func test_difficulty_rises_to_a_limit() -> void:
	var base := LevelTuning.new()
	var second := DifficultyCurve.apply(base, 1)
	assert_lt(second.barrel_interval, base.barrel_interval)
	assert_gt(second.barrel_speed, base.barrel_speed)
	var extreme := DifficultyCurve.apply(base, 100)
	assert_eq(extreme.barrel_interval, DifficultyCurve.MIN_BARREL_INTERVAL)
	assert_eq(extreme.barrel_speed, DifficultyCurve.MAX_BARREL_SPEED)
	assert_eq(extreme.ladder_chance, DifficultyCurve.MAX_LADDER_CHANCE)


func test_limits_never_make_a_hard_level_easier() -> void:
	var base := LevelTuning.new()
	base.barrel_interval = 0.6
	base.barrel_speed = 190.0
	var tuning := DifficultyCurve.apply(base, 5)
	assert_eq(tuning.barrel_interval, 0.6)
	assert_eq(tuning.barrel_speed, 190.0)


func test_starting_further_on_keeps_the_level_number() -> void:
	var session := GameSession.new(10, 6, GameSession.EASY_LIVES)
	assert_eq(session.level_number(), 7)
	assert_eq(session.loop(), 0)
	assert_eq(session.lives, GameSession.EASY_LIVES)
	for _i in 3:
		session.complete_level(0)
	assert_true(session.is_last_level())


func test_easy_mode_is_slower_in_every_way() -> void:
	var base := LevelTuning.new()
	base.steel_chance = 0.4
	var tuning := base.duplicate_tuning()
	DifficultyCurve.ease_off(tuning)
	assert_gt(tuning.barrel_interval, base.barrel_interval)
	assert_lt(tuning.barrel_speed, base.barrel_speed)
	assert_lt(tuning.ladder_chance, base.ladder_chance)
	assert_lt(tuning.steel_chance, base.steel_chance)
