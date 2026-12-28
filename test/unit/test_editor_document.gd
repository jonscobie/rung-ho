extends GutTest

var _document: EditorDocument


func before_each() -> void:
	_document = EditorDocument.new(TestLevels.two_floors())


func test_undo_and_redo_restore_exact_content() -> void:
	var before := LevelSerializer.to_text(_document.level)
	_document.add_girder(Vector2i(0, 200), Vector2i(80, 200))
	_document.add_marker(MarkerData.Kind.HAMMER, Vector2i(40, 200))
	var after := LevelSerializer.to_text(_document.level)
	_document.undo()
	_document.undo()
	assert_eq(LevelSerializer.to_text(_document.level), before)
	assert_false(_document.can_undo())
	_document.redo()
	_document.redo()
	assert_eq(LevelSerializer.to_text(_document.level), after)


func test_new_edit_clears_redo() -> void:
	_document.add_girder(Vector2i(0, 200), Vector2i(80, 200))
	_document.undo()
	_document.add_girder(Vector2i(0, 160), Vector2i(80, 160))
	assert_false(_document.can_redo())


func test_change_without_effect_is_not_recorded() -> void:
	_document.begin_change()
	_document.end_change()
	assert_false(_document.can_undo())


func test_modified_follows_saving_and_undo() -> void:
	assert_false(_document.is_modified())
	_document.add_girder(Vector2i(0, 200), Vector2i(80, 200))
	assert_true(_document.is_modified())
	_document.mark_saved("user://x.json")
	assert_false(_document.is_modified())
	_document.undo()
	assert_true(_document.is_modified())


func test_placing_the_player_again_moves_it() -> void:
	_document.add_marker(MarkerData.Kind.PLAYER, Vector2i(320, 344))
	var players := _document.level.markers_of(MarkerData.Kind.PLAYER)
	assert_eq(players.size(), 1)
	assert_eq(players[0].position, Vector2i(320, 344))


func test_shapes_without_length_are_refused() -> void:
	assert_false(_document.add_girder(Vector2i(80, 200), Vector2i(80, 240)))
	assert_false(_document.add_ladder(80, 200, 200, false))
	assert_false(_document.can_undo())


func test_drag_with_select_tool_is_one_undo_step() -> void:
	var tool := SelectTool.new(_document)
	tool.press(Vector2(300, 290))
	for x in range(300, 340, 4):
		tool.drag(Vector2(x, 290))
	tool.release(Vector2(340, 274))
	assert_eq(_document.level.girders[1].start, Vector2i(120, 272))
	_document.undo()
	assert_eq(_document.level.girders[1].start, Vector2i(80, 288))
	assert_false(_document.can_undo())


func test_line_stops_at_the_edge_and_keeps_its_length() -> void:
	var tool := SelectTool.new(_document)
	tool.press(Vector2(300, 290))
	tool.release(Vector2(2000, 290))
	assert_eq(_document.level.girders[1].end.x, 640)
	assert_eq(_document.level.girders[1].length(), 480)


func test_handle_can_be_dragged_past_the_other_end() -> void:
	var tool := SelectTool.new(_document)
	tool.press(Vector2(300, 290))
	tool.release(Vector2(300, 290))
	tool.press(Vector2(80, 288))
	tool.release(Vector2(620, 288))
	assert_eq(_document.level.girders[1].start.x, 560)
	assert_eq(_document.level.girders[1].end.x, 624)


func test_line_tools_draw_girders_and_straight_ladders() -> void:
	var girder_tool := LineTool.new(_document, LineTool.Shape.GIRDER)
	girder_tool.press(Vector2(3, 203))
	girder_tool.release(Vector2(161, 214))
	assert_eq(_document.level.girders[-1].end, Vector2i(160, 216))
	var ladder_tool := LineTool.new(_document, LineTool.Shape.BROKEN_LADDER)
	ladder_tool.press(Vector2(80, 210))
	ladder_tool.release(Vector2(130, 290))
	assert_eq(_document.level.ladders[-1].x, 80)
	assert_true(_document.level.ladders[-1].broken)


func test_erase_removes_what_is_under_the_pointer() -> void:
	EraseTool.new(_document).press(Vector2(200, 320))
	assert_eq(_document.level.ladders.size(), 0)
	assert_eq(_document.level.girders.size(), 2)


func test_snap_stays_inside_the_playfield() -> void:
	assert_eq(EditorGeometry.snap(Vector2(-50, -50)), Vector2i(0, LevelData.TOP))
	assert_eq(EditorGeometry.snap(Vector2(5, 101)), Vector2i(8, 104))


func test_lift_can_be_drawn_stretched_and_erased() -> void:
	var line := LineTool.new(_document, LineTool.Shape.LIFT)
	line.press(Vector2(592, 344))
	line.release(Vector2(610, 288))
	assert_eq(_document.level.lifts[0].x, 592)
	var select := SelectTool.new(_document)
	select.press(Vector2(592, 288))
	select.release(Vector2(592, 240))
	assert_eq(_document.level.lifts[0].top, 240)
	EraseTool.new(_document).press(Vector2(600, 300))
	assert_eq(_document.level.lifts.size(), 0)
