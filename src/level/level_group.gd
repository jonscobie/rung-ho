class_name LevelGroup
extends RefCounted
## A named, ordered list of levels with its own high scores.
##
## Levels are held as references, such as "builtin/01_boiler_yard.json", rather than copies,
## so that editing a level updates every group that uses it.

const DEFAULT_ID := "default"
const MAX_LEVELS := 100

## Identifies the group's files. Never changes, even if the group is renamed.
var id: String
var title: String
var levels: PackedStringArray


func _init(p_id: String, p_title: String, p_levels := PackedStringArray()) -> void:
	id = p_id
	title = p_title
	levels = p_levels


## The main game, which cannot be changed or deleted.
func is_default() -> bool:
	return id == DEFAULT_ID


func add(reference: String) -> bool:
	if levels.size() >= MAX_LEVELS:
		return false
	levels.append(reference)
	return true


func remove(index: int) -> void:
	levels.remove_at(index)


## Moves a level up (-1) or down (1). Returns its new position.
func move(index: int, offset: int) -> int:
	var target := clampi(index + offset, 0, levels.size() - 1)
	var reference := levels[index]
	levels.remove_at(index)
	levels.insert(target, reference)
	return target
