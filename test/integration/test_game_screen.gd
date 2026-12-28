extends GutTest

const GAME := preload("res://src/game/game_screen.tscn")

var _screen: GameScreen


func before_each() -> void:
	_screen = GAME.instantiate()


func after_each() -> void:
	get_tree().paused = false
	Sfx.stop_music()


func _main_game() -> Array[LevelData]:
	return Groups.library.playable_levels(Groups.library.default_group())


func _wait_for(phase: GameScreen.Phase) -> void:
	for _i in 600:
		if _screen.phase == phase:
			return
		await wait_physics_frames(1)
	fail_test("Phase %s was never reached" % GameScreen.Phase.keys()[phase])


func test_campaign_loses_lives_until_game_over() -> void:
	_screen.configure_group(_main_game(), LevelGroup.DEFAULT_ID)
	add_child_autofree(_screen)
	assert_eq(_screen.phase, GameScreen.Phase.READY)
	for remaining: int in [2, 1, 0]:
		await _wait_for(GameScreen.Phase.PLAYING)
		_screen.world.player.die()
		await wait_physics_frames(110)
		assert_eq(_screen.session.lives, remaining)
	assert_eq(_screen.phase, GameScreen.Phase.OVER)


func test_completing_a_level_awards_the_bonus_and_advances() -> void:
	_screen.configure_group(_main_game(), LevelGroup.DEFAULT_ID)
	add_child_autofree(_screen)
	await _wait_for(GameScreen.Phase.PLAYING)
	_screen.world.goal_reached.emit()
	assert_eq(_screen.phase, GameScreen.Phase.CLEARED)
	assert_gt(_screen.session.score.score, 0)
	await _wait_for(GameScreen.Phase.READY)
	assert_eq(_screen.session.level_number(), 2)


func test_single_level_has_unlimited_attempts_then_returns() -> void:
	var exits: Array[int] = []
	_screen.configure_single(TestLevels.two_floors(), func() -> void: exits.append(1))
	add_child_autofree(_screen)
	await _wait_for(GameScreen.Phase.PLAYING)
	_screen.world.player.die()
	await wait_physics_frames(110)
	assert_eq(_screen.session.lives, GameSession.STARTING_LIVES)
	await _wait_for(GameScreen.Phase.PLAYING)
	_screen.world.goal_reached.emit()
	await wait_physics_frames(160)
	assert_eq(exits.size(), 1)


func test_pause_stops_the_world() -> void:
	_screen.configure_group(_main_game(), LevelGroup.DEFAULT_ID)
	add_child_autofree(_screen)
	await _wait_for(GameScreen.Phase.PLAYING)
	var event := InputEventAction.new()
	event.action = InputBindings.PAUSE
	event.pressed = true
	_screen._unhandled_input(event)
	assert_true(get_tree().paused)
	var menu: PauseMenu = _screen.get_node("%PauseMenu")
	assert_true(menu.visible)
	menu.close()
	assert_false(get_tree().paused)


func test_escape_at_the_initials_leaves_without_saving_a_score() -> void:
	var exits: Array[int] = []
	var group_id := "escape-test"
	_screen.configure_group(_main_game(), group_id)
	_screen._on_exit = func() -> void: exits.append(1)
	add_child_autofree(_screen)
	_screen.session.score.add(5000)
	_screen._finish_game()
	var initials: InitialsEntry = _screen.get_node("%InitialsEntry")
	assert_true(initials.visible)
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.physical_keycode = KEY_ESCAPE
	event.pressed = true
	get_tree().root.push_input(event)
	assert_false(initials.visible)
	assert_eq(exits.size(), 1)
	assert_eq(Scores.table_for(group_id).top_score(), 0)
	Scores.forget(group_id)


func test_submitting_initials_saves_the_score_and_leaves_once() -> void:
	var exits: Array[int] = []
	var group_id := "submit-test"
	_screen.configure_group(_main_game(), group_id)
	_screen._on_exit = func() -> void: exits.append(1)
	add_child_autofree(_screen)
	_screen.session.score.add(5000)
	_screen._finish_game()
	var event := InputEventAction.new()
	event.action = &"ui_accept"
	event.pressed = true
	get_tree().root.push_input(event)
	assert_eq(exits.size(), 1)
	assert_eq(Scores.table_for(group_id).top_score(), 5000)
	Scores.forget(group_id)
