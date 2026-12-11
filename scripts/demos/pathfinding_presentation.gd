extends Control
## Recording fixture: production spawn draw with one authored relocation; production pursuit.
const Factory = preload("res://scripts/dungeon/test_dungeon_factory.gd")
const LocalFlow = preload("res://scripts/enemies/enemy_local_flow.gd")
const CELL := 20.0
const OFFSET := Vector2(420, 240)
const DIRECTIONS := [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]
var data: DungeonData
var flow = LocalFlow.new()
var enemies: Array = []
var player := Vector2i(6, 6)
var route: Array[Vector2i] = []
var route_index := 0
var distances := {}
var phase := 0
var elapsed := 0.0
var paused := true
var started := false
var order_rng := RandomNumberGenerator.new()
var repopulation := EnemyRepopulation.new()
var respawn_delay := 100
var attack_target: Skeleton
var attack_hits := 0
var battle_note := ""
var defeats := 0
var respawns := 0
var next_enemy_id := 0
var stairs := Vector2i(6,18)
var finished := false
var finish_elapsed := 0.0
var note := "SPACE: start / pause    R: restart    + / -: speed"
var interval := 0.55

func _ready() -> void:
	reset_demo()
	if "--record-demo" in OS.get_cmdline_user_args():
		paused = false
		interval = 0.32

func reset_demo() -> void:
	data = DungeonData.new()
	data.map_bounds = Rect2i(0, 0, 49, 23)
	data.rooms = [Rect2i(2,2,9,9), Rect2i(20,2,9,9), Rect2i(38,2,9,9), Rect2i(38,12,9,9), Rect2i(20,12,9,9), Rect2i(2,12,9,9)]
	data.room_elevations = [0,0,0,0,0,0]
	for room in data.rooms:
		for y in range(room.position.y, room.end.y):
			for x in range(room.position.x, room.end.x):
				data.set_tile(Vector2i(x,y), DungeonData.TileType.FLOOR)
	for y in [6,16]:
		for x in range(11,38):
			data.set_tile(Vector2i(x,y), DungeonData.TileType.CORRIDOR)
	for x in [6,24,42]:
		data.set_tile(Vector2i(x,11), DungeonData.TileType.CORRIDOR)
	player = Vector2i(6,6)
	data.player_spawn = player
	Factory.rng.seed = 549
	Factory.finish_spawns(data, data.map_bounds.size, 5, 4)
	# Presentation-only staging: move the additional room-2 enemy into room 3.
	# Keep all production RNG draws and the other four starting positions intact.
	var room_two_count := 0
	var relocated := false
	var presentation_spawn := Vector2i(42,8)
	for i in range(data.enemy_spawns.size()):
		if data.get_room_id(data.enemy_spawns[i]) != 1: continue
		room_two_count += 1
		if room_two_count <= 1: continue
		assert(not relocated and data.is_walkable(presentation_spawn) and not data.enemy_spawns.has(presentation_spawn))
		assert(data.get_room_id(presentation_spawn) == 2)
		data.enemy_spawns[i] = presentation_spawn
		relocated = true
	assert(relocated, "Seed-549 presentation expected one additional room-2 enemy")
	# Place this fixture's goal in room 6.
	data.set_tile(data.stairs_position, DungeonData.TileType.FLOOR)
	stairs = Vector2i(6,18)
	if data.enemy_spawns.has(stairs): stairs = Vector2i(6,19)
	data.stairs_position = stairs
	data.set_tile(stairs, DungeonData.TileType.STAIRS)
	for enemy in enemies: enemy.free()
	enemies.clear()
	next_enemy_id = 0
	for spawn in data.enemy_spawns: add_enemy(spawn)
	order_rng.seed = 549
	flow = LocalFlow.new()
	distances = flow.get_distances(data, player)
	route.clear()
	for x in range(7,43): route.append(Vector2i(x,6))
	for y in range(7,17): route.append(Vector2i(42,y))
	for x in range(41,5,-1): route.append(Vector2i(x,16))
	for y in range(17, stairs.y + 1): route.append(Vector2i(6,y))
	route_index = 0
	phase = 0
	finished = false
	finish_elapsed = 0.0
	repopulation = EnemyRepopulation.new()
	var gameplay: Node = (load("res://scenes/main/demo_main.tscn") as PackedScene).instantiate()
	respawn_delay = int(gameplay.get("enemy_respawn_delay"))
	gameplay.free()
	repopulation.rng.seed = 5549
	attack_target = null
	attack_hits = 0
	defeats = 0
	respawns = 0
	battle_note = "Five enemies placed; player has infinite health"
	elapsed = 0
	paused = true
	started = false
	queue_redraw()

func _exit_tree() -> void:
	for enemy in enemies: enemy.free()

func _process(delta: float) -> void:
	if finished:
		if "--record-demo" in OS.get_cmdline_user_args():
			finish_elapsed += delta
			if finish_elapsed >= 2.0: get_tree().quit()
		return
	if paused: return
	elapsed += delta
	if elapsed < interval: return
	elapsed = 0
	advance()

func add_enemy(tile: Vector2i) -> void:
	var enemy := Skeleton.new()
	enemy.grid_position = tile
	enemy.dungeon_data = data
	enemy.movement_rng.seed = 1000 + next_enemy_id
	next_enemy_id += 1
	enemies.append(enemy)

func adjacent_enemy() -> Skeleton:
	for enemy: Skeleton in enemies:
		if data.can_traverse(player, enemy.grid_position): return enemy
	return null

func advance() -> void:
	if finished: return
	# A scripted two-turn knockout is presentation-only. Enemy attacks are ignored.
	var adjacent := adjacent_enemy()
	if adjacent != null:
		if attack_target != adjacent:
			attack_target = adjacent
			attack_hits = 0
		attack_hits += 1
		battle_note = "Player attacks adjacent enemy: %d / 2" % attack_hits
		if attack_hits == 2:
			enemies.erase(adjacent)
			adjacent.free()
			attack_target = null
			attack_hits = 0
			defeats += 1
			battle_note = "Enemy defeated  •  %d remain" % enemies.size()
			if enemies.is_empty(): repopulation.cleared()
	else:
		attack_target = null
		attack_hits = 0
		if route_index < route.size():
			var next: Vector2i = route[route_index]
			var occupied_next := false
			for enemy: Skeleton in enemies:
				if enemy.grid_position == next: occupied_next = true
			if not occupied_next:
				player = next
				route_index += 1
			battle_note = "Player follows route 1 → 2 → 3 → 4 → 5 → 6"
		else:
			battle_note = "Player reached the stairs"
	var occupied := {}
	for enemy: Skeleton in enemies: occupied[enemy.grid_position] = true
	if not enemies.is_empty(): distances = flow.get_distances(data, player)
	var order: Array = enemies.duplicate()
	for i in range(order.size() - 1, 0, -1):
		var j := order_rng.randi_range(0,i)
		var temp = order[i]; order[i] = order[j]; order[j] = temp
	for enemy: Skeleton in order:
		occupied.erase(enemy.grid_position)
		if not data.can_traverse(enemy.grid_position, player):
			var step: Vector2i
			if enemies.size() <= 2: step = enemy.next_step_toward(player, occupied)
			else: step = enemy.local_flow_step(player, occupied, distances)
			step = enemy.distant_step(step, player, occupied, distances, enemies.size(), (phase + 1) % 2 == 0)
			if step != player and not occupied.has(step) and step != enemy.grid_position:
				enemy.local_previous_tile = enemy.grid_position
				enemy.local_has_previous = true
				enemy.grid_position = step
		occupied[enemy.grid_position] = true
	data.update_fog(player)
	if repopulation.advance(not enemies.is_empty(), respawn_delay):
		# The recording shows all tiles, but spawn eligibility follows gameplay's
		# player visibility mask rather than treating the overhead view as vision.
		var tile = repopulation.choose(data, player, occupied)
		if tile != null:
			add_enemy(tile)
			respawns += 1
			battle_note = "100 empty turns elapsed: one enemy respawns"
	phase += 1
	started = true
	queue_redraw()
	if player == stairs:
		print("PASS: pathfinding presentation reached stairs; turns=", phase, " defeats=", defeats, " respawns=", respawns)
		finished = true
		paused = true
		battle_note = "Player reached the stairs in room 6"
		queue_redraw()

func exact_path(enemy: Skeleton) -> Array[Vector2i]:
	# Mirrors Skeleton.next_step_toward, including live occupancy and tie order.
	var occupied := {}
	for other: Skeleton in enemies:
		if other != enemy: occupied[other.grid_position] = true
	var queue: Array[Vector2i] = [enemy.grid_position]
	var previous := {enemy.grid_position: enemy.grid_position}
	var index := 0
	while index < queue.size():
		var current: Vector2i = queue[index]
		index += 1
		if current == player: break
		for direction: Vector2i in DIRECTIONS:
			var tile := current + direction
			if previous.has(tile) or occupied.has(tile) or not data.can_traverse(current, tile): continue
			previous[tile] = current
			queue.append(tile)
	var path: Array[Vector2i] = []
	if not previous.has(player): return path
	var tile := player
	while tile != enemy.grid_position:
		path.push_front(tile)
		tile = previous[tile]
	path.push_front(enemy.grid_position)
	return path

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	match event.keycode:
		KEY_SPACE: paused = not paused
		KEY_R: reset_demo()
		KEY_EQUAL, KEY_KP_ADD: interval = maxf(0.08, interval - 0.1)
		KEY_MINUS, KEY_KP_SUBTRACT: interval = minf(2.0, interval + 0.1)
	queue_redraw()

func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO,size), Color("101827"))
	draw_string(font, Vector2(420,145), "PATHFINDING  |  %d ENEMIES" % enemies.size(), HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color.WHITE)
	draw_string(font, Vector2(420,172), "Turn %d  •  %s  •  defeated %d  •  respawns %d" % [phase, "PAUSED" if paused else "PLAYING", defeats, respawns], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("c5d4e8"))
	draw_string(font, Vector2(420,197), battle_note + "   |   " + ("Next: guaranteed pursuit" if phase % 2 == 1 else "Next: probability pursuit"), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("9fb1c8"))
	for tile: Vector2i in data.tiles:
		var pos := OFFSET + Vector2(tile) * CELL
		var value: int = distances.get(tile,-1)
		var col := Color("253d4d")
		if enemies.size() > 2:
			if value < 25: col = Color("253d4d")
			elif value < 40: col = Color("4b5935")
			elif value < 50: col = Color("6a5833")
			elif value < 60: col = Color("705039")
			else: col = Color("704242")
		draw_rect(Rect2(pos, Vector2(CELL-1,CELL-1)), col)
		if enemies.size() > 2 and value >= 0:
			draw_string(font, pos + Vector2(2,14), str(value), HORIZONTAL_ALIGNMENT_LEFT, CELL-2, 12, Color("dfe8e8"))
	if enemies.size() > 0 and enemies.size() <= 2:
		var colors := [Color("ffb36b"), Color("c89fff")]
		for i in range(enemies.size()):
			var path := exact_path(enemies[i])
			for j in range(1, path.size()):
				var a := OFFSET + Vector2(path[j-1]) * CELL + Vector2(CELL/2,CELL/2)
				var b := OFFSET + Vector2(path[j]) * CELL + Vector2(CELL/2,CELL/2)
				draw_line(a,b,colors[i], 3.0)
	var stairs_pos := OFFSET + Vector2(stairs) * CELL
	draw_rect(Rect2(stairs_pos + Vector2(2,2), Vector2(CELL-4,CELL-4)), Color("f4e8a2"), false, 2.0)
	draw_string(font, stairs_pos + Vector2(4,15), "S", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("fff1a8"))
	for i in range(data.rooms.size()):
		var r: Rect2i = data.rooms[i]
		draw_string(font, OFFSET + Vector2(r.position.x * CELL, r.position.y * CELL - 4), "ROOM %d" % (i+1), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
	for i in range(enemies.size()):
		var enemy: Skeleton = enemies[i]
		var center := OFFSET + Vector2(enemy.grid_position) * CELL + Vector2(CELL/2,CELL/2)
		var marker: Color = Color("ff726b") if enemies.size() > 2 else [Color("ffb36b"), Color("c89fff")][i]
		draw_circle(center, 8, marker)
		draw_string(font, center + Vector2(-4,5), str(i+1), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("201820"))
	var center := OFFSET + Vector2(player) * CELL + Vector2(CELL/2,CELL/2)
	draw_circle(center, 9, Color("81e6b4"))
	draw_string(font, center + Vector2(-4,5), "P", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("10221b"))
	var footer := OFFSET.y + 23*CELL + 20
	draw_string(font, Vector2(420,footer), "<25: 100%  |  25-39: 80%  |  40-49: 70%  |  50-59: 60%  |  60+: 50%" if enemies.size() > 2 else "Exact occupancy-aware BFS paths  •  player has infinite health", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
	draw_string(font, Vector2(420,footer+22), "Failed roll: wait below 40, wander at 40+  •  2 hits to defeat  •  empty turns: %d / %d" % [repopulation.empty_turns, respawn_delay], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("c5d4e8"))
