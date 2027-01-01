extends GutTest

const DELTA := 1.0 / 60.0
## Room the player needs, from the girder to the bottom of a barrel.
const PLAYER_HEIGHT := 15.0


func _level() -> LevelData:
	var level := LevelData.new()
	level.girders.append(GirderData.new(Vector2i(0, 100), Vector2i(300, 100)))
	level.girders.append(GirderData.new(Vector2i(0, 200), Vector2i(640, 200)))
	level.ladders.append(LadderData.new(150, 100, 200))
	level.tuning.ladder_chance = 1.0
	return level


func _barrel(kind: BarrelKind.Type) -> BarrelMotion:
	var level := _level()
	return BarrelMotion.new(
		LevelGeometry.new(level), TestLevels.random(), level.tuning, Vector2(20, 90), 1, kind
	)


func test_types_follow_the_levels_chances() -> void:
	var tuning := LevelTuning.new()
	assert_eq(BarrelKind.pick(tuning, 0.0), BarrelKind.Type.WOOD)
	tuning.bouncy_chance = 0.2
	tuning.burning_chance = 0.3
	tuning.steel_chance = 0.1
	assert_eq(BarrelKind.pick(tuning, 0.1), BarrelKind.Type.BOUNCY)
	assert_eq(BarrelKind.pick(tuning, 0.4), BarrelKind.Type.BURNING)
	assert_eq(BarrelKind.pick(tuning, 0.55), BarrelKind.Type.STEEL)
	assert_eq(BarrelKind.pick(tuning, 0.65), BarrelKind.Type.WOOD)


func test_bouncing_barrel_can_be_run_under_and_skips_ladders() -> void:
	var barrel := _barrel(BarrelKind.Type.BOUNCY)
	var frames_high := 0
	var longest := 0
	var biggest_drop := 0.0
	var last_y := barrel.shown_position().y
	for _i in int(6.0 / DELTA):
		barrel.step(DELTA)
		assert_ne(barrel.mode, BarrelMotion.Mode.LADDER)
		frames_high = frames_high + 1 if barrel.hop > PLAYER_HEIGHT else 0
		longest = maxi(longest, frames_high)
		biggest_drop = maxf(biggest_drop, absf(barrel.shown_position().y - last_y))
		last_y = barrel.shown_position().y
	assert_gt(longest * DELTA, 0.5)
	assert_lt(biggest_drop, 8.0, "Never jumps from one height to another")


func test_burning_barrel_burns_out_on_a_girder() -> void:
	var barrel := _barrel(BarrelKind.Type.BURNING)
	assert_between(barrel.fuse, BarrelMotion.FUSE_RANGE.x, BarrelMotion.FUSE_RANGE.y)
	var seconds := 0.0
	while not barrel.is_burnt_out() and seconds < 20.0:
		barrel.step(DELTA)
		seconds += DELTA
	assert_eq(barrel.mode, BarrelMotion.Mode.ROLL)
	assert_gte(seconds, BarrelMotion.FUSE_RANGE.x)
	assert_lt(seconds, 20.0)


func test_wooden_barrel_still_takes_ladders() -> void:
	var barrel := _barrel(BarrelKind.Type.WOOD)
	var used_ladder := false
	for _i in int(6.0 / DELTA):
		barrel.step(DELTA)
		used_ladder = used_ladder or barrel.mode == BarrelMotion.Mode.LADDER
	assert_true(used_ladder)
	assert_eq(barrel.hop, 0.0)
