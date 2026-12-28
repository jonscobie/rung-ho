class_name GameSession
extends RefCounted
## State of one play-through: score, lives and position in the level sequence.

signal lives_changed(lives: int)
signal game_over

const STARTING_LIVES := 3

var score := ScoreKeeper.new()
var lives := STARTING_LIVES
## Number of levels completed so far.
var levels_completed := 0
var _level_count: int


func _init(level_count: int) -> void:
	assert(level_count > 0)
	_level_count = level_count
	score.extra_life_earned.connect(_on_extra_life_earned)


## Index of the current level within the level list.
func level_index() -> int:
	return levels_completed % _level_count


## How many times the whole level list has been completed.
func loop() -> int:
	@warning_ignore("integer_division")
	return levels_completed / _level_count


## Level number shown to the player, starting at 1 and rising across loops.
func level_number() -> int:
	return levels_completed + 1


func is_over() -> bool:
	return lives <= 0


func lose_life() -> void:
	if is_over():
		return
	lives -= 1
	lives_changed.emit(lives)
	if is_over():
		game_over.emit()


func complete_level(time_bonus: int) -> void:
	score.add(time_bonus)
	levels_completed += 1


func _on_extra_life_earned() -> void:
	lives += 1
	lives_changed.emit(lives)
