extends Skeleton
## Report-only policy override. Production Skeleton is unchanged.
var simulation_strategy := "progressive"

func distant_step(preferred: Vector2i, goal: Vector2i, occupied: Dictionary, distances: Dictionary, living_enemy_count: int = -1) -> Vector2i:
	if living_enemy_count == 1 or preferred == grid_position: return preferred
	var distance := int(distances.get(grid_position,-1))
	var optimal := 1.0
	if distance >= 60: optimal = 0.5 if simulation_strategy == "progressive" else 0.7
	elif distance >= 45: optimal = 0.6 if simulation_strategy == "progressive" else 0.7
	elif distance >= 30: optimal = 0.7
	elif distance >= 20: optimal = 0.8
	elif distance >= 11: optimal = 0.9
	if optimal == 1.0 or movement_rng.randf() < optimal: return preferred
	var alternatives: Array[Vector2i] = []
	for direction: Vector2i in DIRECTIONS:
		var tile := grid_position+direction
		if tile == preferred or tile == goal or occupied.has(tile) or not dungeon_data.can_traverse(grid_position,tile): continue
		if movement_bounds.has_area() and not movement_bounds.has_point(tile): continue
		if distance >= 0 and distances.has(tile) and int(distances[tile]) < distance: continue
		alternatives.append(tile)
	return alternatives[movement_rng.randi_range(0,alternatives.size()-1)] if not alternatives.is_empty() else grid_position
