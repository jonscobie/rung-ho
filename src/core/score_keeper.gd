class_name ScoreKeeper
extends RefCounted
## Tracks the score of one game and awards extra lives.

signal score_changed(score: int)
signal extra_life_earned

const SMASH_POINTS := 300
const STEEL_POINTS := 600
const PICKUP_POINTS := 500
const SHOWDOWN_POINTS := 5000
const EXTRA_LIFE_EVERY := 10000
## Points for clearing 1, 2 or 3+ hazards in a single jump.
const JUMP_POINTS: Array[int] = [100, 300, 800]

var score := 0


static func jump_points(hazards_cleared: int) -> int:
	if hazards_cleared <= 0:
		return 0
	return JUMP_POINTS[mini(hazards_cleared, JUMP_POINTS.size()) - 1]


func add(points: int) -> void:
	if points <= 0:
		return
	@warning_ignore("integer_division")
	var lives_before := score / EXTRA_LIFE_EVERY
	score += points
	score_changed.emit(score)
	@warning_ignore("integer_division")
	for _i in score / EXTRA_LIFE_EVERY - lives_before:
		extra_life_earned.emit()
