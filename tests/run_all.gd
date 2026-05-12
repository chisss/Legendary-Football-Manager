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


func _test_save_service() -> void:
	var save_service = load("res://scripts/services/save_service.gd").new()
	get_root().add_child(save_service)
	var save_data: Dictionary = save_service.create_new_save("club_legend_city")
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
