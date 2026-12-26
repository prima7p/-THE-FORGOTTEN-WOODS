extends Node

const SAVE_PATH := "user://forestbound_save.json"
const SETTINGS_PATH := "user://forestbound_settings.json"

func has_save_file(custom_path: String = SAVE_PATH) -> bool:
	return FileAccess.file_exists(custom_path)

func save_game_data(data: Dictionary, custom_path: String = SAVE_PATH) -> bool:
	var file := FileAccess.open(custom_path, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: Failed to open save path for writing: %s" % custom_path)
		return false
	var payload := data.duplicate(true)
	payload["saved_at"] = Time.get_datetime_string_from_system()
	payload["version"] = "1.0.0"
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return true

func load_game_data(custom_path: String = SAVE_PATH) -> Dictionary:
	if not FileAccess.file_exists(custom_path):
		return {}
	var file := FileAccess.open(custom_path, FileAccess.READ)
	if file == null:
		return {}
	var text := file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	return {}

func delete_save(custom_path: String = SAVE_PATH) -> void:
	if FileAccess.file_exists(custom_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(custom_path))

func save_settings(settings: Dictionary) -> bool:
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(settings, "\t"))
	file.close()
	return true

func load_settings() -> Dictionary:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return {}
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		return parsed
	return {}
