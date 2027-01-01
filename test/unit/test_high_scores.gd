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


func test_time_is_kept_and_shown_on_the_players_clock() -> void:
	# 1 January 2027, 17:05 UTC.
	var entry := HighScoreEntry.new("JOE", 500, 3, 1798823100)
	var loaded := HighScoreEntry.from_variant(JSON.parse_string(JSON.stringify(entry.to_variant())))
	assert_eq(loaded.time, entry.time)
	assert_eq(loaded.time_text(0), " 1 JAN 2027 17:05")
	assert_eq(loaded.time_text(-18 * 60), "31 DEC 2026 23:05")


func test_scores_without_a_usable_time_still_load(
	time: Variant = use_parameters([null, "soon", -5, 1e300])
) -> void:
	var row := {"initials": "JOE", "score": 500, "level": 3}
	if time != null:
		row["time"] = time
	var entry := HighScoreEntry.from_variant(row)
	assert_eq(entry.score, 500)
	assert_eq(entry.time_text(0), "-")


func test_new_scores_are_stamped_with_the_current_time() -> void:
	Scores.submit("time-test", "JOE", 500, 1)
	var entry := Scores.table_for("time-test").entries()[0]
	assert_almost_eq(float(entry.time), Time.get_unix_time_from_system(), 5.0)
	Scores.forget("time-test")
