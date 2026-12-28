class_name EditorDocument
extends RefCounted
## The level being edited, with its undo history, selection and file.
##
## History is kept as snapshots in the level file format. Levels are small, and this makes
## it impossible for an edit to be missing its matching undo.

signal changed

const HISTORY_LIMIT := 200
const UNIQUE_KINDS: Array[MarkerData.Kind] = [
	MarkerData.Kind.PLAYER, MarkerData.Kind.GOAL, MarkerData.Kind.BOSS
]

var level: LevelData
## Empty until the level has been saved.
var path := ""
var selected: ElementRef

var _undo: PackedStringArray = []
var _redo: PackedStringArray = []
var _saved_text: String
var _before_change := ""


func _init(p_level: LevelData = null, p_path := "") -> void:
	level = p_level if p_level != null else LevelData.new()
	path = p_path
	_saved_text = LevelSerializer.to_text(level)


func is_modified() -> bool:
	return LevelSerializer.to_text(level) != _saved_text


func mark_saved(p_path: String) -> void:
	path = p_path
	_saved_text = LevelSerializer.to_text(level)
	changed.emit()


func can_undo() -> bool:
	return not _undo.is_empty()


func can_redo() -> bool:
	return not _redo.is_empty()


func undo() -> void:
	_step(_undo, _redo)


func redo() -> void:
	_step(_redo, _undo)


## Starts an edit made of several steps, such as a drag, that undoes as one.
func begin_change() -> void:
	_before_change = LevelSerializer.to_text(level)


func end_change() -> void:
	if _before_change.is_empty():
		return
	if _before_change != LevelSerializer.to_text(level):
		_undo.append(_before_change)
		if _undo.size() > HISTORY_LIMIT:
			_undo.remove_at(0)
		_redo.clear()
	_before_change = ""
	changed.emit()


func add_girder(from: Vector2i, to: Vector2i, surface := GirderData.Surface.NORMAL) -> bool:
	if from.x == to.x or level.girders.size() >= LevelSerializer.MAX_GIRDERS:
		return false
	begin_change()
	level.girders.append(GirderData.new(from, to, surface))
	selected = ElementRef.new(ElementRef.Type.GIRDER, level.girders.size() - 1)
	end_change()
	return true


func add_ladder(x: int, y1: int, y2: int, broken := false, moving := false) -> bool:
	if y1 == y2 or level.ladders.size() >= LevelSerializer.MAX_LADDERS:
		return false
	begin_change()
	level.ladders.append(LadderData.new(x, y1, y2, broken, moving))
	selected = ElementRef.new(ElementRef.Type.LADDER, level.ladders.size() - 1)
	end_change()
	return true


func add_lift(x: int, y1: int, y2: int) -> bool:
	if y1 == y2 or level.lifts.size() >= LevelSerializer.MAX_LIFTS:
		return false
	begin_change()
	level.lifts.append(LiftData.new(x, y1, y2))
	selected = ElementRef.new(ElementRef.Type.LIFT, level.lifts.size() - 1)
	end_change()
	return true


## Adds an object. The player, goal and boss are unique, so placing one again moves it.
func add_marker(kind: MarkerData.Kind, at: Vector2i) -> bool:
	if level.markers.size() >= LevelSerializer.MAX_MARKERS:
		return false
	begin_change()
	if kind in UNIQUE_KINDS:
		level.markers = level.markers.filter(
			func(marker: MarkerData) -> bool: return marker.kind != kind
		)
	level.markers.append(MarkerData.new(kind, at))
	selected = ElementRef.new(ElementRef.Type.MARKER, level.markers.size() - 1)
	end_change()
	return true


func remove(element: ElementRef) -> void:
	begin_change()
	match element.type:
		ElementRef.Type.GIRDER:
			level.girders.remove_at(element.index)
		ElementRef.Type.LADDER:
			level.ladders.remove_at(element.index)
		ElementRef.Type.LIFT:
			level.lifts.remove_at(element.index)
		ElementRef.Type.MARKER:
			level.markers.remove_at(element.index)
	selected = null
	end_change()


## Replaces both ends of a girder, ladder or lift. Refuses shapes that have no length.
func set_ends(element: ElementRef, from: Vector2i, to: Vector2i) -> void:
	match element.type:
		ElementRef.Type.GIRDER:
			if from.x != to.x:
				var surface := level.girders[element.index].surface
				level.girders[element.index] = GirderData.new(from, to, surface)
		ElementRef.Type.LADDER:
			if from.y != to.y:
				var old := level.ladders[element.index]
				level.ladders[element.index] = LadderData.new(
					from.x, from.y, to.y, old.broken, old.moving
				)
		ElementRef.Type.LIFT:
			if from.y != to.y:
				level.lifts[element.index] = LiftData.new(from.x, from.y, to.y)
	changed.emit()


func set_marker_position(element: ElementRef, at: Vector2i) -> void:
	level.markers[element.index].position = at
	changed.emit()


func set_details(title: String, author: String, tuning: LevelTuning) -> void:
	begin_change()
	level.title = LevelSerializer.clean_name(title, "UNTITLED")
	level.author = LevelSerializer.clean_name(author, "")
	level.tuning = tuning
	end_change()


func _step(from: PackedStringArray, to: PackedStringArray) -> void:
	if from.is_empty():
		return
	to.append(LevelSerializer.to_text(level))
	level = LevelSerializer.parse(from[-1]).level
	from.remove_at(from.size() - 1)
	selected = null
	changed.emit()
