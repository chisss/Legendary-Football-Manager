extends Control


const DataRepositoryScript = preload("res://scripts/services/data_repository.gd")
const TacticalLabServiceScript = preload("res://scripts/services/tactical_lab_service.gd")

@onready var home_team_option: OptionButton = %HomeTeamOption
@onready var away_team_option: OptionButton = %AwayTeamOption
@onready var tactic_option: OptionButton = %TacticOption
@onready var seed_line_edit: LineEdit = %SeedLineEdit
@onready var pressing_slider: HSlider = %PressingSlider
@onready var tempo_slider: HSlider = %TempoSlider
@onready var passing_risk_slider: HSlider = %PassingRiskSlider
@onready var slot_list: ItemList = %SlotList
@onready var role_preset_option: OptionButton = %RolePresetOption
@onready var apply_role_button: Button = %ApplyRoleButton
@onready var player_option: OptionButton = %PlayerOption
@onready var apply_player_button: Button = %ApplyPlayerButton
@onready var fit_text: RichTextLabel = %FitText
@onready var run_button: Button = %RunButton
@onready var commentary_text: RichTextLabel = %CommentaryText
@onready var report_text: RichTextLabel = %ReportText

const DEFAULT_SEED := 20260512
const ROLE_PRESETS := [
	{
		"id": "balanced_support",
		"name": "平衡支援",
		"behavior": {"forward_runs": 45, "drop_deep": 45, "inside_cut": 35, "byline_runs": 35, "passing_safety": 60, "risk_taking": 42, "shooting_desire": 35, "pressing_participation": 55, "defensive_discipline": 62, "freedom": 38},
	},
	{
		"id": "inverted_creator",
		"name": "内切组织者",
		"behavior": {"forward_runs": 62, "drop_deep": 28, "inside_cut": 88, "byline_runs": 22, "passing_safety": 45, "risk_taking": 72, "shooting_desire": 58, "pressing_participation": 58, "defensive_discipline": 42, "freedom": 78},
	},
	{
		"id": "wide_runner",
		"name": "边路冲击手",
		"behavior": {"forward_runs": 76, "drop_deep": 18, "inside_cut": 18, "byline_runs": 86, "passing_safety": 50, "risk_taking": 58, "shooting_desire": 42, "pressing_participation": 62, "defensive_discipline": 48, "freedom": 58},
	},
	{
		"id": "pressing_forward",
		"name": "压迫前锋",
		"behavior": {"forward_runs": 72, "drop_deep": 24, "inside_cut": 34, "byline_runs": 8, "passing_safety": 38, "risk_taking": 52, "shooting_desire": 78, "pressing_participation": 92, "defensive_discipline": 42, "freedom": 48},
	},
	{
		"id": "holding_anchor",
		"name": "拖后屏障",
		"behavior": {"forward_runs": 18, "drop_deep": 78, "inside_cut": 8, "byline_runs": 4, "passing_safety": 76, "risk_taking": 24, "shooting_desire": 12, "pressing_participation": 64, "defensive_discipline": 88, "freedom": 22},
	},
]

var _clubs: Array = []
var _players: Array = []
var _tactics: Array = []
var _slot_overrides: Dictionary = {}


func _ready() -> void:
	run_button.pressed.connect(_on_run_button_pressed)
	apply_role_button.pressed.connect(_on_apply_role_button_pressed)
	apply_player_button.pressed.connect(_on_apply_player_button_pressed)
	home_team_option.item_selected.connect(_on_home_team_selected)
	tactic_option.item_selected.connect(_on_tactic_selected)
	pressing_slider.value_changed.connect(_on_tactic_slider_changed)
	tempo_slider.value_changed.connect(_on_tactic_slider_changed)
	passing_risk_slider.value_changed.connect(_on_tactic_slider_changed)
	seed_line_edit.text = str(DEFAULT_SEED)
	_load_reference_data()
	_populate_options()
	_populate_role_presets()
	_populate_player_options()
	_sync_sliders_from_tactic()
	_refresh_slot_list()
	_show_waiting_state()


func _load_reference_data() -> void:
	var repository := get_tree().root.get_node_or_null("DataRepository")
	if repository != null:
		_clubs = repository.get_records("clubs")
		_players = repository.get_records("players")
		_tactics = repository.get_records("tactics")
		return

	var fallback_repository = DataRepositoryScript.new()
	var data: Dictionary = fallback_repository.load_all()
	_clubs = data.get("clubs", [])
	_players = data.get("players", [])
	_tactics = data.get("tactics", [])
	fallback_repository.free()


func _populate_options() -> void:
	home_team_option.clear()
	away_team_option.clear()
	for club in _clubs:
		if not (club is Dictionary):
			continue
		var club_id := str(club.get("id", ""))
		var club_name := str(club.get("name", club_id))
		home_team_option.add_item(club_name)
		home_team_option.set_item_metadata(home_team_option.item_count - 1, club_id)
		away_team_option.add_item(club_name)
		away_team_option.set_item_metadata(away_team_option.item_count - 1, club_id)
	if away_team_option.item_count > 1:
		away_team_option.select(1)

	tactic_option.clear()
	for tactic in _tactics:
		if not (tactic is Dictionary):
			continue
		var tactic_id := str(tactic.get("id", ""))
		var tactic_name := str(tactic.get("name", tactic_id))
		tactic_option.add_item(tactic_name)
		tactic_option.set_item_metadata(tactic_option.item_count - 1, tactic_id)


func _populate_role_presets() -> void:
	role_preset_option.clear()
	for preset in ROLE_PRESETS:
		role_preset_option.add_item(str(preset.get("name", preset.get("id", ""))))
		role_preset_option.set_item_metadata(role_preset_option.item_count - 1, str(preset.get("id", "")))


func _populate_player_options() -> void:
	player_option.clear()
	for player in _home_players():
		var player_id := str(player.get("id", ""))
		var label := "%s  %s" % [player.get("name", player_id), player.get("position", "")]
		player_option.add_item(label)
		player_option.set_item_metadata(player_option.item_count - 1, player_id)


func _sync_sliders_from_tactic() -> void:
	var tactic := _selected_tactic()
	var team_tactic: Dictionary = tactic.get("team_tactic", {})
	pressing_slider.value = float(team_tactic.get("pressing", tactic.get("pressing", 50)))
	tempo_slider.value = float(team_tactic.get("tempo", tactic.get("tempo", 50)))
	passing_risk_slider.value = float(team_tactic.get("passing_risk", 50))


func _refresh_slot_list() -> void:
	var previous_slot_id := _selected_slot_id()
	slot_list.clear()
	var tactic := _selected_tactic()
	for slot in tactic.get("slots", []):
		if not (slot is Dictionary):
			continue
		var slot_id := str(slot.get("slot_id", ""))
		var role_name := _slot_role_name(slot_id)
		var player_name := _slot_player_name(slot_id)
		slot_list.add_item("%s  %s  %s  %s" % [slot_id, slot.get("position", ""), role_name, player_name])
		if slot_id == previous_slot_id:
			slot_list.select(slot_list.item_count - 1)
	if slot_list.item_count > 0 and slot_list.get_selected_items().is_empty():
		slot_list.select(0)


func _show_waiting_state() -> void:
	fit_text.text = "选择球队和战术后运行实验。"
	commentary_text.text = "等待比赛模拟。"
	report_text.text = "等待赛后报告。"


func _on_home_team_selected(_index: int) -> void:
	_clear_player_assignments()
	_populate_player_options()
	_refresh_slot_list()


func _on_tactic_selected(_index: int) -> void:
	_slot_overrides.clear()
	_sync_sliders_from_tactic()
	_refresh_slot_list()


func _on_tactic_slider_changed(_value: float) -> void:
	_refresh_slot_list()


func _on_apply_role_button_pressed() -> void:
	var slot_id := _selected_slot_id()
	var preset := _selected_role_preset()
	if slot_id.is_empty() or preset.is_empty():
		return

	var override: Dictionary = _slot_overrides.get(slot_id, {})
	override["role_id"] = str(preset.get("id", ""))
	override["role_name"] = str(preset.get("name", ""))
	override["behavior"] = preset.get("behavior", {}).duplicate(true)
	_slot_overrides[slot_id] = override
	_refresh_slot_list()
	fit_text.text = "已为 %s 套用职责：%s。运行模拟后查看适配度和战局影响。" % [slot_id, preset.get("name", "")]


func _on_apply_player_button_pressed() -> void:
	var slot_id := _selected_slot_id()
	var player_id := _selected_id(player_option)
	if slot_id.is_empty() or player_id.is_empty():
		return

	var override: Dictionary = _slot_overrides.get(slot_id, {})
	override["player_id"] = player_id
	_slot_overrides[slot_id] = override
	_refresh_slot_list()
	fit_text.text = "已为 %s 指派球员：%s。运行模拟后查看适配度。" % [slot_id, _player_name(player_id)]


func _on_run_button_pressed() -> void:
	if home_team_option.item_count == 0 or away_team_option.item_count == 0 or tactic_option.item_count == 0:
		report_text.text = "缺少球队或战术数据，无法运行。"
		return

	var service = get_tree().root.get_node_or_null("TacticalLabService")
	var owns_service := false
	if service == null:
		service = TacticalLabServiceScript.new()
		owns_service = true

	var result: Dictionary = service.run_experiment(
		_selected_id(home_team_option),
		_selected_id(away_team_option),
		_selected_id(tactic_option),
		_seed_from_input(),
		_tactic_overrides()
	)
	_render_result(result)
	if owns_service:
		service.free()


func _render_result(result: Dictionary) -> void:
	fit_text.text = _format_fit_summary(result.get("fit_summary", []))
	commentary_text.text = "\n".join(result.get("commentary", []))
	report_text.text = _format_report(result.get("report", {}))


func _format_fit_summary(fit_summary: Array) -> String:
	var lines: Array = []
	for item in fit_summary:
		if not (item is Dictionary):
			continue
		lines.append("%s %s: %s 分 / %s" % [item.get("slot_id", ""), item.get("player_id", ""), item.get("score", 0), item.get("grade", "")])
	return "\n".join(lines) if not lines.is_empty() else "暂无适配度结果。"


func _format_report(report: Dictionary) -> String:
	var lines: Array = [str(report.get("summary", ""))]
	lines.append("")
	lines.append("战术观察")
	for takeaway in report.get("tactical_takeaways", []):
		lines.append("- %s" % takeaway)
	lines.append("")
	lines.append("建议")
	for recommendation in report.get("recommendations", []):
		lines.append("- %s" % recommendation)
	return "\n".join(lines)


func _tactic_overrides() -> Dictionary:
	return {
		"team_tactic": {
			"pressing": int(pressing_slider.value),
			"tempo": int(tempo_slider.value),
			"passing_risk": int(passing_risk_slider.value),
		},
		"slot_overrides": _slot_overrides.duplicate(true),
	}


func _seed_from_input() -> int:
	var seed_text := seed_line_edit.text.strip_edges()
	if seed_text.is_empty() or not seed_text.is_valid_int():
		seed_line_edit.text = str(DEFAULT_SEED)
		return DEFAULT_SEED
	return int(seed_text)


func _selected_id(option: OptionButton) -> String:
	var index := option.selected
	if index < 0:
		return ""
	return str(option.get_item_metadata(index))


func _selected_slot_id() -> String:
	var selected_items := slot_list.get_selected_items()
	if selected_items.is_empty():
		return ""
	var item_text := slot_list.get_item_text(selected_items[0])
	return item_text.split(" ")[0]


func _selected_role_preset() -> Dictionary:
	var preset_id := _selected_id(role_preset_option)
	for preset in ROLE_PRESETS:
		if str(preset.get("id", "")) == preset_id:
			return preset
	return {}


func _home_players() -> Array:
	var home_id := _selected_id(home_team_option)
	var matching: Array = []
	for player in _players:
		if player is Dictionary and str(player.get("club_id", "")) == home_id:
			matching.append(player)
	return matching


func _slot_role_name(slot_id: String) -> String:
	var override: Dictionary = _slot_overrides.get(slot_id, {})
	return str(override.get("role_name", "默认职责"))


func _slot_player_name(slot_id: String) -> String:
	var override: Dictionary = _slot_overrides.get(slot_id, {})
	var player_id := str(override.get("player_id", ""))
	if player_id.is_empty():
		return "自动选人"
	return _player_name(player_id)


func _player_name(player_id: String) -> String:
	for player in _players:
		if player is Dictionary and str(player.get("id", "")) == player_id:
			return str(player.get("name", player_id))
	return player_id


func _clear_player_assignments() -> void:
	for slot_id in _slot_overrides.keys():
		var override: Dictionary = _slot_overrides.get(slot_id, {})
		override.erase("player_id")
		_slot_overrides[slot_id] = override


func _selected_tactic() -> Dictionary:
	var tactic_id := _selected_id(tactic_option)
	for tactic in _tactics:
		if tactic is Dictionary and str(tactic.get("id", "")) == tactic_id:
			return tactic
	return _tactics[0] if not _tactics.is_empty() and _tactics[0] is Dictionary else {}
