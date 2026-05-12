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
	_test_asset_file_formats()
	_test_save_service()
	_test_main_scene_runtime()
	_test_game_shell_scene_runtime()
	_test_tactical_lab_scene_runtime()
	_run_test_script("res://tests/simulation/test_tactical_lab.gd")


func _test_project_settings() -> void:
	_expect(ProjectSettings.get_setting("application/config/name") == "Legendary Football Manager", "project name should be configured")
	_expect(ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/ui/game_shell.tscn", "main scene should point to scenes/ui/game_shell.tscn")


func _test_required_files() -> void:
	var paths := [
			"res://scenes/ui/main.tscn",
			"res://scenes/ui/game_shell.tscn",
			"res://scripts/app/main.gd",
			"res://scripts/app/game_shell_controller.gd",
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


func _test_asset_file_formats() -> void:
	var repository = load("res://scripts/services/data_repository.gd").new()
	get_root().add_child(repository)
	var data: Dictionary = repository.load_all()
	for club in data.get("clubs", []):
		if not club is Dictionary:
			continue
		var club_assets: Dictionary = club.get("assets", {})
		for key in ["logo", "stadium"]:
			var club_asset_path: String = str(club_assets.get(key, ""))
			_expect(_asset_format_matches_extension(club_asset_path), "asset format should match extension: %s" % club_asset_path)
	for player in data.get("players", []):
		if not player is Dictionary:
			continue
		var player_assets: Dictionary = player.get("assets", {})
		var portrait_path: String = str(player_assets.get("portrait", ""))
		_expect(_asset_format_matches_extension(portrait_path), "asset format should match extension: %s" % portrait_path)
	repository.queue_free()


func _test_save_service() -> void:
	var save_service = load("res://scripts/services/save_service.gd").new()
	get_root().add_child(save_service)
	var save_data: Dictionary = save_service.create_new_save("club_fc_bayern_munchen")
	_expect(save_data.get("schema_version") == save_service.CURRENT_SCHEMA_VERSION, "new saves should use current schema version")
	_expect(save_service.validate_save(save_data), "new saves should validate")
	save_service.queue_free()


func _test_main_scene_runtime() -> void:
	var packed_scene = load("res://scenes/ui/main.tscn")
	_expect(packed_scene != null, "main scene should load")
	if packed_scene == null:
		return

	var scene = packed_scene.instantiate()
	get_root().add_child(scene)
	scene.queue_free()


func _test_game_shell_scene_runtime() -> void:
	var packed_scene = load("res://scenes/ui/game_shell.tscn")
	_expect(packed_scene != null, "game shell scene should load")
	if packed_scene == null:
		return

	var scene = packed_scene.instantiate()
	get_root().add_child(scene)
	var required_nodes := [
		"DashboardNavButton",
		"InboxNavButton",
		"SquadNavButton",
		"TacticsNavButton",
		"MatchNavButton",
		"ReportsNavButton",
		"ClubNavButton",
		"DashboardPage",
		"InboxPage",
		"SquadPage",
		"TacticsPage",
		"MatchPage",
		"ReportsPage",
		"ClubPage",
	]
	for node_name in required_nodes:
		_expect(scene.get_node_or_null("%%%s" % node_name) != null, "game shell node should exist: %s" % node_name)
	var dashboard_page := scene.get_node_or_null("%DashboardPage") as Control
	var squad_page := scene.get_node_or_null("%SquadPage") as Control
	var squad_button := scene.get_node_or_null("%SquadNavButton") as Button
	_expect(dashboard_page != null and dashboard_page.visible, "dashboard page should be visible by default")
	if squad_button != null:
		squad_button.pressed.emit()
	_expect(squad_page != null and squad_page.visible, "squad page should be visible after navigation")
	_expect(dashboard_page != null and not dashboard_page.visible, "dashboard page should hide after navigation")
	scene.queue_free()


func _test_tactical_lab_scene_runtime() -> void:
	var packed_scene = load("res://scenes/ui/tactical_lab.tscn")
	_expect(packed_scene != null, "tactical lab scene should load")
	if packed_scene == null:
		return

	var scene = packed_scene.instantiate()
	get_root().add_child(scene)
	var run_button := scene.get_node_or_null("%RunButton") as Button
	var seed_line_edit := scene.get_node_or_null("%SeedLineEdit") as LineEdit
	var role_preset_option := scene.get_node_or_null("%RolePresetOption") as OptionButton
	var apply_role_button := scene.get_node_or_null("%ApplyRoleButton") as Button
	var player_option := scene.get_node_or_null("%PlayerOption") as OptionButton
	var apply_player_button := scene.get_node_or_null("%ApplyPlayerButton") as Button
	var commentary_text := scene.get_node_or_null("%CommentaryText") as RichTextLabel
	var report_text := scene.get_node_or_null("%ReportText") as RichTextLabel
	_expect(run_button != null, "tactical lab run button should exist")
	_expect(seed_line_edit != null, "tactical lab seed input should exist")
	_expect(role_preset_option != null, "tactical lab role preset option should exist")
	_expect(apply_role_button != null, "tactical lab apply role button should exist")
	_expect(player_option != null, "tactical lab player option should exist")
	_expect(apply_player_button != null, "tactical lab apply player button should exist")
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


func _asset_format_matches_extension(path: String) -> bool:
	if not _asset_exists(path):
		return false

	var file = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false

	var bytes: PackedByteArray = file.get_buffer(12)
	var extension: String = path.get_extension().to_lower()
	if extension == "webp":
		return bytes.size() >= 12 and bytes[0] == 82 and bytes[1] == 73 and bytes[2] == 70 and bytes[3] == 70 and bytes[8] == 87 and bytes[9] == 69 and bytes[10] == 66 and bytes[11] == 80
	if extension == "jpg" or extension == "jpeg":
		return bytes.size() >= 3 and bytes[0] == 255 and bytes[1] == 216 and bytes[2] == 255
	if extension == "png":
		return bytes.size() >= 8 and bytes[0] == 137 and bytes[1] == 80 and bytes[2] == 78 and bytes[3] == 71 and bytes[4] == 13 and bytes[5] == 10 and bytes[6] == 26 and bytes[7] == 10
	return true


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
