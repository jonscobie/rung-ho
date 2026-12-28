extends GutTest

const DURATION := 2.0


func test_must_be_carried_before_use() -> void:
	var hammer := HammerState.new(DURATION)
	assert_false(hammer.activate())
	assert_true(hammer.pick_up())
	assert_false(hammer.is_active())
	assert_true(hammer.activate())
	assert_true(hammer.is_active())


func test_only_one_can_be_held() -> void:
	var hammer := HammerState.new(DURATION)
	hammer.pick_up()
	assert_false(hammer.pick_up())
	hammer.activate()
	assert_false(hammer.pick_up())


func test_time_passes_only_while_active() -> void:
	var hammer := HammerState.new(DURATION)
	hammer.pick_up()
	hammer.tick(DURATION * 5)
	assert_eq(hammer.phase, HammerState.Phase.CARRIED)
	hammer.activate()
	hammer.tick(DURATION - 0.1)
	assert_true(hammer.is_active())
	hammer.tick(0.2)
	assert_eq(hammer.phase, HammerState.Phase.NONE)


func test_swing_alternates() -> void:
	var hammer := HammerState.new(DURATION)
	hammer.pick_up()
	hammer.activate()
	assert_false(hammer.is_swung_down())
	hammer.tick(HammerState.SWING_SECONDS * 1.5)
	assert_true(hammer.is_swung_down())
	hammer.tick(HammerState.SWING_SECONDS)
	assert_false(hammer.is_swung_down())
