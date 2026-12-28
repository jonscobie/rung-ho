class_name AtomicFile
extends RefCounted
## Text file access that never leaves a half-written file behind.


static func write_text(path: String, text: String) -> Error:
	var directory_error := DirAccess.make_dir_recursive_absolute(
		ProjectSettings.globalize_path(path.get_base_dir())
	)
	if directory_error != OK:
		return directory_error
	var temporary := path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(text)
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		DirAccess.remove_absolute(temporary)
		return write_error
	return DirAccess.rename_absolute(temporary, path)


## Moves an unreadable file aside so that its content is not lost.
static func back_up(path: String) -> Error:
	return DirAccess.rename_absolute(path, path + ".bak")
