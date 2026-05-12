extends Node

const DATA_PATHS := {
	"clubs": "res://data/clubs/clubs.json",
	"players": "res://data/players/players.json",
	"leagues": "res://data/leagues/leagues.json",
	"tactics": "res://data/tactics/tactics.json",
	"events": "res://data/events/events.json",
}

var _cache: Dictionary = {}


func _ready() -> void:
	load_all()


func load_all() -> Dictionary:
	_cache.clear()
	for collection in DATA_PATHS.keys():
		var payload := load_json_file(DATA_PATHS[collection])
		_cache[collection] = payload.get("items", [])
		_emit_signal("data_loaded", [collection])
	return _cache


func load_json_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("数据文件不存在: %s" % path)
		return {}

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("数据文件无法打开: %s" % path)
		return {}

	var json := JSON.new()
	var error := json.parse(file.get_as_text())
	if error != OK:
		push_error("数据文件解析失败: %s, %s" % [path, json.get_error_message()])
		return {}

	if not (json.data is Dictionary):
		push_error("数据文件根节点必须是 Dictionary: %s" % path)
		return {}

	return json.data


func get_records(collection: String) -> Array:
	if not _cache.has(collection):
		load_all()
	var records = _cache.get(collection, [])
	return records if records is Array else []


func count_records(collection: String) -> int:
	return get_records(collection).size()


func _emit_signal(signal_name: String, args: Array) -> void:
	if not is_inside_tree():
		return

	var event_bus := get_tree().root.get_node_or_null("EventBus")
	if event_bus != null and event_bus.has_signal(signal_name):
		event_bus.callv("emit_signal", [signal_name] + args)
