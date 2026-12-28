class_name LevelLibrary
extends RefCounted
## Finds, loads and saves level files.

const BUILT_IN_DIRECTORY := "res://levels"
const EXTENSION := "json"

var _user_directory: String


func _init(p_user_directory := "user://levels") -> void:
	_user_directory = p_user_directory


func user_directory() -> String:
	return _user_directory


## Built-in level paths in play order: file names start with a number.
func built_in_paths() -> PackedStringArray:
	return _list(BUILT_IN_DIRECTORY)


func user_paths() -> PackedStringArray:
	return _list(_user_directory)


func load_level(path: String) -> LevelParseResult:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return LevelParseResult.failure("Cannot open file")
	if file.get_length() > LevelSerializer.MAX_TEXT_LENGTH:
		return LevelParseResult.failure("File is too large")
	return LevelSerializer.parse(file.get_as_text())


func path_for_title(title: String) -> String:
	return _user_directory.path_join("%s.%s" % [slug(title), EXTENSION])


func save_level(level: LevelData, path: String) -> Error:
	return AtomicFile.write_text(path, LevelSerializer.to_text(level))


func ensure_user_directory() -> Error:
	return DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_user_directory))


## A safe file name: only a-z, 0-9 and dashes.
static func slug(title: String) -> String:
	var result := ""
	for character in title.to_lower():
		var is_letter := character >= "a" and character <= "z"
		if is_letter or character >= "0" and character <= "9":
			result += character
		elif not result.is_empty() and not result.ends_with("-"):
			result += "-"
	result = result.trim_suffix("-")
	return result if not result.is_empty() else "untitled"


func _list(directory: String) -> PackedStringArray:
	var paths := PackedStringArray()
	if not DirAccess.dir_exists_absolute(directory):
		return paths
	for file_name in DirAccess.get_files_at(directory):
		if file_name.get_extension() == EXTENSION:
			paths.append(directory.path_join(file_name))
	paths.sort()
	return paths
