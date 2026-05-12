extends Control


const DataRepositoryScript = preload("res://scripts/services/data_repository.gd")
const TacticalLabServiceScript = preload("res://scripts/services/tactical_lab_service.gd")

@onready var home_team_option: OptionButton = %HomeTeamOption
@onready var away_team_option: OptionButton = %AwayTeamOption
@onready var tactic_option: OptionButton = %TacticOption
@onready var pressing_slider: HSlider = %PressingSlider
@onready var tempo_slider: HSlider = %TempoSlider
@onready var passing_risk_slider: HSlider = %PassingRiskSlider
@onready var slot_list: ItemList = %SlotList
@onready var fit_text: RichTextLabel = %FitText
@onready var run_button: Button = %RunButton
@onready var commentary_text: RichTextLabel = %CommentaryText
@onready var report_text: RichTextLabel = %ReportText

var _clubs: Array = []
var _tactics: Array = []


func _ready() -> void:
	run_button.pressed.connect(_on_run_button_pressed)
	tactic_option.item_selected.connect(_on_tactic_selected)
	pressing_slider.value_changed.connect(_on_tactic_slider_changed)
	tempo_slider.value_changed.connect(_on_tactic_slider_changed)
	passing_risk_slider.value_changed.connect(_on_tactic_slider_changed)
	_load_reference_data()
	_populate_options()
	_sync_sliders_from_tactic()
	_refresh_slot_list()
	_show_waiting_state()


func _load_reference_data() -> void:
	var repository := get_tree().root.get_node_or_null("DataRepository")
	if repository != null:
		_clubs = repository.get_records("clubs")
		_tactics = repository.get_records("tactics")
		return

	var fallback_repository = DataRepositoryScript.new()
	var data: Dictionary = fallback_repository.load_all()
	_clubs = data.get("clubs", [])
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


func _sync_sliders_from_tactic() -> void:
	var tactic := _selected_tactic()
	var team_tactic: Dictionary = tactic.get("team_tactic", {})
	pressing_slider.value = float(team_tactic.get("pressing", tactic.get("pressing", 50)))
	tempo_slider.value = float(team_tactic.get("tempo", tactic.get("tempo", 50)))
	passing_risk_slider.value = float(team_tactic.get("passing_risk", 50))


func _refresh_slot_list() -> void:
	slot_list.clear()
	var tactic := _selected_tactic()
	for slot in tactic.get("slots", []):
		if not (slot is Dictionary):
			continue
		slot_list.add_item("%s  %s" % [slot.get("slot_id", ""), slot.get("position", "")])


func _show_waiting_state() -> void:
	fit_text.text = "选择球队和战术后运行实验。"
	commentary_text.text = "等待比赛模拟。"
	report_text.text = "等待赛后报告。"


func _on_tactic_selected(_index: int) -> void:
	_sync_sliders_from_tactic()
	_refresh_slot_list()


func _on_tactic_slider_changed(_value: float) -> void:
	_refresh_slot_list()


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
		int(Time.get_unix_time_from_system()),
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
		"pressing": int(pressing_slider.value),
		"tempo": int(tempo_slider.value),
		"passing_risk": int(passing_risk_slider.value),
	}


func _selected_id(option: OptionButton) -> String:
	var index := option.selected
	if index < 0:
		return ""
	return str(option.get_item_metadata(index))


func _selected_tactic() -> Dictionary:
	var tactic_id := _selected_id(tactic_option)
	for tactic in _tactics:
		if tactic is Dictionary and str(tactic.get("id", "")) == tactic_id:
			return tactic
	return _tactics[0] if not _tactics.is_empty() and _tactics[0] is Dictionary else {}
