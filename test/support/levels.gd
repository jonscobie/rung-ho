class_name TestLevels
extends RefCounted
## Small levels for tests.


## Two level girders 56 pixels apart, joined by a ladder at x = 200.
static func two_floors() -> LevelData:
	var level := LevelData.new()
	level.title = "TWO FLOORS"
	level.girders.append(GirderData.new(Vector2i(0, 344), Vector2i(640, 344)))
	level.girders.append(GirderData.new(Vector2i(80, 288), Vector2i(560, 288)))
	level.ladders.append(LadderData.new(200, 288, 344))
	level.markers.append(MarkerData.new(MarkerData.Kind.PLAYER, Vector2i(100, 344)))
	level.markers.append(MarkerData.new(MarkerData.Kind.GOAL, Vector2i(480, 288)))
	return level


static func add_marker(level: LevelData, kind: MarkerData.Kind, x: int, y: int) -> void:
	level.markers.append(MarkerData.new(kind, Vector2i(x, y)))


static func random(random_seed := 1) -> RandomNumberGenerator:
	var generator := RandomNumberGenerator.new()
	generator.seed = random_seed
	return generator
