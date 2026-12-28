class_name LadderSpan
extends RefCounted
## A ladder resolved against the girders it joins, with exact end heights.

## Fraction of a broken ladder's height that remains at each end.
const BROKEN_STUB := 0.3
const NONE := -1

var x: float
var top: float
var bottom: float
var broken: bool
## Girder indices, or NONE where an end is not attached.
var upper := NONE
var lower := NONE


func connects() -> bool:
	return upper != NONE and lower != NONE


## True where there are rungs to hold on to at this height.
func has_rungs_at(y: float) -> bool:
	if y < top or y > bottom:
		return false
	if not broken:
		return true
	var stub := (bottom - top) * BROKEN_STUB
	return y <= top + stub or y >= bottom - stub
