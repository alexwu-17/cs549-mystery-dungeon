extends SceneTree
const Helper = preload("res://tests/round_test_helper.gd")

func _initialize() -> void:
	call_deferred("validate")

func validate() -> void:
	var main = load("res://scenes/main/demo_main.tscn").instantiate()
	main.use_elevation_test = true
	main.get_node("Player").species_data = load("res://config/species/chimchar.tres")
	root.add_child(main)
	Helper.complete_introduction(main)
	main.use_elevation_test = false
	main.floor_number = GameModeConfig.DRAPION_FLOOR
	main._begin_floor_introduction(false)
	var intro: Tween = main.floor_introduction.animation
	intro.pause()
	intro.custom_step(10.0)
	var boss: Minotaur = main.boss
	assert(main.player.transition_locked and boss.markers.size() == 9)
	assert(boss.state == Minotaur.State.HUNTING and boss.battle_state.remaining_pp == [10, 20])
	var hp: int = main.player.health.current
	for child in boss.get_children(): assert(not child is StatChangeEffect)
	boss.demonstration_timer.pause()
	boss.demonstration_timer.custom_step(0.5)
	assert(main.player.transition_locked and boss.markers.size() == 9 and main.player.health.current == hp)
	boss.demonstration_timer.custom_step(1.0)
	assert(main.player.transition_locked and boss.markers.is_empty() and boss.character_visual.active)
	assert(boss.slash_pending and is_equal_approx(boss.slash_return_time, 0.25))
	boss.character_visual._sample_attack_time(0.24)
	assert(boss.slash_pending)
	boss.character_visual._sample_attack_time(0.25)
	assert(not boss.slash_pending)
	var slash: XScissorEffect
	for child in boss.get_children():
		if child is XScissorEffect: slash = child
	assert(slash != null and slash.swipes.size() == 2 and slash.swipes[1].flip_h)
	assert(is_equal_approx(slash.swipes[0].pixel_size * 64, 3.0 * DungeonData.TILE_SIZE))
	boss.character_visual.animation.pause()
	boss.character_visual.animation.custom_step(10.0)
	assert(not main.player.transition_locked and boss.state == Minotaur.State.HUNTING)
	assert(main.player.health.current == hp and boss.battle_state.remaining_pp == [10, 20])
	boss.attack_policy = boss.attack_policy.duplicate()
	boss.attack_policy.move_probability = 1.0
	var center := boss.grid_position
	for direction: Vector2i in DungeonData.CARDINALS:
		boss.setup(center, main.dungeon, main.dungeon_renderer)
		boss.battle_state.remaining_pp[1] = 0
		var target := center + direction * 3 + Vector2i(-direction.y, direction.x)
		main.player.setup(target, main.dungeon, main.dungeon_renderer)
		main.player.health.reset(main.player.maximum_hp)
		boss.take_turn(target)
		assert(boss.state == Minotaur.State.HUNTING and boss.markers.is_empty())
		assert(boss.battle_state.remaining_pp == [9, 0] and main.player.health.current < main.player.maximum_hp)
		assert(boss.active_attack_move.move_id == &"x_scissor")
		boss.character_visual.finish()
	# Swords Dance plays one native Charge cycle and returns to Idle.
	boss.setup(center, main.dungeon, main.dungeon_renderer)
	boss.battle_state.remaining_pp[0] = 0
	var random := RandomNumberGenerator.new()
	for seed in range(1000):
		random.seed = seed
		if random.randf() < 0.75:
			boss.attack_rng.seed = seed
			break
	boss.take_turn(center + Vector2i.DOWN)
	assert(boss.last_action_was_dance and boss.battle_state.get_stage(&"attack") == 1)
	assert(boss.character_visual.active and boss.character_visual.clip == "Charge")
	boss.character_visual.animation.pause()
	boss.character_visual.animation.custom_step(10.0)
	assert(not boss.character_visual.active and boss.character_visual.clip == "Idle")
	# Restart while the demonstration waits must cancel it and never unlock the new introduction.
	main._begin_floor_introduction(false)
	main.floor_introduction.animation.pause()
	main.floor_introduction.animation.custom_step(10.0)
	var old: Minotaur = main.boss
	assert(main.player.transition_locked and old.markers.size() == 9)
	main.start_new_run()
	assert(main.player.transition_locked and main.floor_number == 1)
	Helper.complete_introduction(main)
	assert(not main.player.transition_locked and main.boss == null)
	main.free()
	await process_frame
	print("PASS: preemptive Drapion telegraph, locked non-damaging demonstration, immediate X-Scissor, animation timing and restart cancellation")
	quit()
