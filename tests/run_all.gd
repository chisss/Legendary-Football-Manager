extends SceneTree

var failures: Array[String] = []


func _init() -> void:
	_run_all()
	if failures.is_empty():
		print("All skeleton tests passed.")
		quit(0)
		return

	for failure in failures:
		push_error(failure)
	quit(1)


func _run_all() -> void:
	_test_project_settings()
	_test_required_files()
	_test_static_data()
	_test_experimental_team_data()
	_test_save_service()
	_test_tactical_lab_scene_runtime()
	_run_test_script("res://tests/simulation/test_tactical_lab.gd")


func _test_project_settings() -> void:
	_expect(ProjectSettings.get_setting("application/config/name") == "Legendary Football Manager", "project name should be configured")
	_expect(ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/ui/tactical_lab.tscn", "main scene should point to scenes/ui/tactical_lab.tscn")


func _test_required_files() -> void:
	var paths := [
		"res://scenes/ui/main.tscn",
		"res://scripts/app/main.gd",
		"res://scripts/services/data_repository.gd",
		"res://scripts/services/save_service.gd",
		"res://scripts/services/game_session.gd",
		"res://scripts/services/event_bus.gd",
	]
	for path in paths:
		_expect(FileAccess.file_exists(path), "required file should exist: %s" % path)


func _test_static_data() -> void:
	var repository = load("res://scripts/services/data_repository.gd").new()
	get_root().add_child(repository)
	var data: Dictionary = repository.load_all()
	_expect(data.get("clubs", []).size() >= 4, "clubs data should include at least 4 teams")
	_expect(data.get("players", []).size() >= 12, "players data should include at least 12 players")
	_expect(data.get("leagues", []).size() >= 1, "leagues data should include at least 1 league")
	repository.queue_free()


func _test_experimental_team_data() -> void:
	var repository = load("res://scripts/services/data_repository.gd").new()
	get_root().add_child(repository)
	var data: Dictionary = repository.load_all()
	var expected_club_ids := [
		"club_fc_bayern_munchen",
		"club_real_madrid",
		"club_paris_saint_germain",
		"club_manchester_city",
	]
	var clubs: Array = data.get("clubs", [])
	var players: Array = data.get("players", [])
	for club_id in expected_club_ids:
		var club := _find_record(clubs, club_id)
		_expect(not club.is_empty(), "experimental club should exist: %s" % club_id)
		_expect(_asset_exists(club.get("assets", {}).get("logo", "")), "club logo asset should exist: %s" % club_id)
		_expect(_asset_exists(club.get("assets", {}).get("stadium", "")), "club stadium asset should exist: %s" % club_id)
		var squad := _records_for_club(players, club_id)
		_expect(squad.size() >= 22, "experimental club should have at least 22 players: %s" % club_id)
		for player in squad:
			_expect(_asset_exists(player.get("assets", {}).get("portrait", "")), "player portrait asset should exist: %s" % player.get("id", "unknown"))
	_expect(_find_player_by_name(players, "Harry Kane").get("position") == "ST", "Harry Kane should be imported as ST")
	_expect(_find_player_by_name(players, "Thibaut Courtois").get("position") == "GK", "Thibaut Courtois should be imported as GK")
	_expect(_find_player_by_name(players, "Alphonso Davies").get("position") == "DL", "Alphonso Davies should be imported as DL")
	repository.queue_free()


func _test_save_service() -> void:
	var save_service = load("res://scripts/services/save_service.gd").new()
	get_root().add_child(save_service)
	var save_data: Dictionary = save_service.create_new_save("club_fc_bayern_munchen")
	_expect(save_data.get("schema_version") == save_service.CURRENT_SCHEMA_VERSION, "new saves should use current schema version")
	_expect(save_service.validate_save(save_data), "new saves should validate")
	save_service.queue_free()


func _test_tactical_lab_scene_runtime() -> void:
	var packed_scene = load("res://scenes/ui/tactical_lab.tscn")
	_expect(packed_scene != null, "tactical lab scene should load")
	if packed_scene == null:
		return

	var scene = packed_scene.instantiate()
	get_root().add_child(scene)
	var run_button := scene.get_node_or_null("%RunButton") as Button
	var commentary_text := scene.get_node_or_null("%CommentaryText") as RichTextLabel
	var report_text := scene.get_node_or_null("%ReportText") as RichTextLabel
	_expect(run_button != null, "tactical lab run button should exist")
	_expect(commentary_text != null, "tactical lab commentary panel should exist")
	_expect(report_text != null, "tactical lab report panel should exist")
	if run_button != null:
		run_button.pressed.emit()
	if commentary_text != null:
		_expect(not commentary_text.text.contains("等待"), "run button should render commentary")
	if report_text != null:
		_expect(not report_text.text.contains("等待"), "run button should render report")
	scene.queue_free()


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _find_record(records: Array, record_id: String) -> Dictionary:
	for record in records:
		if record is Dictionary and str(record.get("id", "")) == record_id:
			return record
	return {}


func _records_for_club(records: Array, club_id: String) -> Array:
	var matching: Array = []
	for record in records:
		if record is Dictionary and str(record.get("club_id", "")) == club_id:
			matching.append(record)
	return matching


func _find_player_by_name(records: Array, player_name: String) -> Dictionary:
	for record in records:
		if record is Dictionary and str(record.get("name", "")) == player_name:
			return record
	return {}


func _asset_exists(path: String) -> bool:
	return not path.is_empty() and FileAccess.file_exists(path)


func _run_test_script(path: String) -> void:
	var script = load(path)
	if script == null:
		failures.append("无法加载测试脚本: %s" % path)
		return

	var suite = script.new()
	if not suite.has_method("run"):
		failures.append("测试脚本缺少 run 方法: %s" % path)
		return

	failures.append_array(suite.run())
