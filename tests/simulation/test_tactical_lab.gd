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
	_test_staged_simulator_repeats_same_seed()
	_test_staged_simulator_pressing_changes_events()
	_test_commentary_builder_outputs_minute_text()
	_test_report_builder_summarizes_reason_tags()
	_test_tactical_lab_service_runs_experiment()
	_test_tactical_lab_service_repeats_fixed_seed()
	_test_tactical_lab_service_applies_slot_overrides()
	_test_tactical_lab_service_preserves_assigned_slot_player()
	_test_tactical_lab_scene_loads()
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


func _test_staged_simulator_repeats_same_seed() -> void:
	var script = load("res://scripts/domain/simulators/staged_match_simulator.gd")
	_expect(script != null, "StagedMatchSimulator 脚本必须存在")
	if script == null:
		return

	var simulator = script.new()
	var input := _sample_match_input(_sample_tactic(72), 2468)
	var first_result: Dictionary = simulator.simulate(input)
	var second_result: Dictionary = simulator.simulate(input)
	_expect(first_result.get("events", []) == second_result.get("events", []), "同一 seed 的比赛事件必须完全一致")
	_expect(first_result.has("score"), "模拟结果必须包含 score")
	_expect(first_result.has("stats"), "模拟结果必须包含 stats")
	_expect(first_result.get("events", []).size() > 0, "模拟器应产生关键比赛事件")


func _test_staged_simulator_pressing_changes_events() -> void:
	var script = load("res://scripts/domain/simulators/staged_match_simulator.gd")
	_expect(script != null, "StagedMatchSimulator 脚本必须存在")
	if script == null:
		return

	var simulator = script.new()
	var high_press_count := 0
	var low_press_count := 0
	for seed in range(20):
		var high_result: Dictionary = simulator.simulate(_sample_match_input(_sample_tactic(88), 1000 + seed))
		var low_result: Dictionary = simulator.simulate(_sample_match_input(_sample_tactic(22), 1000 + seed))
		high_press_count += _count_reason_tag(high_result.get("events", []), "high_press")
		low_press_count += _count_reason_tag(low_result.get("events", []), "high_press")
	_expect(high_press_count > low_press_count, "高压迫战术应比低压迫战术产生更多 high_press 事件")


func _test_commentary_builder_outputs_minute_text() -> void:
	var script = load("res://scripts/services/commentary_builder.gd")
	_expect(script != null, "CommentaryBuilder 脚本必须存在")
	if script == null:
		return

	var commentary: Array = script.build([{
		"minute": 12,
		"phase": "finish_chance",
		"team_id": "home",
		"event_type": "shot",
		"outcome": "goal",
		"reason_tags": ["inside_cut"],
	}])
	_expect(commentary.size() == 1, "文字直播应为每个关键事件生成一条文本")
	_expect(str(commentary[0]).contains("12"), "文字直播必须包含分钟")
	_expect(str(commentary[0]).contains("射门") or str(commentary[0]).contains("进球"), "文字直播必须包含事件文本")


func _test_report_builder_summarizes_reason_tags() -> void:
	var script = load("res://scripts/services/report_builder.gd")
	_expect(script != null, "ReportBuilder 脚本必须存在")
	if script == null:
		return

	var report: Dictionary = script.build({
		"score": {"home": 1, "away": 0},
		"stats": {"home": {"shots": 5, "goals": 1}, "away": {"shots": 3, "goals": 0}},
		"events": _sample_output_events(),
	})
	for key in ["summary", "key_stats", "tactical_takeaways", "player_notes", "recommendations"]:
		_expect(report.has(key), "赛后报告必须包含字段: %s" % key)
	_expect(_array_text_contains(report.get("tactical_takeaways", []), "high_press"), "赛后报告应汇总 high_press 原因标签")
	_expect(report.get("recommendations", []).size() > 0, "赛后报告应给出调整建议")


func _test_tactical_lab_service_runs_experiment() -> void:
	var autoload_path := str(ProjectSettings.get_setting("autoload/TacticalLabService", ""))
	_expect(autoload_path == "*res://scripts/services/tactical_lab_service.gd", "TacticalLabService 必须注册为 Autoload")

	var script = load("res://scripts/services/tactical_lab_service.gd")
	_expect(script != null, "TacticalLabService 脚本必须存在")
	if script == null:
		return

	var service = script.new()
	var result: Dictionary = service.run_experiment("club_fc_bayern_munchen", "club_real_madrid", "tactic_attacking_433", 20260512)
	for key in ["score", "events", "commentary", "report", "fit_summary"]:
		_expect(result.has(key), "TacticalLabService 结果必须包含字段: %s" % key)
	_expect(result.get("events", []).size() > 0, "TacticalLabService 应返回比赛事件")
	_expect(result.get("commentary", []).size() > 0, "TacticalLabService 应返回文字直播")
	_expect(result.get("fit_summary", []).size() > 0, "TacticalLabService 应返回适配度摘要")
	service.free()


func _test_tactical_lab_service_repeats_fixed_seed() -> void:
	var script = load("res://scripts/services/tactical_lab_service.gd")
	_expect(script != null, "TacticalLabService 脚本必须存在")
	if script == null:
		return

	var service = script.new()
	var first_result: Dictionary = service.run_experiment("club_fc_bayern_munchen", "club_real_madrid", "tactic_attacking_433", 424242)
	var second_result: Dictionary = service.run_experiment("club_fc_bayern_munchen", "club_real_madrid", "tactic_attacking_433", 424242)
	_expect(first_result.get("events", []) == second_result.get("events", []), "TacticalLabService 固定 seed 必须复现相同事件")
	_expect(first_result.get("score", {}) == second_result.get("score", {}), "TacticalLabService 固定 seed 必须复现相同比分")
	service.free()


func _test_tactical_lab_service_applies_slot_overrides() -> void:
	var script = load("res://scripts/services/tactical_lab_service.gd")
	_expect(script != null, "TacticalLabService 脚本必须存在")
	if script == null:
		return

	var service = script.new()
	var result: Dictionary = service.run_experiment("club_fc_bayern_munchen", "club_real_madrid", "tactic_attacking_433", 515151, {
		"team_tactic": {"pressing": 77, "tempo": 72, "passing_risk": 68},
		"slot_overrides": {
			"amr": {
				"role_id": "inverted_creator",
				"role_name": "内切组织者",
				"behavior": {"inside_cut": 92, "risk_taking": 74, "freedom": 78}
			}
		}
	})
	var applied_tactic: Dictionary = result.get("applied_tactic", {})
	var amr_slot: Dictionary = _find_slot(applied_tactic.get("slots", []), "amr")
	var behavior: Dictionary = amr_slot.get("behavior", {})
	_expect(applied_tactic.get("team_tactic", {}).get("pressing") == 77, "球队战术覆盖必须写入 applied_tactic")
	_expect(amr_slot.get("role_id", "") == "inverted_creator", "职责覆盖必须保留 role_id")
	_expect(behavior.get("inside_cut") == 92, "职责覆盖必须写入槽位行为")
	_expect(behavior.get("freedom") == 78, "职责覆盖必须影响自由度")
	service.free()


func _test_tactical_lab_service_preserves_assigned_slot_player() -> void:
	var script = load("res://scripts/services/tactical_lab_service.gd")
	_expect(script != null, "TacticalLabService 脚本必须存在")
	if script == null:
		return

	var service = script.new()
	var selected_player_id := "player_fc_bayern_munchen_29221846"
	var result: Dictionary = service.run_experiment("club_fc_bayern_munchen", "club_real_madrid", "tactic_attacking_433", 616161, {
		"slot_overrides": {
			"amr": {"player_id": selected_player_id}
		}
	})
	var applied_tactic: Dictionary = result.get("applied_tactic", {})
	var amr_slot: Dictionary = _find_slot(applied_tactic.get("slots", []), "amr")
	var amr_fit: Dictionary = _find_fit(result.get("fit_summary", []), "amr")
	_expect(amr_slot.get("player_id", "") == selected_player_id, "显式指定球员必须保留在应用战术槽位")
	_expect(amr_fit.get("player_id", "") == selected_player_id, "适配度必须基于显式指定球员计算")
	service.free()


func _test_tactical_lab_scene_loads() -> void:
	var packed_scene = load("res://scenes/ui/tactical_lab.tscn")
	_expect(packed_scene != null, "Tactical Lab 场景必须存在")
	if packed_scene == null:
		return

	var instance = packed_scene.instantiate()
	_expect(instance is Control, "Tactical Lab 场景根节点必须是 Control")
	instance.free()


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


func _sample_match_input(home_tactic: Dictionary, seed: int) -> Dictionary:
	return {
		"home_team": _sample_team("home"),
		"away_team": _sample_team("away"),
		"home_tactic": home_tactic,
		"away_tactic": _sample_tactic(45),
		"seed": seed,
	}


func _sample_team(team_id: String) -> Dictionary:
	return {
		"id": team_id,
		"name": "%s Test Club" % team_id.capitalize(),
		"players": [
			_sample_player({"pressing_willingness": 72, "inside_cut": 65}, {"stamina": 78, "work_rate": 76, "decision": 70, "vision": 66}),
			_sample_player({"pressing_willingness": 60, "inside_cut": 42}, {"stamina": 68, "work_rate": 66, "decision": 64, "vision": 62}),
			_sample_player({"pressing_willingness": 58, "inside_cut": 35}, {"stamina": 64, "work_rate": 62, "decision": 60, "vision": 58}),
		],
	}


func _sample_tactic(pressing: int) -> Dictionary:
	return {
		"id": "sample_tactic_%s" % pressing,
		"team_tactic": {"pressing": pressing, "tempo": 58, "passing_risk": 52, "defensive_line": pressing},
		"slots": [
			_sample_slot({"pressing_participation": pressing, "inside_cut": 70, "risk_taking": 55}),
			_sample_slot({"pressing_participation": max(0, pressing - 10), "inside_cut": 40, "risk_taking": 45}),
			_sample_slot({"pressing_participation": max(0, pressing - 20), "inside_cut": 35, "risk_taking": 40}),
		],
	}


func _count_reason_tag(events: Array, reason_tag: String) -> int:
	var count := 0
	for event in events:
		if event is Dictionary and _array_has_value(event.get("reason_tags", []), reason_tag):
			count += 1
	return count


func _find_slot(slots: Array, slot_id: String) -> Dictionary:
	for slot in slots:
		if slot is Dictionary and str(slot.get("slot_id", "")) == slot_id:
			return slot
	return {}


func _find_fit(fit_summary: Array, slot_id: String) -> Dictionary:
	for fit in fit_summary:
		if fit is Dictionary and str(fit.get("slot_id", "")) == slot_id:
			return fit
	return {}


func _sample_output_events() -> Array:
	return [
		{"minute": 8, "team_id": "home", "event_type": "recovery", "outcome": "success", "reason_tags": ["high_press"]},
		{"minute": 24, "team_id": "home", "event_type": "chance_created", "outcome": "success", "reason_tags": ["inside_cut"]},
		{"minute": 61, "team_id": "home", "event_type": "recovery", "outcome": "success", "reason_tags": ["high_press"]},
	]


func _array_text_contains(values: Array, expected: String) -> bool:
	for value in values:
		if str(value).contains(expected):
			return true
	return false
