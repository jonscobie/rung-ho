extends Node
## Autoload. Hides the mouse pointer in full screen once it has been still for a while.

const IDLE_SECONDS := 2.0

var is_pointer_hidden := false
var _idle := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _input(event: InputEvent) -> void:
	# Some systems report motion of zero length when the pointer is shown or hidden.
	var motion := event as InputEventMouseMotion
	if event is InputEventMouseButton or motion != null and not motion.relative.is_zero_approx():
		_idle = 0.0
		_set_hidden(false)


func _process(delta: float) -> void:
	if not Settings.fullscreen:
		_idle = 0.0
	_idle += delta
	_set_hidden(_idle >= IDLE_SECONDS)


func _set_hidden(value: bool) -> void:
	if value == is_pointer_hidden:
		return
	is_pointer_hidden = value
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if value else Input.MOUSE_MODE_VISIBLE
