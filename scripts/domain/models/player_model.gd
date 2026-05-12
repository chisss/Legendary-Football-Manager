extends RefCounted


static func from_dict(data: Dictionary) -> Dictionary:
	return {
		"id": str(data.get("id", "")),
		"name": str(data.get("name", "")),
		"club_id": str(data.get("club_id", "")),
		"position": str(data.get("position", "")),
		"positions": _as_array(data.get("positions", [])),
		"age": int(data.get("age", 0)),
		"current_ability": int(data.get("current_ability", 0)),
		"potential": int(data.get("potential", 0)),
		"attributes": _as_dictionary(data.get("attributes", {})),
		"preferences": _as_dictionary(data.get("preferences", {})),
		"condition": _as_dictionary(data.get("condition", {})),
	}


static func _as_array(value) -> Array:
	return value if value is Array else []


static func _as_dictionary(value) -> Dictionary:
	return value if value is Dictionary else {}
