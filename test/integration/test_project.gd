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
