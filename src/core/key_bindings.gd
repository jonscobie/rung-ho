class_name KeyBindings
extends RefCounted
## Maps each rebindable action to a primary and an alternate physical key.
## Physical keys describe positions, so defaults work on any keyboard layout.

const SLOTS := 2
const ACTIONS: Array[StringName] = [
	&"move_left", &"move_right", &"move_up", &"move_down", &"jump", &"hammer"
]
## Keys with a fixed purpose that cannot be assigned.
const RESERVED: Array[Key] = [KEY_ESCAPE, KEY_F11]
const DEFAULTS: Dictionary[StringName, Array] = {
	&"move_left": [KEY_LEFT, KEY_A],
	&"move_right": [KEY_RIGHT, KEY_D],
	&"move_up": [KEY_UP, KEY_W],
	&"move_down": [KEY_DOWN, KEY_S],
	&"jump": [KEY_SPACE, KEY_NONE],
	&"hammer": [KEY_CTRL, KEY_X],
}

## On a Mac, Ctrl with an arrow key switches desktops, so Ctrl is only the alternate there.
const MAC_HAMMER: Array[Key] = [KEY_X, KEY_CTRL]

var _keys: Dictionary[StringName, PackedInt32Array] = {}


func _init() -> void:
	reset()


func reset(is_mac := OS.has_feature("macos")) -> void:
	for action in ACTIONS:
		_keys[action] = PackedInt32Array(DEFAULTS[action])
	if is_mac:
		_keys[&"hammer"] = PackedInt32Array(MAC_HAMMER)


func key_for(action: StringName, slot: int) -> Key:
	return _keys[action][slot] as Key


## Returns the action already using a key, or an empty name.
func action_using(key: Key) -> StringName:
	for action in ACTIONS:
		if key != KEY_NONE and _keys[action].has(key):
			return action
	return &""


## Assigns a key. A key used elsewhere is refused so that no binding is lost silently.
func assign(action: StringName, slot: int, key: Key) -> bool:
	if key == KEY_NONE or key in RESERVED:
		return false
	if key == key_for(action, slot):
		return true
	if action_using(key) != &"":
		return false
	_keys[action][slot] = key
	return true


## Clears one slot, but never an action's last remaining key.
func clear(action: StringName, slot: int) -> bool:
	if key_for(action, SLOTS - 1 - slot) == KEY_NONE:
		return false
	_keys[action][slot] = KEY_NONE
	return true


func to_dictionary() -> Dictionary[StringName, PackedInt32Array]:
	return _keys.duplicate(true)


## Restores saved bindings. Anything invalid leaves the defaults in place.
func load_dictionary(data: Dictionary) -> bool:
	var loaded: Dictionary[StringName, PackedInt32Array] = {}
	var seen: Dictionary[int, bool] = {}
	for action in ACTIONS:
		var saved: Variant = data.get(action)
		if not saved is PackedInt32Array:
			return false
		var keys: PackedInt32Array = saved
		if keys.size() != SLOTS or keys.count(KEY_NONE) == SLOTS:
			return false
		for key in keys:
			if key != KEY_NONE and seen.has(key) or key in RESERVED:
				return false
			seen[key] = true
		loaded[action] = keys.duplicate()
	_keys = loaded
	return true
