extends GutTest

const DELTA := 1.0 / 60.0


func _zigzag(ladder_chance: float) -> LevelData:
	var level := LevelData.new()
	level.girders.append(GirderData.new(Vector2i(0, 100), Vector2i(500, 116)))
	level.girders.append(GirderData.new(Vector2i(100, 172), Vector2i(640, 156)))
	level.girders.append(GirderData.new(Vector2i(0, 230), Vector2i(640, 230)))
	level.ladders.append(LadderData.new(300, 112, 168))
	level.tuning.ladder_chance = ladder_chance
	return level


func _barrel(level: LevelData, random_seed := 1) -> BarrelMotion:
	return BarrelMotion.new(
		LevelGeometry.new(level), TestLevels.random(random_seed), level.tuning, Vector2(40, 80), 1
	)


func _trace(barrel: BarrelMotion, seconds: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for _i in int(seconds / DELTA):
		if barrel.is_gone():
			break
		barrel.step(DELTA)
		points.append(barrel.position)
	return points


func test_barrel_zigzags_down_and_leaves_the_screen() -> void:
	var barrel := _barrel(_zigzag(0.0))
	var points := _trace(barrel, 40.0)
	assert_true(barrel.is_gone())
	var furthest_right := 0.0
	for point in points:
		furthest_right = maxf(furthest_right, point.x)
	assert_gt(furthest_right, 500.0, "Rolls to the open end of the first girder")
	assert_almost_eq(points[-1].y, 230.0, 1.0, "Leaves along the bottom girder")


func test_barrel_always_takes_a_ladder_at_full_chance() -> void:
	var barrel := _barrel(_zigzag(1.0))
	var was_on_ladder := false
	for _i in int(6.0 / DELTA):
		barrel.step(DELTA)
		if barrel.mode == BarrelMotion.Mode.LADDER:
			was_on_ladder = true
			assert_eq(barrel.position.x, 300.0)
		elif was_on_ladder:
			break
	assert_true(was_on_ladder)
	assert_eq(barrel.mode, BarrelMotion.Mode.ROLL)
	assert_eq(barrel.direction, -1, "Rolls downhill after the ladder")


func test_same_seed_gives_the_same_path() -> void:
	var level := _zigzag(0.5)
	assert_eq(_trace(_barrel(level, 7), 10.0), _trace(_barrel(level, 7), 10.0))


func test_barrel_reverses_after_falling_to_a_level_girder() -> void:
	var level := LevelData.new()
	level.girders.append(GirderData.new(Vector2i(0, 100), Vector2i(200, 100)))
	level.girders.append(GirderData.new(Vector2i(0, 150), Vector2i(400, 150)))
	var barrel := _barrel(level)
	_trace(barrel, 5.0)
	assert_eq(barrel.position.y, 150.0)
	assert_eq(barrel.direction, -1)


func test_fireball_stays_on_girders_and_ladders() -> void:
	var level := _zigzag(0.0)
	var geometry := LevelGeometry.new(level)
	var fireball := FireballMotion.new(geometry, TestLevels.random(3), 1, 200.0)
	var climbed := false
	var strays := 0
	for _i in int(120.0 / DELTA):
		fireball.step(DELTA)
		if fireball.is_climbing():
			climbed = true
		elif geometry.nearest_surface(fireball.position, 0.01) == LevelGeometry.NONE:
			strays += 1
	assert_eq(strays, 0)
	assert_true(climbed)


func test_lift_travels_between_its_ends_and_pauses() -> void:
	var motion := LiftMotion.new(LiftData.new(100, 300, 200))
	var highest := INF
	var lowest := -INF
	var frames_at_top := 0
	for _i in int(12.0 / DELTA):
		motion.step(DELTA)
		highest = minf(highest, motion.y)
		lowest = maxf(lowest, motion.y)
		frames_at_top += int(motion.y == 200.0)
	assert_eq(highest, 200.0)
	assert_eq(lowest, 300.0)
	assert_gte(frames_at_top * DELTA, LiftMotion.PAUSE_SECONDS - DELTA)
