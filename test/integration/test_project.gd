extends GutTest
## Whole-project checks that catch mistakes no single unit test would.


func test_every_script_compiles() -> void:
	var paths := _files("res://src", "gd")
	assert_gt(paths.size(), 30)
	for path in paths:
		var script: GDScript = load(path)
		assert_true(script != null and script.can_instantiate(), path)


func test_every_scene_instantiates() -> void:
	for path in _files("res://src", "tscn"):
		var scene: PackedScene = load(path)
		assert_not_null(scene, path)
		var node := scene.instantiate()
		assert_not_null(node, path)
		node.free()


## Android refuses an update unless this number has gone up. 1.2.3 becomes 10203.
func test_android_version_code_matches_the_version() -> void:
	var version: String = ProjectSettings.get_setting("application/config/version")
	var parts := version.split(".")
	var expected := int(parts[0]) * 10000 + int(parts[1]) * 100 + int(parts[2])
	var presets := FileAccess.get_file_as_string("res://export_presets.cfg")
	assert_string_contains(presets, "\nversion/code=%d\n" % expected)


## Exported games ignore a control's anchors unless its scene also says it uses them. Running
## from source hides the mistake, which leaves the control in the top left corner.
func test_anchored_controls_set_their_layout_mode() -> void:
	for path in _files("res://src", "tscn"):
		var scene: PackedScene = load(path)
		var state := scene.get_state()
		var root := scene.instantiate()
		for index in state.get_node_count():
			var control := root.get_node(state.get_node_path(index)) as Control
			if control == null or control == root:
				continue
			var parent := control.get_parent()
			if not parent is Control or parent is Container or not _is_anchored(control):
				continue
			var names := PackedStringArray()
			for property in state.get_node_property_count(index):
				names.append(state.get_node_property_name(index, property))
			assert_has(names, "layout_mode", "%s: %s" % [path, control.name])
		root.free()


func _is_anchored(control: Control) -> bool:
	return (
		control.anchor_left + control.anchor_top + control.anchor_right + control.anchor_bottom > 0
	)


func test_built_in_levels_are_valid() -> void:
	var library := LevelLibrary.new()
	var paths := library.built_in_paths()
	assert_gt(paths.size(), 0)
	for path in paths:
		var result := library.load_level(path)
		assert_true(result.is_ok(), "%s %s" % [path, result.error])
		for issue in LevelValidator.validate(result.level):
			fail_test("%s: %s at %s" % [path, issue.message, issue.position])


func _files(directory: String, extension: String) -> PackedStringArray:
	var found := PackedStringArray()
	for file_name in DirAccess.get_files_at(directory):
		if file_name.get_extension() == extension:
			found.append(directory.path_join(file_name))
	for child in DirAccess.get_directories_at(directory):
		found.append_array(_files(directory.path_join(child), extension))
	return found
