extends RefCounted


static func from_dict(data: Dictionary) -> Dictionary:
	return {
		"id": str(data.get("id", "")),
		"name": str(data.get("name", "")),
		"formation": str(data.get("formation", data.get("formation_id", ""))),
		"formation_id": str(data.get("formation_id", data.get("formation", ""))),
		"team_tactic": _as_dictionary(data.get("team_tactic", {})),
		"slots": _normalize_slots(data.get("slots", [])),
	}


static func _normalize_slots(value) -> Array:
	if not (value is Array):
		return []

	var slots: Array = []
	for slot in value:
		if not (slot is Dictionary):
			continue
		slots.append({
			"slot_id": str(slot.get("slot_id", "")),
			"position": str(slot.get("position", "")),
			"player_id": str(slot.get("player_id", "")),
			"behavior": _as_dictionary(slot.get("behavior", {})),
		})
	return slots


static func _as_dictionary(value) -> Dictionary:
	return value if value is Dictionary else {}
