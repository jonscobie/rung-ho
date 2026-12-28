class_name DifficultyCurve
extends RefCounted
## Scales a level's own tuning each time the player loops through the level list.

const MIN_BARREL_INTERVAL := 1.1
const MAX_BARREL_SPEED := 150.0
const MAX_LADDER_CHANCE := 0.6


static func apply(base: LevelTuning, loop: int) -> LevelTuning:
	var steps := maxi(0, loop)
	var tuning := LevelTuning.new()
	# Limits only cap the increase: a level may itself start beyond them.
	tuning.barrel_interval = maxf(
		minf(base.barrel_interval, MIN_BARREL_INTERVAL), base.barrel_interval * pow(0.85, steps)
	)
	tuning.barrel_speed = minf(
		maxf(base.barrel_speed, MAX_BARREL_SPEED), base.barrel_speed * (1.0 + 0.1 * steps)
	)
	tuning.ladder_chance = minf(
		maxf(base.ladder_chance, MAX_LADDER_CHANCE), base.ladder_chance + 0.08 * steps
	)
	tuning.bonus = base.bonus
	return tuning
