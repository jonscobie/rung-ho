extends Node
## Autoload. The level groups, and which one is being played.

var library := GroupLibrary.new()


func selected() -> LevelGroup:
	return library.find(Settings.group_id)


func select(group: LevelGroup) -> void:
	Settings.group_id = group.id
	Settings.save()


## Deletes a group together with its scores. The levels themselves are kept.
func delete(group: LevelGroup) -> Error:
	var error := library.delete(group)
	if error != OK:
		return error
	for is_easy: bool in [false, true]:
		Scores.forget(Scores.board(group.id, is_easy))
	if Settings.group_id == group.id:
		select(library.default_group())
	return OK
