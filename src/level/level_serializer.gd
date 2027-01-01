class_name LevelSerializer
extends RefCounted
## Converts levels to and from JSON text.
## Level files may come from anyone, so every value is checked before use.

const FORMAT := 1
const MAX_TEXT_LENGTH := 256 * 1024
const MAX_GIRDERS := 200
const MAX_LADDERS := 200
const MAX_LIFTS := 50
const MAX_MARKERS := 100
const MAX_NAME_LENGTH := 24
## Optional tuning values, left out of the file when zero.
const KIND_CHANCES: Array[String] = ["bouncy_chance", "burning_chance", "steel_chance"]


static func to_text(level: LevelData) -> String:
	var girders: Array[Array] = []
	for girder in level.girders:
		var row: Array = [girder.start.x, girder.start.y, girder.end.x, girder.end.y]
		if girder.surface != GirderData.Surface.NORMAL:
			row.append(GirderData.SURFACE_NAMES[girder.surface])
		girders.append(row)
	var ladders: Array[Dictionary] = []
	for ladder in level.ladders:
		var row := {
			"x": ladder.x, "top": ladder.top, "bottom": ladder.bottom, "broken": ladder.broken
		}
		if ladder.moving:
			row["moving"] = true
		ladders.append(row)
	var lifts: Array[Dictionary] = []
	for lift in level.lifts:
		lifts.append({"x": lift.x, "top": lift.top, "bottom": lift.bottom})
	var markers: Array[Dictionary] = []
	for marker in level.markers:
		(
			markers
			. append(
				{
					"kind": MarkerData.NAMES[marker.kind],
					"x": marker.position.x,
					"y": marker.position.y,
				}
			)
		)
	var tuning := {
		"barrel_interval": level.tuning.barrel_interval,
		"barrel_speed": level.tuning.barrel_speed,
		"ladder_chance": level.tuning.ladder_chance,
		"bonus": level.tuning.bonus,
	}
	for kind: String in KIND_CHANCES:
		var chance: float = level.tuning.get(kind)
		if chance > 0.0:
			tuning[kind] = chance
	var document := {
		"format": FORMAT,
		"title": level.title,
		"author": level.author,
		"tuning": tuning,
		"girders": girders,
		"ladders": ladders,
		"lifts": lifts,
		"markers": markers,
	}
	return JSON.stringify(document, "  ", false) + "\n"


static func parse(text: String) -> LevelParseResult:
	if text.length() > MAX_TEXT_LENGTH:
		return LevelParseResult.failure("File is too large")
	var json := JSON.new()
	if json.parse(text) != OK:
		return LevelParseResult.failure("Not valid JSON (line %d)" % json.get_error_line())
	if not json.data is Dictionary:
		return LevelParseResult.failure("Not a level file")
	var document: Dictionary = json.data
	if not JsonRead.has_int(document, "format"):
		return LevelParseResult.failure("Not a level file")
	if JsonRead.to_int(document["format"]) != FORMAT:
		return LevelParseResult.failure("Unsupported level format")
	var level := LevelData.new()
	level.title = clean_name(document.get("title"), "UNTITLED")
	level.author = clean_name(document.get("author"), "")
	for error: String in [
		_read_tuning(document.get("tuning", {}), level),
		_read_girders(document.get("girders"), level),
		_read_ladders(document.get("ladders"), level),
		# Optional, so that files written before lifts existed still load.
		_read_lifts(document.get("lifts", []), level),
		_read_markers(document.get("markers"), level),
	]:
		if not error.is_empty():
			return LevelParseResult.failure(error)
	return LevelParseResult.success(level)


## Independent copy, made through the file format so the two can never disagree.
static func copy(level: LevelData) -> LevelData:
	return parse(to_text(level)).level


## Reduces any value to short, printable, single-line text.
static func clean_name(value: Variant, fallback: String) -> String:
	if not value is String:
		return fallback
	var text: String = value
	var result := ""
	for character in text.left(MAX_NAME_LENGTH * 4):
		var code := character.unicode_at(0)
		if code >= 32 and code < 127:
			result += character
	result = result.strip_edges().left(MAX_NAME_LENGTH)
	return result if not result.is_empty() else fallback


static func _read_tuning(data: Variant, level: LevelData) -> String:
	if not data is Dictionary:
		return "Invalid tuning"
	var values: Dictionary = data
	for key: Variant in values:
		if not JsonRead.is_number(values[key]):
			return "Invalid tuning value"
	var tuning := level.tuning
	tuning.barrel_interval = _clamped(
		values.get("barrel_interval", tuning.barrel_interval), LevelTuning.BARREL_INTERVAL_RANGE
	)
	tuning.barrel_speed = _clamped(
		values.get("barrel_speed", tuning.barrel_speed), LevelTuning.BARREL_SPEED_RANGE
	)
	tuning.ladder_chance = _clamped(
		values.get("ladder_chance", tuning.ladder_chance), LevelTuning.LADDER_CHANCE_RANGE
	)
	tuning.bonus = roundi(
		_clamped(values.get("bonus", tuning.bonus), Vector2(LevelTuning.BONUS_RANGE))
	)
	for kind: String in KIND_CHANCES:
		tuning.set(kind, _clamped(values.get(kind, 0.0), LevelTuning.KIND_CHANCE_RANGE))
	return ""


static func _read_girders(data: Variant, level: LevelData) -> String:
	if not _is_list(data, MAX_GIRDERS):
		return "Invalid girder list"
	var rows: Array = data
	for row: Variant in rows:
		if not row is Array:
			return "Invalid girder"
		var values: Array = row
		if values.size() < 4 or values.size() > 5 or not values.slice(0, 4).all(JsonRead.is_int):
			return "Invalid girder"
		var surface := _surface_index(values)
		if surface == -1:
			return "Unknown girder surface"
		var from := Vector2i(JsonRead.to_int(values[0]), JsonRead.to_int(values[1]))
		var to := Vector2i(JsonRead.to_int(values[2]), JsonRead.to_int(values[3]))
		if not (_on_screen(from) and _on_screen(to)):
			return "Girder is off the screen"
		if from.x == to.x:
			return "Girder has no length"
		level.girders.append(GirderData.new(from, to, surface as GirderData.Surface))
	return ""


static func _read_ladders(data: Variant, level: LevelData) -> String:
	if not _is_list(data, MAX_LADDERS):
		return "Invalid ladder list"
	var rows: Array = data
	for row: Variant in rows:
		if not row is Dictionary:
			return "Invalid ladder"
		var values: Dictionary = row
		for key: String in ["x", "top", "bottom"]:
			if not JsonRead.has_int(values, key):
				return "Invalid ladder"
		if not (values.get("broken", false) is bool and values.get("moving", false) is bool):
			return "Invalid ladder"
		var broken: bool = values.get("broken", false)
		var moving: bool = values.get("moving", false)
		if broken and moving:
			return "Ladder cannot be both broken and moving"
		var x := JsonRead.to_int(values["x"])
		var top := JsonRead.to_int(values["top"])
		var bottom := JsonRead.to_int(values["bottom"])
		if not (_on_screen(Vector2i(x, top)) and _on_screen(Vector2i(x, bottom))):
			return "Ladder is off the screen"
		if top == bottom:
			return "Ladder has no length"
		level.ladders.append(LadderData.new(x, top, bottom, broken, moving))
	return ""


static func _read_lifts(data: Variant, level: LevelData) -> String:
	if not _is_list(data, MAX_LIFTS):
		return "Invalid lift list"
	var rows: Array = data
	for row: Variant in rows:
		if not row is Dictionary:
			return "Invalid lift"
		var values: Dictionary = row
		for key: String in ["x", "top", "bottom"]:
			if not JsonRead.has_int(values, key):
				return "Invalid lift"
		var x := JsonRead.to_int(values["x"])
		var top := JsonRead.to_int(values["top"])
		var bottom := JsonRead.to_int(values["bottom"])
		if not (_on_screen(Vector2i(x, top)) and _on_screen(Vector2i(x, bottom))):
			return "Lift is off the screen"
		if top == bottom:
			return "Lift has no travel"
		level.lifts.append(LiftData.new(x, top, bottom))
	return ""


static func _read_markers(data: Variant, level: LevelData) -> String:
	if not _is_list(data, MAX_MARKERS):
		return "Invalid object list"
	var rows: Array = data
	for row: Variant in rows:
		if not row is Dictionary:
			return "Invalid object"
		var values: Dictionary = row
		if not (JsonRead.has_int(values, "x") and JsonRead.has_int(values, "y")):
			return "Invalid object"
		if not values.get("kind") is String:
			return "Invalid object"
		var kind_name: String = values["kind"]
		var kind := MarkerData.NAMES.find(kind_name)
		if kind == -1:
			return "Unknown object kind"
		var position := Vector2i(JsonRead.to_int(values["x"]), JsonRead.to_int(values["y"]))
		if not _on_screen(position):
			return "Object is off the screen"
		level.markers.append(MarkerData.new(kind as MarkerData.Kind, position))
	return ""


## The optional fifth value of a girder. Returns -1 if it is not a known surface.
static func _surface_index(values: Array) -> int:
	if values.size() < 5:
		return GirderData.Surface.NORMAL
	if not values[4] is String:
		return -1
	var surface_name: String = values[4]
	return GirderData.SURFACE_NAMES.find(surface_name)


static func _is_list(data: Variant, limit: int) -> bool:
	if not data is Array:
		return false
	var rows: Array = data
	return rows.size() <= limit


static func _on_screen(point: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, LevelData.SCREEN + Vector2i.ONE).has_point(point)


static func _clamped(value: Variant, limits: Vector2) -> float:
	return clampf(JsonRead.to_float(value), limits.x, limits.y)
