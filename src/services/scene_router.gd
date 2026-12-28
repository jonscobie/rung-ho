extends Node
## Autoload. Switches between the top-level screens and hands each its input.

const TITLE := "res://src/ui/title_screen.tscn"
const GAME := "res://src/game/game_screen.tscn"
const EDITOR := "res://src/editor/level_editor.tscn"


func show_title() -> void:
	_show(_instantiate(TITLE))


func play_campaign() -> void:
	var screen: GameScreen = _instantiate(GAME)
	screen.configure_campaign()
	_show(screen)


## Plays a single level without affecting high scores.
func play_level(level: LevelData, on_exit: Callable) -> void:
	var screen: GameScreen = _instantiate(GAME)
	screen.configure_single(level, on_exit)
	_show(screen)


## Opens the editor, optionally resuming an earlier editing session.
func show_editor(document: EditorDocument = null) -> void:
	var screen: LevelEditor = _instantiate(EDITOR)
	if document != null:
		screen.document = document
	_show(screen)


func _instantiate(path: String) -> Node:
	var scene: PackedScene = load(path)
	return scene.instantiate()


func _show(screen: Node) -> void:
	_swap.call_deferred(screen)


func _swap(screen: Node) -> void:
	var tree := get_tree()
	var previous := tree.current_scene
	if previous != null:
		tree.root.remove_child(previous)
		previous.queue_free()
	tree.paused = false
	tree.root.add_child(screen)
	tree.current_scene = screen
