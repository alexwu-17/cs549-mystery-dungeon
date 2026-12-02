extends SceneTree
const Helper = preload("res://tests/round_test_helper.gd")

func _initialize() -> void: call_deferred("validate")

func make_main(positions: Array) -> Node3D:
	var main = load("res://scenes/main/main.tscn").instantiate()
	main.use_elevation_test = true
	main.regular_enemies_enabled = false
	root.add_child(main)
	Helper.complete_introduction(main)
	var data := DungeonData.new()
	for x in range(5):
		for y in range(2): data.set_tile(Vector2i(x, y), DungeonData.TileType.FLOOR)
	main.dungeon = data
	main.dungeon_renderer.render_dungeon(data)
	main.spawn_test_enemies()
	main.player.setup(Vector2i.ZERO, data, main.dungeon_renderer)
	main.player.health.reset(1000)
	for tile: Vector2i in positions:
		var enemy = load("res://scenes/enemies/glameow.tscn").instantiate()
		main.entities.add_child(enemy)
		enemy.setup(tile, data, main.dungeon_renderer)
		enemy.attack_requested.connect(main._on_enemy_attack.bind(enemy))
		main.enemies.append(enemy)
		main.enemy_occupancy[tile] = enemy
	main.refresh_fog()
	return main

func defeat(main: Node3D, enemy: Skeleton) -> void:
	enemy.health.reset(1)
	main._damage_enemy_from_player(enemy, null)
	assert(enemy.character_visual.defeating)
	enemy.character_visual.defeat_animation.pause()

func validate() -> void:
	# Defeat presentation retires independently: there is no round-wide wait,
	# replacement-tile wait, or extra timer after the sprite disappears.
	var main := make_main([Vector2i(1, 0), Vector2i(2, 0)])
	var doomed: Skeleton = main.enemies[0]
	var follower: Skeleton = main.enemies[1]
	defeat(main, doomed)
	main.run_enemy_turn()
	assert(follower.grid_position == Vector2i(1, 0))
	assert(not main.resolving_turn and not main.player.round_locked)
	assert(doomed.character_visual.defeating)
	doomed.character_visual.finish_defeat()
	assert(main.retiring_enemies.is_empty())
	main.free()

	main = make_main([Vector2i(1, 0)])
	doomed = main.enemies[0]
	defeat(main, doomed)
	main.run_enemy_turn()
	assert(not main.resolving_turn and not main.player.round_locked)
	assert(doomed.character_visual.defeating)
	doomed.character_visual.finish_defeat()
	assert(main.retiring_enemies.is_empty())
	main.free()
	print("PASS: no defeat delay for replacement movement or empty rooms; defeat animations retire independently")
	quit()
