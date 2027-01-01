extends Node
## Autoload. User preferences, saved to user://settings.cfg.

signal fullscreen_changed(enabled: bool)
signal zoom_changed(zoom: float)

const PATH := "user://settings.cfg"
const DEFAULT_VOLUME := 0.8
const DEFAULT_ZOOM := 1.5
const MAX_ZOOM := 2.5

var fullscreen := false:
	set = set_fullscreen
var music_volume := DEFAULT_VOLUME:
	set = set_music_volume
var sfx_volume := DEFAULT_VOLUME:
	set = set_sfx_volume
## How closely a phone follows the player. 1 shows the whole level.
var zoom := DEFAULT_ZOOM:
	set = set_zoom
## Shakes the screen, and freezes it for a moment, when something is hit.
var shake := true
## On a phone or gamepad.
var vibration := true
## Applies to new games. Easy games have their own top scores.
var easy_mode := false
## Shown on the first level. Turned off once the player has finished it.
var hints := true
## The level group last chosen, looked up by Groups.
var group_id := LevelGroup.DEFAULT_ID
## Saved key bindings, interpreted by InputBindings.
var keys: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_from(PATH)


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var is_alt_enter := key.alt_pressed and key.keycode in [KEY_ENTER, KEY_KP_ENTER]
	if key.keycode == KEY_F11 or is_alt_enter:
		fullscreen = not fullscreen
		save()
		get_viewport().set_input_as_handled()


func set_fullscreen(value: bool) -> void:
	fullscreen = value
	# Phones are always full screen.
	if is_inside_tree() and not Device.is_phone:
		get_window().mode = Window.MODE_FULLSCREEN if value else Window.MODE_WINDOWED
	fullscreen_changed.emit(value)


func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	_apply_volume(&"Music", music_volume)


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	_apply_volume(&"Sfx", sfx_volume)


func set_zoom(value: float) -> void:
	zoom = clampf(value, 1.0, MAX_ZOOM)
	zoom_changed.emit(zoom)


func load_from(path: String) -> void:
	var file := ConfigFile.new()
	if FileAccess.file_exists(path) and file.load(path) != OK:
		AtomicFile.back_up(path)
		file = ConfigFile.new()
	var saved_fullscreen: Variant = file.get_value("display", "fullscreen", false)
	fullscreen = saved_fullscreen is bool and saved_fullscreen == true
	var saved_zoom: Variant = file.get_value("display", "zoom", DEFAULT_ZOOM)
	zoom = JsonRead.to_float(saved_zoom) if JsonRead.is_number(saved_zoom) else DEFAULT_ZOOM
	music_volume = _read_volume(file, "music")
	sfx_volume = _read_volume(file, "sfx")
	shake = _read_switch(file, "effects", "shake", true)
	vibration = _read_switch(file, "effects", "vibration", true)
	easy_mode = _read_switch(file, "game", "easy", false)
	hints = _read_switch(file, "game", "hints", true)
	var saved_group: Variant = file.get_value("game", "group", LevelGroup.DEFAULT_ID)
	group_id = str(saved_group)
	var saved_keys: Variant = file.get_value("controls", "keys", {})
	keys = {}
	if saved_keys is Dictionary:
		keys = saved_keys


func save(path := PATH) -> Error:
	var file := ConfigFile.new()
	file.set_value("display", "fullscreen", fullscreen)
	file.set_value("display", "zoom", zoom)
	file.set_value("audio", "music", music_volume)
	file.set_value("audio", "sfx", sfx_volume)
	file.set_value("effects", "shake", shake)
	file.set_value("effects", "vibration", vibration)
	file.set_value("game", "easy", easy_mode)
	file.set_value("game", "hints", hints)
	file.set_value("game", "group", group_id)
	file.set_value("controls", "keys", keys)
	var error := AtomicFile.write_text(path, file.encode_to_text())
	if error != OK:
		push_warning("Could not save settings: %s" % error_string(error))
	return error


func _read_switch(file: ConfigFile, section: String, key: String, fallback: bool) -> bool:
	var value: Variant = file.get_value(section, key, fallback)
	return value == true if value is bool else fallback


func _read_volume(file: ConfigFile, key: String) -> float:
	var value: Variant = file.get_value("audio", key, DEFAULT_VOLUME)
	return JsonRead.to_float(value) if JsonRead.is_number(value) else DEFAULT_VOLUME


func _apply_volume(bus: StringName, value: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_linear(index, value)
	AudioServer.set_bus_mute(index, value <= 0.0)
