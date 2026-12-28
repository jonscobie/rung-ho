class_name EditorGeometry
extends RefCounted
## Snapping and hit testing for the editor.

const PICK_DISTANCE := 6.0
const HANDLE_DISTANCE := 7.0
const BOTTOM := 352
const MARKER_STRIPS: Dictionary[MarkerData.Kind, StringName] = {
	MarkerData.Kind.PLAYER: &"player_idle",
	MarkerData.Kind.GOAL: &"goal",
	MarkerData.Kind.BOSS: &"boss_idle",
	MarkerData.Kind.HAMMER: &"hammer",
	MarkerData.Kind.PICKUP: &"pickup",
	MarkerData.Kind.FIREBALL: &"fireball",
}


static func snap(point: Vector2) -> Vector2i:
	var snapped_point := Vector2i((point / LevelData.GRID).round()) * LevelData.GRID
	return snapped_point.clamp(Vector2i(0, LevelData.TOP), Vector2i(LevelData.SCREEN.x, BOTTOM))


## The element under a point, or null. Objects win, then ladders, lifts and girders.
static func pick(level: LevelData, point: Vector2) -> ElementRef:
	var geometry := LevelGeometry.new(level)
	for index in range(level.markers.size() - 1, -1, -1):
		if marker_rect(geometry, level.markers[index]).has_point(point):
			return ElementRef.new(ElementRef.Type.MARKER, index)
	for index in range(level.ladders.size() - 1, -1, -1):
		var ladder := level.ladders[index]
		var is_beside := absf(point.x - ladder.x) <= PICK_DISTANCE
		if is_beside and point.y >= ladder.top + PICK_DISTANCE and point.y <= ladder.bottom:
			return ElementRef.new(ElementRef.Type.LADDER, index)
	for index in range(level.lifts.size() - 1, -1, -1):
		var lift := level.lifts[index]
		var is_inside := point.x >= lift.left() and point.x <= lift.right()
		if is_inside and point.y >= lift.top and point.y <= lift.bottom + PICK_DISTANCE:
			return ElementRef.new(ElementRef.Type.LIFT, index)
	for index in range(level.girders.size() - 1, -1, -1):
		var girder := level.girders[index]
		if not girder.contains_x(point.x):
			continue
		if absf(point.y - girder.surface_y(point.x) - 3.0) <= PICK_DISTANCE:
			return ElementRef.new(ElementRef.Type.GIRDER, index)
	return null


## Both ends of a girder, ladder or lift. Empty for objects.
static func ends(level: LevelData, element: ElementRef) -> Array[Vector2i]:
	match element.type:
		ElementRef.Type.GIRDER:
			var girder := level.girders[element.index]
			return [girder.start, girder.end]
		ElementRef.Type.LADDER:
			var ladder := level.ladders[element.index]
			return [Vector2i(ladder.x, ladder.top), Vector2i(ladder.x, ladder.bottom)]
		ElementRef.Type.LIFT:
			var lift := level.lifts[element.index]
			return [Vector2i(lift.x, lift.top), Vector2i(lift.x, lift.bottom)]
	return []


## Where an object will appear in the game. Hammers and pickups float; the rest stand.
static func marker_position(geometry: LevelGeometry, marker: MarkerData) -> Vector2:
	if marker.kind in [MarkerData.Kind.HAMMER, MarkerData.Kind.PICKUP]:
		return marker.position
	return LevelBuilder.grounded(geometry, marker.position)


static func marker_rect(geometry: LevelGeometry, marker: MarkerData) -> Rect2:
	var strip := Assets.strip(MARKER_STRIPS[marker.kind])
	var size := strip.texture.get_size()
	size.x /= strip.frame_count
	return Rect2(marker_position(geometry, marker) - Vector2(size.x / 2.0, size.y), size)
