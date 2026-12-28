extends GutTest


func _sloped() -> LevelGeometry:
	var level := LevelData.new()
	level.girders.append(GirderData.new(Vector2i(100, 120), Vector2i(0, 100)))
	level.girders.append(GirderData.new(Vector2i(0, 200), Vector2i(100, 200)))
	level.ladders.append(LadderData.new(50, 112, 200))
	return LevelGeometry.new(level)


func test_girder_ends_are_ordered_left_to_right() -> void:
	var girder := _sloped().girders[0]
	assert_eq(girder.start, Vector2i(0, 100))
	assert_eq(girder.surface_y(50), 110.0)
	assert_eq(girder.downhill(), 1)


func test_landing_finds_the_first_surface() -> void:
	var geometry := _sloped()
	assert_eq(geometry.landing(50, 50, 300), 0)
	assert_eq(geometry.landing(50, 111, 300), 1)
	assert_eq(geometry.landing(50, 50, 60), LevelGeometry.NONE)
	assert_eq(geometry.landing(300, 0, 300), LevelGeometry.NONE)


func test_ladder_ends_snap_to_sloped_girders() -> void:
	var ladder := _sloped().ladders[0]
	assert_true(ladder.connects())
	assert_eq(ladder.top, 110.0)
	assert_eq(ladder.bottom, 200.0)


func test_find_ladder_depends_on_direction() -> void:
	var geometry := _sloped()
	assert_not_null(LadderRules.find_ladder(geometry, Vector2(53, 200), -1))
	assert_null(LadderRules.find_ladder(geometry, Vector2(53, 200), 1))
	assert_not_null(LadderRules.find_ladder(geometry, Vector2(48, 110), 1))
	assert_null(LadderRules.find_ladder(geometry, Vector2(70, 200), -1))


func test_climbing_stops_at_the_ends() -> void:
	var ladder := _sloped().ladders[0]
	assert_eq(LadderRules.climb(ladder, 112, -50), 110.0)
	assert_eq(LadderRules.climb(ladder, 198, 50), 200.0)


func test_broken_ladder_stops_at_the_gap() -> void:
	var ladder := _sloped().ladders[0]
	ladder.broken = true
	var y := ladder.bottom
	for _i in 200:
		y = LadderRules.climb(ladder, y, -1.0)
	var stub := (ladder.bottom - ladder.top) * LadderSpan.BROKEN_STUB
	assert_almost_eq(y, ladder.bottom - stub, 1.0)


func test_ladder_is_caught_in_mid_air_only_where_there_are_rungs() -> void:
	var geometry := _sloped()
	assert_not_null(LadderRules.find_ladder_in_air(geometry, Vector2(54, 160)))
	assert_null(LadderRules.find_ladder_in_air(geometry, Vector2(60, 160)), "Too far away")
	assert_null(LadderRules.find_ladder_in_air(geometry, Vector2(50, 105)), "Above the top")
	geometry.ladders[0].broken = true
	assert_null(LadderRules.find_ladder_in_air(geometry, Vector2(50, 155)), "Missing rungs")
