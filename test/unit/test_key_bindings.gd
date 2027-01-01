extends GutTest


func test_defaults_have_no_conflicts() -> void:
	var seen: Array[Key] = []
	var bindings := KeyBindings.new()
	for action in KeyBindings.ACTIONS:
		assert_ne(bindings.key_for(action, 0), KEY_NONE)
		for slot in KeyBindings.SLOTS:
			var key := bindings.key_for(action, slot)
			if key != KEY_NONE:
				assert_does_not_have(seen, key)
				seen.append(key)


func test_assign_replaces_a_key() -> void:
	var bindings := KeyBindings.new()
	assert_true(bindings.assign(&"jump", 0, KEY_Z))
	assert_eq(bindings.key_for(&"jump", 0), KEY_Z)
	assert_eq(bindings.action_using(KEY_SPACE), &"")


func test_conflicting_and_reserved_keys_are_refused() -> void:
	var bindings := KeyBindings.new()
	assert_false(bindings.assign(&"jump", 0, KEY_LEFT))
	assert_false(bindings.assign(&"jump", 0, KEY_ESCAPE))
	assert_eq(bindings.key_for(&"jump", 0), KEY_SPACE)


func test_last_key_cannot_be_cleared() -> void:
	var bindings := KeyBindings.new()
	assert_false(bindings.clear(&"jump", 0))
	assert_true(bindings.clear(&"hammer", 0))
	assert_false(bindings.clear(&"hammer", 1))


func test_round_trip_and_reset() -> void:
	var bindings := KeyBindings.new()
	bindings.assign(&"jump", 1, KEY_Z)
	var restored := KeyBindings.new()
	assert_true(restored.load_dictionary(bindings.to_dictionary()))
	assert_eq(restored.key_for(&"jump", 1), KEY_Z)
	restored.reset()
	assert_eq(restored.key_for(&"jump", 1), KEY_NONE)


func test_editing_does_not_change_the_defaults() -> void:
	KeyBindings.new().assign(&"jump", 0, KEY_Z)
	assert_eq(KeyBindings.new().key_for(&"jump", 0), KEY_SPACE)


func test_invalid_saved_data_keeps_defaults() -> void:
	var bindings := KeyBindings.new()
	var duplicate := bindings.to_dictionary()
	duplicate[&"jump"] = PackedInt32Array([KEY_LEFT, KEY_NONE])
	var empty := bindings.to_dictionary()
	empty[&"jump"] = PackedInt32Array([KEY_NONE, KEY_NONE])
	for data: Dictionary in [{}, {&"jump": "x"}, duplicate, empty]:
		assert_false(bindings.load_dictionary(data))
	assert_eq(bindings.key_for(&"jump", 0), KEY_SPACE)


func test_a_mac_puts_the_hammer_on_x_first() -> void:
	var bindings := KeyBindings.new()
	bindings.reset(true)
	assert_eq(bindings.key_for(&"hammer", 0), KEY_X)
	assert_eq(bindings.key_for(&"hammer", 1), KEY_CTRL)
	assert_eq(bindings.key_for(&"jump", 0), KEY_SPACE)
	assert_true(KeyBindings.new().load_dictionary(bindings.to_dictionary()))
