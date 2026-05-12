extends RefCounted


const MAX_REASON_COUNT := 3


static func calculate(player: Dictionary, slot: Dictionary, team_tactic: Dictionary) -> Dictionary:
	var attributes: Dictionary = player.get("attributes", {})
	var preferences: Dictionary = player.get("preferences", {})
	var condition: Dictionary = player.get("condition", {})
	var behavior: Dictionary = slot.get("behavior", {})

	var score := 100.0
	var strengths: Array[String] = []
	var conflicts: Array[String] = []

	score -= _apply_preference_fit(behavior, preferences, strengths, conflicts)
	score += _pressing_bonus(behavior, team_tactic, attributes, condition, strengths, conflicts)
	score += _freedom_bonus(behavior, team_tactic, attributes, preferences, strengths, conflicts)
	score += _shooting_bonus(behavior, attributes, strengths, conflicts)
	score += _condition_bonus(condition, conflicts)
	score = clampf(score, 0.0, 100.0)

	var modifiers := _build_modifiers(score, behavior, team_tactic, attributes, preferences, condition)
	return {
		"score": int(round(score)),
		"grade": _grade_for_score(score),
		"strengths": strengths.slice(0, MAX_REASON_COUNT),
		"conflicts": conflicts.slice(0, MAX_REASON_COUNT),
		"modifiers": modifiers,
	}


static func _apply_preference_fit(behavior: Dictionary, preferences: Dictionary, strengths: Array[String], conflicts: Array[String]) -> float:
	var penalty := 0.0
	var mappings := {
		"forward_runs": "forward_runs",
		"drop_deep": "drop_deep",
		"inside_cut": "inside_cut",
		"byline_runs": "byline_runs",
		"risk_taking": "risk_taking",
		"defensive_discipline": "defensive_discipline",
		"freedom": "freedom_need",
		"pressing_participation": "pressing_willingness",
	}

	for behavior_key in mappings:
		var demand := _value(behavior, behavior_key, 50.0)
		var preference := _value(preferences, mappings[behavior_key], 50.0)
		var gap := absf(demand - preference)
		penalty += gap * 0.12
		if gap >= 35.0:
			conflicts.append(behavior_key)
		elif gap <= 12.0 and demand >= 55.0:
			strengths.append(behavior_key)

	var shooting_gap := absf(_value(behavior, "shooting_desire", 50.0) - _value(preferences, "long_shots", 50.0))
	penalty += shooting_gap * 0.08
	if shooting_gap >= 35.0:
		conflicts.append("shooting_desire")

	return penalty


static func _pressing_bonus(behavior: Dictionary, team_tactic: Dictionary, attributes: Dictionary, condition: Dictionary, strengths: Array[String], conflicts: Array[String]) -> float:
	var demand := (_value(behavior, "pressing_participation", 50.0) + _value(team_tactic, "pressing", 50.0)) * 0.5
	if demand < 60.0:
		return 0.0

	var stamina := _value(attributes, "stamina", 50.0)
	var work_rate := _value(attributes, "work_rate", 50.0)
	var fitness := _value(condition, "fitness", 100.0)
	var readiness := (stamina * 0.42) + (work_rate * 0.42) + (fitness * 0.16)
	var delta := readiness - demand
	if delta >= 8.0:
		strengths.append("pressing")
	else:
		conflicts.append("pressing")
	return clampf(delta * 0.22, -16.0, 10.0)


static func _freedom_bonus(behavior: Dictionary, team_tactic: Dictionary, attributes: Dictionary, preferences: Dictionary, strengths: Array[String], conflicts: Array[String]) -> float:
	var demand := (_value(behavior, "freedom", 50.0) + _value(team_tactic, "passing_risk", 50.0)) * 0.5
	if demand < 55.0:
		return 0.0

	var creative_readiness := (_value(attributes, "decision", 50.0) * 0.35) + (_value(attributes, "vision", 50.0) * 0.35) + (_value(preferences, "risk_taking", 50.0) * 0.3)
	var delta := creative_readiness - demand
	if delta >= 10.0:
		strengths.append("freedom")
	elif delta <= -12.0:
		conflicts.append("freedom")
	return clampf(delta * 0.12, -8.0, 8.0)


static func _shooting_bonus(behavior: Dictionary, attributes: Dictionary, strengths: Array[String], conflicts: Array[String]) -> float:
	var demand := _value(behavior, "shooting_desire", 50.0)
	if demand < 60.0:
		return 0.0

	var finishing_readiness := (_value(attributes, "finishing", 50.0) * 0.65) + (_value(attributes, "long_shots", 50.0) * 0.35)
	var delta := finishing_readiness - demand
	if delta >= 8.0:
		strengths.append("shooting")
	elif delta <= -12.0:
		conflicts.append("shooting")
	return clampf(delta * 0.12, -8.0, 8.0)


static func _condition_bonus(condition: Dictionary, conflicts: Array[String]) -> float:
	var fitness := _value(condition, "fitness", 100.0)
	var morale := _value(condition, "morale", 60.0)
	var injury_days := _value(condition, "injury_days", 0.0)
	var bonus := ((fitness - 75.0) * 0.05) + ((morale - 50.0) * 0.03)
	if injury_days > 0.0:
		conflicts.append("condition")
		bonus -= minf(12.0, injury_days * 0.5)
	return clampf(bonus, -12.0, 4.0)


static func _build_modifiers(score: float, behavior: Dictionary, team_tactic: Dictionary, attributes: Dictionary, preferences: Dictionary, condition: Dictionary) -> Dictionary:
	var pressing_demand := (_value(behavior, "pressing_participation", 50.0) + _value(team_tactic, "pressing", 50.0)) * 0.5
	var stamina_readiness := (_value(attributes, "stamina", 50.0) + _value(attributes, "work_rate", 50.0) + _value(condition, "fitness", 100.0)) / 3.0
	var freedom_demand := (_value(behavior, "freedom", 50.0) + _value(team_tactic, "passing_risk", 50.0)) * 0.5
	var creative_readiness := (_value(attributes, "decision", 50.0) + _value(attributes, "vision", 50.0) + _value(preferences, "risk_taking", 50.0)) / 3.0
	var execution := clampf(0.55 + (score / 100.0) * 0.65, 0.35, 1.2)
	var stamina_cost := clampf(0.7 + (pressing_demand / 100.0) - (stamina_readiness / 180.0), 0.35, 1.45)
	var error_risk := clampf(1.15 - execution + maxf(0.0, freedom_demand - creative_readiness) / 90.0, 0.15, 1.2)
	var creativity := clampf(0.45 + (creative_readiness / 140.0) + (_value(behavior, "freedom", 50.0) / 180.0), 0.35, 1.25)
	return {
		"execution": execution,
		"stamina_cost": stamina_cost,
		"error_risk": error_risk,
		"creativity": creativity,
	}


static func _grade_for_score(score: float) -> String:
	if score >= 85.0:
		return "优秀"
	if score >= 70.0:
		return "良好"
	if score >= 55.0:
		return "一般"
	return "冲突"


static func _value(source: Dictionary, key: String, default_value: float) -> float:
	if not source.has(key):
		return default_value
	return float(source.get(key, default_value))
