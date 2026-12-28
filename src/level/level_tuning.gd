class_name LevelTuning
extends RefCounted
## Per-level difficulty values.

const BARREL_INTERVAL_RANGE := Vector2(0.5, 20.0)
const BARREL_SPEED_RANGE := Vector2(30.0, 200.0)
const LADDER_CHANCE_RANGE := Vector2(0.0, 1.0)
const BONUS_RANGE := Vector2i(1000, 20000)

## Seconds between barrels.
var barrel_interval := 2.6
## Pixels per second.
var barrel_speed := 90.0
## Chance that a barrel takes any ladder it passes.
var ladder_chance := 0.25
var bonus := 5000


func duplicate_tuning() -> LevelTuning:
	var copy := LevelTuning.new()
	copy.barrel_interval = barrel_interval
	copy.barrel_speed = barrel_speed
	copy.ladder_chance = ladder_chance
	copy.bonus = bonus
	return copy
