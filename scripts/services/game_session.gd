extends Node

var active_save: Dictionary = {}
var selected_club_id := ""


func start_new_game(club_id: String) -> void:
	var save_service := get_tree().root.get_node_or_null("SaveService") if is_inside_tree() else null
	if save_service == null:
		return

	selected_club_id = club_id
	active_save = save_service.create_new_save(club_id)
	_emit_signal("game_started", [club_id])


func has_active_game() -> bool:
	return not active_save.is_empty()


func advance_day() -> void:
	if active_save.is_empty():
		return

	var season: Dictionary = active_save.get("season", {})
	season["day"] = int(season.get("day", 1)) + 1
	active_save["season"] = season
	_emit_signal("day_advanced", [season])


func _emit_signal(signal_name: String, args: Array) -> void:
	if not is_inside_tree():
		return

	var event_bus := get_tree().root.get_node_or_null("EventBus")
	if event_bus != null and event_bus.has_signal(signal_name):
		event_bus.callv("emit_signal", [signal_name] + args)
