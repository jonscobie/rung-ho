extends GutTest
## Starting levels, stars, the finale, the daily challenge, special barrels and feedback.

const GAME := preload("res://src/game/game_screen.tscn")
const TITLE := preload("res://src/ui/title_screen.tscn")
const GROUP := LevelGroup.DEFAULT_ID

var _screen: GameScreen


func before_each() -> void:
	Progress.data = ProgressData.new()
	_screen = GAME.instantiate()


func after_each() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	Sfx.stop_music()
	Progress.data = ProgressData.new()
	Progress.save()
	Settings.load_from("user://does_not_exist.cfg")
	Settings.save()
	for is_easy: bool in [false, true]:
		Scores.forget(Scores.board(GROUP, is_easy))
	if is_instance_valid(_screen) and not _screen.is_inside_tree():
		_screen.free()


func _levels() -> Array[LevelData]:
	return Groups.library.playable_levels(Groups.library.default_group())


func _wait_for(phase: GameScreen.Phase) -> void:
	for _i in 600:
		if _screen.phase == phase:
			return
		await wait_physics_frames(1)
	fail_test("Phase %s was never reached" % GameScreen.Phase.keys()[phase])


func _play_from(start: int) -> void:
	_screen.configure_group(_levels(), GROUP, start)
	add_child_autofree(_screen)
	await _wait_for(GameScreen.Phase.PLAYING)


func _barrel(kind: BarrelKind.Type) -> Barrel:
	var level := TestLevels.two_floors()
	var barrel: Barrel = preload("res://src/actors/barrel.tscn").instantiate()
	barrel.motion = BarrelMotion.new(
		LevelGeometry.new(level), TestLevels.random(), level.tuning, Vector2(300, 280), 1, kind
	)
	return barrel


func test_first_level_is_open_and_others_open_when_reached() -> void:
	var levels := _levels()
	assert_true(Progress.is_open(GROUP, levels, 0))
	assert_false(Progress.is_open(GROUP, levels, 1))
	Progress.reach(levels[1].reference)
	assert_true(Progress.is_open(GROUP, levels, 1))
	assert_false(Progress.is_open(GROUP, levels, 2))


func test_old_top_scores_open_the_levels_they_reached() -> void:
	Scores.submit(GROUP, "AAA", 500, 4)
	assert_true(Progress.is_open(GROUP, _levels(), 3))
	assert_false(Progress.is_open(GROUP, _levels(), 4))


func test_play_panel_focuses_the_furthest_level() -> void:
	for level: LevelData in _levels().slice(0, 3):
		Progress.reach(level.reference)
	var title: TitleScreen = TITLE.instantiate()
	add_child_autofree(title)
	var play: Button = title.get_node("%Play")
	play.pressed.emit()
	var panel: PlayPanel = title.get_node("%PlayPanel")
	assert_true(panel.visible)
	var tiles: GridContainer = panel.get_node("%Tiles")
	assert_eq(tiles.get_child_count(), 10)
	assert_true((tiles.get_child(2) as Button).has_focus())
	assert_true((tiles.get_child(3) as Button).disabled)
	await wait_process_frames(2)
	var box: Control = panel.get_node("Panel")
	assert_true(Rect2(0, 0, 640, 360).encloses(box.get_global_rect()))


func test_finishing_a_level_earns_stars() -> void:
	await _play_from(1)
	var reference := _screen._levels[1].reference
	assert_true(Progress.data.is_reached(reference))
	_screen.world.goal_reached.emit()
	assert_eq(Progress.data.stars(reference), 3, "Lunchboxes were left behind")
	assert_string_contains(_screen._message.text, "NO LIVES LOST")


func test_losing_a_life_misses_a_star() -> void:
	await _play_from(1)
	_screen.world.player.die()
	await wait_physics_frames(110)
	await _wait_for(GameScreen.Phase.PLAYING)
	_screen.world.goal_reached.emit()
	assert_eq(Progress.data.stars(_screen._levels[1].reference), 1)


func test_last_level_leads_to_the_showdown_and_the_ending() -> void:
	await _play_from(9)
	_screen.world.goal_reached.emit()
	await _wait_for(GameScreen.Phase.READY)
	await _wait_for(GameScreen.Phase.PLAYING)
	assert_eq(_screen.session.level_number(), 10, "Not finished yet")
	_screen.world.player.die()
	await wait_physics_frames(110)
	await _wait_for(GameScreen.Phase.PLAYING)
	assert_true(_screen.world._is_showdown, "A death does not repeat the climb")
	_screen.world.player.position = _screen.world._boss.position
	await _wait_for(GameScreen.Phase.CLEARED)
	await _wait_for(GameScreen.Phase.ENDING)
	var ending: EndingPanel = _screen.get_node("%EndingPanel")
	assert_true(ending.visible)
	ending.close()
	assert_eq(_screen.session.level_number(), 11)
	assert_eq(_screen.session.loop(), 1)
	assert_eq(_screen.phase, GameScreen.Phase.READY)
	assert_false(_screen.world._is_showdown)


func test_finishing_at_the_ending_saves_the_score() -> void:
	_screen.configure_group(_levels(), GROUP, 9)
	_screen._on_exit = func() -> void: pass
	add_child_autofree(_screen)
	_screen._complete_level(4000)
	_screen._show_ending()
	var finish: Button = _screen.get_node("%EndingPanel").get_node("%Finish")
	finish.pressed.emit()
	_screen._on_initials_submitted("JOE")
	var entry := Scores.table_for(GROUP).entries()[0]
	assert_eq(entry.score, 4000)
	assert_eq(entry.level, 10)


func test_easy_games_have_more_lives_and_their_own_scores() -> void:
	Settings.easy_mode = true
	_screen.configure_group(_levels(), GROUP)
	_screen._on_exit = func() -> void: pass
	add_child_autofree(_screen)
	assert_eq(_screen.session.lives, GameSession.EASY_LIVES)
	_screen.session.score.add(700)
	_screen._on_initials_submitted("JOE")
	assert_eq(Scores.table_for(GROUP).top_score(), 0)
	Scores._tables.clear()
	assert_eq(Scores.table_for(Scores.board(GROUP, true)).top_score(), 700)


func test_daily_challenge_repeats_and_keeps_the_best() -> void:
	Settings.easy_mode = true
	var daily := DailyChallenge.new(20000)
	_screen.configure_daily(_levels(), daily)
	_screen._on_exit = func() -> void: pass
	add_child_autofree(_screen)
	assert_eq(_screen.session.lives, GameSession.STARTING_LIVES, "Never easy")
	await _wait_for(GameScreen.Phase.PLAYING)
	_screen.world.goal_reached.emit()
	assert_eq(Progress.data.daily_best(20000), _screen.session.score.score)
	assert_gt(_screen.session.score.score, 0)


func test_same_seed_throws_the_same_barrels_even_after_a_smash() -> void:
	var kinds: Array[Array] = []
	for attempt in 2:
		var world := LevelWorld.new()
		world.configure(_levels()[9], 5)
		world.hide()
		add_child_autofree(world)
		world.player.process_mode = Node.PROCESS_MODE_DISABLED
		var thrown: Array = []
		world._boss.barrel_thrown.connect(
			func(_from: Vector2, _direction: int) -> void:
				var barrel := world.hazards()[-1] as Barrel
				thrown.append([barrel.motion.kind, barrel.motion.fuse])
				if attempt == 1 and thrown.size() == 1:
					barrel.smash()
					barrel.smash()
		)
		world._boss.interval = 0.2
		await wait_physics_frames(120)
		kinds.append(thrown.slice(0, 4))
		world.process_mode = Node.PROCESS_MODE_DISABLED
	assert_eq(kinds[0], kinds[1])


func test_steel_takes_two_hits_and_is_harmless_in_between() -> void:
	var barrel := _barrel(BarrelKind.Type.STEEL)
	add_child_autofree(barrel)
	watch_signals(barrel)
	barrel.smash()
	barrel.smash()
	assert_signal_emit_count(barrel, "dented", 1)
	assert_signal_not_emitted(barrel, "smashed", "One swing counts once")
	assert_true(barrel.is_harmless())
	await wait_physics_frames(20)
	barrel.smash()
	assert_signal_emitted(barrel, "smashed")
	assert_eq(barrel.points(), ScoreKeeper.STEEL_POINTS)


func test_steel_rolls_on_if_left_alone() -> void:
	var barrel := _barrel(BarrelKind.Type.STEEL)
	add_child_autofree(barrel)
	barrel.smash()
	await wait_physics_frames(60)
	assert_false(barrel.is_harmless())


func test_burning_barrels_become_a_limited_number_of_fireballs() -> void:
	var level := TestLevels.two_floors()
	TestLevels.add_marker(level, MarkerData.Kind.BOSS, 300, 288)
	level.tuning.burning_chance = 1.0
	var world := LevelWorld.new()
	world.configure(level, 3)
	add_child_autofree(world)
	world.player.process_mode = Node.PROCESS_MODE_DISABLED
	world._boss.interval = 0.5
	await wait_physics_frames(60 * 15)
	var fires := world.hazards().filter(func(hazard: Hazard) -> bool: return hazard is Fireball)
	assert_between(fires.size(), 1, LevelWorld.MAX_FIRES)


func test_freeze_ends_and_shaking_can_be_turned_off() -> void:
	watch_signals(Feedback)
	Feedback.smash()
	Feedback.death()
	assert_lt(Engine.time_scale, 1.0)
	await wait_process_frames(20)
	assert_eq(Engine.time_scale, 1.0)
	Settings.shake = false
	Feedback.smash()
	assert_eq(Engine.time_scale, 1.0)
	assert_signal_emit_count(Feedback, "shaken", 2)


func test_messages_and_hints_stay_centred_as_their_text_changes() -> void:
	_screen.configure_group(_levels(), GROUP)
	add_child_autofree(_screen)
	await wait_process_frames(2)
	_assert_centred(_screen._message)
	await _wait_for(GameScreen.Phase.PLAYING)
	await wait_process_frames(2)
	_assert_centred(_screen._hint)
	assert_between(_screen._hint.position.y, 24.0, 40.0)
	_screen.world.goal_reached.emit()
	await wait_process_frames(2)
	_assert_centred(_screen._message)
	assert_almost_eq(_screen._message.get_rect().get_center().y, 180.0, 1.0)


func _assert_centred(label: Label) -> void:
	assert_true(label.visible)
	assert_almost_eq(label.get_rect().get_center().x, 320.0, 1.0, label.text)


func test_hints_stop_once_the_first_level_is_finished() -> void:
	await _play_from(0)
	await wait_process_frames(1)
	assert_string_contains(_screen._hint.text, "CLIMB")
	_screen.world.goal_reached.emit()
	assert_false(Settings.hints)
	await wait_process_frames(1)
	assert_false(_screen._hint.visible)
