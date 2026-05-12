extends RefCounted

var failures: Array[String] = []


func run() -> Array[String]:
	failures.clear()
	_test_player_data_shape()
	_test_tactic_data_shape()
	_test_player_model_from_dict()
	_test_tactic_model_from_dict()
	return failures


func _test_player_data_shape() -> void:
	var players := _load_items("res://data/players/players.json")
	_expect(players.size() >= 12, "球员数据至少包含 12 名球员")
	for player in players:
		_expect(player.has("positions"), "球员必须包含 positions: %s" % player.get("id", "unknown"))
		_expect(player.has("attributes"), "球员必须包含 attributes: %s" % player.get("id", "unknown"))
		_expect(player.has("preferences"), "球员必须包含 preferences: %s" % player.get("id", "unknown"))
		_expect(player.has("condition"), "球员必须包含 condition: %s" % player.get("id", "unknown"))


func _test_tactic_data_shape() -> void:
	var tactics := _load_items("res://data/tactics/tactics.json")
	_expect(tactics.size() >= 2, "战术数据至少包含 2 套战术")
	for tactic in tactics:
		_expect(tactic.has("team_tactic"), "战术必须包含 team_tactic: %s" % tactic.get("id", "unknown"))
		_expect(tactic.has("slots"), "战术必须包含 slots: %s" % tactic.get("id", "unknown"))


func _test_player_model_from_dict() -> void:
	var script = load("res://scripts/domain/models/player_model.gd")
	_expect(script != null, "PlayerModel 脚本必须存在")
	if script == null:
		return

	var player = script.from_dict({
		"id": "player_test",
		"name": "Test Player",
		"club_id": "club_test",
		"positions": ["MC"],
		"attributes": {"passing": 70},
		"preferences": {"pressing_willingness": 60},
		"condition": {"fitness": 90}
	})
	_expect(player.get("id") == "player_test", "PlayerModel 应保留 id")
	_expect(player.get("attributes", {}).get("passing") == 70, "PlayerModel 应保留 attributes")


func _test_tactic_model_from_dict() -> void:
	var script = load("res://scripts/domain/models/tactic_model.gd")
	_expect(script != null, "TacticModel 脚本必须存在")
	if script == null:
		return

	var tactic = script.from_dict({
		"id": "tactic_test",
		"formation_id": "4-4-2",
		"team_tactic": {"pressing": 55},
		"slots": [{"slot_id": "st_left", "position": "ST", "player_id": "", "behavior": {"shooting_desire": 70}}]
	})
	_expect(tactic.get("team_tactic", {}).get("pressing") == 55, "TacticModel 应保留 team_tactic")
	_expect(tactic.get("slots", []).size() == 1, "TacticModel 应保留 slots")


func _load_items(path: String) -> Array:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		failures.append("无法打开数据文件: %s" % path)
		return []

	var json := JSON.new()
	var error := json.parse(file.get_as_text())
	if error != OK or not (json.data is Dictionary):
		failures.append("无法解析数据文件: %s" % path)
		return []

	var items = json.data.get("items", [])
	if not (items is Array):
		failures.append("数据文件 items 必须是数组: %s" % path)
		return []
	return items


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
