extends GutTest


func test_the_middle_of_the_pad_does_nothing() -> void:
	assert_eq(TouchPad.direction(Vector2.ZERO), Vector2i.ZERO)
	assert_eq(TouchPad.direction(Vector2(6, -6)), Vector2i.ZERO)


func test_straight_and_diagonal_directions() -> void:
	assert_eq(TouchPad.direction(Vector2(-40, 0)), Vector2i.LEFT)
	assert_eq(TouchPad.direction(Vector2(40, 5)), Vector2i.RIGHT)
	assert_eq(TouchPad.direction(Vector2(3, -40)), Vector2i.UP)
	assert_eq(TouchPad.direction(Vector2(0, 90)), Vector2i.DOWN, "Beyond the edge still counts")
	assert_eq(TouchPad.direction(Vector2(30, -30)), Vector2i(1, -1))


func test_a_sloppy_sideways_thumb_does_not_climb() -> void:
	assert_eq(TouchPad.direction(Vector2(40, -20)), Vector2i.RIGHT)
