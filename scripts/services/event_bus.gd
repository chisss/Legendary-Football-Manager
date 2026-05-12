extends Node

signal data_loaded(collection: String)
signal game_started(club_id: String)
signal day_advanced(current_date: Dictionary)
signal save_completed(slot_name: String)
signal save_failed(slot_name: String, reason: String)
