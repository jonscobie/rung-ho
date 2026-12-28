extends GutTest
## Conveyor belts, crumbling girders and moving ladders.

const DELTA := 1.0 / 60.0


func _level() -> LevelData:
	var level := TestLevels.two_floors()
	level.ladders[0].moving = true
	level.girders[1].surface = GirderData.Surface.BELT_LEFT
	level.girders.append(
		GirderData.new(Vector2i(560, 288), Vector2i(592, 288), GirderData.Surface.CRUMBLING)
	)
	return level


func _run(dynamics: LevelDynamics, seconds: float) -> void:
	for _i in roundi(seconds / DELTA):
		dynamics.step(DELTA)


func test_elements_survive_saving() -> void:
	var copy := LevelSerializer.copy(_level())
	assert_true(copy.ladders[0].moving)
	assert_eq(copy.girders[0].surface, GirderData.Surface.NORMAL)
	assert_eq(copy.girders[1].surface, GirderData.Surface.BELT_LEFT)
	assert_eq(copy.girders[2].surface, GirderData.Surface.CRUMBLING)


func test_unknown_surface_and_conflicting_ladder_are_rejected() -> void:
	var text := LevelSerializer.to_text(_level())
	assert_false(LevelSerializer.parse(text.replace("belt_left", "ice")).is_ok())
	var ladder := '"broken": false'
	assert_false(LevelSerializer.parse(text.replace(ladder, '"broken": true')).is_ok())


func test_crumbling_girder_shakes_vanishes_and_returns() -> void:
	var geometry := LevelGeometry.new(_level())
	var dynamics := LevelDynamics.new(geometry)
	watch_signals(dynamics)
	_run(dynamics, 5.0)
	assert_true(geometry.is_solid(2), "Nothing happens until it is stepped on")
	dynamics.stand_at(Vector2(570, 288))
	assert_true(dynamics.is_shaking(2))
	_run(dynamics, CrumbleState.SHAKE_SECONDS + 0.1)
	assert_false(geometry.is_solid(2))
	assert_eq(geometry.landing(570, 280, 300), LevelGeometry.NONE)
	_run(dynamics, CrumbleState.GONE_SECONDS)
	assert_true(geometry.is_solid(2))
	assert_signal_emit_count(dynamics, "girder_changed", 2)


func test_moving_ladder_cycle() -> void:
	assert_eq(LevelDynamics.retraction_at(0.0), 0.0)
	var retracted := LevelDynamics.EXTENDED_SECONDS + LevelDynamics.SLIDE_SECONDS + 0.1
	assert_eq(LevelDynamics.retraction_at(retracted), 1.0)
	assert_eq(LevelDynamics.retraction_at(LevelDynamics.CYCLE_SECONDS + 1.0), 0.0)


func test_retracted_ladder_lowers_the_climber_and_cannot_be_entered_from_above() -> void:
	var geometry := LevelGeometry.new(_level())
	var ladder := geometry.ladders[0]
	assert_not_null(LadderRules.find_ladder(geometry, Vector2(200, 288), 1))
	ladder.retraction = 1.0
	assert_null(LadderRules.find_ladder(geometry, Vector2(200, 288), 1))
	assert_not_null(LadderRules.find_ladder(geometry, Vector2(200, 344), -1))
	assert_eq(LadderRules.climb(ladder, 292.0, 0.0), ladder.rung_top())


func test_belt_changes_barrel_speed_and_direction() -> void:
	var level := TestLevels.two_floors()
	level.ladders.clear()
	level.girders[1].surface = GirderData.Surface.BELT_LEFT
	var barrel := BarrelMotion.new(
		LevelGeometry.new(level), TestLevels.random(), level.tuning, Vector2(300, 287), 1
	)
	for _i in 10:
		barrel.step(DELTA)
	assert_eq(barrel.direction, -1)
	var from := barrel.position.x
	barrel.step(1.0)
	var expected := level.tuning.barrel_speed + GirderData.BELT_SPEED
	assert_almost_eq(from - barrel.position.x, expected, 0.01)


func test_barrel_falls_when_its_girder_vanishes() -> void:
	var geometry := LevelGeometry.new(_level())
	var level := _level()
	var barrel := BarrelMotion.new(
		geometry, TestLevels.random(), level.tuning, Vector2(565, 287), 1
	)
	barrel.step(0.1)
	assert_eq(barrel.mode, BarrelMotion.Mode.ROLL)
	geometry.set_solid(2, false)
	barrel.step(DELTA)
	assert_eq(barrel.mode, BarrelMotion.Mode.FALL)


func test_ladders_and_the_player_need_firm_ground() -> void:
	var level := TestLevels.two_floors()
	level.girders[1].surface = GirderData.Surface.CRUMBLING
	var messages := PackedStringArray()
	for issue in LevelValidator.validate(level):
		messages.append(issue.message)
	assert_has(messages, "Ladder cannot join a crumbling girder")
	assert_has(messages, "Goal needs firm ground")


func test_belt_tool_uses_the_direction_of_the_drag() -> void:
	var document := EditorDocument.new(TestLevels.two_floors())
	var tool := LineTool.new(document, LineTool.Shape.BELT)
	tool.press(Vector2(200, 200))
	tool.release(Vector2(80, 200))
	assert_eq(document.level.girders[-1].surface, GirderData.Surface.BELT_LEFT)
	tool.press(Vector2(80, 160))
	tool.release(Vector2(200, 160))
	assert_eq(document.level.girders[-1].surface, GirderData.Surface.BELT_RIGHT)
	document.set_ends(document.selected, Vector2i(200, 160), Vector2i(40, 160))
	assert_eq(document.level.girders[-1].surface, GirderData.Surface.BELT_RIGHT)
