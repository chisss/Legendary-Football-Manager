extends RefCounted


static func build(result: Dictionary) -> Dictionary:
	var events: Array = result.get("events", [])
	var reason_summary := _reason_summary(events, result.get("reason_summary", {}))
	return {
		"summary": _summary(result, reason_summary),
		"key_stats": result.get("stats", {}),
		"tactical_takeaways": _takeaways(reason_summary),
		"player_notes": _player_notes(events),
		"recommendations": _recommendations(reason_summary),
	}


static func _summary(result: Dictionary, reason_summary: Dictionary) -> String:
	var score: Dictionary = result.get("score", {})
	var home_goals := int(score.get("home", 0))
	var away_goals := int(score.get("away", 0))
	var top_tag := _top_reason(reason_summary)
	if top_tag.is_empty():
		return "比分 %d-%d，本场没有明显战术标签集中出现。" % [home_goals, away_goals]
	return "比分 %d-%d，最突出的战术标签是 %s。" % [home_goals, away_goals, top_tag]


static func _takeaways(reason_summary: Dictionary) -> Array:
	var takeaways: Array = []
	for tag in reason_summary.keys():
		var count := int(reason_summary[tag])
		if count <= 0:
			continue
		takeaways.append("%s x%d: %s" % [tag, count, _tag_takeaway(str(tag))])
	return takeaways


static func _recommendations(reason_summary: Dictionary) -> Array:
	var recommendations: Array = []
	if int(reason_summary.get("high_press", 0)) > 0:
		recommendations.append("high_press: 保持压迫收益，同时检查前场和中场球员的体能消耗。")
	if int(reason_summary.get("passing_risk", 0)) > 0:
		recommendations.append("passing_risk: 如果失误偏多，降低传球冒险或换上决策更高的组织者。")
	if int(reason_summary.get("inside_cut", 0)) > 0:
		recommendations.append("inside_cut: 继续观察内切职责是否带来稳定机会，必要时提高边后卫套上。")
	if int(reason_summary.get("poor_fit", 0)) > 0:
		recommendations.append("poor_fit: 优先调整职责参数，再考虑换人。")
	if recommendations.is_empty():
		recommendations.append("balanced: 当前样本没有明显单点问题，可以增加模拟场次后再调参。")
	return recommendations


static func _player_notes(events: Array) -> Array:
	var involved: Dictionary = {}
	for event in events:
		if not (event is Dictionary):
			continue
		for player_id in event.get("player_ids", []):
			involved[player_id] = int(involved.get(player_id, 0)) + 1
	if involved.is_empty():
		return ["暂无球员级异常。"]

	var notes: Array = []
	for player_id in involved.keys():
		notes.append("%s 参与关键事件 %d 次。" % [player_id, int(involved[player_id])])
	return notes


static func _reason_summary(events: Array, existing_summary: Dictionary) -> Dictionary:
	if not existing_summary.is_empty():
		return existing_summary.duplicate()

	var summary := {}
	for event in events:
		if not (event is Dictionary):
			continue
		for tag in event.get("reason_tags", []):
			summary[tag] = int(summary.get(tag, 0)) + 1
	return summary


static func _top_reason(reason_summary: Dictionary) -> String:
	var best_tag := ""
	var best_count := 0
	for tag in reason_summary.keys():
		var count := int(reason_summary[tag])
		if count > best_count:
			best_tag = str(tag)
			best_count = count
	return best_tag


static func _tag_takeaway(tag: String) -> String:
	match tag:
		"high_press":
			return "高压迫直接制造了夺回球权或迫使对手仓促处理。"
		"low_stamina":
			return "体能问题正在削弱战术执行。"
		"passing_risk":
			return "传球冒险提高了推进速度，也增加了失误风险。"
		"wide_attack":
			return "边路宽度帮助球队打开推进路线。"
		"inside_cut":
			return "内切职责参与了关键推进或机会形成。"
		"poor_fit":
			return "部分球员职责和偏好存在冲突。"
		"strong_fit":
			return "球员职责适配度较高，执行更稳定。"
		"fast_tempo":
			return "快节奏提升了转换速度。"
		"defensive_line_high":
			return "高防线让球队更靠前压迫，但需要速度和体能支撑。"
		"player_preference_conflict":
			return "球员习惯与当前战术要求有冲突。"
		_:
			return "该标签在事件中多次出现，需要结合直播回看。"
