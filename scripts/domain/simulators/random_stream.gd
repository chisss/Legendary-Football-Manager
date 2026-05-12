extends RefCounted


var seed_value: int
var _rng := RandomNumberGenerator.new()


func _init(initial_seed: int = 0) -> void:
	seed_value = initial_seed
	_rng.seed = initial_seed


func next_float() -> float:
	return _rng.randf()


func roll_chance(chance: float) -> bool:
	if chance <= 0.0:
		return false
	if chance >= 1.0:
		return true
	return next_float() < chance
