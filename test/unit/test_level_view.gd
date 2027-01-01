extends GutTest

const PHONE := Vector2(780, 360)
const ROOM := Vector2(136, 96)


func _on_screen(point: Vector2, zoom: float, screen := PHONE) -> Vector2:
	return LevelView.following(point, zoom, screen, ROOM) + point * zoom


func test_keeps_the_player_in_the_same_place_in_the_middle_of_a_level() -> void:
	assert_eq(_on_screen(Vector2(320, 200), 1.5), PHONE * LevelView.FOCUS)
	assert_eq(_on_screen(Vector2(300, 190), 2.0), PHONE * LevelView.FOCUS)


func test_the_player_stays_clear_of_both_thumbs_at_every_zoom() -> void:
	for zoom: float in [1.25, 1.5, 1.75, 2.0, 2.25, 2.5]:
		assert_gt(_on_screen(Vector2(6, 346), zoom).x, 130.0, "Left at %s" % zoom)
		assert_lt(_on_screen(Vector2(634, 346), zoom).x, PHONE.x - 90.0, "Right at %s" % zoom)


func test_does_not_show_space_above_or_below_the_level() -> void:
	var top := LevelView.following(Vector2(320, 40), 1.5, PHONE, ROOM)
	assert_eq(top.y + LevelData.TOP * 1.5, LevelView.STRIP)
	var bottom := LevelView.following(Vector2(320, 350), 1.5, PHONE, ROOM)
	assert_eq(bottom.y + LevelData.SCREEN.y * 1.5, PHONE.y)


func test_centres_a_level_smaller_than_the_screen() -> void:
	assert_eq(LevelView.centered(Vector2(640, 360)), Vector2.ZERO)
	assert_eq(LevelView.centered(PHONE), Vector2(70, 0))
	var tablet := LevelView.following(Vector2(10, 340), 1.25, Vector2(1200, 800), ROOM)
	assert_between(tablet.y, 170.0, 180.0)
