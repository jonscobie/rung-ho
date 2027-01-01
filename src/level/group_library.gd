class_name GroupLibrary
extends RefCounted
## Finds, loads, saves and deletes level groups.
## Group files are checked as strictly as level files.

const FORMAT := 1
const EXTENSION := "json"
const DEFAULT_TITLE := "MAIN GAME"
const MAX_TEXT_LENGTH := 64 * 1024

var level_library: LevelLibrary

var _directory: String


func _init(directory := "user://groups", p_level_library := LevelLibrary.new()) -> void:
	_directory = directory
	level_library = p_level_library


func default_group() -> LevelGroup:
	var levels := PackedStringArray()
	for path in level_library.built_in_paths():
		levels.append(level_library.reference_for(path))
	return LevelGroup.new(LevelGroup.DEFAULT_ID, DEFAULT_TITLE, levels)


## The main game, followed by the user's groups in title order.
func all() -> Array[LevelGroup]:
	var groups: Array[LevelGroup] = []
	if DirAccess.dir_exists_absolute(_directory):
		for file_name in DirAccess.get_files_at(_directory):
			if file_name.get_extension() == EXTENSION:
				var group := _load(file_name.get_basename())
				if group != null:
					groups.append(group)
	groups.sort_custom(
		func(a: LevelGroup, b: LevelGroup) -> bool: return a.title.naturalnocasecmp_to(b.title) < 0
	)
	groups.push_front(default_group())
	return groups


## The group with an id, or the main game if there is none.
func find(id: String) -> LevelGroup:
	var group := _load(id)
	return group if group != null else default_group()


## A new, unsaved group with an unused id.
func create(title: String, levels := PackedStringArray()) -> LevelGroup:
	var clean := LevelSerializer.clean_name(title, "NEW GROUP")
	var base := LevelLibrary.slug(clean)
	var id := base
	var number := 2
	while id == LevelGroup.DEFAULT_ID or FileAccess.file_exists(_path(id)):
		id = "%s-%d" % [base, number]
		number += 1
	return LevelGroup.new(id, clean, levels.duplicate())


func save(group: LevelGroup) -> Error:
	if group.is_default() or not _is_valid_id(group.id):
		return ERR_INVALID_PARAMETER
	var document := {"format": FORMAT, "title": group.title, "levels": Array(group.levels)}
	return AtomicFile.write_text(_path(group.id), JSON.stringify(document, "  ", false) + "\n")


func delete(group: LevelGroup) -> Error:
	if group.is_default() or not _is_valid_id(group.id):
		return ERR_INVALID_PARAMETER
	return DirAccess.remove_absolute(_path(group.id))


## The group's levels in order, leaving out any that are missing or cannot be played.
func playable_levels(group: LevelGroup) -> Array[LevelData]:
	var levels: Array[LevelData] = []
	for reference in group.levels:
		var result := level_library.load_playable(level_library.path_for(reference))
		if result.is_ok():
			result.level.reference = reference
			levels.append(result.level)
	return levels


func _load(id: String) -> LevelGroup:
	if id == LevelGroup.DEFAULT_ID or not _is_valid_id(id):
		return null
	var file := FileAccess.open(_path(id), FileAccess.READ)
	if file == null or file.get_length() > MAX_TEXT_LENGTH:
		return null
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK or not json.data is Dictionary:
		return null
	var document: Dictionary = json.data
	if not JsonRead.has_int(document, "format") or not document.get("levels") is Array:
		return null
	if JsonRead.to_int(document["format"]) != FORMAT:
		return null
	var group := LevelGroup.new(id, LevelSerializer.clean_name(document.get("title"), "UNTITLED"))
	var rows: Array = document["levels"]
	for row: Variant in rows:
		if row is String and level_library.is_reference(str(row)):
			group.add(str(row))
	return group


func _path(id: String) -> String:
	return _directory.path_join("%s.%s" % [id, EXTENSION])


## Ids become file names, so only names this class could have made are accepted.
func _is_valid_id(id: String) -> bool:
	return not id.is_empty() and id == LevelLibrary.slug(id)
