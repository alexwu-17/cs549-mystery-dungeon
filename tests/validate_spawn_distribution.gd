extends SceneTree

func _initialize() -> void:
	for seed_value in range(20):
		for floor_value in [1,2,3,4]:
			TestDungeonFactory.rng.seed = seed_value
			var data := TestDungeonFactory.create_test_dungeon(-1,Vector2i.ZERO,null,floor_value)
			verify(data, 7 if floor_value >= 3 else 5,5 if floor_value >= 3 else 4)
			var state: int = TestDungeonFactory.rng.state
			TestDungeonFactory.rng.seed = seed_value
			var replay := TestDungeonFactory.create_test_dungeon(-1,Vector2i.ZERO,null,floor_value)
			assert(data.enemy_spawns == replay.enemy_spawns)
			assert(state == TestDungeonFactory.rng.state)
	# Low counts and layouts with fewer than four rooms still fill safely.
	for count in [0, 1, 3, 5, 7, 10]:
		var data := TestDungeonFactory.create_fallback_dungeon()
		TestDungeonFactory.finish_spawns(data, Vector2i(42, 32), count,5)
		verify(data, count,5)
	print("PASS: distinct-room initial spawns, counts, valid unique tiles, fallback and deterministic replay")
	quit()

func verify(data: DungeonData, count: int, distinct_limit: int = 4) -> void:
	assert(data.enemy_spawns.size() == count)
	var rooms: Dictionary = {}
	var seen: Dictionary = {}
	var reachable := TestDungeonFactory.reachable_tiles(data)
	for index in range(count):
		var tile := data.enemy_spawns[index]
		var room := data.get_room_id(tile)
		assert(room >= 0 and reachable.has(tile))
		assert(tile != data.player_spawn and tile != data.stairs_position)
		assert(not seen.has(tile))
		seen[tile] = true
		if index < mini(mini(distinct_limit, count), data.rooms.size()):
			assert(not rooms.has(room))
			rooms[room] = true
