class_name TouchPad
extends RefCounted
## Turns a thumb's position on the direction pad into the directions it holds.

const DEAD_ZONE := 10.0
## How far off the vertical, as a share of the distance, still counts as sideways.
const SIDEWAYS := 0.38
## Higher than SIDEWAYS, so that walking past a ladder does not climb it by accident.
const UPRIGHT := 0.55


## Each axis is -1, 0 or 1. Up is negative. Takes the offset from the centre of the pad.
static func direction(offset: Vector2) -> Vector2i:
	if offset.length() < DEAD_ZONE:
		return Vector2i.ZERO
	var share := offset.normalized()
	return Vector2i(
		int(signf(share.x)) if absf(share.x) >= SIDEWAYS else 0,
		int(signf(share.y)) if absf(share.y) >= UPRIGHT else 0
	)
