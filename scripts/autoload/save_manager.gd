extends Node
## Offline save system with checksum validation and a backup copy.

const VERSION = 1

var path: String = "user://save.json"


func backup_path() -> String:
	return path + ".bak"


func has_save() -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(backup_path())


func save_game() -> bool:
	var payload = JSON.stringify(GameState.to_dict())
	var doc = {"version": VERSION, "checksum": payload.sha256_text(), "data": payload}
	var tmp = path + ".tmp"
	var f = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Save failed: %s" % error_string(FileAccess.get_open_error()))
		return false
	f.store_string(JSON.stringify(doc))
	f.close()
	if _read(tmp).is_empty():
		push_warning("Save failed validation, keeping the previous save.")
		return false
	# Only a valid current save may replace the backup.
	if not _read(path).is_empty():
		DirAccess.copy_absolute(path, backup_path())
	var err = DirAccess.rename_absolute(tmp, path)
	if err != OK:
		push_warning("Save failed: %s" % error_string(err))
		return false
	return true


## Loads into GameState. Falls back to the backup if the main file is damaged.
## Returns "ok", "recovered" or "failed".
func load_game() -> String:
	var data = _read(path)
	var result = "ok"
	if data.is_empty():
		data = _read(backup_path())
		result = "recovered"
	if data.is_empty():
		return "failed"
	GameState.from_dict(data)
	return result


func _read(file_path: String) -> Dictionary:
	if not FileAccess.file_exists(file_path):
		return {}
	var doc = _parse(FileAccess.get_file_as_string(file_path))
	if not (doc is Dictionary) or int(doc.get("version", 0)) != VERSION:
		return {}
	var payload = str(doc.get("data", ""))
	if payload.sha256_text() != str(doc.get("checksum", "")):
		return {}
	var data = _parse(payload)
	return data if data is Dictionary else {}


## Parses without printing engine errors for damaged files.
func _parse(text: String):
	var json = JSON.new()
	if json.parse(text) != OK:
		return null
	return json.data
