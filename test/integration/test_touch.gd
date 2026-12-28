extends GutTest

const GAME := preload("res://src/game/game_screen.tscn")
const TITLE := preload("res://src/ui/title_screen.tscn")
const INITIALS := preload("res://src/ui/initials_entry.tscn")


func after_each() -> void:
	Device.is_phone = false
	get_tree().paused = false
	Sfx.stop_music()


func _game() -> GameScreen:
	var screen: GameScreen = GAME.instantiate()
	screen.configure_group(
		Groups.library.playable_levels(Groups.library.default_group()), LevelGroup.DEFAULT_ID
	)
	add_child_autofree(screen)
	return screen


func _controls(screen: GameScreen) -> TouchControls:
	return screen.get_node("%TouchControls")


func _touch(controls: TouchControls, finger: int, at: Vector2, is_down := true) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = at
	event.pressed = is_down
	controls._input(event)


func _drag(controls: TouchControls, finger: int, at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = finger
	event.position = at
	controls._input(event)


func test_controls_show_for_touch_and_hide_for_keys() -> void:
	var controls := _controls(_game())
	assert_false(controls.visible)
	Device._input(InputEventScreenTouch.new())
	assert_true(controls.visible)
	Device._input(InputEventKey.new())
	assert_false(controls.visible)


func test_two_thumbs_walk_and_jump_together() -> void:
	Device.is_phone = true
	var screen := _game()
	var controls := _controls(screen)
	while screen.phase != GameScreen.Phase.PLAYING:
		await wait_physics_frames(5)
	var start := screen.world.player.position.x
	var pad := controls.center_of(&"pad")
	_touch(controls, 0, pad + Vector2(40, 0))
	await wait_physics_frames(20)
	assert_gt(screen.world.player.position.x, start)
	_touch(controls, 1, controls.center_of(&"jump"))
	assert_true(Input.is_action_pressed(&"move_right"))
	await wait_physics_frames(4)
	assert_true(screen.world.player.is_airborne())
	_touch(controls, 1, controls.center_of(&"jump"), false)
	assert_false(Input.is_action_pressed(&"jump"))
	_drag(controls, 0, pad + Vector2(-80, 0))
	assert_true(Input.is_action_pressed(&"move_left"))
	assert_false(Input.is_action_pressed(&"move_right"))
	_touch(controls, 0, pad, false)
	assert_false(Input.is_action_pressed(&"move_left"))


func test_pausing_lets_go_of_everything() -> void:
	Device.is_phone = true
	var screen := _game()
	var controls := _controls(screen)
	_touch(controls, 0, controls.center_of(&"pad") + Vector2(40, 0))
	_touch(controls, 1, controls.center_of(&"pause"))
	assert_true(get_tree().paused)
	assert_false(Input.is_action_pressed(&"move_right"))
	assert_false(controls.visible)
	Device.uses_touch = false
	Device._input(InputEventScreenTouch.new())
	assert_false(controls.visible, "Touching the pause menu does not bring them back")
	Device._go_back()
	assert_false(get_tree().paused, "Back closes the pause menu")
	assert_true(controls.visible)


func test_back_and_switching_apps_pause_the_game() -> void:
	Device.is_phone = true
	var screen := _game()
	Device._go_back()
	assert_true(get_tree().paused)
	var back := InputEventKey.new()
	back.keycode = KEY_BACK
	Device._input(back)
	assert_true(Device.uses_touch, "Back is not a key press")
	Device._go_back()
	screen.notification(NOTIFICATION_APPLICATION_PAUSED)
	assert_true(get_tree().paused)


func test_initials_can_be_tapped() -> void:
	Device.is_phone = true
	var entry: InitialsEntry = INITIALS.instantiate()
	add_child_autofree(entry)
	watch_signals(entry)
	entry.open(500)
	var letters: GridContainer = entry.get_node("%Letters")
	assert_true(letters.is_visible_in_tree())
	for index: int in [9, 14, 4]:
		var button: Button = letters.get_child(index)
		button.pressed.emit()
	var save: Button = entry.get_node("%Save")
	save.pressed.emit()
	assert_signal_emitted_with_parameters(entry, "submitted", ["JOE"])


func test_phone_menus_fit_the_screen() -> void:
	Device.is_phone = true
	for index in HighScoreTable.CAPACITY:
		Scores.submit(LevelGroup.DEFAULT_ID, "WWW", 1000000 + index, 10)
	var screen: TitleScreen = TITLE.instantiate()
	add_child_autofree(screen)
	var editor: Button = screen.get_node("%Editor")
	assert_false(editor.visible)
	var bounds := get_window().get_visible_rect()
	var menu: Control = screen.get_node("Stage/Menu")
	await wait_process_frames(2)
	assert_true(bounds.encloses(menu.get_global_rect()), "Title %s" % menu.get_global_rect())
	for panel_name: String in ["OptionsPanel", "HighScoresPanel", "GroupsPanel", "HelpPanel"]:
		var panel: MenuPanel = screen.get_node("%" + panel_name)
		panel.open()
		for _page in 6 if panel is HelpPanel else 1:
			await wait_process_frames(3)
			var box: Control = panel.get_node("Panel")
			assert_true(
				bounds.encloses(box.get_global_rect()),
				"%s %s" % [panel_name, box.get_global_rect()]
			)
			if panel is HelpPanel:
				(panel as HelpPanel)._turn(1)
		if panel is GroupsPanel:
			(panel as GroupsPanel)._copy()
			await wait_process_frames(3)
			var editor_panel: GroupEditorPanel = panel.get_node("%GroupEditorPanel")
			var editor_box: Control = editor_panel.get_node("Panel")
			assert_true(bounds.encloses(editor_box.get_global_rect()), "Group editor")
			editor_panel.close()
		panel.close()
	Scores.forget(LevelGroup.DEFAULT_ID)
