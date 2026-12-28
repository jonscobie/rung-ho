extends GutTest
## Level groups, from their files up to the menus.

const ROOT := "user://test_groups"
const PANEL := preload("res://src/ui/groups_panel.tscn")

var _levels: LevelLibrary
var _original: GroupLibrary


func before_each() -> void:
	for directory: String in ["/groups", "/levels"]:
		DirAccess.make_dir_recursive_absolute(ROOT + directory)
		for file_name in DirAccess.get_files_at(ROOT + directory):
			DirAccess.remove_absolute(ROOT + directory + "/" + file_name)
	_levels = LevelLibrary.new(ROOT + "/levels")
	_original = Groups.library
	Groups.library = GroupLibrary.new(ROOT + "/groups", _levels)


func after_each() -> void:
	for id: String in ["mine", "other", "new-group", LevelGroup.DEFAULT_ID]:
		Scores.forget(id)
	Groups.library = _original
	Settings.group_id = LevelGroup.DEFAULT_ID


func _save_custom_level() -> String:
	var path := _levels.path_for_title("Two Floors")
	_levels.save_level(TestLevels.two_floors(), path)
	return _levels.reference_for(path)


func test_main_game_holds_the_built_in_levels_and_is_protected() -> void:
	var group := Groups.library.default_group()
	assert_eq(group.levels.size(), 10)
	assert_eq(group.levels[0], "builtin/01_boiler_yard.json")
	assert_ne(Groups.library.save(group), OK)
	assert_ne(Groups.delete(group), OK)


func test_group_round_trip_keeps_order_and_mixes_level_sources() -> void:
	var custom := _save_custom_level()
	var group := Groups.library.create("Mine")
	for reference: String in [
		"builtin/03_crooked_crane.json", custom, "builtin/01_boiler_yard.json"
	]:
		group.add(reference)
	assert_eq(group.move(2, -1), 1)
	assert_eq(Groups.library.save(group), OK)
	var loaded := Groups.library.find(group.id)
	assert_eq(loaded.title, "Mine")
	assert_eq(loaded.levels, group.levels)
	var titles := Groups.library.playable_levels(loaded).map(
		func(level: LevelData) -> String: return level.title
	)
	assert_eq(titles, ["CROOKED CRANE", "BOILER YARD", "TWO FLOORS"])


func test_ids_are_unique_and_never_the_default() -> void:
	Groups.library.save(Groups.library.create("Mine"))
	assert_eq(Groups.library.create("MINE").id, "mine-2")
	assert_ne(Groups.library.create("Default").id, LevelGroup.DEFAULT_ID)


func test_missing_and_unfinished_levels_are_skipped() -> void:
	var draft := _levels.path_for_title("Draft")
	_levels.save_level(LevelData.new(), draft)
	var group := Groups.library.create("Mine")
	group.add("custom/gone.json")
	group.add(_levels.reference_for(draft))
	assert_eq(Groups.library.playable_levels(group).size(), 0)
	group.add(_save_custom_level())
	assert_eq(Groups.library.playable_levels(group).size(), 1)


func test_unsafe_references_are_rejected() -> void:
	for text: String in [
		"custom/../settings.json",
		"../x.json",
		"custom/a/b.json",
		"custom/x.gd",
		"x.json",
		"custom/"
	]:
		assert_false(_levels.is_reference(text), text)
	assert_true(_levels.is_reference("custom/two-floors.json"))


func test_unreadable_group_files_are_ignored() -> void:
	AtomicFile.write_text(ROOT + "/groups/bad.json", "{")
	AtomicFile.write_text(ROOT + "/groups/odd.json", '{"format": 1, "levels": 3}')
	AtomicFile.write_text(ROOT + "/groups/default.json", '{"format": 1, "levels": []}')
	assert_eq(Groups.library.all().size(), 1)
	assert_true(Groups.library.find("bad").is_default())


func test_scores_belong_to_their_group() -> void:
	Scores.submit("mine", "AAA", 500, 1)
	Scores.submit("other", "BBB", 900, 2)
	assert_eq(Scores.table_for("mine").top_score(), 500)
	assert_eq(Scores.table_for("other").top_score(), 900)
	assert_eq(Scores.table_for(LevelGroup.DEFAULT_ID).top_score(), 0)
	Scores._tables.clear()
	assert_eq(Scores.table_for("mine").top_score(), 500, "Read back from the group's own file")


func test_scores_survive_renaming_and_go_with_deletion() -> void:
	var group := Groups.library.create("Mine", ["builtin/01_boiler_yard.json"])
	Groups.library.save(group)
	Groups.select(group)
	Scores.submit(group.id, "AAA", 500, 1)
	group.title = "RENAMED"
	Groups.library.save(group)
	assert_eq(Groups.selected().title, "RENAMED")
	assert_eq(Scores.table_for(Groups.selected().id).top_score(), 500)
	assert_eq(Groups.delete(group), OK)
	assert_true(Groups.selected().is_default())
	assert_eq(Scores.table_for(group.id).top_score(), 0)


func test_group_can_be_made_through_the_menus() -> void:
	var custom := _save_custom_level()
	var panel: GroupsPanel = PANEL.instantiate()
	add_child_autofree(panel)
	panel.open()
	panel._create()
	var editor: GroupEditorPanel = panel.get_node("%GroupEditorPanel")
	assert_true(editor.visible)
	editor._save()
	assert_true(editor.visible, "An empty group is refused")
	editor._add()
	var available: ItemList = editor.get_node("%Available")
	available.select(2)
	editor._add()
	editor._move(-1)
	editor._save()
	assert_false(editor.visible)
	var group := Groups.library.find("new-group")
	assert_eq(group.levels, PackedStringArray(["builtin/02_furnace_floor.json", custom]))
	panel._select()
	assert_eq(Groups.selected().id, "new-group")


func test_editor_changes_nothing_until_saved() -> void:
	var group := Groups.library.create("Mine", ["builtin/01_boiler_yard.json"])
	Groups.library.save(group)
	var panel: GroupsPanel = PANEL.instantiate()
	add_child_autofree(panel)
	panel.open()
	var editor: GroupEditorPanel = panel.get_node("%GroupEditorPanel")
	editor.edit(group)
	editor._remove()
	editor.close()
	assert_eq(Groups.library.find(group.id).levels.size(), 1)
	assert_eq(group.levels.size(), 1)
