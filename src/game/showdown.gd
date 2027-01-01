class_name Showdown
extends RefCounted
## The finale: starting beside Ada, the player has to reach the boss and switch him off.

## He throws this much more often than in the rest of the level.
const HASTE := 0.8
const MIN_INTERVAL := 1.1
## How close the player must get to press the switch.
const REACH := Vector2(21, 16)
## Closer than this, he has no room to throw, so a barrel never appears on top of the player.
const CROWDING := 64.0


## Turns a copy of a level into its showdown. Only the people and the boss remain.
static func prepare(level: LevelData) -> void:
	var tuning := level.tuning
	tuning.barrel_interval = maxf(MIN_INTERVAL, tuning.barrel_interval * HASTE)
	# Plain barrels only, as there is no room to run under one or hammer to hand.
	tuning.bouncy_chance = 0.0
	tuning.burning_chance = 0.0
	tuning.steel_chance = 0.0
	var goal := level.first_marker(MarkerData.Kind.GOAL)
	var boss := level.first_marker(MarkerData.Kind.BOSS)
	level.markers = [MarkerData.new(MarkerData.Kind.PLAYER, goal.position), goal, boss]


static func is_crowding(player: Vector2, boss: Vector2) -> bool:
	var distance := (player - boss).abs()
	return distance.x <= CROWDING and distance.y <= REACH.y


static func is_within_reach(player: Vector2, boss: Vector2) -> bool:
	var distance := (player - boss).abs()
	return distance.x <= REACH.x and distance.y <= REACH.y
