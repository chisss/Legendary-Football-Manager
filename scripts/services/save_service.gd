extends Node

const CURRENT_SCHEMA_VERSION := 1


func create_new_save(club_id: String) -> Dictionary:
	var now := Time.get_datetime_string_from_system(true, true)
	return {
		"schema_version": CURRENT_SCHEMA_VERSION,
		"game_version": ProjectSettings.get_setting("application/config/version", "0.1.0"),
		"created_at": now,
		"updated_at": now,
		"manager": {
			"club_id": club_id,
		},
		"season": {
			"year": 1,
			"day": 1,
		},
		"entities": {
			"clubs": {},
			"players": {},
		},
	}


func save_game(slot_name: String, save_data: Dictionary) -> Error:
	if not validate_save(save_data):
		_emit_signal("save_failed", [slot_name, "存档结构不合法"])
		return ERR_INVALID_DATA

	save_data["updated_at"] = Time.get_datetime_string_from_system(true, true)
	var file := FileAccess.open(_slot_path(slot_name), FileAccess.WRITE)
	if file == null:
		var error := FileAccess.get_open_error()
		_emit_signal("save_failed", [slot_name, "存档文件无法写入"])
		return error

	file.store_string(JSON.stringify(save_data, "\t"))
	_emit_signal("save_completed", [slot_name])
	return OK


func load_game(slot_name: String) -> Dictionary:
	var path := _slot_path(slot_name)
	if not FileAccess.file_exists(path):
		return {}

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}

	var json := JSON.new()
	var error := json.parse(file.get_as_text())
	if error != OK or not (json.data is Dictionary):
		return {}

	var migrated := migrate_save(json.data)
	return migrated if validate_save(migrated) else {}


func validate_save(save_data: Dictionary) -> bool:
	return save_data.has("schema_version") \
		and int(save_data.get("schema_version", 0)) <= CURRENT_SCHEMA_VERSION \
		and save_data.has("manager") \
		and save_data.has("season") \
		and save_data.has("entities")


func migrate_save(save_data: Dictionary) -> Dictionary:
	var version := int(save_data.get("schema_version", 0))
	if version == CURRENT_SCHEMA_VERSION:
		return save_data

	save_data["schema_version"] = CURRENT_SCHEMA_VERSION
	return save_data


func _slot_path(slot_name: String) -> String:
	var safe_name := slot_name.strip_edges().replace("/", "_").replace("\\", "_")
	return "user://%s.json" % safe_name


func _emit_signal(signal_name: String, args: Array) -> void:
	if not is_inside_tree():
		return

	var event_bus := get_tree().root.get_node_or_null("EventBus")
	if event_bus != null and event_bus.has_signal(signal_name):
		event_bus.callv("emit_signal", [signal_name] + args)
