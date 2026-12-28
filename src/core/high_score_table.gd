class_name HighScoreTable
extends RefCounted
## The ordered top ten. Knows nothing about files; see HighScoreStore.

const CAPACITY := 10
const INITIALS_LENGTH := 3
const DEFAULT_INITIALS := "AAA"

var _entries: Array[HighScoreEntry] = []


static func sanitize_initials(text: String) -> String:
	var result := ""
	for character in text.to_upper():
		if character >= "A" and character <= "Z" or character >= "0" and character <= "9":
			result += character
	result = result.left(INITIALS_LENGTH)
	return result if not result.is_empty() else DEFAULT_INITIALS


## Builds a table from decoded JSON. Returns null if the data is not a valid table.
static func from_variant(data: Variant) -> HighScoreTable:
	if not data is Array:
		return null
	var table := HighScoreTable.new()
	var rows: Array = data
	for row: Variant in rows:
		var entry := HighScoreEntry.from_variant(row)
		if entry == null:
			return null
		table.insert(entry)
	return table


func entries() -> Array[HighScoreEntry]:
	return _entries.duplicate()


func top_score() -> int:
	return _entries[0].score if not _entries.is_empty() else 0


func qualifies(score: int) -> bool:
	if score <= 0:
		return false
	return _entries.size() < CAPACITY or score > _entries[-1].score


## Inserts in rank order, after equal scores. Returns the rank from 0, or -1 if too low.
func insert(entry: HighScoreEntry) -> int:
	if not qualifies(entry.score):
		return -1
	var rank := 0
	while rank < _entries.size() and _entries[rank].score >= entry.score:
		rank += 1
	_entries.insert(rank, entry)
	if _entries.size() > CAPACITY:
		_entries.resize(CAPACITY)
	return rank


func to_variant() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for entry in _entries:
		rows.append(entry.to_variant())
	return rows
