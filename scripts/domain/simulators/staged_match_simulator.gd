extends RefCounted


const MatchEvent = preload("res://scripts/domain/models/match_event.gd")
const RandomStream = preload("res://scripts/domain/simulators/random_stream.gd")

const PHASES := [
	"recover_possession",
	"build_from_back",
	"progress_midfield",
	"create_chance",
	"finish_chance",
	"transition",
]


func simulate(input: Dictionary) -> Dictionary:
	var seed := int(input.get("seed", 0))
	var stream = RandomStream.new(seed)
	var home_team: Dictionary = input.get("home_team", {})
	var away_team: Dictionary = input.get("away_team", {})
	var home_tactic: Dictionary = input.get("home_tactic", {})
	var away_tactic: Dictionary = input.get("away_tactic", {})
	var events: Array = []
	var stats := {
		"home": _empty_stats(),
		"away": _empty_stats(),
	}
	var score := {"home": 0, "away": 0}

	for sequence in range(12):
		var side := "home" if sequence % 2 == 0 else "away"
		var minute := clampi(4 + sequence * 7 + int(stream.next_float() * 4.0), 1, 90)
		var team := home_team if side == "home" else away_team
		var opponent_tactic := away_tactic if side == "home" else home_tactic
		var tactic := home_tactic if side == "home" else away_tactic
		_run_sequence(side, minute, team, tactic, opponent_tactic, stream, events, stats[side], score)

	return {
		"seed": seed,
		"score": score,
		"events": events,
		"stats": stats,
		"player_ratings": {},
		"reason_summary": _reason_summary(events),
	}


func _run_sequence(side: String, minute: int, team: Dictionary, tactic: Dictionary, opponent_tactic: Dictionary, stream, events: Array, stats: Dictionary, score: Dictionary) -> void:
	var team_id := str(team.get("id", side))
	var pressure := _pressing_intensity(tactic)
	var opponent_pressure := _pressing_intensity(opponent_tactic)
	var tempo := _team_value(tactic, "tempo", 50.0)
	var passing_risk := _team_value(tactic, "passing_risk", 50.0)
	var chance_quality := 0.0

	if stream.roll_chance(clampf(pressure / 115.0, 0.08, 0.82)):
		stats["recoveries"] += 1
		stats["high_press_events"] += 1
		events.append(_event(minute, PHASES[0], team_id, "middle_third", "recovery", "success", ["high_press"], 0.72 + stream.next_float() * 0.18, team, {"from": "press", "to": "attack"}))

	var build_tags := []
	if tempo >= 65.0:
		build_tags.append("fast_tempo")
	if passing_risk >= 60.0:
		build_tags.append("passing_risk")
	var build_success: bool = stream.roll_chance(clampf(0.76 - opponent_pressure / 260.0 + (100.0 - passing_risk) / 380.0, 0.28, 0.88))
	events.append(_event(minute + 1, PHASES[1], team_id, "defensive_third", "build_up", "success" if build_success else "turnover", build_tags, 0.58 + stream.next_float() * 0.22, team, {"from": "defensive_third", "to": "middle_third"}))
	if not build_success:
		stats["turnovers"] += 1
		return

	var progress_tags := _attack_tags(tactic)
	var progress_success: bool = stream.roll_chance(clampf(0.54 + tempo / 300.0 + passing_risk / 450.0, 0.35, 0.86))
	events.append(_event(minute + 2, PHASES[2], team_id, "middle_third", "progression", "success" if progress_success else "stalled", progress_tags, 0.55 + stream.next_float() * 0.25, team, {"from": "middle_third", "to": "final_third"}))
	if not progress_success:
		return

	var creation_success: bool = stream.roll_chance(clampf(0.34 + passing_risk / 260.0 + tempo / 500.0, 0.2, 0.78))
	if creation_success:
		stats["chances"] += 1
		chance_quality = clampf(0.18 + passing_risk / 260.0 + stream.next_float() * 0.28, 0.12, 0.82)
		events.append(_event(minute + 3, PHASES[3], team_id, "final_third", "chance_created", "success", progress_tags, 0.62 + chance_quality * 0.3, team, {"from": "final_third", "to": "box"}))
	else:
		events.append(_event(minute + 3, PHASES[3], team_id, "final_third", "chance_created", "blocked", progress_tags, 0.5 + stream.next_float() * 0.18, team, {"from": "final_third", "to": "wide_channel"}))
		return

	stats["shots"] += 1
	var goal: bool = stream.roll_chance(clampf(chance_quality * 0.32, 0.04, 0.28))
	if goal:
		stats["goals"] += 1
		score[side] += 1
	events.append(_event(minute + 4, PHASES[4], team_id, "box", "shot", "goal" if goal else "saved", progress_tags, 0.58 + chance_quality * 0.36, team, {"from": "box", "to": "goal"}))
	events.append(_event(minute + 5, PHASES[5], team_id, "box", "transition", "reset" if not goal else "restart", [], 0.55 + stream.next_float() * 0.18, team, {"from": "box", "to": "middle_third"}))


func _event(minute: int, phase: String, team_id: String, zone: String, event_type: String, outcome: String, reason_tags: Array, confidence: float, team: Dictionary, future_2d_hint: Dictionary) -> Dictionary:
	return MatchEvent.create({
		"minute": clampi(minute, 1, 90),
		"phase": phase,
		"team_id": team_id,
		"player_ids": _player_ids(team, 2),
		"zone": zone,
		"event_type": event_type,
		"outcome": outcome,
		"reason_tags": reason_tags,
		"confidence": clampf(confidence, 0.0, 1.0),
		"future_2d_hint": future_2d_hint,
	})


func _empty_stats() -> Dictionary:
	return {
		"recoveries": 0,
		"high_press_events": 0,
		"turnovers": 0,
		"chances": 0,
		"shots": 0,
		"goals": 0,
	}


func _pressing_intensity(tactic: Dictionary) -> float:
	var team_pressing := _team_value(tactic, "pressing", 50.0)
	var slots: Array = tactic.get("slots", [])
	if slots.is_empty():
		return team_pressing

	var total := 0.0
	for slot in slots:
		if slot is Dictionary:
			total += float(slot.get("behavior", {}).get("pressing_participation", team_pressing))
	return (team_pressing * 0.65) + ((total / slots.size()) * 0.35)


func _team_value(tactic: Dictionary, key: String, default_value: float) -> float:
	var team_tactic: Dictionary = tactic.get("team_tactic", {})
	return float(team_tactic.get(key, default_value))


func _attack_tags(tactic: Dictionary) -> Array:
	var tags: Array = []
	var team_tactic: Dictionary = tactic.get("team_tactic", {})
	if float(team_tactic.get("tempo", 50.0)) >= 65.0:
		tags.append("fast_tempo")
	if float(team_tactic.get("passing_risk", 50.0)) >= 60.0:
		tags.append("passing_risk")
	if float(team_tactic.get("attacking_width", 50.0)) >= 65.0:
		tags.append("wide_attack")
	if _average_slot_value(tactic, "inside_cut", 50.0) >= 65.0:
		tags.append("inside_cut")
	return tags


func _average_slot_value(tactic: Dictionary, behavior_key: String, default_value: float) -> float:
	var slots: Array = tactic.get("slots", [])
	if slots.is_empty():
		return default_value

	var total := 0.0
	for slot in slots:
		if slot is Dictionary:
			total += float(slot.get("behavior", {}).get(behavior_key, default_value))
	return total / slots.size()


func _player_ids(team: Dictionary, count: int) -> Array:
	var players: Array = team.get("players", [])
	var ids: Array = []
	for player in players:
		if ids.size() >= count:
			break
		if player is Dictionary:
			ids.append(str(player.get("id", "")))
	return ids


func _reason_summary(events: Array) -> Dictionary:
	var summary := {}
	for event in events:
		if not (event is Dictionary):
			continue
		for tag in event.get("reason_tags", []):
			summary[tag] = int(summary.get(tag, 0)) + 1
	return summary
