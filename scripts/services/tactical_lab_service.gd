extends Node


const CommentaryBuilder = preload("res://scripts/services/commentary_builder.gd")
const DataRepositoryScript = preload("res://scripts/services/data_repository.gd")
const FitCalculator = preload("res://scripts/domain/rules/fit_calculator.gd")
const PlayerModel = preload("res://scripts/domain/models/player_model.gd")
const ReportBuilder = preload("res://scripts/services/report_builder.gd")
const StagedMatchSimulator = preload("res://scripts/domain/simulators/staged_match_simulator.gd")
const TacticModel = preload("res://scripts/domain/models/tactic_model.gd")


func run_experiment(home_id: String, away_id: String, tactic_id: String, seed: int, tactic_overrides: Dictionary = {}) -> Dictionary:
	var data := _load_data()
	var players: Array = data.get("players", [])
	var tactics: Array = data.get("tactics", [])
	var clubs: Array = data.get("clubs", [])
	var home_team := _team_from_data(home_id, clubs, players)
	var away_team := _team_from_data(away_id, clubs, players)
	var home_tactic := _tactic_from_data(tactic_id, tactics)
	var away_tactic := _tactic_from_data("tactic_balanced_442", tactics)

	_apply_tactic_overrides(home_tactic, tactic_overrides)
	_assign_players_to_slots(home_tactic, home_team.get("players", []))
	_assign_players_to_slots(away_tactic, away_team.get("players", []))

	var fit_summary := _fit_summary(home_team.get("players", []), home_tactic)
	var simulator = StagedMatchSimulator.new()
	var result: Dictionary = simulator.simulate({
		"home_team": home_team,
		"away_team": away_team,
		"home_tactic": home_tactic,
		"away_tactic": away_tactic,
		"seed": seed,
	})
	result["commentary"] = CommentaryBuilder.build(result.get("events", []))
	result["report"] = ReportBuilder.build(result)
	result["fit_summary"] = fit_summary
	result["applied_tactic"] = home_tactic.duplicate(true)
	return result


func _load_data() -> Dictionary:
	var repository = DataRepositoryScript.new()
	var data: Dictionary = repository.load_all()
	repository.free()
	return data


func _team_from_data(club_id: String, clubs: Array, players: Array) -> Dictionary:
	var club := _find_by_id(clubs, club_id)
	var team_players: Array = []
	for player in players:
		if player is Dictionary and str(player.get("club_id", "")) == club_id:
			team_players.append(PlayerModel.from_dict(player))

	return {
		"id": club_id,
		"name": str(club.get("name", club_id)),
		"players": team_players,
	}


func _tactic_from_data(tactic_id: String, tactics: Array) -> Dictionary:
	var tactic := _find_by_id(tactics, tactic_id)
	if tactic.is_empty() and not tactics.is_empty() and tactics[0] is Dictionary:
		tactic = tactics[0]
	return TacticModel.from_dict(tactic).duplicate(true)


func _apply_tactic_overrides(tactic: Dictionary, tactic_overrides: Dictionary) -> void:
	if tactic_overrides.is_empty():
		return

	var team_overrides: Dictionary = tactic_overrides.get("team_tactic", {})
	if team_overrides.is_empty():
		for key in tactic_overrides.keys():
			if key != "slot_overrides":
				team_overrides[key] = tactic_overrides[key]
	_apply_team_tactic_overrides(tactic, team_overrides)
	_apply_slot_overrides(tactic, tactic_overrides.get("slot_overrides", {}))


func _apply_team_tactic_overrides(tactic: Dictionary, team_overrides: Dictionary) -> void:
	if team_overrides.is_empty():
		return

	var team_tactic: Dictionary = tactic.get("team_tactic", {})
	for key in team_overrides.keys():
		team_tactic[key] = team_overrides[key]
		if key in ["pressing", "tempo"]:
			tactic[key] = team_overrides[key]
	tactic["team_tactic"] = team_tactic


func _apply_slot_overrides(tactic: Dictionary, slot_overrides: Dictionary) -> void:
	if slot_overrides.is_empty():
		return

	var slots: Array = tactic.get("slots", [])
	for slot in slots:
		if not (slot is Dictionary):
			continue
		var slot_id := str(slot.get("slot_id", ""))
		var override: Dictionary = slot_overrides.get(slot_id, {})
		if override.is_empty():
			continue
		if override.has("role_id"):
			slot["role_id"] = str(override.get("role_id", ""))
		if override.has("role_name"):
			slot["role_name"] = str(override.get("role_name", ""))
		if override.has("player_id"):
			slot["player_id"] = str(override.get("player_id", ""))
		var behavior_overrides: Dictionary = override.get("behavior", {})
		if not behavior_overrides.is_empty():
			var behavior: Dictionary = slot.get("behavior", {}).duplicate(true)
			for key in behavior_overrides.keys():
				behavior[key] = behavior_overrides[key]
			slot["behavior"] = behavior


func _assign_players_to_slots(tactic: Dictionary, players: Array) -> void:
	var used_player_ids: Array = []
	var slots: Array = tactic.get("slots", [])
	for slot in slots:
		if not (slot is Dictionary):
			continue
		var existing_player_id := str(slot.get("player_id", ""))
		if not existing_player_id.is_empty():
			if _find_by_id(players, existing_player_id).is_empty() or _array_has_value(used_player_ids, existing_player_id):
				slot["player_id"] = ""
			else:
				used_player_ids.append(existing_player_id)

	for slot in slots:
		if not (slot is Dictionary):
			continue
		if not str(slot.get("player_id", "")).is_empty():
			continue
		var player := _best_available_player(slot, players, used_player_ids)
		if player.is_empty():
			continue
		slot["player_id"] = str(player.get("id", ""))
		used_player_ids.append(slot["player_id"])


func _best_available_player(slot: Dictionary, players: Array, used_player_ids: Array) -> Dictionary:
	var position := str(slot.get("position", ""))
	for player in players:
		if not (player is Dictionary):
			continue
		var player_id := str(player.get("id", ""))
		if _array_has_value(used_player_ids, player_id):
			continue
		if _array_has_value(player.get("positions", []), position):
			return player

	for player in players:
		if player is Dictionary and not _array_has_value(used_player_ids, str(player.get("id", ""))):
			return player
	return {}


func _fit_summary(players: Array, tactic: Dictionary) -> Array:
	var summary: Array = []
	var team_tactic: Dictionary = tactic.get("team_tactic", {})
	for slot in tactic.get("slots", []):
		if not (slot is Dictionary):
			continue
		var player := _find_by_id(players, str(slot.get("player_id", "")))
		if player.is_empty():
			continue
		var fit: Dictionary = FitCalculator.calculate(player, slot, team_tactic)
		summary.append({
			"slot_id": str(slot.get("slot_id", "")),
			"position": str(slot.get("position", "")),
			"player_id": str(player.get("id", "")),
			"score": fit.get("score", 0),
			"grade": fit.get("grade", ""),
			"strengths": fit.get("strengths", []),
			"conflicts": fit.get("conflicts", []),
			"modifiers": fit.get("modifiers", {}),
		})
	return summary


func _find_by_id(records: Array, record_id: String) -> Dictionary:
	for record in records:
		if record is Dictionary and str(record.get("id", "")) == record_id:
			return record
	return {}


func _array_has_value(values: Array, expected) -> bool:
	for value in values:
		if value == expected:
			return true
	return false
