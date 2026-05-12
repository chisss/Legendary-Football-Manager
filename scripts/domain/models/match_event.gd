extends RefCounted


static func create(data: Dictionary = {}) -> Dictionary:
	return {
		"minute": int(data.get("minute", 0)),
		"phase": str(data.get("phase", "")),
		"team_id": str(data.get("team_id", "")),
		"player_ids": _as_array(data.get("player_ids", [])),
		"zone": str(data.get("zone", "")),
		"event_type": str(data.get("event_type", "")),
		"outcome": str(data.get("outcome", "")),
		"reason_tags": _as_array(data.get("reason_tags", [])),
		"confidence": float(data.get("confidence", 1.0)),
		"future_2d_hint": _as_dictionary(data.get("future_2d_hint", {})),
	}


static func _as_array(value) -> Array:
	return value.duplicate() if value is Array else []


static func _as_dictionary(value) -> Dictionary:
	return value.duplicate() if value is Dictionary else {}
