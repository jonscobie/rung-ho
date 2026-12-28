extends GutTest


func before_each() -> void:
	Settings.fullscreen = false
	Pointer._process(0.0)


func after_all() -> void:
	Settings.fullscreen = false


func _move(relative: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = relative
	Pointer._input(event)


func test_hides_when_idle_in_full_screen_and_returns_on_movement() -> void:
	Settings.fullscreen = true
	Pointer._process(Pointer.IDLE_SECONDS - 0.5)
	assert_false(Pointer.is_pointer_hidden)
	Pointer._process(0.6)
	assert_true(Pointer.is_pointer_hidden)
	_move(Vector2.ZERO)
	assert_true(Pointer.is_pointer_hidden, "Not real movement")
	_move(Vector2(3, 0))
	assert_false(Pointer.is_pointer_hidden)


func test_stays_visible_in_a_window() -> void:
	Pointer._process(Pointer.IDLE_SECONDS * 0.9)
	Pointer._process(Pointer.IDLE_SECONDS * 0.9)
	assert_false(Pointer.is_pointer_hidden)


func test_leaving_full_screen_shows_it_again() -> void:
	Settings.fullscreen = true
	Pointer._process(Pointer.IDLE_SECONDS + 0.1)
	Settings.fullscreen = false
	Pointer._process(0.1)
	assert_false(Pointer.is_pointer_hidden)
