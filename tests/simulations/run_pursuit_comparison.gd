extends SceneTree
const SIM_MAIN_PATH := "res://tests/simulations/pursuit_main.gd"
const SimRenderer = preload("res://tests/simulations/pursuit_renderer.gd")
const Helper = preload("res://tests/round_test_helper.gd")
const SEEDS := [1259393342,226203769,288272300,1959192631,2115889094]
const DIRECTIONS := [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.DOWN,Vector2i.UP]
const MAX_TURNS := 2000
var maps_limit := 5
var repeats := 5

func _initialize() -> void: call_deferred("run")

func known_path(data: DungeonData, start: Vector2i, goal: Vector2i, known: Dictionary) -> Array[Vector2i]:
	var previous := {start:start}
	var queue: Array[Vector2i] = [start]
	var index := 0
	while index < queue.size() and not previous.has(goal):
		var current := queue[index]
		index += 1
		for direction: Vector2i in DIRECTIONS:
			var tile := current+direction
			if not known.has(tile) or previous.has(tile) or not data.can_traverse(current,tile): continue
			previous[tile] = current
			queue.append(tile)
	if not previous.has(goal): return []
	var result: Array[Vector2i] = [goal]
	while result.back() != start: result.append(previous[result.back()])
	result.reverse()
	return result

func exploration_step(data: DungeonData,current: Vector2i,observed: Dictionary) -> Dictionary:
	data.update_fog(current)
	var known := data.discovered_tiles
	for tile: Vector2i in known: observed[tile] = true
	var room_id := data.get_room_id(current)
	if room_id >= 0:
		var room := data.rooms[room_id].grow(1)
		for y in range(room.position.y,room.end.y):
			for x in range(room.position.x,room.end.x): observed[Vector2i(x,y)] = true
	for direction: Vector2i in DIRECTIONS: observed[current+direction] = true
	for tile: Vector2i in known:
		if data.get_tile(tile) == DungeonData.TileType.STAIRS:
			var finish := known_path(data,current,tile,known)
			assert(not finish.is_empty())
			return {"next":finish[1] if finish.size() > 1 else current,"stairs_known":true}
	var previous := {current:current}
	var queue: Array[Vector2i] = [current]
	var index := 0
	var frontier: Variant = null
	while index < queue.size() and frontier == null:
		var tile := queue[index]
		index += 1
		for direction: Vector2i in DIRECTIONS:
			if not observed.has(tile+direction):
				frontier = tile
				break
		if frontier != null: break
		for direction: Vector2i in DIRECTIONS:
			var neighbor := tile+direction
			if previous.has(neighbor) or not known.has(neighbor) or not data.can_traverse(tile,neighbor): continue
			previous[neighbor] = tile
			queue.append(neighbor)
	assert(frontier != null and frontier != current,"No useful known frontier; explorer cannot progress")
	var step: Vector2i = frontier
	while previous[step] != current: step = previous[step]
	return {"next":step,"stairs_known":false}

func discover_route(data: DungeonData) -> Dictionary:
	var current := data.player_spawn
	var route: Array[Vector2i] = [current]
	var observed: Dictionary = {}
	var discovery_index := -1
	for iteration in range(4000):
		var decision := exploration_step(data,current,observed)
		if decision.stairs_known and discovery_index < 0: discovery_index = route.size()-1
		if decision.next == current: break
		current = decision.next
		route.append(current)
	assert(discovery_index >= 0 and route.back() == data.stairs_position,"Explorer failed to discover stairs")
	return {"route":route,"stairs_discovered_after_moves":discovery_index}

func face(player: Player,direction: Vector2i) -> void:
	# Equivalent to hold-still turning: facing itself consumes no turn.
	player.facing = direction
	player.character_visual.face(direction)

func choose_attack(main: Node3D, next_tile: Vector2i) -> Dictionary:
	var blocker: Variant = main.enemy_occupancy.get(next_tile)
	var best: Dictionary = {}
	var best_score := -1
	for enemy: Skeleton in main.enemies:
		if not main.dungeon.is_bright(enemy.grid_position): continue
		if blocker != null and enemy != blocker: continue
		var delta: Vector2i = enemy.grid_position-main.player.grid_position
		if delta.x != 0 and delta.y != 0: continue
		var direction := Vector2i(signi(delta.x),signi(delta.y))
		var adjacent: bool = main.dungeon.can_traverse(main.player.grid_position,enemy.grid_position)
		for slot in range(-1,main.player.battle_state.moves.size()):
			var move: PokemonMoveData = main.player.battle_state.moves[slot] if slot >= 0 else null
			if move != null and (not main.player.battle_state.can_use_move(slot) or move.category == PokemonMoveData.Category.STATUS): continue
			if move == null or move.targeting == PokemonMoveData.Targeting.ADJACENT:
				if not adjacent: continue
			elif move.targeting == PokemonMoveData.Targeting.STRAIGHT_PROJECTILE:
				var plan := PokemonProjectile.flight_plan(main.dungeon,main.player.grid_position,direction,move.range_tiles,main.is_enemy_occupied,main.dungeon_renderer.is_open_upper_tile(main.player.grid_position))
				if not plan.hits_actor or plan.path.is_empty() or plan.path.back() != enemy.grid_position: continue
			else: continue
			var damage := PokemonDamage.move_damage(main.player.battle_state,enemy.battle_state,move) if move != null else PokemonDamage.basic_damage(main.player.battle_state,enemy.battle_state,main.player.attack_damage)
			var score := damage # Strongest effective legal attack; type/stages and PP respected.
			if score > best_score:
				best_score = score
				best = {"slot":slot,"direction":direction,"target":int(enemy.get_meta("simulation_id")),"move":str(move.move_id) if move != null else "basic","damage":damage}
	return best

func make_main(seed_value: int,floor_value: int,strategy: String,repetition: int) -> Node3D:
	var main: Node3D = load("res://scenes/main/demo_main.tscn").instantiate()
	var settings: Dictionary = {}
	for property in main.get_property_list():
		if property.usage & PROPERTY_USAGE_EDITOR and property.name != "script": settings[property.name] = main.get(property.name)
	main.set_script(load(SIM_MAIN_PATH))
	for key in settings: main.set(key,settings[key])
	main.simulation_strategy = strategy
	main.roster_seed = seed_value ^ 74219
	main.repetition_seed = seed_value+repetition*100003
	main.test_start_floor = floor_value
	main.next_floor_preparation_enabled = false
	main.get_node("DungeonRenderer").set_script(SimRenderer)
	main.get_node("Player").species_data = load("res://config/species/turtwig.tres")
	main.get_node("Player/VisualController").profile = load("res://config/pokemon_turtwig.tres")
	var atmosphere := main.get_node("SunlightAtmosphere")
	main.remove_child(atmosphere)
	atmosphere.free()
	TestDungeonFactory.rng.seed = seed_value
	root.add_child(main)
	Helper.complete_introduction(main)
	if main.awaiting_move_ack: main.acknowledge_move()
	main.turn_rng.seed = main.repetition_seed+17
	main.enemy_action_started.connect(func(_actor: Node3D): main.observe_encounters())
	return main

func gaps(events: Array) -> Array[int]:
	var result: Array[int] = []
	for index in range(1,events.size()): result.append(int(events[index].turn)-int(events[index-1].turn))
	return result

func simulate(seed_value: int,floor_value: int,strategy: String,repetition: int,route: Array[Vector2i]) -> Dictionary:
	var main := make_main(seed_value,floor_value,strategy,repetition)
	assert(main.player.grid_position == route[0])
	var roster: Array = main.initial_roster.duplicate(true)
	var actions: Array = []
	var route_index := 0
	var failed_action := false
	var live_observed: Dictionary = {}
	var blind_first_trial := strategy == "progressive" and repetition == 0
	assert(main.dungeon.stairs_position == route.back())
	for turn in range(1,MAX_TURNS+1):
		if main.game_over or main.reached_stairs or route_index >= route.size()-1: break
		main.simulation_turn = turn
		main.observe_encounters()
		var next: Vector2i = route[route_index+1]
		if blind_first_trial:
			var decision := exploration_step(main.dungeon,main.player.grid_position,live_observed)
			assert(decision.next == next,"Live blind exploration must match the reusable route")
			next = decision.next
		var attack := choose_attack(main,next)
		var action := {"turn":turn,"route_index":route_index,"position":[main.player.grid_position.x,main.player.grid_position.y]}
		if not attack.is_empty():
			face(main.player,attack.direction)
			action.merge(attack)
			if attack.slot >= 0: assert(main.player.use_move(attack.slot))
			else: main.player.basic_attack()
		else:
			var before: Vector2i = main.player.grid_position
			main.player.try_move(next-before)
			if main.player.grid_position == next:
				route_index += 1
				action["move"] = "walk"
			else:
				failed_action = true
				push_error("Simulation action failed at %s route target %s" % [before,next])
				break
		Helper.complete(main)
		main.observe_encounters()
		action["hp"] = main.player.health.current
		action["alive_enemies"] = main.enemies.size()
		actions.append(action)
		if turn % 10 == 0: await process_frame
	var multi_visits := 0
	for ids: Dictionary in main.room_multi.values():
		if ids.size() >= 2: multi_visits += 1
	var result := {"seed":seed_value,"floor":floor_value,"initial_enemy_count":roster.size(),"strategy":strategy,"repetition":repetition+1,"roster":roster,"turns":actions.size(),"route_moves_completed":route_index,"reached_stairs":main.reached_stairs,"died":main.game_over,"failed_action":failed_action,"hp_remaining":main.player.health.current,"damage_taken":main.damage_taken,"enemies_seen":main.seen_ids.size(),"enemies_fought":main.contact_ids.size(),"enemies_defeated":main.spawned-main.enemies.size(),"enemies_spawned_total":main.spawned,"remaining_enemies":main.enemies.size(),"combat_gaps":gaps(main.contact_events),"sight_gaps":gaps(main.seen_events),"multi_enemy_room_visits":multi_visits,"simultaneous_multi_enemy_room_visits":main.simultaneous_rooms.size(),"combat_events":main.contact_events,"sight_events":main.seen_events,"actions":actions}
	main.free()
	await process_frame
	print("SIM_RUN ",seed_value," ",strategy," repeat=",repetition+1," turns=",result.turns," fought=",result.enemies_fought," seen=",result.enemies_seen," reached=",result.reached_stairs," died=",result.died)
	return result

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--maps="): maps_limit = int(arg.trim_prefix("--maps="))
		if arg.begins_with("--repeats="): repeats = int(arg.trim_prefix("--repeats="))
	var rows: Array = []
	var maps: Array = []
	for map_index in range(mini(maps_limit,SEEDS.size())):
		var seed_value: int = SEEDS[map_index]
		var floor_value := 1 if map_index < 3 else 3
		TestDungeonFactory.rng.seed = seed_value
		var data := TestDungeonFactory.create_test_dungeon(-1,Vector2i.ZERO,null,floor_value)
		var discovery := discover_route(data)
		var route: Array[Vector2i] = discovery.route
		var coordinates: Array = []
		for tile in route: coordinates.append([tile.x,tile.y])
		maps.append({"seed":seed_value,"floor":floor_value,"initial_enemy_count":data.enemy_spawns.size(),"route":coordinates,"route_moves":route.size()-1,"stairs_discovered_after_moves":discovery.stairs_discovered_after_moves})
		var first_roster: Array = []
		for strategy in ["progressive","finder_friendly"]:
			for repetition in range(repeats):
				var row := await simulate(seed_value,floor_value,strategy,repetition,route)
				if first_roster.is_empty(): first_roster = row.roster
				else: assert(row.roster == first_roster,"Initial rosters must match across treatments/repetitions")
				rows.append(row)
				assert(not row.failed_action)
				var report := {"engine":Engine.get_version_info().string,"starter":"Turtwig","maps":maps,"runs":rows,"repeats_per_strategy":repeats,"policies":{"progressive":{"60+":0.5,"45-59":0.6,"30-44":0.7,"20-29":0.8,"11-19":0.9,"0-10":1.0},"finder_friendly":{"30+":0.7,"20-29":0.8,"11-19":0.9,"0-10":1.0}},"respawns_enabled":true,"turn_cap":MAX_TURNS}
				FileAccess.open("res://docs/pursuit_simulation_raw.json",FileAccess.WRITE).store_string(JSON.stringify(report,"\t"))
	print("PASS: ",rows.size()," gameplay simulations completed; production rules unmodified")
	quit()
