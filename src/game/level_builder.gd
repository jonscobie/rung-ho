class_name LevelBuilder
extends RefCounted
## Turns level data into physics bodies and actors.

const GIRDER_THICKNESS := 6.0
const PLAYER := preload("res://src/actors/player/player.tscn")
const BOSS := preload("res://src/actors/boss.tscn")
const GOAL := preload("res://src/actors/goal.tscn")
const HAMMER := preload("res://src/actors/hammer_pickup.tscn")
const LIFT := preload("res://src/actors/lift.tscn")
const PICKUP := preload("res://src/actors/bonus_pickup.tscn")


## One static body for each girder, in the same order.
static func build_girders(level: LevelData) -> Array[StaticBody2D]:
	var bodies: Array[StaticBody2D] = []
	var thickness := Vector2(0, GIRDER_THICKNESS)
	for girder in level.girders:
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		# The physics engine carries the player along at this velocity.
		body.constant_linear_velocity = (Vector2(1.0, girder.slope()) * girder.belt_velocity())
		var shape := CollisionPolygon2D.new()
		var from := Vector2(girder.start)
		var to := Vector2(girder.end)
		shape.polygon = PackedVector2Array([from, to, to + thickness, from + thickness])
		shape.one_way_collision = true
		body.add_child(shape)
		bodies.append(body)
	return bodies


static func build_lifts(level: LevelData) -> Array[Lift]:
	var lifts: Array[Lift] = []
	for data in level.lifts:
		var lift: Lift = LIFT.instantiate()
		lift.motion = LiftMotion.new(data)
		# Set before entering the tree: afterwards the physics engine owns the position.
		lift.position = Vector2(data.x, lift.motion.y)
		lifts.append(lift)
	return lifts


static func build_player(level: LevelData, geometry: LevelGeometry) -> Player:
	var player: Player = PLAYER.instantiate()
	player.geometry = geometry
	var marker := level.first_marker(MarkerData.Kind.PLAYER)
	player.position = grounded(geometry, marker.position) + Vector2.UP
	return player


## Returns null when the level has no boss.
static func build_boss(level: LevelData, geometry: LevelGeometry) -> Boss:
	var marker := level.first_marker(MarkerData.Kind.BOSS)
	if marker == null:
		return null
	var boss: Boss = BOSS.instantiate()
	boss.position = grounded(geometry, marker.position)
	boss.direction = _throw_direction(geometry, boss.position)
	boss.interval = level.tuning.barrel_interval
	return boss


static func build_items(level: LevelData, geometry: LevelGeometry) -> Array[Item]:
	var items: Array[Item] = []
	for marker in level.markers:
		var item: Item = null
		match marker.kind:
			MarkerData.Kind.HAMMER:
				item = HAMMER.instantiate()
				item.position = marker.position
			MarkerData.Kind.PICKUP:
				item = PICKUP.instantiate()
				item.position = marker.position
			MarkerData.Kind.GOAL:
				item = GOAL.instantiate()
				item.position = grounded(geometry, marker.position)
		if item != null:
			items.append(item)
	return items


## Drops a position onto the girder below it.
static func grounded(geometry: LevelGeometry, point: Vector2) -> Vector2:
	var girder := geometry.landing(point.x, point.y - 4.0, LevelData.SCREEN.y)
	if girder == LevelGeometry.NONE:
		return point
	return Vector2(point.x, geometry.girders[girder].surface_y(point.x))


## Downhill, or towards the longer side of a level girder.
static func _throw_direction(geometry: LevelGeometry, point: Vector2) -> int:
	var index := geometry.nearest_surface(point, 1.0)
	if index == LevelGeometry.NONE:
		return 1
	var girder := geometry.girders[index]
	if girder.downhill() != 0:
		return girder.downhill()
	return 1 if girder.end.x - point.x >= point.x - girder.start.x else -1
