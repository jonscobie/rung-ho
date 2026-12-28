extends GutTest

const PATH := "user://test_scores/scores.json"


func before_each() -> void:
	for path: String in [PATH, PATH + ".bak", PATH + ".tmp"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _table(scores: Array[int]) -> HighScoreTable:
	var table := HighScoreTable.new()
	for score in scores:
		table.insert(HighScoreEntry.new("ABC", score, 1))
	return table


func test_entries_are_ranked_and_ties_go_below() -> void:
	var table := _table([100, 300, 200])
	assert_eq(table.insert(HighScoreEntry.new("TIE", 200, 1)), 2)
	assert_eq(table.top_score(), 300)
	assert_eq(table.entries()[2].initials, "TIE")


func test_full_table_drops_the_lowest() -> void:
	var table := HighScoreTable.new()
	for index in HighScoreTable.CAPACITY:
		table.insert(HighScoreEntry.new("ABC", (index + 1) * 100, 1))
	assert_false(table.qualifies(100))
	assert_true(table.qualifies(101))
	table.insert(HighScoreEntry.new("NEW", 5000, 1))
	assert_eq(table.entries().size(), HighScoreTable.CAPACITY)
	assert_eq(table.entries()[-1].score, 200)


func test_zero_never_qualifies() -> void:
	assert_false(HighScoreTable.new().qualifies(0))


func test_initials_are_sanitized() -> void:
	assert_eq(HighScoreTable.sanitize_initials("j\n$sco"), "JSC")
	assert_eq(HighScoreTable.sanitize_initials("***"), HighScoreTable.DEFAULT_INITIALS)


func test_store_round_trip() -> void:
	var store := HighScoreStore.new(PATH)
	assert_eq(store.save_table(_table([100, 900])), OK)
	var loaded := store.load_table()
	assert_eq(loaded.entries().size(), 2)
	assert_eq(loaded.top_score(), 900)
	assert_false(FileAccess.file_exists(PATH + ".tmp"))


func test_missing_file_gives_empty_table() -> void:
	assert_eq(HighScoreStore.new(PATH).load_table().top_score(), 0)


func test_corrupt_files_are_backed_up(
	text: String = use_parameters(
		[
			"{ nope",
			"[]",
			'{"format": 1}',
			'{"scores": [{"initials": "A", "score": "9", "level": 1}]}',
			'{"scores": [{"initials": 4, "score": 9, "level": 1}]}',
		]
	)
) -> void:
	AtomicFile.write_text(PATH, text)
	assert_eq(HighScoreStore.new(PATH).load_table().top_score(), 0)
	assert_eq(FileAccess.get_file_as_string(PATH + ".bak"), text)
