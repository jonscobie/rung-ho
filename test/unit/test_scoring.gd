extends GutTest


func test_jump_points_rise_and_then_stay_level() -> void:
	assert_eq(ScoreKeeper.jump_points(0), 0)
	assert_eq(ScoreKeeper.jump_points(1), 100)
	assert_eq(ScoreKeeper.jump_points(2), 300)
	assert_eq(ScoreKeeper.jump_points(9), 800)


func test_negative_points_are_ignored() -> void:
	var keeper := ScoreKeeper.new()
	keeper.add(-50)
	assert_eq(keeper.score, 0)


func test_one_extra_life_for_each_threshold_crossed() -> void:
	var keeper := ScoreKeeper.new()
	watch_signals(keeper)
	keeper.add(ScoreKeeper.EXTRA_LIFE_EVERY - 1)
	assert_signal_not_emitted(keeper, "extra_life_earned")
	keeper.add(1)
	assert_signal_emit_count(keeper, "extra_life_earned", 1)
	keeper.add(ScoreKeeper.EXTRA_LIFE_EVERY * 2)
	assert_signal_emit_count(keeper, "extra_life_earned", 3)


func test_jump_tracker_counts_each_hazard_once() -> void:
	var tracker := JumpTracker.new()
	tracker.observe(Vector2(100, 80), 1, Vector2(98, 100))
	tracker.observe(Vector2(100, 78), 1, Vector2(101, 100))
	tracker.observe(Vector2(100, 78), 2, Vector2(104, 100))
	assert_eq(tracker.finish(), 2)
	assert_eq(tracker.finish(), 0, "Count resets after landing")


func test_jump_tracker_ignores_hazards_beside_above_or_a_floor_below() -> void:
	var tracker := JumpTracker.new()
	tracker.observe(Vector2(100, 80), 1, Vector2(120, 100))
	tracker.observe(Vector2(100, 80), 2, Vector2(100, 70))
	tracker.observe(Vector2(100, 80), 3, Vector2(100, 140))
	assert_eq(tracker.finish(), 0)


func test_bonus_counts_down_and_expires_once() -> void:
	var bonus := BonusTimer.new(300)
	watch_signals(bonus)
	bonus.tick(BonusTimer.SECONDS_PER_STEP * 2)
	assert_eq(bonus.value, 100)
	bonus.tick(BonusTimer.SECONDS_PER_STEP * 5)
	bonus.tick(BonusTimer.SECONDS_PER_STEP * 5)
	assert_eq(bonus.value, 0)
	assert_signal_emit_count(bonus, "expired", 1)
