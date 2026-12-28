extends GutTest

const TITLE := preload("res://src/ui/title_screen.tscn")
const PAUSE := preload("res://src/ui/pause_menu.tscn")


func after_each() -> void:
	InputBindings.bindings.reset()
	get_tree().paused = false


func _press(node: Node, button_path: String) -> void:
	var button: Button = node.get_node(button_path)
	button.pressed.emit()


func _text_in(node: Node) -> String:
	var text := ""
	for label: Label in node.find_children("*", "Label", true, false):
		text += label.text + "\n"
	return text


func _open_from_title() -> HelpPanel:
	var screen: TitleScreen = TITLE.instantiate()
	add_child_autofree(screen)
	_press(screen, "%Help")
	return screen.get_node("%HelpPanel")


func test_every_page_fits_and_turning_wraps_round() -> void:
	var help := _open_from_title()
	assert_true(help.visible)
	var first := _text_in(help)
	var panel: Control = help.get_node("Panel")
	var height := panel.size.y
	for index in HelpPage.all("X").size():
		await wait_process_frames(3)
		if index == 0:
			height = panel.size.y
		assert_eq(panel.size.y, height, "Page %d changes the panel's height" % (index + 1))
		assert_true(
			Rect2(0, 0, 640, 360).encloses(panel.get_global_rect()), "Page %d" % (index + 1)
		)
		_press(help, "%Next")
	assert_eq(_text_in(help), first)


func test_shows_the_players_own_keys() -> void:
	InputBindings.bindings.clear(&"hammer", 0)
	InputBindings.bindings.assign(&"hammer", 1, KEY_H)
	var help := _open_from_title()
	_press(help, "%Next")
	assert_string_contains(_text_in(help), "\nH\n")
	_press(help, "%Next")
	assert_string_contains(_text_in(help), "USE IT WITH H.")


func test_escape_returns_from_help_to_the_pause_menu() -> void:
	var menu: PauseMenu = PAUSE.instantiate()
	add_child_autofree(menu)
	menu.open()
	_press(menu, "%Help")
	var help: HelpPanel = menu.get_node("%HelpPanel")
	assert_true(help.visible)
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.physical_keycode = KEY_ESCAPE
	event.pressed = true
	get_tree().root.push_input(event)
	assert_false(help.visible)
	assert_true(menu.visible)
	assert_true(get_tree().paused)
