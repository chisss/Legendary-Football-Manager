extends RefCounted


static func build(events: Array) -> Array:
	var sorted_events: Array = events.duplicate()
	sorted_events.sort_custom(func(a, b): return int(a.get("minute", 0)) < int(b.get("minute", 0)))

	var lines: Array = []
	for event in sorted_events:
		if not (event is Dictionary):
			continue
		lines.append(_line_for_event(event))
	return lines


static func _line_for_event(event: Dictionary) -> String:
	var minute := int(event.get("minute", 0))
	var team_id := str(event.get("team_id", ""))
	var event_text := _event_text(event)
	var reason_text := _reason_text(event.get("reason_tags", []))
	if reason_text.is_empty():
		return "%d' %s %s。" % [minute, team_id, event_text]
	return "%d' %s %s，%s。" % [minute, team_id, event_text, reason_text]


static func _event_text(event: Dictionary) -> String:
	var event_type := str(event.get("event_type", ""))
	var outcome := str(event.get("outcome", ""))
	if event_type == "shot" and outcome == "goal":
		return "完成射门并取得进球"
	if event_type == "shot":
		return "完成射门"
	if event_type == "recovery":
		return "夺回球权"
	if event_type == "build_up" and outcome == "turnover":
		return "后场出球被迫失误"
	if event_type == "build_up":
		return "完成后场出球"
	if event_type == "progression":
		return "推进到中前场"
	if event_type == "chance_created":
		return "创造出机会" if outcome == "success" else "尝试创造机会被破坏"
	if event_type == "transition":
		return "完成攻防转换"
	return event_type


static func _reason_text(reason_tags: Array) -> String:
	var parts: Array[String] = []
	for tag in reason_tags:
		parts.append(_reason_label(str(tag)))
	return "原因：%s" % "、".join(parts) if not parts.is_empty() else ""


static func _reason_label(tag: String) -> String:
	match tag:
		"high_press":
			return "高压迫"
		"low_stamina":
			return "体能不足"
		"passing_risk":
			return "传球冒险"
		"wide_attack":
			return "边路宽度"
		"inside_cut":
			return "内切职责"
		"poor_fit":
			return "适配冲突"
		"strong_fit":
			return "适配优秀"
		"fast_tempo":
			return "快节奏"
		"defensive_line_high":
			return "高防线"
		"player_preference_conflict":
			return "球员偏好冲突"
		_:
			return tag
