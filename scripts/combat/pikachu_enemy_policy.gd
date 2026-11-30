extends EnemyAttackPolicy
## Absolute chances; an unavailable move falls back to the basic action.
func _init() -> void:
	allow_status_moves = true

func choose_slot(state: PokemonBattleState, rng: RandomNumberGenerator, can_execute: Callable = Callable()) -> int:
	var roll := rng.randi_range(0, 99)
	var id: StringName = &"growl" if roll < 10 else (&"tackle" if roll < 40 else (&"" if roll < 70 else &"electro_ball"))
	if id == &"": return -1
	for slot in range(state.moves.size()):
		var move := state.moves[slot]
		if move != null and move.move_id == id and state.can_use_move(slot) and (not can_execute.is_valid() or can_execute.call(move)):
			return slot
	return -1
