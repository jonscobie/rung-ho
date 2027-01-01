class_name BarrelKind
extends RefCounted
## The types of barrel, and how a level's tuning chooses between them.

enum Type { WOOD, BOUNCY, BURNING, STEEL }


## Chooses a type from a random number between 0 and 1. The rest are wooden.
static func pick(tuning: LevelTuning, roll: float) -> Type:
	var limit := tuning.bouncy_chance
	if roll < limit:
		return Type.BOUNCY
	limit += tuning.burning_chance
	if roll < limit:
		return Type.BURNING
	limit += tuning.steel_chance
	return Type.STEEL if roll < limit else Type.WOOD
