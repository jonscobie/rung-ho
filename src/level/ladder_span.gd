class_name LadderSpan
extends RefCounted
## A ladder resolved against the girders it joins, with exact end heights.

## Fraction of a broken ladder's height that remains at each end.
const BROKEN_STUB := 0.3
## Fraction of a moving ladder's height that disappears when it is retracted.
const RETRACTED_PART := 0.5
const NONE := -1

var x: float
var top: float
var bottom: float
var broken: bool
var moving: bool
## 0 when a moving ladder is fully extended, 1 when it is retracted.
var retraction := 0.0
## Girder indices, or NONE where an end is not attached.
var upper := NONE
var lower := NONE


func connects() -> bool:
	return upper != NONE and lower != NONE


## Height of the topmost rung.
func rung_top() -> float:
	return top + (bottom - top) * RETRACTED_PART * retraction


## True when the ladder can be entered from its upper end.
func reaches_top() -> bool:
	return retraction <= 0.0


## True where there are rungs to hold on to at this height.
func has_rungs_at(y: float) -> bool:
	if y < rung_top() or y > bottom:
		return false
	if not broken:
		return true
	var stub := (bottom - top) * BROKEN_STUB
	return y <= top + stub or y >= bottom - stub
