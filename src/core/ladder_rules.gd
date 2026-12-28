class_name LadderRules
extends RefCounted
## Decides when the player may step onto a ladder and how far they can climb.

const GRAB_HALF_WIDTH := 6.0
const END_TOLERANCE := 4.0


## The ladder the player can start climbing in a direction (-1 up, 1 down), or null.
static func find_ladder(geometry: LevelGeometry, feet: Vector2, direction: int) -> LadderSpan:
	var best: LadderSpan = null
	for ladder in geometry.ladders:
		if absf(ladder.x - feet.x) > GRAB_HALF_WIDTH:
			continue
		if direction > 0 and not ladder.reaches_top():
			continue
		var from := ladder.bottom if direction < 0 else ladder.top
		if absf(feet.y - from) > END_TOLERANCE:
			continue
		if best == null or absf(ladder.x - feet.x) < absf(best.x - feet.x):
			best = ladder
	return best


## The ladder a jumping or falling player can catch hold of, or null.
static func find_ladder_in_air(geometry: LevelGeometry, feet: Vector2) -> LadderSpan:
	var best: LadderSpan = null
	for ladder in geometry.ladders:
		var distance := absf(ladder.x - feet.x)
		if distance > GRAB_HALF_WIDTH or not ladder.has_rungs_at(feet.y):
			continue
		if best == null or distance < absf(best.x - feet.x):
			best = ladder
	return best


## The new height after climbing, stopping at the ends and at missing rungs.
## A moving ladder carries the player down as it retracts.
static func climb(ladder: LadderSpan, y: float, distance: float) -> float:
	var held := maxf(y, ladder.rung_top())
	var target := clampf(held + distance, ladder.rung_top(), ladder.bottom)
	return target if ladder.has_rungs_at(target) else held
