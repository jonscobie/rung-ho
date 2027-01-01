class_name LevelTuning
extends RefCounted
## Per-level difficulty values.

const BARREL_INTERVAL_RANGE := Vector2(0.5, 20.0)
const BARREL_SPEED_RANGE := Vector2(30.0, 200.0)
const LADDER_CHANCE_RANGE := Vector2(0.0, 1.0)
const KIND_CHANCE_RANGE := Vector2(0.0, 1.0)
const BONUS_RANGE := Vector2i(1000, 20000)

## Seconds between barrels.
var barrel_interval := 2.6
## Pixels per second.
var barrel_speed := 90.0
## Chance that a barrel takes any ladder it passes.
var ladder_chance := 0.25
var bonus := 5000
## Chance that a barrel bounces, and so can be run under.
var bouncy_chance := 0.0
## Chance that a barrel is alight, and turns into a fireball.
var burning_chance := 0.0
## Chance that a barrel is steel, and takes two hits to smash.
var steel_chance := 0.0


func duplicate_tuning() -> LevelTuning:
	var copy := LevelTuning.new()
	copy.barrel_interval = barrel_interval
	copy.barrel_speed = barrel_speed
	copy.ladder_chance = ladder_chance
	copy.bonus = bonus
	copy.bouncy_chance = bouncy_chance
	copy.burning_chance = burning_chance
	copy.steel_chance = steel_chance
	return copy
