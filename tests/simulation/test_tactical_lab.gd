extends RefCounted

var failures: Array[String] = []


func run() -> Array[String]:
	failures.clear()
	_test_player_data_shape()
	_test_tactic_data_shape()
	_test_player_model_from_dict()
	_test_tactic_model_from_dict()
	_test_fit_penalizes_inside_cut_conflict()
	_test_fit_rewards_high_press_attributes()
	_test_random_stream_repeats_same_seed()
	_test_random_stream_differs_by_seed()
	_test_match_event_factory_shape()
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


func _test_fit_penalizes_inside_cut_conflict() -> void:
	var script = load("res://scripts/domain/rules/fit_calculator.gd")
	_expect(script != null, "FitCalculator 脚本必须存在")
	if script == null:
		return

	var slot := _sample_slot({"inside_cut": 85, "pressing_participation": 45})
	var team_tactic := {"pressing": 50, "tempo": 55, "passing_risk": 50}
	var strong_player := _sample_player({"inside_cut": 86}, {"stamina": 70, "work_rate": 68})
	var weak_player := _sample_player({"inside_cut": 18}, {"stamina": 70, "work_rate": 68})
	var strong_fit: Dictionary = script.calculate(strong_player, slot, team_tactic)
	var weak_fit: Dictionary = script.calculate(weak_player, slot, team_tactic)

	_expect(strong_fit.get("score", 0) > weak_fit.get("score", 0), "高内切偏好应比低内切偏好更适配内切槽位")
	_expect(_has_all_modifier_keys(strong_fit), "适配度结果必须包含全部模拟修正")
	_expect(_array_has_value(weak_fit.get("conflicts", []), "inside_cut"), "内切偏好不足应产生 inside_cut 冲突")


func _test_fit_rewards_high_press_attributes() -> void:
	var script = load("res://scripts/domain/rules/fit_calculator.gd")
	_expect(script != null, "FitCalculator 脚本必须存在")
	if script == null:
		return

	var slot := _sample_slot({"pressing_participation": 90})
	var team_tactic := {"pressing": 85, "tempo": 60, "passing_risk": 50}
	var high_press_player := _sample_player({"pressing_willingness": 78}, {"stamina": 88, "work_rate": 90})
	var low_press_player := _sample_player({"pressing_willingness": 78}, {"stamina": 42, "work_rate": 38})
	var high_fit: Dictionary = script.calculate(high_press_player, slot, team_tactic)
	var low_fit: Dictionary = script.calculate(low_press_player, slot, team_tactic)

	_expect(high_fit.get("score", 0) > low_fit.get("score", 0), "高耐力和高工作投入应提升高压迫适配度")
	_expect(high_fit.get("modifiers", {}).get("execution", 0.0) > low_fit.get("modifiers", {}).get("execution", 0.0), "高压迫适配应提升执行力修正")
	_expect(low_fit.get("modifiers", {}).get("stamina_cost", 0.0) > high_fit.get("modifiers", {}).get("stamina_cost", 0.0), "低耐力球员执行高压迫应有更高体能消耗")


func _test_random_stream_repeats_same_seed() -> void:
	var script = load("res://scripts/domain/simulators/random_stream.gd")
	_expect(script != null, "RandomStream 脚本必须存在")
	if script == null:
		return

	var first_stream = script.new(12345)
	var second_stream = script.new(12345)
	_expect(_random_sequence(first_stream, 5) == _random_sequence(second_stream, 5), "相同 seed 必须产生完全一致的随机序列")
	_expect(first_stream.roll_chance(1.0), "roll_chance(1.0) 必须恒为 true")
	_expect(not first_stream.roll_chance(0.0), "roll_chance(0.0) 必须恒为 false")


func _test_random_stream_differs_by_seed() -> void:
	var script = load("res://scripts/domain/simulators/random_stream.gd")
	_expect(script != null, "RandomStream 脚本必须存在")
	if script == null:
		return

	var first_stream = script.new(12345)
	var second_stream = script.new(54321)
	_expect(_random_sequence(first_stream, 5) != _random_sequence(second_stream, 5), "不同 seed 应产生不同随机序列")


func _test_match_event_factory_shape() -> void:
	var script = load("res://scripts/domain/models/match_event.gd")
	_expect(script != null, "MatchEvent 脚本必须存在")
	if script == null:
		return

	var event: Dictionary = script.create({
		"minute": 18,
		"phase": "create_chance",
		"team_id": "home",
		"event_type": "shot",
		"outcome": "saved",
		"zone": "right_half_space",
		"reason_tags": ["inside_cut"],
		"confidence": 0.72,
	})
	for key in ["minute", "phase", "team_id", "player_ids", "zone", "event_type", "outcome", "reason_tags", "confidence", "future_2d_hint"]:
		_expect(event.has(key), "MatchEvent 必须包含字段: %s" % key)
	_expect(event.get("player_ids", []) is Array, "MatchEvent player_ids 必须是数组")
	_expect(event.get("reason_tags", []) is Array, "MatchEvent reason_tags 必须是数组")
	_expect(event.get("future_2d_hint", {}) is Dictionary, "MatchEvent future_2d_hint 必须是字典")
	_expect(event.get("minute") == 18, "MatchEvent 应保留 minute")
	_expect(_array_has_value(event.get("reason_tags", []), "inside_cut"), "MatchEvent 应保留 reason_tags")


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


func _sample_player(preferences: Dictionary, attributes: Dictionary) -> Dictionary:
	var merged_preferences := {
		"forward_runs": 50,
		"drop_deep": 45,
		"inside_cut": 50,
		"byline_runs": 45,
		"short_passing": 55,
		"risky_passing": 50,
		"long_shots": 45,
		"pressing_willingness": 55,
		"defensive_discipline": 60,
		"risk_taking": 50,
		"tempo_preference": 55,
		"freedom_need": 50,
	}
	for key in preferences:
		merged_preferences[key] = preferences[key]

	var merged_attributes := {
		"passing": 65,
		"first_touch": 65,
		"finishing": 60,
		"long_shots": 55,
		"stamina": 65,
		"work_rate": 65,
		"decision": 65,
		"vision": 62,
		"composure": 64,
	}
	for key in attributes:
		merged_attributes[key] = attributes[key]

	return {
		"id": "player_fit_test",
		"positions": ["AMR"],
		"attributes": merged_attributes,
		"preferences": merged_preferences,
		"condition": {"fitness": 100, "morale": 60, "injury_days": 0},
	}


func _sample_slot(behavior: Dictionary) -> Dictionary:
	var merged_behavior := {
		"forward_runs": 55,
		"drop_deep": 30,
		"inside_cut": 50,
		"byline_runs": 40,
		"passing_safety": 50,
		"risk_taking": 50,
		"shooting_desire": 55,
		"pressing_participation": 50,
		"defensive_discipline": 55,
		"freedom": 50,
	}
	for key in behavior:
		merged_behavior[key] = behavior[key]

	return {
		"slot_id": "amr",
		"position": "AMR",
		"player_id": "player_fit_test",
		"behavior": merged_behavior,
	}


func _has_all_modifier_keys(result: Dictionary) -> bool:
	var modifiers: Dictionary = result.get("modifiers", {})
	return modifiers.has("execution") and modifiers.has("stamina_cost") and modifiers.has("error_risk") and modifiers.has("creativity")


func _array_has_value(values: Array, expected) -> bool:
	for value in values:
		if value == expected:
			return true
	return false


func _random_sequence(stream, count: int) -> Array:
	var values: Array = []
	for index in range(count):
		values.append(stream.next_float())
	return values
