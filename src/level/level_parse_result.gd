class_name LevelParseResult
extends RefCounted
## Outcome of reading a level: either a level or a message for the user.

var level: LevelData
var error := ""


static func success(p_level: LevelData) -> LevelParseResult:
	var result := LevelParseResult.new()
	result.level = p_level
	return result


static func failure(message: String) -> LevelParseResult:
	var result := LevelParseResult.new()
	result.error = message
	return result


func is_ok() -> bool:
	return level != null
