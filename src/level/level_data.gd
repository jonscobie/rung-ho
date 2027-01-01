class_name LevelData
extends RefCounted
## In-memory description of a level, independent of how it is stored or drawn.

const SCREEN := Vector2i(640, 360)
## The strip above this line belongs to the HUD.
const TOP := 24
const GRID := 8

var title := "UNTITLED"
var author := ""
## How level groups refer to this level's file. Empty for a level that did not come from one.
var reference := ""
var tuning := LevelTuning.new()
var girders: Array[GirderData] = []
var ladders: Array[LadderData] = []
var lifts: Array[LiftData] = []
var markers: Array[MarkerData] = []


func markers_of(kind: MarkerData.Kind) -> Array[MarkerData]:
	return markers.filter(func(marker: MarkerData) -> bool: return marker.kind == kind)


func first_marker(kind: MarkerData.Kind) -> MarkerData:
	for marker in markers:
		if marker.kind == kind:
			return marker
	return null


func is_empty() -> bool:
	return girders.is_empty() and ladders.is_empty() and lifts.is_empty() and markers.is_empty()
