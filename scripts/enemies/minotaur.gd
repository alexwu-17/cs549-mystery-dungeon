class_name Minotaur
extends Node3D

const XScissorEffect = preload("res://scripts/effects/x_scissor_effect.gd")
enum State { HUNTING, CHARGING, COOLDOWN, DEAD }
signal attack_requested(damage: int)
signal defeated
signal presentation_event(kind: StringName)
# Legacy/fallback HP remains editable when no species is assigned.
@export var maximum_hp: int = 30:
	get:
		return species_data.maximum_hp if species_data != null else maximum_hp
@export var attack_damage: int = 18
@export var species_data: PokemonSpeciesData
@export var attack_policy: EnemyAttackPolicy
var attack_rng := RandomNumberGenerator.new()
var committed_move_slot: int = -1
var battle_state: PokemonBattleState = PokemonBattleState.new()
var active_attack_move: PokemonMoveData
signal demonstration_wait_finished
var demonstration_timer: Tween
var demonstration_generation := 0
var last_action_was_dance := false
var slash_pending := false
var slash_return_time := 0.25
var health: EntityHealth:
	get:
		return battle_state.health
var level: int:
	get:
		return battle_state.level
	set(value):
		battle_state.level = value
var state: State = State.HUNTING
var grid_position: Vector2i
@onready var sprite_clearance: AttackLeap = $SpriteClearance
@onready var character_visual: CharacterVisual = $VisualController
var facing: Vector2i = Vector2i.DOWN
var threatened_tiles: Array[Vector2i] = []
var markers: Array[MeshInstance3D] = []
var dungeon_data: DungeonData
var dungeon_renderer: DungeonRenderer

func _ready() -> void:
	attack_rng.randomize() # Independent of dungeon generation and round shuffling.

func setup(center: Vector2i, data: DungeonData, renderer: DungeonRenderer) -> void:
	character_visual.cancel()
	if not character_visual.attack_progressed.is_connected(_on_attack_progressed):
		character_visual.attack_progressed.connect(_on_attack_progressed)
	character_visual.face(facing)
	grid_position = center
	dungeon_data = data
	dungeon_renderer = renderer
	reset_battle_state()
	if not health.died.is_connected(_on_death):
		health.died.connect(_on_death)
	position = renderer.get_entity_world_position(center)

func footprint() -> Array[Vector2i]:
	return footprint_at(grid_position)

func footprint_at(center: Vector2i) -> Array[Vector2i]:
	# Gameplay occupies one tile independently of the unchanged large sprite.
	var tiles: Array[Vector2i] = [center]
	return tiles

func occupies(tile: Vector2i) -> bool:
	return health.current > 0 and footprint().has(tile)

func can_occupy(center: Vector2i, player_tile: Vector2i) -> bool:
	var step := center - grid_position
	for tile in footprint_at(center):
		if tile == player_tile or not dungeon_data.is_walkable(tile):
			return false
		if step != Vector2i.ZERO and not dungeon_data.can_traverse(tile - step, tile):
			return false
	return true

func attack_tiles() -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	if absi(facing.x) + absi(facing.y) != 1: return tiles
	var front := grid_position
	for depth in [1,2]:
		var tile: Vector2i = front + facing * depth
		if dungeon_data.is_walkable(tile): tiles.append(tile)
	return tiles

func x_scissor_tiles() -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	if absi(facing.x) + absi(facing.y) != 1: return tiles
	var sideways := Vector2i(-facing.y, facing.x)
	for depth in range(1, 4):
		for offset in range(-1, 2):
			var tile := grid_position + facing * depth + sideways * offset
			if dungeon_data.is_walkable(tile): tiles.append(tile)
	return tiles

func _move_slot(id: StringName) -> int:
	for slot in range(battle_state.moves.size()):
		if battle_state.moves[slot].move_id == id and battle_state.can_use_move(slot): return slot
	return -1

func _begin_charge(slot: int) -> void:
	committed_move_slot = slot
	state = State.CHARGING
	threatened_tiles = x_scissor_tiles() if battle_state.species != null else attack_tiles()
	character_visual.charge()
	show_charge()
	presentation_event.emit(&"charging")

func face_player(player_tile: Vector2i) -> void:
	var delta := player_tile-grid_position
	if absi(delta.x) > absi(delta.y):
		facing = Vector2i(signi(delta.x), 0)
	elif delta.y != 0:
		facing = Vector2i(0, signi(delta.y))
	elif delta.x != 0:
		facing = Vector2i(signi(delta.x), 0)

	character_visual.face(facing)

func cancel_demonstration() -> void:
	demonstration_generation += 1
	if demonstration_timer != null and demonstration_timer.is_valid():
		demonstration_timer.kill()
	demonstration_wait_finished.emit()
	clear_charge()
	slash_pending = false

func demonstrate_x_scissor(player_tile: Vector2i) -> void:
	var token := demonstration_generation
	face_player(player_tile)
	threatened_tiles = x_scissor_tiles()
	character_visual.charge()
	show_charge()
	refresh_visibility()
	demonstration_timer = create_tween()
	demonstration_timer.tween_interval(1.0)
	demonstration_timer.tween_callback(func(): demonstration_wait_finished.emit())
	await demonstration_wait_finished
	if token != demonstration_generation or not is_inside_tree(): return
	clear_charge()
	_start_x_scissor_visual()
	await character_visual.complete_action()
	if token != demonstration_generation or not is_inside_tree(): return
	character_visual.recharge()

func _start_x_scissor_visual() -> void:
	character_visual.swing()
	slash_pending = true
	if character_visual.get("clips") != null:
		var clips: Dictionary = character_visual.get("clips")
		var clip_name: String = character_visual.get("clip")
		if clips.has(clip_name):
			var info: Dictionary = clips[clip_name]
			slash_return_time = 0.0
			for i in range(clampi(int(info.return_frame), 0, info.durations.size() - 1)):
				slash_return_time += float(info.durations[i])

func take_turn(player_tile: Vector2i) -> void:
	if state == State.DEAD:
		return
	active_attack_move = null
	if state == State.CHARGING:
		last_action_was_dance = false
		var hit := threatened_tiles.has(player_tile)
		if committed_move_slot >= 0 and battle_state.spend_pp(committed_move_slot):
			active_attack_move = battle_state.moves[committed_move_slot]
		committed_move_slot = -1
		clear_charge()
		state = State.COOLDOWN
		character_visual.swing()
		if active_attack_move != null: presentation_event.emit(&"move_used")
		print("MINOTAUR CHARGE: ", "HIT" if hit else "MISSED")
		if hit:
			attack_requested.emit(attack_damage)
		else:
			presentation_event.emit(&"charge_miss")
		return
	if state == State.COOLDOWN:
		last_action_was_dance = false
		state = State.HUNTING
		character_visual.recharge()
		face_player(player_tile)
		presentation_event.emit(&"cooldown")
		print("MINOTAUR COOLDOWN")
		return
	face_player(player_tile)
	if battle_state.species != null:
		var x_slot := _move_slot(&"x_scissor")
		var dance_slot := _move_slot(&"swords_dance")
		if not last_action_was_dance and dance_slot >= 0 and attack_rng.randf() < 0.75:
			battle_state.spend_pp(dance_slot)
			active_attack_move = battle_state.moves[dance_slot]
			_play_swords_dance()
			presentation_event.emit(&"move_used")
			PokemonStatusMoves.apply(self, dungeon_data, grid_position, [], active_attack_move)
			last_action_was_dance = true
			return
		last_action_was_dance = false
		if x_scissor_tiles().has(player_tile) and x_slot >= 0:
			# Retain the existing attack policy for the offensive choice.
			var selected := attack_policy.choose_slot(battle_state, attack_rng, _supports_move) if attack_policy != null else -1
			if selected >= 0 and battle_state.spend_pp(selected):
				active_attack_move = battle_state.moves[selected]
				_start_x_scissor_visual()
				presentation_event.emit(&"move_used")
				attack_requested.emit(attack_damage)
				return
		if attack_tiles().has(player_tile):
			character_visual.swing()
			attack_requested.emit(attack_damage)
			return
	elif attack_tiles().has(player_tile):
		_begin_charge(-1)
		return
	var delta := player_tile - grid_position
	var horizontal := Vector2i(signi(delta.x), 0)
	var vertical := Vector2i(0, signi(delta.y))
	var steps: Array[Vector2i] = []
	if absi(delta.x) >= absi(delta.y):
		steps.assign([horizontal, vertical])
	else:
		steps.assign([vertical, horizontal])
	for step in steps:
		if step != Vector2i.ZERO and can_occupy(grid_position + step, player_tile):
			character_visual.walk()
			grid_position += step
			facing = step
			character_visual.face(facing)
			position = dungeon_renderer.get_entity_world_position(grid_position)
			print("MINOTAUR MOVE: ", grid_position)
			return

func _play_swords_dance() -> void:
	character_visual.cancel()
	character_visual.charge()
	var duration := 1.0 / 3.0
	if character_visual.has_method("play_clip"):
		var clips: Dictionary = character_visual.get("clips")
		var clip_name: String = character_visual.get("clip")
		if clips.has(clip_name): duration = float(clips[clip_name].total)
	character_visual.active = true
	character_visual.animation = character_visual.create_tween()
	character_visual.animation.set_speed_scale(character_visual.action_speed)
	character_visual.animation.tween_interval(duration)
	character_visual.animation.tween_callback(character_visual.recharge)
	character_visual.animation.tween_callback(character_visual.finish)

func _supports_move(move: PokemonMoveData) -> bool:
	return move.category == PokemonMoveData.Category.PHYSICAL and move.targeting == PokemonMoveData.Targeting.FORWARD_LANE and move.range_tiles == 3

func _on_attack_progressed(elapsed: float) -> void:
	if slash_pending and elapsed >= slash_return_time:
		slash_pending = false
		XScissorEffect.play(self, dungeon_renderer, grid_position, facing, character_visual.action_speed)

func show_charge() -> void:
	for tile in threatened_tiles:
		var marker := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.9, 0.025, 0.9)
		marker.mesh = box
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color(1, 0.22, 0.05)
		marker.material_override = material
		add_child(marker)
		marker.global_position = dungeon_renderer.get_entity_world_position(tile) + Vector3(0, 0.035, 0)
		markers.append(marker)

func clear_charge() -> void:
	for marker in markers:
		marker.free()
	markers.clear()
	threatened_tiles.clear()

func refresh_visibility() -> void:
	visible = false
	for tile in footprint():
		visible = visible or dungeon_data.is_bright(tile)
	for index in range(markers.size()):
		markers[index].visible = dungeon_data.is_walkable(threatened_tiles[index]) and dungeon_data.is_bright(threatened_tiles[index])

func receive_damage(amount: int) -> void:
	var previous_hp := health.current
	health.damage(amount)
	if health.current > 0 and health.current < previous_hp:
		character_visual.begin_damage_recovery()
		character_visual.hurt()
	print("MINOTAUR HP: ", health.current, "/", health.maximum)

func _on_death() -> void:
	cancel_demonstration()
	committed_move_slot = -1
	active_attack_move = null
	slash_pending = false
	state = State.DEAD
	character_visual.cancel()
	clear_charge()
	for child in get_children():
		if child is StatChangeEffect:
			child.free()
	defeated.emit()


func complete_action() -> void:
	await character_visual.complete_action()


func reset_battle_state() -> void:
	active_attack_move = null
	committed_move_slot = -1
	last_action_was_dance = false
	slash_pending = false
	battle_state.reset(species_data, maximum_hp, 5)

func _exit_tree() -> void:
	cancel_demonstration()
