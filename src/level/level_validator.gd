class_name LevelValidator
extends RefCounted
## Checks that a level can be played and finished.

const MIN_GIRDER_LENGTH := 16
const MAX_SLOPE := 0.4
## How far above a girder an object may be placed.
const SUPPORT_DISTANCE := 48.0
const NEEDS_FIRM_GROUND: Array[MarkerData.Kind] = [
	MarkerData.Kind.PLAYER, MarkerData.Kind.GOAL, MarkerData.Kind.BOSS
]
## What the player can be relied on to jump, slightly less than the true limits.
const JUMP_RISE := 16.0
const JUMP_GAP := 32.0
const SAFE_DROP := 40.0


static func validate(level: LevelData) -> Array[LevelIssue]:
	var issues: Array[LevelIssue] = []
	var geometry := LevelGeometry.new(level)
	_check_counts(level, issues)
	_check_girders(level, issues)
	_check_ladders(geometry, issues)
	_check_lifts(level, issues)
	_check_support(level, geometry, issues)
	if issues.is_empty():
		_check_reachable(level, geometry, issues)
	return issues


## Girders and lifts the player can get to, starting from one girder.
## Lifts are numbered after the last girder.
static func reachable_places(geometry: LevelGeometry, from: int) -> Dictionary[int, bool]:
	var visited: Dictionary[int, bool] = {from: true}
	var pending: Array[int] = [from]
	while not pending.is_empty():
		var current: int = pending.pop_back()
		for next in geometry.girders.size() + geometry.lifts.size():
			if not visited.has(next) and _can_travel(geometry, current, next):
				visited[next] = true
				pending.append(next)
	return visited


static func _check_counts(level: LevelData, issues: Array[LevelIssue]) -> void:
	for kind: MarkerData.Kind in [MarkerData.Kind.PLAYER, MarkerData.Kind.GOAL]:
		var name := MarkerData.NAMES[kind]
		var found := level.markers_of(kind)
		if found.is_empty():
			issues.append(LevelIssue.new("Add a %s" % name))
		elif found.size() > 1:
			issues.append(LevelIssue.new("Only one %s is allowed" % name, found[1].position))
	var bosses := level.markers_of(MarkerData.Kind.BOSS)
	if bosses.size() > 1:
		issues.append(LevelIssue.new("Only one boss is allowed", bosses[1].position))


static func _check_girders(level: LevelData, issues: Array[LevelIssue]) -> void:
	for girder in level.girders:
		if girder.length() < MIN_GIRDER_LENGTH:
			issues.append(LevelIssue.new("Girder is too short", girder.start))
		elif absf(girder.slope()) > MAX_SLOPE:
			issues.append(LevelIssue.new("Girder is too steep", girder.start))


static func _check_ladders(geometry: LevelGeometry, issues: Array[LevelIssue]) -> void:
	for ladder in geometry.ladders:
		if not ladder.connects():
			var end := ladder.bottom if ladder.lower == LadderSpan.NONE else ladder.top
			var where := Vector2i(roundi(ladder.x), roundi(end))
			issues.append(LevelIssue.new("Ladder end needs a girder", where))
		elif ladder.upper == ladder.lower:
			var where := Vector2i(roundi(ladder.x), roundi(ladder.top))
			issues.append(LevelIssue.new("Ladder is too short", where))
		elif _rests_on_crumbling(geometry, ladder):
			var where := Vector2i(roundi(ladder.x), roundi(ladder.top))
			issues.append(LevelIssue.new("Ladder cannot join a crumbling girder", where))


static func _rests_on_crumbling(geometry: LevelGeometry, ladder: LadderSpan) -> bool:
	return (
		geometry.girders[ladder.upper].is_crumbling()
		or geometry.girders[ladder.lower].is_crumbling()
	)


static func _check_lifts(level: LevelData, issues: Array[LevelIssue]) -> void:
	for lift in level.lifts:
		var middle := roundi((lift.top + lift.bottom) / 2.0)
		if lift.left() < 0.0 or lift.right() > LevelData.SCREEN.x:
			issues.append(LevelIssue.new("Lift is too close to the edge", Vector2i(lift.x, middle)))
		for girder in level.girders:
			if girder.end.x <= lift.left() or girder.start.x >= lift.right():
				continue
			var x := clampf(lift.x, girder.start.x, girder.end.x)
			var y := girder.surface_y(x)
			# Resting level with a girder at either end of its travel is fine.
			if y > lift.top + LevelData.GRID and y < lift.bottom - LevelData.GRID:
				var where := Vector2i(roundi(x), roundi(y))
				issues.append(LevelIssue.new("Girder blocks a lift", where))


static func _check_support(
	level: LevelData, geometry: LevelGeometry, issues: Array[LevelIssue]
) -> void:
	for marker in level.markers:
		var girder := _girder_under(geometry, marker)
		if girder == LevelGeometry.NONE:
			var name := MarkerData.NAMES[marker.kind].capitalize()
			issues.append(LevelIssue.new("%s needs a girder below" % name, marker.position))
		elif marker.kind in NEEDS_FIRM_GROUND and geometry.girders[girder].is_crumbling():
			var name := MarkerData.NAMES[marker.kind].capitalize()
			issues.append(LevelIssue.new("%s needs firm ground" % name, marker.position))


static func _check_reachable(
	level: LevelData, geometry: LevelGeometry, issues: Array[LevelIssue]
) -> void:
	var start := _girder_under(geometry, level.first_marker(MarkerData.Kind.PLAYER))
	var goal := level.first_marker(MarkerData.Kind.GOAL)
	if not reachable_places(geometry, start).has(_girder_under(geometry, goal)):
		issues.append(LevelIssue.new("Goal cannot be reached", goal.position))


static func _girder_under(geometry: LevelGeometry, marker: MarkerData) -> int:
	var y := float(marker.position.y)
	return geometry.landing(marker.position.x, y - 4.0, y + SUPPORT_DISTANCE)


static func _can_travel(geometry: LevelGeometry, from: int, to: int) -> bool:
	var count := geometry.girders.size()
	if from >= count and to >= count:
		return _can_change_lifts(geometry.lifts[from - count], geometry.lifts[to - count])
	if from >= count:
		return _can_leave_lift(geometry.lifts[from - count], geometry.girders[to])
	if to >= count:
		return _can_board_lift(geometry.girders[from], geometry.lifts[to - count])
	for ladder in geometry.ladders:
		if ladder.broken or not ladder.connects():
			continue
		if ladder.lower == from and ladder.upper == to:
			return true
		if ladder.upper == from and ladder.lower == to:
			return true
	return _can_step_across(geometry.girders[from], geometry.girders[to])


## Walking, jumping or dropping from either end of one girder onto another.
static func _can_step_across(from: GirderData, to: GirderData) -> bool:
	for edge: Vector2i in [from.start, from.end]:
		var landing_x := clampf(edge.x, to.start.x, to.end.x)
		var gap := absf(landing_x - edge.x)
		var drop := to.surface_y(landing_x) - edge.y
		if gap <= JUMP_GAP and drop >= -JUMP_RISE and drop <= SAFE_DROP:
			return true
	return false


## True if the lift passes a height from which the player can jump or drop to the girder.
static func _can_leave_lift(lift: LiftData, girder: GirderData) -> bool:
	if _gap_to_lift(girder, lift) > JUMP_GAP:
		return false
	var y := girder.surface_y(clampf(lift.x, girder.start.x, girder.end.x))
	return y >= lift.top - JUMP_RISE and y <= lift.bottom + SAFE_DROP


static func _can_board_lift(girder: GirderData, lift: LiftData) -> bool:
	if _gap_to_lift(girder, lift) > JUMP_GAP:
		return false
	var y := girder.surface_y(clampf(lift.x, girder.start.x, girder.end.x))
	return y >= lift.top - SAFE_DROP and y <= lift.bottom + JUMP_RISE


static func _can_change_lifts(from: LiftData, to: LiftData) -> bool:
	var gap := absf(from.x - to.x) - LiftData.WIDTH
	return gap <= JUMP_GAP and from.top <= to.bottom and to.top <= from.bottom


## Horizontal distance between a girder and a lift; zero or less when they overlap.
static func _gap_to_lift(girder: GirderData, lift: LiftData) -> float:
	return maxf(girder.start.x - lift.right(), lift.left() - girder.end.x)
