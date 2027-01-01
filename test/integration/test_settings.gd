extends GutTest

const PATH := "user://test_settings/settings.cfg"
const OPTIONS := preload("res://src/ui/options_panel.tscn")


func after_each() -> void:
	InputBindings.bindings.reset()
	InputBindings.commit()
	Settings.load_from("user://does_not_exist.cfg")


func test_settings_round_trip() -> void:
	Settings.music_volume = 0.3
	Settings.sfx_volume = 0.0
	Settings.zoom = 2.25
	Settings.keys = InputBindings.bindings.to_dictionary()
	assert_eq(Settings.save(PATH), OK)
	Settings.load_from("user://does_not_exist.cfg")
	assert_eq(Settings.music_volume, Settings.DEFAULT_VOLUME)
	Settings.load_from(PATH)
	assert_almost_eq(Settings.music_volume, 0.3, 0.001)
	assert_eq(Settings.zoom, 2.25)
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Sfx")))
	assert_true(KeyBindings.new().load_dictionary(Settings.keys))


func test_rebinding_through_the_options_panel() -> void:
	var panel: OptionsPanel = OPTIONS.instantiate()
	add_child_autofree(panel)
	panel.open()
	panel._begin_capture(&"jump", 0)
	_press(panel, KEY_LEFT)
	assert_eq(InputBindings.bindings.key_for(&"jump", 0), KEY_SPACE, "Conflict is refused")
	panel._begin_capture(&"jump", 0)
	_press(panel, KEY_Z)
	assert_eq(InputBindings.bindings.key_for(&"jump", 0), KEY_Z)
	assert_true(_event(KEY_Z).is_action(&"jump"))
	assert_false(_event(KEY_SPACE).is_action(&"jump"))


func _event(key: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = true
	return event


func _press(panel: OptionsPanel, key: Key) -> void:
	panel._input(_event(key))
