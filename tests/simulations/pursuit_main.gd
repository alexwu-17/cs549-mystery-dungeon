extends "res://scripts/core/main.gd"
const SimEnemy = preload("res://tests/simulations/pursuit_enemy.gd")
var simulation_strategy := "progressive"
var roster_seed := 1
var repetition_seed := 1
var simulation_turn := 0
var reached_stairs := false
var spawned := 0
var contact_events: Array = []
var seen_events: Array = []
var contact_ids: Dictionary = {}
var seen_ids: Dictionary = {}
var room_multi: Dictionary = {}
var simultaneous_rooms: Dictionary = {}
var initial_roster: Array = []
var previous_room := -999
var room_visit := 0
var damage_taken := 0

func update_presentation() -> void: pass
func _on_stats_refreshed(_actor_ref: WeakRef) -> void: pass
func _on_stage_changed(_stat: StringName,_amount: int,_actor_ref: WeakRef) -> void: pass
func _on_stats_restored(_actor_ref: WeakRef) -> void: pass
func _on_stairs_reached() -> void:
	reached_stairs = true
	player.stop_held_movement()

func refresh_entity_visibility() -> void:
	for enemy in enemies:
		if is_instance_valid(enemy): enemy.visible = dungeon.is_bright(enemy.grid_position)
	observe_encounters()

func spawn_test_enemies() -> void:
	enemy_spawn_rng.seed = roster_seed
	super()

func _spawn_regular_enemy(tile: Vector2i, scene_override: PackedScene = null) -> Skeleton:
	# Same production species selection, actors, policies and setup; override only
	# the movement selector before _ready initializes the actor.
	var scene: PackedScene = scene_override if scene_override != null else TEST_ENEMY_SCENE
	if scene_override == null and enemy_spawn_table != null:
		var species_id: String = enemy_spawn_table.choose(floor_number,player.species_data.types,enemy_spawn_rng)
		if species_id != "stunky": scene = load("res://scenes/enemies/%s.tscn" % species_id)
	var enemy: Skeleton = scene.instantiate()
	var species := enemy.species_data
	var policy := enemy.attack_policy
	var hp := enemy.maximum_hp
	var attack := enemy.attack_damage
	enemy.set_script(SimEnemy)
	enemy.species_data = species
	enemy.attack_policy = preload("res://config/enemy_melee_attack_policy.tres") if species.species_id == &"bidoof" else policy
	enemy.maximum_hp = hp
	enemy.attack_damage = attack
	enemy.simulation_strategy = simulation_strategy
	enemy.set_meta("simulation_id",spawned)
	spawned += 1
	enemy.add_to_group("test_enemies")
	entities.add_child(enemy)
	enemy.setup(tile,dungeon,dungeon_renderer)
	enemy.movement_rng.seed = repetition_seed+spawned*7919
	enemy.attack_rng.seed = repetition_seed+spawned*104729
	enemy.attack_requested.connect(_on_enemy_attack.bind(enemy))
	enemies.append(enemy)
	enemy_occupancy[tile] = enemy
	_watch_stat_changes(enemy)
	if simulation_turn == 0: initial_roster.append({"id":spawned-1,"species":str(species.species_id),"tile":[tile.x,tile.y]})
	return enemy

func _damage_enemy_from_player(enemy: Skeleton, move: PokemonMoveData) -> bool:
	record_contact(enemy,"player_attack")
	return super(enemy,move)

func _on_enemy_attack(amount: int, actor: Node3D) -> void:
	record_contact(actor,"enemy_attack")
	await super(amount,actor)

func _on_recovery_damage(amount: int) -> void:
	damage_taken += amount
	super(amount)

func record_contact(enemy: Skeleton, reason: String) -> void:
	var id: int = enemy.get_meta("simulation_id")
	if not contact_ids.has(id):
		contact_ids[id] = true
		contact_events.append({"id":id,"turn":simulation_turn,"reason":reason,"species":str(enemy.species_data.species_id),"player_room":dungeon.get_room_id(player.grid_position),"enemy_room":dungeon.get_room_id(enemy.grid_position)})
	var room := dungeon.get_room_id(player.grid_position)
	if room >= 0 and room == dungeon.get_room_id(enemy.grid_position):
		var key := "%d:%d" % [room,room_visit]
		if not room_multi.has(key): room_multi[key] = {}
		room_multi[key][id] = true

func observe_encounters() -> void:
	if dungeon == null or not is_instance_valid(player): return
	var room := dungeon.get_room_id(player.grid_position)
	if room != previous_room:
		room_visit += 1
		previous_room = room
	var same_room := 0
	for enemy in enemies:
		if not is_instance_valid(enemy) or enemy.health.current <= 0: continue
		if not dungeon.is_bright(enemy.grid_position): continue
		var id: int = enemy.get_meta("simulation_id")
		if not seen_ids.has(id):
			seen_ids[id] = true
			seen_events.append({"id":id,"turn":simulation_turn,"species":str(enemy.species_data.species_id)})
		if room >= 0 and dungeon.get_room_id(enemy.grid_position) == room: same_room += 1
	if same_room >= 2: simultaneous_rooms["%d:%d" % [room,room_visit]] = true
